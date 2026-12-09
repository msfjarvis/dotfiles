{ system }:
let
  inherit (system) config;
  inherit (system.pkgs) lib;
  caddy = config.services.caddy;
in
assert caddy.environmentFile == config.sops.secrets.services-oauth-secret-env.path;
assert caddy.environmentFile != config.sops.secrets.server-oauth-secret.path;
assert config.systemd.services.caddy.serviceConfig.EnvironmentFile == [ caddy.environmentFile ];
assert config.sops.secrets.services-oauth-secret-env.restartUnits == [ "caddy.service" ];
assert !(config.sops.templates ? chrome-cdp-caddy-env);
assert caddy.tailscaleNodes.chrome-cdp.tags == [ "tag:chrome-cdp" ];
assert caddy.tailscaleNodes.chrome-cdp.authKeyEnv == "CHROME_CDP_TS_AUTHKEY";
assert lib.hasInfix "auth_key {env.CHROME_CDP_TS_AUTHKEY}" caddy.globalConfig;
true
