# Recovering a YubiKey age identity file

An `age-plugin-yubikey` identity file is a **stub**: it identifies the YubiKey and
PIV slot to use. It does not contain a backup of the YubiKey's private key. If
the token is lost or its PIV key is deleted, the stub and public recipient cannot
recreate that key. Use another tested administrator or recovery identity instead.

To regenerate a missing stub, insert the original YubiKey and install
`age-plugin-yubikey`. On Linux, ensure PC/SC is running and the device is
accessible. List the available recipients and note the serial and slot:

```sh
age-plugin-yubikey --list
```

Then substitute the slot and, if multiple YubiKeys are connected, the serial:

```sh
umask 077
age-plugin-yubikey --identity --serial SERIAL --slot SLOT > yubikey-identity.txt
```

Alternatively, run `age-plugin-yubikey` for its interactive interface. Compare
the listed public recipient with your trusted inventory before relying on the
restored stub. Keep the file in a protected, recoverable location. To test an
existing SOPS file without displaying plaintext:

```sh
SOPS_AGE_KEY_FILE="$HOME/path/to/yubikey-identity.txt" \
  sops decrypt --output /dev/null path/to/secret.yaml
```

Run that test with other SOPS identities unavailable; otherwise another key could
make it succeed. Expect the YubiKey's configured PIN and touch prompts. A second
independently enrolled administrator key or tested recovery identity is needed
to recover access if the first YubiKey is lost.
