# Migrating from `atticd` to `niks3`

1. Wipe the `attic-cache` Cloudflare R2 bucket.
2. Create `secrets/<host>/niks3/secrets.yaml` encrypted with `sops`, containing:
   - `api-token`: Bearer token for pushes and GC (minimum 36 characters, no trailing newline)
   - `s3-access-key`: Cloudflare R2 access key ID
   - `s3-secret-key`: Cloudflare R2 secret access key
   - `sign-key`: Nix signing private key in `name:base64-key` format (generate with `nix key generate-secret --key-name <name>`)
3. In the target host configuration (e.g. `systems/aarch64-linux/melody/default.nix`), replace `services.jarvis.atticd` with:
   ```nix
   niks3 = {
     enable = true;
     domain = "nix-cache";
   };
   ```
4. Update client/CI tooling (`attic-client`, `scripts/nix`, `.github/workflows/`, and `nix.settings.trusted-public-keys` / `substituters`) to use `niks3` and the new public signing key, then remove `modules/nixos/atticd/`.
