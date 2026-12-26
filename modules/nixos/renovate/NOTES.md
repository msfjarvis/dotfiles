# Renovate deployment notes

This module wraps Nixpkgs' `services.renovate` unit to run self-hosted Renovate against the Forgejo instance on `git.msfjarvis.dev`.

Because the upstream module runs with `DynamicUser = true` and passes secrets through systemd's `LoadCredential`, the SOPS secrets stay root-owned and require no dedicated static user.

## 1. Create a Forgejo bot account

Self-registration is disabled on Forgejo (`DISABLE_REGISTRATION = true`), so create the bot account as an admin—either in the Forgejo UI under **Site Administration → Identity & Access → User Accounts → Create User Account**, or on `wailord` using the Forgejo CLI:

```sh
sudo -u forgejo forgejo admin user create \
  --username renovate-bot \
  --email renovate@msfjarvis.dev \
  --random-password
```

Grant `renovate-bot` write access to each repository (or organization team) you want Renovate to manage.

## 2. Generate a Personal Access Token (PAT)

Log in as `renovate-bot` and navigate to **Settings → Applications → Generate New Token**. Enable the following scopes:

- `repo` — Read and Write (clone repositories, push branches, open pull requests)
- `user` — Read (read bot identity metadata)
- `issue` — Read and Write (manage dependency dashboard issues and PR comments)
- `organization` — Read (required even for personal accounts; without it Forgejo returns `403 Forbidden` during autodiscovery)
- `package` — Read (optional; only needed if dependencies are fetched from the Forgejo package registry)

## 3. Provision the SOPS secret

Create and SOPS-encrypt `secrets/<host>/renovate/secrets.yaml` (for example `secrets/wailord/renovate/secrets.yaml`):

```sh
sops secrets/<host>/renovate/secrets.yaml
```

Add the Forgejo PAT under `token`:

```yaml
token: <forgejo-pat>
```

Optionally, add a read-only GitHub personal access token (no scopes needed for public repos) under `github-token` to avoid unauthenticated GitHub API rate limits when resolving upstream releases and changelogs:

```yaml
github-token: <github-pat>
```

## 4. Enable the module

Snowfall discovers this module automatically. Enable it on the target host (for example `systems/aarch64-linux/wailord/default.nix`):

```nix
services.jarvis.renovate = {
  enable = true;
  # Optional: avoid GitHub API rate limits when github-token is provisioned above.
  githubToken = true;
  # Optional: defaults shown below.
  # schedule = "hourly";
  # platform = "gitea";
  # endpoint = "https://git.msfjarvis.dev/api/v1/";
  # gitAuthor = "Renovate Bot <renovate@msfjarvis.dev>";
  # autodiscover = true;
};
```

> **Note on endpoints:** Renovate uses `platform = "gitea"` for Forgejo instances, and `endpoint` must end with `/api/v1/`. When running Renovate on the same host as Forgejo (`wailord`), `https://git.msfjarvis.dev/api/v1/` works directly; if a reverse-proxy or bot-filter rule ever interferes with API calls, you can switch `endpoint` to `http://127.0.0.1:9020/api/v1/`.

> **Note on Forgejo archive blocking:** `modules/nixos/forgejo/default.nix` responds with `418` to non-Nix `User-Agent` archive downloads. Renovate clones repositories over HTTP Git (`DISABLE_HTTP_GIT = false`) and uses the REST API, so it is unaffected.

## 5. Verify

After deploying:

```sh
sudo systemctl start renovate.service
sudo journalctl -u renovate.service -n 100 --no-pager
```

The upstream NixOS module runs `renovate-config-validator` at build time when `services.renovate.validateSettings = true` (the default), so invalid settings keys fail fast during evaluation/build.
