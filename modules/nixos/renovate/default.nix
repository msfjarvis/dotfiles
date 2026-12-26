{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.renovate;
  json = pkgs.formats.json { };
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    optionalAttrs
    types
    ;
  inherit (lib.${namespace}) mkSecret;
  secretsFile = "secrets/${config.networking.hostName}/renovate/secrets.yaml";
in
{
  options.services.${namespace}.renovate = {
    enable = mkEnableOption "Renovate dependency updater";
    schedule = mkOption {
      type = types.str;
      default = "hourly";
      example = "*:0/30";
      description = "How often to run Renovate. See systemd.time(7) for the format.";
    };
    platform = mkOption {
      type = types.str;
      default = "gitea";
      description = ''
        Renovate platform identifier. Use "gitea" for self-hosted Forgejo instances.
      '';
    };
    endpoint = mkOption {
      type = types.str;
      default = "https://git.msfjarvis.dev/api/v1/";
      description = "API endpoint URL for the target Forgejo/Gitea instance.";
    };
    gitAuthor = mkOption {
      type = types.str;
      default = "Renovate Bot <renovate@msfjarvis.dev>";
      description = "Git author identity used for Renovate commits.";
    };
    autodiscover = mkOption {
      type = types.bool;
      default = true;
      description = "Automatically discover repositories the bot token can access.";
    };
    githubToken = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Pass `github-token` from the host's Renovate SOPS secret as `GITHUB_COM_TOKEN`
        to avoid GitHub API rate limits when resolving upstream dependencies.
      '';
    };
    tokenFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = ''
        Path to the Forgejo personal access token file. When null, reads `token`
        from the host's Renovate SOPS secret.
      '';
    };
    githubTokenFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = ''
        Path to an optional GitHub personal access token file passed as `GITHUB_COM_TOKEN`.
        When set, takes precedence over `githubToken`.
      '';
    };
    runtimePackages = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = "Extra packages available on PATH for Renovate.";
    };
    settings = mkOption {
      inherit (json) type;
      default = { };
      description = ''
        Additional global Renovate configuration merged into `services.renovate.settings`.
      '';
    };
  };

  config = mkIf cfg.enable {
    sops.secrets =
      optionalAttrs (cfg.tokenFile == null) {
        renovate-token = mkSecret {
          file = secretsFile;
          key = "token";
        };
      }
      // optionalAttrs (cfg.githubToken && cfg.githubTokenFile == null) {
        renovate-github-token = mkSecret {
          file = secretsFile;
          key = "github-token";
        };
      };

    services.renovate = {
      enable = true;
      inherit (cfg) schedule runtimePackages;
      credentials = {
        RENOVATE_TOKEN =
          if cfg.tokenFile != null then cfg.tokenFile else config.sops.secrets.renovate-token.path;
      }
      // optionalAttrs (cfg.githubTokenFile != null) {
        GITHUB_COM_TOKEN = cfg.githubTokenFile;
      }
      // optionalAttrs (cfg.githubToken && cfg.githubTokenFile == null) {
        GITHUB_COM_TOKEN = config.sops.secrets.renovate-github-token.path;
      };
      settings = {
        inherit (cfg)
          platform
          endpoint
          gitAuthor
          autodiscover
          ;
      }
      // cfg.settings;
    };
  };
}
