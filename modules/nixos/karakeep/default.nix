{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.karakeep;
  inherit (lib.${namespace}) ports tailnetDomain;
in
{
  options.services.${namespace}.karakeep = {
    enable = lib.mkEnableOption "Karakeep bookmark manager";
    mcpTunnel = {
      enable = lib.mkEnableOption "OpenAI tunnel for the Karakeep MCP server";
      environmentFile = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/karakeep-mcp-tunnel.env";
        description = "Root-readable environment file containing CONTROL_PLANE_API_KEY, CONTROL_PLANE_TUNNEL_ID and KARAKEEP_API_KEY.";
      };
    };
    domain = lib.mkOption {
      type = lib.types.str;
      description = "Public hostname for Karakeep.";
      example = "later.example.com";
    };
  };

  config = lib.mkIf cfg.enable {
    sops.secrets.karakeep = {
      sopsFile = lib.snowfall.fs.get-file "secrets/karakeep.env";
      owner = "karakeep";
      group = "karakeep";
      format = "dotenv";
    };

    services.karakeep = {
      enable = true;
      browser.enable = false;
      extraEnvironment = {
        BROWSER_WEB_URL = "http://chrome-cdp.${tailnetDomain}:9222";
        HOSTNAME = "127.0.0.1";
        PORT = toString ports.karakeep;
        NEXTAUTH_URL = "https://${cfg.domain}";
        DISABLE_SIGNUPS = "true";
        # OOM'd at the default 512 MB
        CRAWLER_PARSER_MEM_LIMIT_MB = "768";
      };
      environmentFile = config.sops.secrets.karakeep.path;
    };

    systemd.services.karakeep-mcp-tunnel = lib.mkIf cfg.mcpTunnel.enable {
      description = "Karakeep MCP server via OpenAI Secure MCP Tunnel";
      wantedBy = [ "multi-user.target" ];
      after = [
        "network-online.target"
        "karakeep-web.service"
      ];
      wants = [ "network-online.target" ];
      unitConfig.ConditionPathExists = cfg.mcpTunnel.environmentFile;
      environment = {
        KARAKEEP_API_ADDR = "http://127.0.0.1:${toString ports.karakeep}";
        MCP_STDIO_FAILURE_POLICY = "exit";
        HEALTH_LISTEN_ADDR = "127.0.0.1:19035";
      };
      serviceConfig = {
        DynamicUser = true;
        EnvironmentFile = cfg.mcpTunnel.environmentFile;
        ExecStart = "${lib.getExe pkgs.${namespace}.openai-tunnel-client} run --mcp.command=${
          lib.getExe pkgs.${namespace}.karakeep-mcp
        }";
        Restart = "on-failure";
        RestartSec = 10;
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
      };
    };

    services.caddy.virtualHosts."https://${cfg.domain}" = {
      logFormat = lib.${namespace}.mkReactionLogFormat cfg.domain;
      extraConfig = ''
        encode gzip zstd
        reverse_proxy 127.0.0.1:${toString ports.karakeep}
      '';
    };
  };
}
