{ system }:
let
  inherit (system) config;
  clustered =
    (system.extendModules {
      modules = [ { services.jarvis.prometheus.alertmanager.clusterEnabled = true; } ];
    }).config;
  exporter = config.systemd.services.prometheus-tailscale-exporter;
  telegram =
    builtins.head
      (builtins.head (
        builtins.filter (
          receiver: receiver.name == "telegram"
        ) config.services.prometheus.alertmanager.configuration.receivers
      )).telegram_configs;
in
assert
  builtins.map (
    receiver: receiver.name
  ) config.services.prometheus.alertmanager.configuration.receivers == [ "telegram" ];
assert config.services.prometheus.alertmanager.configuration.route.receiver == "telegram";
assert (config.services.prometheus.alertmanager.configuration.route.routes or [ ]) == [ ];
assert telegram.parse_mode == "";
assert telegram.message != "";
assert telegram.send_resolved;
assert builtins.elem "--cluster.listen-address=" config.services.prometheus.alertmanager.extraFlags;
assert
  !(builtins.elem "--cluster.listen-address=" clustered.services.prometheus.alertmanager.extraFlags);
assert builtins.elem "network-online.target" exporter.after;
assert builtins.elem "network-online.target" exporter.wants;
assert builtins.elem "systemd-resolved.service" exporter.after;
assert exporter.serviceConfig.Restart == "always";
assert exporter.serviceConfig.RestartSec == "30s";
assert exporter.unitConfig.StartLimitIntervalSec == 0;
true
