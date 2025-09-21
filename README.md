# MariaDB with SSL (docker-compose)

This repository contains a minimal setup to run MariaDB in Docker with SSL/TLS enabled.

Files added:
- `docker-compose.yml` — service definition for MariaDB
- `.env` — environment variables for DB credentials
- `my.cnf` — MariaDB configuration enabling TLS
- `init/01-generate_certs.sh` — script to generate CA/server/client certs into `./certs`
- `init/02-create-users.sql` — initial SQL to create an example DB and user
- `certs/` — target directory for generated certs (created after running the script)

Quick start

1. Generate certificates (on host):

```bash
chmod +x init/01-generate_certs.sh
./init/01-generate_certs.sh
```

This creates the following files under `./certs`:
- `ca.pem` (CA certificate)
- `ca-key.pem` (CA private key)
- `server-cert.pem`, `server-key.pem`
- `client-cert.pem`, `client-key.pem`

2. Start MariaDB with docker-compose:

```bash
docker compose up -d
```

3. Connect from host using the MariaDB/MySQL client with TLS:

Using `mysql` client (from MySQL or MariaDB client package):

```bash
mysql -h 127.0.0.1 -P 3306 -u exampleuser -p\"$MYSQL_PASSWORD\" \
  --ssl-ca=certs/ca.pem --ssl-cert=certs/client-cert.pem --ssl-key=certs/client-key.pem --ssl-mode=VERIFY_IDENTITY
```

If you just want to require encryption without client certs, you can omit `--ssl-cert` and `--ssl-key` and use `--ssl-mode=REQUIRED`.

Notes
- The `init/02-create-users.sql` runs only on initial database creation when the container initializes an empty `./data` directory.
- `my.cnf` is configured to `require_secure_transport=ON` so non-TLS connections will be refused.
- Adjust `.env` values for `MYSQL_ROOT_PASSWORD`, `MYSQL_PASSWORD`, and database/user names before first start.

Troubleshooting
- If MariaDB fails to start because of certificate permissions, ensure the server key is readable by the container but kept private on the host: `chmod 600 certs/*-key.pem`.
- If you see hostname mismatch errors, ensure the server certificate CN matches how you connect (e.g., `localhost` vs `127.0.0.1`). For local testing `CN=localhost` should be fine when connecting to `127.0.0.1` with `--ssl-mode=VERIFY_IDENTITY` may require SANs; for a quick workaround use `--ssl-mode=REQUIRED`.

Connect with DBeaver (GUI)

1. Open DBeaver and create a new connection: choose **MariaDB** (or **MySQL** compatible driver).

2. In the **Main** connection settings use:
- **Host**: `127.0.0.1`
- **Port**: `3306`
- **Database**: `exampledb` (or leave empty to list databases)
- **User name**: `exampleuser`
- **Password**: the value from your `.env` file (e.g. `ChangeMePass`)

3. Configure SSL/TLS in the connection settings:
- Go to the **SSL** or **SSL** tab (driver UI may vary).
- Enable SSL/TLS (check **Use SSL** / **Require SSL**).
- For certificate validation choose **Trust store** or **Use client certificate** depending on your driver options:
  - If DBeaver/driver accepts PEM files directly: set **CA certificate** to `certs/ca.pem`, **Client certificate** to `certs/client-cert.pem`, and **Client key** to `certs/client-key.pem`.
  - If the driver requires a PKCS#12 (P12) or Java keystore, convert the client cert+key into a P12 and optionally import into a Java keystore:

    ```bash
    openssl pkcs12 -export -in certs/client-cert.pem -inkey certs/client-key.pem -certfile certs/ca.pem -name mariadb-client -out certs/client.p12
    ```

    Then point DBeaver to the `certs/client.p12` file and provide the export password you set.

4. Test the connection. If you get a hostname verification failure, either:
- Use `127.0.0.1` and ensure the server cert includes `127.0.0.1` as a SAN, or
- Use `--ssl-mode=REQUIRED` equivalent (DBeaver option) to accept encryption without identity verification.

Tips
- If you convert certs to a keystore, keep the keystore password safe and do not commit private keys to version control.
- For quick local testing, you can disable strict identity verification in DBeaver, but do not do this in production.

Java/JDBC trustAnchors error (DBeaver): creating keystore and truststore

Some Java-based clients (including DBeaver using a JDBC driver) require a Java truststore and/or keystore. If you see an error like:

```
the trustAnchors parameter must be non-empty
```

Then create a PKCS#12 client file and a Java truststore containing the CA. We included a helper script:

```bash
chmod +x init/03-create_keystores.sh
./init/03-create_keystores.sh
```

This will produce:
- `certs/client.p12` — PKCS#12 container (password `changeit` by default)
- `certs/truststore.jks` — Java truststore (password `changeit`) if `keytool` is available

In DBeaver (or the JDBC driver settings):
- Point the client keystore setting to `certs/client.p12` and provide the password.
- Point the truststore setting to `certs/truststore.jks` and provide the password.

If you prefer a different password update `init/03-create_keystores.sh` before running.
