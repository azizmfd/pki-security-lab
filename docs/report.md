# PKI Security Lab — Full Write-up

Full documentation of the lab: three attacks against a small OpenSSL-based PKI, and the hardening applied against each. All commands were run on Kali Linux using OpenSSL only — no VM networking or external services required.

## 1. Background

A PKI relies on a Certificate Authority (CA) to sign certificates binding a public key to an identity — trusting a certificate means trusting the CA that signed it. The private key behind a certificate must stay secret: its compromise invalidates the trust placed in the certificate. Finally, a certificate can be revoked before its expiry date via a CRL or OCSP responder if its key is compromised.

Each attack below breaks one of these three trust assumptions.

## 2. Attack 1 — Rogue Certificate Authority

**Principle.** If an attacker creates their own CA and gets it trusted on a victim's machine (phishing, social engineering), they can sign forged certificates for any domain and intercept traffic that should be protected (MITM).

**Script:** [`scripts/attack1_rogue_ca.sh`](../scripts/attack1_rogue_ca.sh)

- A legitimate CA signs a certificate for `portail.entreprise.local` → verifies `OK`.
- A rogue CA signs a forged certificate for the *same* domain name.
- Verified against the real CA → fails (`error 20: unable to get local issuer certificate`).
- Verified against the rogue CA, as if it were trusted → `OK`. **This is the attack**: a victim who trusted the rogue CA would accept the forged certificate exactly like the real one, with no warning.

**Hardening — certificate pinning.** Comparing the SHA-256 fingerprint of the received certificate against a pre-recorded one:
```
Real certificate:   8D:E8:33:D3:58:44:08:3B:27:6D:31:FA:AA:10:CB:CC:ED:E0:AC:4A:2D:8A:5A:F5:25:8B:00:1B:96:9F:B5:64
Forged certificate: 88:BE:6C:2C:E6:61:00:C9:81:C7:06:1F:2E:2D:33:40:43:DB:2D:5C:3F:63:F5:86:83:FD:D9:5D:B7:11:2F:32
```
The fingerprints differ completely — pinning catches the substitution even if the rogue CA was mistakenly trusted.

## 3. Attack 2 — Weak or poorly protected private key

**Principle.** A 512-bit RSA key is short enough to be factored with modest resources, and a world-readable key file can simply be read by any local user.

**Script:** [`scripts/attack2_weak_key.sh`](../scripts/attack2_weak_key.sh)

- A 512-bit key is generated and stored with `644` permissions.
- **Attack A (file permissions):** `cat cle-faible.key` dumps the full private key in plaintext — any local account can read it.
- **Attack B (key size):** `Private-Key: (512 bit)` vs `Private-Key: (2048 bit)` — the short key is factorable with tools like RsaCtfTool; the 2048-bit one isn't, with current computing resources.

**Hardening:** `chmod 600` restricts the file to its owner only, and a fresh 2048-bit key replaces the weak one.

## 4. Attack 3 — Revocation check bypass

**Principle.** A plain `openssl verify` does **not** check revocation (CRL/OCSP) unless explicitly told to. An attacker who stole a private key can keep using its certificate after revocation, as long as nothing checks the CRL.

**Script:** [`scripts/attack3_revocation_bypass.sh`](../scripts/attack3_revocation_bypass.sh)

- A CA with revocation management (`demoCA/`) issues a certificate for `service.exemple.local`.
- The certificate is revoked (simulated key compromise) and a fresh CRL is generated.
- `openssl verify -CAfile ca.crt serveur2.crt` → **`OK`**, even though the certificate was just revoked. **This is the attack.**

**Hardening:**
```bash
openssl verify -crl_check -CAfile ca.crt -CRLfile ca.crl serveur2.crt
# -> error 23: certificate revoked — verification failed
```
Forcing `-crl_check` (or the OCSP equivalent) blocks the attack immediately.

## 5. Key takeaway

None of these three attacks exploit a weakness in the cryptographic algorithms themselves. Each exploits a configuration gap: a CA trusted without verification, a key that's undersized or left world-readable, and a revocation check that's skipped by default. A robust PKI deployment needs certificate pinning for critical endpoints, enforced key-size and file-permission policies, and mandatory (not optional) revocation checking on the client side.
