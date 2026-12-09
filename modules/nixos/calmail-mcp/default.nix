{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.${namespace}.calmail-mcp;
in
{
  options.services.${namespace}.calmail-mcp = {
    enable = lib.mkEnableOption "Calmail MCP server via OpenAI Secure MCP Tunnel";
  };

  config = lib.mkIf cfg.enable {
    sops.secrets.calmail-mcp-tunnel = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/calmail-mcp-tunnel/secrets.env";
      format = "dotenv";
      key = "";
      restartUnits = [ "calmail-mcp-tunnel.service" ];
    };

    systemd.services.calmail-mcp-tunnel = {
      description = "Calmail MCP server via OpenAI Secure MCP Tunnel";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      environment = {
        MCP_STDIO_FAILURE_POLICY = "exit";
        HEALTH_LISTEN_ADDR = "127.0.0.1:19036";
      };
      serviceConfig = {
        DynamicUser = true;
        EnvironmentFile = config.sops.secrets.calmail-mcp-tunnel.path;
        ExecStart = "${lib.getExe pkgs.${namespace}.openai-tunnel-client} run --mcp.command=${
          lib.getExe pkgs.${namespace}.calmail-mcp
        }";
        Restart = "on-failure";
        RestartSec = 10;
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
      };
    };
  };
}
