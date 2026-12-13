{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.profiles.${namespace}.tailscale;
  monitoredDevices = [
    "matara"
    "melody"
    "wailord"
  ];
  monitoredDevicePattern = "(${lib.concatStringsSep "|" monitoredDevices})(\\.${
    lib.escapeRegex lib.${namespace}.tailnetDomain
  }\\.?)?";
  inherit (lib) mkEnableOption mkIf;
  inherit (lib.${namespace}) ports;
in
{
  options.profiles.${namespace}.tailscale = {
    enable = mkEnableOption "Tailscale profile";
  };
  config = mkIf cfg.enable {
    networking = {
      nameservers = [
        "100.100.100.100"
        "8.8.8.8"
        "1.1.1.1"
      ];
      search = [ lib.${namespace}.tailnetDomain ];
    };

    # Enable Tailscale and allow it to provision certificates to caddy
    services.tailscale = {
      enable = true;
      permitCertUid = "caddy";
      useRoutingFeatures = lib.mkDefault "client";
    };

    sops.secrets.tailscale-exporter = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/tailscale-prometheus/secrets.env";
      owner = config.services.prometheus.exporters.tailscale.user;
      group = config.services.prometheus.exporters.tailscale.group;
      format = "dotenv";
    };

    systemd.services.prometheus-tailscale-exporter = {
      wants = [ "network-online.target" ];
      after = [
        "network-online.target"
        "systemd-resolved.service"
      ];
      # DNS and OAuth may remain unavailable after network-online.target.
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig = {
        Restart = "always";
        RestartSec = "30s";
      };
    };

    services.prometheus = {
      ruleFiles = lib.optionals config.services.${namespace}.prometheus.enable [
        (pkgs.writeText "tailscale-device-rules.json" (
          builtins.toJSON {
            groups = [
              {
                name = "tailscale-devices";
                rules = [
                  {
                    alert = "TailscaleDeviceOffline";
                    expr = ''(tailscale_devices_online{job="tailscaled_client_metrics",hostname=~${builtins.toJSON monitoredDevicePattern}} or tailscale_devices_online{job="tailscaled_client_metrics",name=~${builtins.toJSON monitoredDevicePattern}}) == 0'';
                    for = "5m";
                    labels.severity = "page";
                    annotations = {
                      summary = "Tailscale device {{ $labels.hostname }} is offline";
                      description = "{{ $labels.name }} has been reported offline by the Tailscale exporter on ${config.networking.hostName} for 5 minutes.";
                    };
                  }
                ];
              }
            ];
          }
        ))
      ];
      exporters.tailscale = {
        enable = true;
        user = "tailscale-exporter";
        group = "tailscale-exporter";
        port = ports.exporters.tailscale;
        environmentFile = config.sops.secrets.tailscale-exporter.path;
      };
      scrapeConfigs = [
        {
          job_name = "tailscaled_client_metrics";
          static_configs = [
            { targets = [ "127.0.0.1:${toString ports.exporters.tailscale}" ]; }
          ];
        }
      ];
    };

    users.users = {
      tailscale-exporter = {
        group = "tailscale-exporter";
        createHome = false;
        description = "Tailscale Prometheus Exporter";
        isSystemUser = true;
      };
      msfjarvis.packages = with pkgs; [ tailscale ];
    };

    users.groups = {
      tailscale-exporter = {
        gid = null;
      };
    };

  };
}
