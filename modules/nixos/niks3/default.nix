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
  inherit (lib.${namespace}) mkTailscaleVHost ports tailnetDomain;
  sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/niks3/secrets.yaml";
  mkSecret = key: {
    inherit sopsFile key;
    format = "yaml";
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
      niks3-api-token = mkSecret "api-token";
      niks3-s3-access-key = mkSecret "s3-access-key";
      niks3-s3-secret-key = mkSecret "s3-secret-key";
      niks3-sign-key = mkSecret "sign-key";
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
