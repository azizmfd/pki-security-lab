# PKI Security Lab — Attacks & Hardening

A hands-on lab demonstrating three real attacks against a small OpenSSL-based PKI (rogue Certificate Authority, weak/poorly protected private key, and revocation-check bypass), followed by the matching hardening measure for each, with real before/after results.

> Educational project, run entirely with OpenSSL on a single Kali Linux machine — no live targets, no VM networking required.

## Attacks implemented

### 1. Rogue Certificate Authority (`scripts/attack1_rogue_ca.sh`)
A rogue CA signs a forged certificate for a domain it doesn't own. If that rogue CA is trusted (e.g. installed via phishing), the forged certificate verifies as valid — a full MITM setup. Hardened with **certificate pinning**.

### 2. Weak / poorly protected private key (`scripts/attack2_weak_key.sh`)
A 512-bit RSA key (factorable) stored with world-readable permissions. Shows both the file-permission leak and the cryptographic weakness of an undersized key. Hardened with `chmod 600` and a 2048-bit key.

### 3. Revocation check bypass (`scripts/attack3_revocation_bypass.sh`)
A plain `openssl verify` accepts a certificate even after it has been revoked, because revocation checking isn't performed by default. Hardened by forcing `-crl_check`.

Each script is self-contained and reproducible — run it directly to see the attack and the hardening step side by side.

```bash
chmod +x scripts/*.sh
./scripts/attack1_rogue_ca.sh
./scripts/attack2_weak_key.sh
./scripts/attack3_revocation_bypass.sh
```

## Repository structure

```
pki-security-lab/
├── scripts/      # the three attack + hardening scripts
└── docs/         # full write-up: principle, commands, real results, hardening
```

See [`docs/report.md`](docs/report.md) for the complete write-up, including every command and the exact results obtained for each attack and its fix.

## Requirements

OpenSSL only (preinstalled on Kali Linux / most Linux distributions / macOS; available via Git Bash on Windows).

## Disclaimer

This project is for educational purposes in a controlled lab environment only. All certificates and keys were created solely for this exercise, on a local machine — no real website or server was targeted.

## License

MIT
