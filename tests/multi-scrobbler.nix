{ system }:
let
  enabled =
    (system.extendModules {
      modules = [
        (_: {
          services.jarvis.multi-scrobbler = {
            enable = true;
            port = 12345;
            domain = "music.example.com";
            environmentFile = "/run/secrets/scrobbler.env";
          };
        })
      ];
    }).config;
  disabled =
    (system.extendModules {
      modules = [ ({ lib, ... }: { services.jarvis.multi-scrobbler.enable = lib.mkForce false; }) ];
    }).config;
  overlay = import ../overlays/multi-scrobbler-overlay {
    lib = system.pkgs.lib // {
      jarvis = import ../lib;
    };
    namespace = "jarvis";
  };
  current = {
    version = "0.21.4";
  };
  service = enabled.systemd.services.multi-scrobbler;
  host = enabled.services.caddy.virtualHosts."https://music.example.com";
  defaults =
    (system.extendModules {
      modules = [
        (_: {
          services.jarvis.multi-scrobbler.enable = true;
        })
      ];
    }).config;
in
assert system.pkgs.lib.versionAtLeast system.pkgs.multi-scrobbler.version "0.21.4";
assert (overlay { } { multi-scrobbler = current; }).multi-scrobbler == current;
assert service.environment.PORT == "12345";
assert service.environment.BASE_URL == "https://music.example.com";
assert
  defaults.systemd.services.multi-scrobbler.environment.BASE_URL == "https://listen.msfjarvis.dev";
assert defaults.services.caddy.virtualHosts ? "https://listen.msfjarvis.dev";
assert
  !(system.pkgs.lib.hasInfix "@integrations"
    defaults.services.caddy.virtualHosts."https://listen.msfjarvis.dev".extraConfig
  );
assert enabled.sops.secrets.multi-scrobbler-env.key == "";
assert enabled.sops.secrets.multi-scrobbler-env.restartUnits == [ "multi-scrobbler.service" ];
assert
  service.serviceConfig.EnvironmentFile == [
    "/run/secrets/multi-scrobbler-env"
    "/run/secrets/scrobbler.env"
  ];
assert
  !(builtins.elem "/run/secrets/multi-scrobbler-env" enabled.systemd.services.caddy.serviceConfig.EnvironmentFile);
assert !(enabled.services.caddy.pocketIdApplications ? multiscrobbler);
assert !(system.pkgs.lib.hasInfix "authenticate" host.extraConfig);
assert !(system.pkgs.lib.hasInfix "authorize" host.extraConfig);
assert enabled.sops.secrets.multi-scrobbler-env.owner == null;
assert enabled.sops.secrets.multi-scrobbler-env.uid == 0;
assert service.serviceConfig.DynamicUser;
assert !(enabled.users.users ? multi-scrobbler);
assert !(enabled.users.groups ? multi-scrobbler);
assert service.serviceConfig.StateDirectory == "multi-scrobbler";
assert service.serviceConfig.ConfigurationDirectory == "multi-scrobbler";
assert
  builtins.match ".*reverse_proxy 127.0.0.1:12345.*" (
    builtins.replaceStrings [ "\n" ] [ " " ] host.extraConfig
  ) != null;
assert
  builtins.match ".*bind tailscale/.*" (builtins.replaceStrings [ "\n" ] [ " " ] host.extraConfig)
  == null;
assert !(builtins.elem 12345 enabled.networking.firewall.allowedTCPPorts);
assert !(disabled.systemd.services ? multi-scrobbler);
true
