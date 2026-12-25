{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.niks3;
  inherit (lib)
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (lib.${namespace})
    mkSecret
    mkTailscaleVHost
    ports
    tailnetDomain
    ;
  mkNiks3Secret =
    key:
    mkSecret {
      file = "secrets/${config.networking.hostName}/niks3/secrets.yaml";
      inherit key;
      owner = config.services.niks3.user;
      group = config.services.niks3.group;
      restartUnits = [ "niks3.service" ];
    };
in
{
  options.services.${namespace}.niks3 = {
    enable = mkEnableOption "niks3 binary cache";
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
          reverse_proxy ${config.services.niks3.httpAddr}
        ''
      ));

    sops.secrets = {
      niks3-api-token = mkNiks3Secret "api-token";
      niks3-s3-access-key = mkNiks3Secret "s3-access-key";
      niks3-s3-secret-key = mkNiks3Secret "s3-secret-key";
      niks3-sign-key = mkNiks3Secret "sign-key";
    };

    services.niks3 = {
      enable = true;
      httpAddr = "127.0.0.1:${toString ports.niks3}";
      apiTokenFile = config.sops.secrets.niks3-api-token.path;
      signKeyFiles = [ config.sops.secrets.niks3-sign-key.path ];
      cacheUrl = mkIf (cfg.domain != null) "https://${cfg.domain}.${tailnetDomain}";
      readProxy.enable = mkDefault true;

      s3 = {
        endpoint = "07d4cd9cc7e8077fcafc5dd2fc30391b.r2.cloudflarestorage.com";
        region = "auto";
        bucket = mkDefault "attic-cache";
        accessKeyFile = config.sops.secrets.niks3-s3-access-key.path;
        secretKeyFile = config.sops.secrets.niks3-s3-secret-key.path;
      };
    };

    services.prometheus.scrapeConfigs = [
      {
        job_name = "niks3";
        static_configs = [ { targets = [ config.services.niks3.httpAddr ]; } ];
      }
    ];
  };
}
