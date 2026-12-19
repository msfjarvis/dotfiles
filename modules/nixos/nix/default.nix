{
  config,
  lib,
  options,
  pkgs,
  namespace,
  ...
}:
{
  config = {
    users.users.msfjarvis.packages = with pkgs; [
      attic-client
      expect
      nix-output-monitor
    ];

    programs.nh = {
      enable = true;
      clean.enable = config.profiles.${namespace}.server.enable;
      flake = "/home/msfjarvis/git-repos/dotfiles";
    };

    sops.secrets.nix-netrc-file = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/nix-cache/secrets.yaml";
      format = "yaml";
      key = "netrc-file";
    };

    nix =
      lib.${namespace}.mkNixConfig {
        inherit lib;
        hostName = config.networking.hostName;
      }
      // {
        # TODO: Build failure (https://github.com/NixOS/nixpkgs/pull/575023)
        # package = pkgs.lixPackageSets.git.lix;
        package = pkgs.lixPackageSets.latest.lix;
        optimise.automatic = false;
        settings.netrc-file = config.sops.secrets.nix-netrc-file.path or "/dev/null";
      };
  }
  // lib.optionalAttrs (builtins.hasAttr "srvos" options) {
    srvos.update-diff.command = "${pkgs.nvd}/bin/nvd --nix-bin-dir=${config.nix.package}/bin diff";
  };
}
