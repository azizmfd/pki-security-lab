#!/usr/bin/env bash
# Attack 1 — Rogue Certificate Authority
# Demonstrates how a rogue CA can sign a certificate for a domain it doesn't
# own, and why that certificate gets trusted if the rogue CA is trusted.
set -e

mkdir -p pki-lab && cd pki-lab

echo "== 1. Legitimate PKI =="
openssl genrsa -out ca-legitime.key 4096
openssl req -x509 -new -key ca-legitime.key -sha256 -days 3650 \
  -out ca-legitime.crt -subj "/C=DZ/O=Entreprise Legitime/CN=Entreprise Legitime Root CA"

openssl genrsa -out serveur.key 2048
openssl req -new -key serveur.key -out serveur.csr \
  -subj "/C=DZ/O=Entreprise Legitime/CN=portail.entreprise.local"
openssl x509 -req -in serveur.csr -CA ca-legitime.crt -CAkey ca-legitime.key \
  -CAcreateserial -out serveur.crt -days 397 -sha256

echo "-- Sanity check (expected: OK) --"
openssl verify -CAfile ca-legitime.crt serveur.crt

echo "== 2. Attacker: rogue CA + forged certificate for the SAME domain =="
openssl genrsa -out ca-pirate.key 4096
openssl req -x509 -new -key ca-pirate.key -sha256 -days 3650 \
  -out ca-pirate.crt -subj "/C=XX/O=Attaquant/CN=Fake Trusted CA"

openssl genrsa -out faux-serveur.key 2048
openssl req -new -key faux-serveur.key -out faux-serveur.csr \
  -subj "/C=XX/O=Attaquant/CN=portail.entreprise.local"
openssl x509 -req -in faux-serveur.csr -CA ca-pirate.crt -CAkey ca-pirate.key \
  -CAcreateserial -out faux-serveur.crt -days 397 -sha256

echo "== 3. Proof of the attack =="
echo "-- Against the real CA (expected: FAILS, error 20) --"
openssl verify -CAfile ca-legitime.crt faux-serveur.crt || true

echo "-- Against the rogue CA, as if it were trusted (expected: OK -> the attack) --"
openssl verify -CAfile ca-pirate.crt faux-serveur.crt

echo "== 4. Hardening: certificate pinning =="
echo "-- Real certificate fingerprint (pin this once, securely) --"
openssl x509 -in serveur.crt -noout -fingerprint -sha256
echo "-- Fingerprint actually received (the forged one) --"
openssl x509 -in faux-serveur.crt -noout -fingerprint -sha256
echo "The two fingerprints differ: pinning detects the substitution even if"
echo "the rogue CA had been mistakenly trusted."
