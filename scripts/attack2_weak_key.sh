#!/usr/bin/env bash
# Attack 2 — Weak / poorly protected private key
# Demonstrates (a) key theft via lax file permissions, and (b) why a 512-bit
# RSA key is cryptographically too weak, versus hardening with chmod 600 and
# a 2048-bit key.
set -e

mkdir -p pki-lab && cd pki-lab

echo "== 1. Intentionally fragile key (512 bits) =="
openssl genrsa -out cle-faible.key 512
openssl req -x509 -new -key cle-faible.key -sha256 -days 365 \
  -out cle-faible.crt -subj "/C=DZ/O=Exemple SA/CN=serveur-faible.local"

echo "-- Overly permissive permissions (world-readable) --"
chmod 644 cle-faible.key
ls -l cle-faible.key

echo "== 2a. Attack: key theft via file permissions =="
echo "-- Any local user can read the full private key: --"
cat cle-faible.key

echo "== 2b. Attack: key too short to be secure =="
openssl rsa -in cle-faible.key -noout -text | grep "Private-Key"
openssl genrsa -out cle-forte.key 2048
openssl rsa -in cle-forte.key -noout -text | grep "Private-Key"
echo "A 512-bit key is factorable with specialized tools (e.g. RsaCtfTool);"
echo "a 2048-bit key is not, with current computing resources."

echo "== 3. Hardening =="
chmod 600 cle-faible.key
ls -l cle-faible.key

openssl genrsa -out cle-securisee.key 2048
chmod 600 cle-securisee.key
ls -l cle-securisee.key
