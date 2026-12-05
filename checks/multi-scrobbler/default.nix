{
  pkgs,
  inputs,
  ...
}:
assert import ../../tests/multi-scrobbler.nix { system = inputs.self.nixosConfigurations.melody; };
pkgs.runCommand "multi-scrobbler-config-check" { } "touch $out"
