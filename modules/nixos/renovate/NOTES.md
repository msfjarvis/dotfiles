# Renovate deployment notes

This module wraps Nixpkgs' `services.renovate` unit to run self-hosted Renovate against the Forgejo instance on `git.msfjarvis.dev`.

Because the upstream module runs with `DynamicUser = true` and passes secrets through systemd's `LoadCredential`, the SOPS secrets stay root-owned and require no dedicated static user.

## 1. Create a Forgejo bot account

Self-registration is disabled on Forgejo (`DISABLE_REGISTRATION = true`), so create the bot account as an admin in the Forgejo UI under **Site Administration → Identity & Access → User Accounts → Create User Account** (username `renovate-bot`, email `renovate@msfjarvis.dev`).

> The `forgejo` system user does not have the `forgejo` binary on `PATH` on NixOS.

Grant `renovate-bot` write access to each repository (or organization team) you want Renovate to manage.

## 2. Generate a Personal Access Token (PAT)

Pick either option:

**Option A — Forgejo UI:**

1. As admin, open **Site Administration → Identity & Access → User Accounts → `renovate-bot` → Edit** and set a temporary password (uncheck **Require user to change password**).
2. In a private/incognito window, log in as `renovate-bot` and navigate to **Settings → Applications → Generate New Token**.
3. Enable the scopes below and copy the generated token.

**Option B — Forgejo CLI on `wailord`:**

```sh
FORGEJO_BIN=$(systemctl show -p ExecStart --value forgejo.service | sed -n 's/.*path=\([^ ;]*\).*/\1/p')
sudo -u forgejo "$FORGEJO_BIN" admin user generate-access-token \
  --username renovate-bot \
  --token-name renovate \
  --scopes write:repository,read:user,write:issue,read:organization \
  --config /var/lib/forgejo/custom/conf/app.ini \
  --work-path /var/lib/forgejo \
  --raw
```

Required scopes:

- `repo` (`write:repository`) — Read and Write (clone repositories, push branches, open pull requests)
- `user` (`read:user`) — Read (read bot identity metadata)
- `issue` (`write:issue`) — Read and Write (manage dependency dashboard issues and PR comments)
- `organization` (`read:organization`) — Read (required even for personal accounts; without it Forgejo returns `403 Forbidden` during autodiscovery)
- `package` (`read:package`) — Read (optional; only needed if dependencies are fetched from the Forgejo package registry)

## 3. Provision the SOPS secret

Create and SOPS-encrypt `secrets/matara/renovate/secrets.yaml`:

```sh
sops secrets/matara/renovate/secrets.yaml
```

Add the Forgejo PAT under `token`:

```yaml
token: <forgejo-pat>
```

Optionally, add a read-only GitHub personal access token (no scopes needed for public repos) under `github-token` to avoid unauthenticated GitHub API rate limits when resolving upstream releases and changelogs:

```yaml
github-token: <github-pat>
```

## 4. MicroVM deployment (`matara`)

Renovate runs inside the `renovate` microVM on `matara` ([`systems/x86_64-linux/renovate/default.nix`](../../../systems/x86_64-linux/renovate/default.nix)):

- **Resources:** 1 vCPU, 1024 MiB RAM, persistent 2 GiB `/var/lib` and 2 GiB `/var/cache` volumes.
- **Networking:** `publicOnly = true` (isolated from LAN and tailnet; DNS `1.1.1.1` / `8.8.8.8`).
- **Secrets:** `matara` decrypts `secrets/matara/renovate/secrets.yaml` to `/run/secrets/renovate/token` and shares `/run/secrets/renovate` read-only into the guest via `virtiofs`. No age key is needed inside the microVM.

If you also provision `github-token`, add `sops.secrets.renovate-github-token` on `matara` with `path = "/run/secrets/renovate/github-token";` and set `githubTokenFile = "/run/secrets/renovate/github-token";` in `systems/x86_64-linux/renovate/default.nix`.

> **Note on endpoints:** Renovate uses `platform = "gitea"` for Forgejo instances, and `endpoint` must end with `/api/v1/`. When running Renovate on the same host as Forgejo (`wailord`), `https://git.msfjarvis.dev/api/v1/` works directly; if a reverse-proxy or bot-filter rule ever interferes with API calls, you can switch `endpoint` to `http://127.0.0.1:9020/api/v1/`.

> **Note on Forgejo archive blocking:** `modules/nixos/forgejo/default.nix` responds with `418` to non-Nix `User-Agent` archive downloads. Renovate clones repositories over HTTP Git (`DISABLE_HTTP_GIT = false`) and uses the REST API, so it is unaffected.

## 5. Verify

After deploying:

```sh
sudo systemctl start renovate.service
sudo journalctl -u renovate.service -n 100 --no-pager
```

The upstream NixOS module runs `renovate-config-validator` at build time when `services.renovate.validateSettings = true` (the default), so invalid settings keys fail fast during evaluation/build.
