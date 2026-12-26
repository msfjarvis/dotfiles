{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.multi-scrobbler;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (lib.${namespace}) ports;
in
{
  options.services.${namespace}.multi-scrobbler = {
    enable = mkEnableOption "multi-scrobbler";
    package = mkOption {
      type = types.package;
      default = pkgs.multi-scrobbler;
      defaultText = lib.literalExpression "pkgs.multi-scrobbler";
      description = "Multi-scrobbler package to run.";
    };
    port = mkOption {
      type = types.port;
      default = ports.multi-scrobbler;
      description = "HTTP port; the application listens on all interfaces.";
    };
    domain = mkOption {
      type = types.str;
      default = "listen.msfjarvis.dev";
      description = "Public hostname for the Caddy virtual host.";
    };
    environmentFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/run/secrets/multi-scrobbler.env";
      description = "Systemd environment file for credentials and additional settings. Avoid overriding PORT and BASE_URL.";
    };
  };

  config = mkIf cfg.enable {
    sops.secrets.multi-scrobbler-env = lib.${namespace}.mkSecret {
      file = "secrets/${config.networking.hostName}/multi-scrobbler/secrets.env";
      key = "";
      restartUnits = [ "multi-scrobbler.service" ];
    };

    systemd.services.multi-scrobbler = {
      description = "Multi-scrobbler music scrobbling service";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      environment = {
        PORT = toString cfg.port;
        BASE_URL = "https://${cfg.domain}";
      };
      serviceConfig = {
        DynamicUser = true;
        StateDirectory = "multi-scrobbler";
        ConfigurationDirectory = "multi-scrobbler";
        LogsDirectory = "multi-scrobbler";
        StateDirectoryMode = "0700";
        ConfigurationDirectoryMode = "0700";
        LogsDirectoryMode = "0700";
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        EnvironmentFile = [
          config.sops.secrets.multi-scrobbler-env.path
        ]
        ++ lib.optional (cfg.environmentFile != null) cfg.environmentFile;
      };
    };

    services.caddy.virtualHosts."https://${cfg.domain}" = {
      logFormat = lib.${namespace}.mkReactionLogFormat cfg.domain;
      extraConfig = ''
        import blackholeCrawlers
        reverse_proxy 127.0.0.1:${toString cfg.port} {
          flush_interval -1
          header_up X-Forwarded-For {http.request.header.CF-Connecting-IP}
        }
      '';
    };
  };
}
