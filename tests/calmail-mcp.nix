{ system }:
let
  inherit (system) config pkgs;
  disabled =
    (system.extendModules {
      modules = [ { services.jarvis.calmail-mcp.enable = pkgs.lib.mkForce false; } ];
    }).config;
  enabled =
    (system.extendModules {
      modules = [
        {
          services.jarvis.calmail-mcp.enable = true;
        }
      ];
    }).config;
  service = enabled.systemd.services.calmail-mcp-tunnel;
in
assert config.services.jarvis.calmail-mcp.enable;
assert !(disabled.systemd.services ? calmail-mcp-tunnel);
assert !(disabled.sops.secrets ? calmail-mcp-tunnel);
assert service.serviceConfig.EnvironmentFile == "/run/secrets/calmail-mcp-tunnel";
assert enabled.sops.secrets.calmail-mcp-tunnel.key == "";
assert enabled.sops.secrets.calmail-mcp-tunnel.restartUnits == [ "calmail-mcp-tunnel.service" ];
assert
  service.serviceConfig.ExecStart
  == "${pkgs.lib.getExe pkgs.jarvis.openai-tunnel-client} run --mcp.command=${pkgs.lib.getExe pkgs.jarvis.calmail-mcp}";
assert service.environment.MCP_STDIO_FAILURE_POLICY == "exit";
assert service.environment.HEALTH_LISTEN_ADDR == "127.0.0.1:19036";
assert service.serviceConfig.DynamicUser;
assert service.serviceConfig.Restart == "on-failure";
assert builtins.elem "network-online.target" service.after;
true
