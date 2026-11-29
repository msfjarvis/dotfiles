{ pkgs, ... }:
assert import ../../tests/expiring-overrides.nix { inherit (pkgs) lib; };
pkgs.runCommand "expiring-overrides-check" { } "touch $out"
