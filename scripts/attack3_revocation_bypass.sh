#!/usr/bin/env bash
# Attack 3 — Revocation check bypass
# Demonstrates that a plain `openssl verify` accepts a revoked certificate
# unless revocation checking (-crl_check) is explicitly requested.
set -e

mkdir -p pki-lab && cd pki-lab

echo "== 1. CA with revocation management =="
openssl genrsa -out ca.key 4096
openssl req -x509 -new -key ca.key -sha256 -days 3650 \
  -out ca.crt -subj "/C=DZ/O=Exemple SA/CN=Exemple Root CA"

openssl genrsa -out serveur2.key 2048
openssl req -new -key serveur2.key -out serveur2.csr \
  -subj "/C=DZ/O=Exemple SA/CN=service.exemple.local"
openssl x509 -req -in serveur2.csr -CA ca.crt -CAkey ca.key \
  -CAcreateserial -out serveur2.crt -days 397 -sha256

mkdir -p demoCA/newcerts
touch demoCA/index.txt
echo 1000 > demoCA/crlnumber

echo "-- Valid before revocation (expected: OK) --"
openssl verify -CAfile ca.crt serveur2.crt

echo "== 2. Simulated compromise: revoke the certificate =="
openssl ca -config /etc/ssl/openssl.cnf -revoke serveur2.crt \
  -keyfile ca.key -cert ca.crt || echo "(already revoked on a prior run)"

openssl ca -config /etc/ssl/openssl.cnf -gencrl \
  -keyfile ca.key -cert ca.crt -out ca.crl

echo "== 3. Proof of the attack: plain verify ignores revocation =="
echo "-- Expected: OK, even though the certificate was just revoked --"
openssl verify -CAfile ca.crt serveur2.crt

echo "== 4. Hardening: force revocation checking =="
echo "-- Expected: error 23, certificate revoked -- the attack is blocked --"
openssl verify -crl_check -CAfile ca.crt -CRLfile ca.crl serveur2.crt || true
