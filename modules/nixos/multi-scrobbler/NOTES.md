# Multi-scrobbler deployment notes

The base Compose service is replaced by the native Nixpkgs package and a systemd service. No database or cache service is required; the documented Valkey cache is optional and is not enabled. The Discord/Kasm overlay is also optional and is not included. The published `foxxmd/multi-scrobbler` image remains an OCI fallback, but is not used.

Systemd persists configuration in `/etc/multi-scrobbler`, data in `/var/lib/multi-scrobbler`, and logs in `/var/log/multi-scrobbler`. Systemd assigns a dynamic service user and manages access to these directories. Back them up; migrate existing Compose `/config` contents as appropriate. Configure sources and clients using the UI, files, or a protected systemd environment file; do not put credentials in the Nix store. OAuth integrations require the configured HTTPS base URL to be reachable by the browser and registered with the provider.

Port 9036 is the next available entry in the shared service-port registry. The app listens on all interfaces, not just loopback: the module does not open the firewall, so ensure the host firewall blocks direct access to that port. Caddy serves the public HTTPS virtual host `listen.msfjarvis.dev` and disables response buffering for streaming. Configure DNS and public HTTP/HTTPS access to the host, and enable Caddy separately. This exposes the application to the internet, including its dashboard and API: verify that the installed application version has suitable authentication and configure it before exposing the service. The overlay upgrades the pinned package to 0.21.4, which includes built-in authentication, and expires once Nixpkgs reaches that version. On first startup the admin account has no password and the dashboard is accessible without authentication; set the admin password before allowing public access. Any proxy authentication must allow integration webhooks and OAuth callbacks through.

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
