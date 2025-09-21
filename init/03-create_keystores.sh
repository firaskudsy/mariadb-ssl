#!/usr/bin/env bash
set -euo pipefail

# Creates client PKCS#12 file and a Java truststore (JKS) containing the CA.
# Requires: openssl and keytool (Java) available in PATH.

OUT_DIR="$(cd "$(dirname "$0")/.." && pwd)/certs"
PKCS12_PASS="changeit"
TRUSTSTORE_PASS="changeit"

if [ ! -f "$OUT_DIR/ca.pem" ]; then
  echo "CA certificate not found in $OUT_DIR. Run ./init/01-generate_certs.sh first."
  exit 1
fi

echo "Exporting client PKCS#12: $OUT_DIR/client.p12 (password: $PKCS12_PASS)"
openssl pkcs12 -export -in "$OUT_DIR/client-cert.pem" -inkey "$OUT_DIR/client-key.pem" -certfile "$OUT_DIR/ca.pem" -name mariadb-client -out "$OUT_DIR/client.p12" -passout pass:$PKCS12_PASS

if command -v keytool >/dev/null 2>&1; then
  echo "Importing CA into Java truststore: $OUT_DIR/truststore.jks (password: $TRUSTSTORE_PASS)"
  # Create a temp PEM to import
  keytool -importcert -trustcacerts -alias mariadb-ca -file "$OUT_DIR/ca.pem" -keystore "$OUT_DIR/truststore.jks" -storepass "$TRUSTSTORE_PASS" -noprompt
  echo "Created truststore.jks"
else
  echo "keytool not found; skipping truststore creation. You can import certs into your Java keystore manually."
fi

echo "Done. PKCS#12 and truststore (if keytool available) created in: $OUT_DIR"
