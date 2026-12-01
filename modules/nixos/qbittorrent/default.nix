{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.qbittorrent;
  configDir = "${cfg.dataDir}/.config";
  openFilesLimit = 4096;
  inherit (lib)
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;
  inherit (lib.${namespace}) ports;
  prometheusType = types.submodule {
    options = {
      enable = mkEnableOption "Attach a Prometheus exporter to the QBittorrent server.";
      port = mkOption {
        type = types.port;
        default = ports.exporters.qbittorrent;
        description = "Port on which the Prometheus exporter runs.";
      };
    };
  };
in
{
  options.services.${namespace}.qbittorrent = {
    enable = mkEnableOption "Run qBittorrent headlessly as systemwide daemon";

    dataDir = mkOption {
      type = types.path;
      default = "/var/lib/qbittorrent";
      description = ''
        The directory where qBittorrent will create files.
      '';
    };

    user = mkOption {
      type = types.str;
      default = "qbittorrent";
      description = ''
        User account under which qBittorrent runs.
      '';
    };

    group = mkOption {
      type = types.str;
      default = "qbittorrent";
      description = ''
        Group under which qBittorrent runs.
      '';
    };

    port = mkOption {
      type = types.port;
      default = ports.qbittorrent;
      description = ''
        Qui web UI port.
      '';
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Open the Qui web UI port to the outside network.
      '';
    };

    qui.secretFile = mkOption {
      type = types.path;
      description = ''
        Path to Qui's persistent session secret. Generate it with
        <command>openssl rand -hex 32</command>.
      '';
    };

    openFilesLimit = mkOption {
      default = openFilesLimit;
      description = ''
        Number of files to allow qBittorrent to open.
      '';
    };

    prometheus = mkOption {
      type = prometheusType;
      default = { };
      description = "Prometheus settings.";
    };
  };

  config = mkMerge [
    (mkIf cfg.enable {
      networking.firewall = mkIf cfg.openFirewall {
        allowedTCPPorts = [ cfg.port ];
        allowedUDPPorts = [ cfg.port ];
      };

      systemd.services.qbittorrent = {
        after = [ "network.target" ];
        description = "qBittorrent Daemon";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = ''
            ${lib.getExe pkgs.qbittorrent} \
              --profile=${configDir} \
              --confirm-legal-notice \
              --webui-port=${toString ports.qbittorrent.webui}
          '';
          # To prevent "Quit & shutdown daemon" from working; we want systemd to
          # manage it!
          Restart = "on-success";
          User = cfg.user;
          Group = cfg.group;
          UMask = "0002";
          LimitNOFILE = cfg.openFilesLimit;
        };
      };

      services.qui = {
        enable = true;
        inherit (cfg) user group;
        secretFile = cfg.qui.secretFile;
        settings = {
          host = "127.0.0.1";
          inherit (cfg) port;
        };
      };

      systemd.services.qui.after = [ "qbittorrent.service" ];

      users.users = mkIf (cfg.user == "qbittorrent") {
        qbittorrent = {
          inherit (cfg) group;
          home = cfg.dataDir;
          createHome = true;
          description = "qBittorrent Daemon user";
          isNormalUser = true;
        };
      };

      users.groups = mkIf (cfg.group == "qbittorrent") {
        qbittorrent = {
          gid = null;
        };
      };
    })
    (mkIf (cfg.enable && cfg.prometheus.enable) {
      services.prometheus.ruleFiles = [
        (pkgs.writeText "qbittorrent-rules.json" (
          builtins.toJSON {
            groups = [
              {
                name = "qbittorrent";
                rules = [
                  {
                    alert = "qbittorrent_down";
                    expr = ''qbittorrent_up{server="127.0.0.1:${toString ports.qbittorrent.webui}"} == 0'';
                    for = "1m";
                    labels.severity = "error";
                    annotations = {
                      summary = "{{$labels.alias}}: qBittorrent is blocked";
                      description = "qBittorrent is not connected to the BitTorrent network";
                    };
                  }
                ];
              }
            ];
          }
        ))
      ];
      systemd.services.prometheus-qbittorrent-exporter = {
        after = [ "qbittorrent.service" ];
        description = "qBittorrent Prometheus exporter";
        wantedBy = [ "multi-user.target" ];
        environment = {
          EXPORT_METRICS_BY_TORRENT = "True";
        };
        serviceConfig = {
          User = cfg.user;
          Group = cfg.group;
        };
        script = ''
          export QBITTORRENT_HOST=127.0.0.1
          export QBITTORRENT_PORT=${toString ports.qbittorrent.webui}
          export EXPORTER_ADDRESS=127.0.0.1
          export EXPORTER_PORT=${toString cfg.prometheus.port}
          ${lib.getExe pkgs.${namespace}.prometheus-qbittorrent-exporter}
        '';
      };

      services.prometheus.scrapeConfigs = [
        {
          job_name = "qbittorrent";
          static_configs = [
            { targets = [ "127.0.0.1:${toString config.services.${namespace}.qbittorrent.prometheus.port}" ]; }
          ];
        }
      ];
    })
  ];
}
