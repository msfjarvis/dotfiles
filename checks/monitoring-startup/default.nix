{
  pkgs,
  inputs,
  ...
}:
let
  system = inputs.self.nixosConfigurations.matara;
  ruleFile = builtins.head (
    builtins.filter (
      path: pkgs.lib.hasSuffix "-tailscale-device-rules.json" (toString path)
    ) system.config.services.prometheus.ruleFiles
  );
in
assert import ../../tests/monitoring-startup.nix { inherit system; };
pkgs.runCommand "monitoring-startup-config-check" { } ''
  cp ${ruleFile} tailscale-device-rules.json
  cp ${../../tests/tailscale-device-alerts.yml} tailscale-device-alerts.yml
  ${pkgs.prometheus.cli}/bin/promtool test rules tailscale-device-alerts.yml
  touch $out
''
