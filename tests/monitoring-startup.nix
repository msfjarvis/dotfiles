{ system }:
let
  inherit (system) config;
  clustered =
    (system.extendModules {
      modules = [ { services.jarvis.prometheus.alertmanager.clusterEnabled = true; } ];
    }).config;
  exporter = config.systemd.services.prometheus-tailscale-exporter;
  route = builtins.head config.services.prometheus.alertmanager.configuration.route.routes;
  kuma = builtins.head (builtins.head config.services.prometheus.alertmanager.configuration.receivers)
    .webhook_configs;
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
  ) config.services.prometheus.alertmanager.configuration.receivers == [
    "uptime-kuma"
    "telegram"
  ];
assert config.services.prometheus.alertmanager.configuration.route.receiver == "telegram";
assert route.receiver == "uptime-kuma";
assert route.matchers == [ ''alertname="Watchdog"'' ];
assert route.repeat_interval == "2m";
assert builtins.any (
  path: system.pkgs.lib.hasSuffix "-watchdog-rules.json" (toString path)
) config.services.prometheus.ruleFiles;
assert kuma.url_file == config.sops.secrets.kuma-watchdog-url.path;
assert config.sops.secrets.kuma-watchdog-url.key == "MATARA_PUSH_MONITOR_URL";
assert config.sops.secrets.kuma-watchdog-url.format == "yaml";
assert
  builtins.baseNameOf (toString config.sops.secrets.kuma-watchdog-url.sopsFile) == "monitors.yaml";
assert config.sops.secrets.kuma-watchdog-url.group == "alertmanager-secrets";
assert config.sops.secrets.kuma-watchdog-url.mode == "0440";
assert builtins.elem "alertmanager-secrets"
  config.systemd.services.alertmanager.serviceConfig.SupplementaryGroups;
assert !kuma.send_resolved;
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
