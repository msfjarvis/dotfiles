{ system }:
let
  inherit (system) config;
  clustered =
    (system.extendModules {
      modules = [ { services.jarvis.prometheus.alertmanager.clusterEnabled = true; } ];
    }).config;
  blackbox =
    (system.extendModules { modules = [ { services.jarvis.prometheus-blackbox.enable = true; } ]; })
    .config;
  hasRuleFile =
    name: files:
    builtins.any (path: system.pkgs.lib.hasSuffix "-${name}-rules.json" (toString path)) files;
  withoutTelegraf =
    (system.extendModules {
      modules = [ { services.telegraf.enable = system.pkgs.lib.mkForce false; } ];
    }).config;
  telegrafJobs =
    cfg: builtins.filter (job: job.job_name == "telegraf") cfg.services.prometheus.scrapeConfigs;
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
assert hasRuleFile "watchdog" config.services.prometheus.ruleFiles;
assert hasRuleFile "qbittorrent" config.services.prometheus.ruleFiles;
assert hasRuleFile "blackbox" blackbox.services.prometheus.ruleFiles;
assert builtins.any (
  path: system.pkgs.lib.hasSuffix "-tailscale-device-rules.json" (toString path)
) config.services.prometheus.ruleFiles;
assert kuma.url_file == config.sops.secrets.kuma-watchdog-url.path;
assert config.sops.secrets.kuma-watchdog-url.key == "MATARA_PUSH_MONITOR_URL";
assert config.sops.secrets.kuma-watchdog-url.format == "yaml";
assert system.pkgs.lib.hasSuffix "/secrets/matara/monitors/secrets.yaml" (
  toString config.sops.secrets.kuma-watchdog-url.sopsFile
);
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
assert config.services.telegraf.extraConfig.outputs.prometheus_client.listen == "127.0.0.1:9109";
assert builtins.length (telegrafJobs config) == 1;
assert
  (builtins.head (builtins.head (telegrafJobs config)).static_configs).targets
  == [ "127.0.0.1:9109" ];
assert telegrafJobs withoutTelegraf == [ ];
true
