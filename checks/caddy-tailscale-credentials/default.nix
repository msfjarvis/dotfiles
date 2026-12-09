{
  pkgs,
  inputs,
  ...
}:
assert import ../../tests/caddy-tailscale-credentials.nix {
  system = inputs.self.nixosConfigurations.matara;
};
pkgs.runCommand "caddy-tailscale-credentials-check" { } "touch $out"
