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
    sops.secrets = {
      renovate-token = mkSecret {
        file = secretsFile;
        key = "token";
      };
    }
    // optionalAttrs cfg.githubToken {
      renovate-github-token = mkSecret {
        file = secretsFile;
        key = "github-token";
      };
    };

    services.renovate = {
      enable = true;
      inherit (cfg) schedule runtimePackages;
      credentials = {
        RENOVATE_TOKEN = config.sops.secrets.renovate-token.path;
      }
      // optionalAttrs cfg.githubToken {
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
