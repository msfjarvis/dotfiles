{
  pkgs,
  inputs,
  ...
}:
assert import ../../tests/calmail-mcp.nix { system = inputs.self.nixosConfigurations.melody; };
pkgs.runCommand "calmail-mcp-config-check" { } "touch $out"
