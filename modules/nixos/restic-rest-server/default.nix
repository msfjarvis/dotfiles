{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.restic-rest-server;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (lib.${namespace}) ports mkTailscaleVHost;
in
{
  options.services.${namespace}.restic-rest-server = {
    enable = mkEnableOption "Restic REST server";
    domain = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Tailscale domain to expose the service on";
    };
    prometheusRepository = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Restic repository to scrape for Prometheus metrics";
    };
  };
  config = mkIf cfg.enable {
    services.caddy.virtualHosts =
      { }
      // (mkIf (cfg.domain != null) (
        mkTailscaleVHost cfg.domain ''
          reverse_proxy ${config.services.restic.server.listenAddress}
        ''
      ));
    services.restic.server = {
      enable = true;
      extraFlags = [ "--no-auth" ];
      listenAddress = "127.0.0.1:${toString ports.restic-rest-server}";
    };

    sops.secrets.restic_repo_password = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/restic-password/secrets.yaml";
      owner = "prometheus";
      group = "prometheus";
    };
    services.prometheus = mkIf (cfg.prometheusRepository != null) {
      exporters = {
        restic = {
          enable = true;
          repository = "rest:http://${config.services.restic.server.listenAddress}/${cfg.prometheusRepository}";
          passwordFile = config.sops.secrets.restic_repo_password.path;
          port = ports.exporters.restic-rest-server;
          user = "prometheus";
          group = "prometheus";
        };
      };
      scrapeConfigs = [
        {
          job_name = "restic_exporter";
          static_configs = [ { targets = [ "127.0.0.1:${toString ports.exporters.restic-rest-server}" ]; } ];
        }
      ];
      rules = [
        (builtins.toJSON {
          groups = [
            {
              name = "restic_backup";
              rules = [
                {
                  alert = "ResticBackupStale";
                  expr = "time() - restic_backup_timestamp > 86400";
                  for = "5m";
                  labels = {
                    severity = "warning";
                  };
                  annotations = {
                    summary = "Restic backup is stale";
                    description = "The last restic backup was more than 24 hours ago ({{ $value | humanizeDuration }} ago)";
                  };
                }
              ];
            }
          ];
        })
      ];
    };
  };
}
