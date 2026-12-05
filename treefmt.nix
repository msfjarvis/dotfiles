{ pkgs, lib, ... }:
let
  shellScripts = [
    "*.sh"
    "*.bash"
    "*.envrc"
    "*.envrc.*"
    "x"
    "scripts/*"
    "shell-init"
    "darwin-init"
  ];
  statix-config = pkgs.runCommandLocal "statix-config" { } ''
    mkdir -p "$out"
    echo 'disabled = []' > "$out/statix.toml"
  '';
  statix-fix = pkgs.writeShellScriptBin "statix-fix" ''
    set -e
    for file in "$@"; do
      ${lib.getExe pkgs.statix} fix --config ${statix-config}/statix.toml "$file"
    done
  '';
in
{
  runtimeInputs = with pkgs; [
    black
    deadnix
    jsonfmt
    keep-sorted
    nixfmt
    shellcheck
    shfmt
    statix-fix
    taplo
    yamlfmt
    zizmor
  ];

  settings.tree-root-file = "flake.nix";
  settings.global.excludes = [
    "*.lock"
    "*.patch"
    "package-lock.json"
    "go.mod"
    "go.sum"
    ".gitattributes"
    ".gitignore"
    ".gitmodules"
    ".hgignore"
    ".svnignore"
    "LICENSE"
  ];
  settings.formatter = {
    black = {
      command = "black";
      includes = [
        "*.py"
        "*.pyi"
      ];
    };
    deadnix = {
      command = "deadnix";
      options = [ "--edit" ];
      includes = [ "*.nix" ];
    };
    jsonfmt = {
      command = "jsonfmt";
      options = [ "-w" ];
      includes = [ "*.json" ];
    };
    keep-sorted = {
      command = "keep-sorted";
      includes = [ "*" ];
    };
    nixfmt = {
      command = "nixfmt";
      includes = [ "*.nix" ];
    };
    shellcheck = {
      command = "shellcheck";
      includes = shellScripts;
    };
    shfmt = {
      command = "shfmt";
      options = [
        "-w"
        "-i"
        "2"
      ];
      includes = shellScripts;
    };
    statix = {
      command = "statix-fix";
      includes = [ "*.nix" ];
    };
    taplo = {
      command = "taplo";
      options = [ "format" ];
      includes = [ "*.toml" ];
    };
    yamlfmt = {
      command = "yamlfmt";
      includes = [
        "*.yaml"
        "*.yml"
      ];
    };
    zizmor = {
      command = "zizmor";
      options = [
        "--config"
        "zizmor.yml"
      ];
      includes = [
        ".github/workflows/*.yml"
        ".github/workflows/*.yaml"
        ".github/actions/**/*.yml"
        ".github/actions/**/*.yaml"
      ];
    };
  };
}
