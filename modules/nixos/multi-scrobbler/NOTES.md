# Multi-scrobbler deployment notes

The base Compose service is replaced by the native Nixpkgs package and a systemd service. No database or cache service is required; the documented Valkey cache is optional and is not enabled. The Discord/Kasm overlay is also optional and is not included. The published `foxxmd/multi-scrobbler` image remains an OCI fallback, but is not used.

Systemd persists configuration in `/etc/multi-scrobbler`, data in `/var/lib/multi-scrobbler`, and logs in `/var/log/multi-scrobbler`. Systemd assigns a dynamic service user and manages access to these directories. Back them up; migrate existing Compose `/config` contents as appropriate. Configure sources and clients using the UI, files, or a protected systemd environment file; do not put credentials in the Nix store. OAuth integrations require the configured HTTPS base URL to be reachable by the browser and registered with the provider.

Port 9036 is the next available entry in the shared service-port registry. The app listens on all interfaces, not just loopback: the module does not open the firewall, so ensure the host firewall blocks direct access to that port. Caddy serves the public HTTPS virtual host `listen.msfjarvis.dev` with Pocket ID authentication and disables response buffering for streaming. Configure DNS and public HTTP/HTTPS access to the host, and enable Caddy defaults separately. Create and SOPS-encrypt `secrets/multi-scrobbler.env` before enabling the service, with the following dotenv keys:\n\n```dotenv\nMULTI_SCROBBLER_POCKET_ID_CLIENT_ID=...\nMULTI_SCROBBLER_POCKET_ID_CLIENT_SECRET=...\nADMIN_SETUP_PW=...\n```\n\nCreate a Pocket ID OIDC client for the Caddy authentication portal and register `https://listen.msfjarvis.dev/caddy-security/oauth2/multiscrobbler/authorization-code-callback` as its callback URL (adjust the hostname if `domain` changes). The same decrypted file is loaded by Caddy and the service; `ADMIN_SETUP_PW` initializes the built-in admin password as defense in depth. Upstream may continue starting if password initialization fails, so verify it succeeded. Never expose port 9036 directly.\n\nBy default every application path requires Pocket ID. OAuth redirects initiated in the dashboard retain the browser session. Machine-to-machine webhooks do not: add only required Caddy path matchers via `services.jarvis.multi-scrobbler.publicPaths`, for example `/api/webscrobbler*`, after checking the integration's authentication and route requirements. Such paths bypass Pocket ID entirely. The overlay upgrades the pinned package to 0.21.4 and expires when Nixpkgs reaches that version.

Snowfall automatically discovers this module. On a host enable it with:

```nix
{
  services.jarvis.multi-scrobbler = {
    enable = true;
    # environmentFile = "/run/secrets/multi-scrobbler.env";
  };
}
```

For a configuration without automatic module discovery, import `./modules/nixos/multi-scrobbler/default.nix` and supply this repository's `namespace` and `lib.jarvis` module arguments.
