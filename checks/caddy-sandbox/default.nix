{
  pkgs,
  inputs,
  ...
}:
assert import ../../tests/caddy-sandbox.nix {
  systems = with inputs.self.nixosConfigurations; [
    melody
    matara
    wailord
  ];
};
pkgs.runCommand "caddy-sandbox-config-check" { } "touch $out"
