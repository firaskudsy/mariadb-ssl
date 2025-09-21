#!/usr/bin/env bash
set -euo pipefail

# This script generates a CA, server and client certificates for MariaDB
# It writes files into ../certs directory (relative to this script path).

OUT_DIR="$(cd "$(dirname "$0")/.." && pwd)/certs"
mkdir -p "$OUT_DIR"

echo "Generating CA key and cert..."
openssl genrsa -out "$OUT_DIR/ca-key.pem" 4096
openssl req -new -x509 -nodes -days 3650 -key "$OUT_DIR/ca-key.pem" -out "$OUT_DIR/ca.pem" -subj "/CN=MariaDB-Local-CA"

echo "Generating server key and CSR..."
openssl genrsa -out "$OUT_DIR/server-key.pem" 4096
openssl req -new -key "$OUT_DIR/server-key.pem" -out "$OUT_DIR/server.csr" -subj "/CN=localhost"

echo "Signing server cert with CA..."
openssl x509 -req -in "$OUT_DIR/server.csr" -CA "$OUT_DIR/ca.pem" -CAkey "$OUT_DIR/ca-key.pem" -CAcreateserial -out "$OUT_DIR/server-cert.pem" -days 365 -sha256

echo "Generating client key and cert..."
openssl genrsa -out "$OUT_DIR/client-key.pem" 4096
openssl req -new -key "$OUT_DIR/client-key.pem" -out "$OUT_DIR/client.csr" -subj "/CN=client"
openssl x509 -req -in "$OUT_DIR/client.csr" -CA "$OUT_DIR/ca.pem" -CAkey "$OUT_DIR/ca-key.pem" -CAcreateserial -out "$OUT_DIR/client-cert.pem" -days 365 -sha256

# Set permissions
chmod 600 "$OUT_DIR"/*-key.pem
chmod 644 "$OUT_DIR"/*.pem

echo "Certificates generated in: $OUT_DIR"
