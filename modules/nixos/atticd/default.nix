{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.atticd;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (lib.${namespace}) mkTailscaleVHost ports;
in
{
  options.services.${namespace}.atticd = {
    enable = mkEnableOption "attic binary cache";
    domain = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Tailscale domain to expose the service on";
    };
  };
  config = mkIf cfg.enable {
    services.caddy.virtualHosts =
      { }
      // (mkIf (cfg.domain != null) (
        mkTailscaleVHost cfg.domain ''
          reverse_proxy ${config.services.atticd.settings.listen}
        ''
      ));
    sops.secrets.atticd = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/atticd/secrets.env";
      format = "dotenv";
    };
    services.postgresql = {
      enable = true;
      ensureUsers = [
        {
          name = "atticd";
          ensureDBOwnership = true;
        }
      ];
      ensureDatabases = [ "atticd" ];
    };
    services.atticd = {
      enable = true;
      package = pkgs.attic-server;
      environmentFile = config.sops.secrets.atticd.path;

      settings = {
        listen = "127.0.0.1:${toString ports.atticd}";
        chunking = {
          # 8 MB
          nar-size-threshold = 8388608;
          # 512 KB
          min-size = 524288;
          # 2 MB
          max-size = 2097152;
          # 1 MB
          avg-size = 1048576;
        };
        database = {
          # yo dawg I heard you like your atticd, so I put atticd in your atticd so you can have even more atticd
          url = "postgres://atticd@atticd/atticd?host=/run/postgresql";
        };
        garbage-collection = {
          interval = "1 day";
          default-retention-period = "14 days";
        };
        storage = {
          type = "s3";
          region = "auto";
          bucket = "attic-cache";
          endpoint = "https://07d4cd9cc7e8077fcafc5dd2fc30391b.r2.cloudflarestorage.com";
        };
      };
    };
  };
}
