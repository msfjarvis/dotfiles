{ system }:
let
  enabled =
    (system.extendModules {
      modules = [
        {
          services.jarvis.multi-scrobbler = {
            enable = true;
            port = 12345;
            domain = "music";
            environmentFile = "/run/secrets/scrobbler.env";
          };
        }
      ];
    }).config;
  disabled =
    (system.extendModules {
      modules = [ ({ lib, ... }: { services.jarvis.multi-scrobbler.enable = lib.mkForce false; }) ];
    }).config;
  service = enabled.systemd.services.multi-scrobbler;
  host = enabled.services.caddy.virtualHosts."https://music.tiger-shark.ts.net";
in
assert service.environment.PORT == "12345";
assert service.environment.BASE_URL == "https://music.tiger-shark.ts.net";
assert service.serviceConfig.EnvironmentFile == "/run/secrets/scrobbler.env";
assert service.serviceConfig.DynamicUser;
assert !(enabled.users.users ? multi-scrobbler);
assert !(enabled.users.groups ? multi-scrobbler);
assert service.serviceConfig.StateDirectory == "multi-scrobbler";
assert service.serviceConfig.ConfigurationDirectory == "multi-scrobbler";
assert
  builtins.match ".*reverse_proxy 127.0.0.1:12345.*" (
    builtins.replaceStrings [ "\n" ] [ " " ] host.extraConfig
  ) != null;
assert !(builtins.elem 12345 enabled.networking.firewall.allowedTCPPorts);
assert !(disabled.systemd.services ? multi-scrobbler);
true
