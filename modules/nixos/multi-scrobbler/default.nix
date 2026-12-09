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
    publicPaths = mkOption {
      type = types.listOf (types.strMatching "/[a-zA-Z0-9_./*+-]*");
      default = [ ];
      example = [ "/api/webscrobbler*" ];
      description = "Caddy path matchers for integration endpoints that bypass Pocket ID; only add paths required by configured integrations.";
    };
    environmentFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/run/secrets/multi-scrobbler.env";
      description = "Systemd environment file for credentials and additional settings. Avoid overriding PORT and BASE_URL.";
    };
  };

  config = mkIf cfg.enable {
    sops.secrets.multi-scrobbler-env = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/multi-scrobbler/secrets.env";
      format = "dotenv";
      key = "";
      owner = config.services.caddy.user;
      restartUnits = [
        "caddy.service"
        "multi-scrobbler.service"
      ];
    };

    services.caddy.pocketIdApplications.multiscrobbler = {
      inherit (cfg) domain;
      clientIdEnvVar = "$MULTI_SCROBBLER_POCKET_ID_CLIENT_ID";
      clientSecretEnvVar = "$MULTI_SCROBBLER_POCKET_ID_CLIENT_SECRET";
    };
    systemd.services.caddy.serviceConfig.EnvironmentFile = [
      config.sops.secrets.multi-scrobbler-env.path
    ];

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
        route {
          route /caddy-security* {
            authenticate with multiscrobbler_portal
          }
          ${lib.optionalString (cfg.publicPaths != [ ]) ''
            @integrations path ${lib.concatStringsSep " " cfg.publicPaths}
            reverse_proxy @integrations 127.0.0.1:${toString cfg.port} {
              flush_interval -1
            }
          ''}
          route {
            authorize with multiscrobbler_policy
            reverse_proxy 127.0.0.1:${toString cfg.port} {
              flush_interval -1
            }
          }
        }
      '';
    };
  };
}
