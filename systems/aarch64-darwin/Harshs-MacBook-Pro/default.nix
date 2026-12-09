{ pkgs, namespace, ... }:
{
  users.users.msfjarvis = {
    name = "msfjarvis";
    home = "/Users/msfjarvis";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFttuMMe3lg7guH6ZQBJqfMwKQj4HQkVPVG4aKBhAHzz harsh shandilya@michi"
    ];
  };
  system.primaryUser = "msfjarvis";

  environment.variables = {
    LANG = "en_US.UTF-8";
  };

  # keep-sorted block start
  environment.systemPackages = with pkgs; [
    pkgs.${namespace}.adbear
    pkgs.${namespace}.adx
    age
    age-plugin-yubikey
    bun
    coreutils
    cloudflared
    pkgs.${namespace}.diffuse-bin
    flock
    git-absorb
    harper
    hub
    pkgs.${namespace}.katbin
    keep-sorted
    maestro
    nh
    ninja
    nix-output-monitor
    nixd
    openssh
    openssl
    opentofu
    pkgs.${namespace}.pidcat
    pnpm
    yaml-language-server
  ];
  # keep-sorted block end

  environment.pathsToLink = [
    "Applications"
    "/bin"
    "/lib"
    "/man"
    "/share"
  ];

  homebrew = {
    caskArgs.no_quarantine = null;
    brews = [
      # keep-sorted start
      "deezer/repo/caupain"
      "mole"
      "pinentry-mac"
      "scrcpy"
      "sdkman/tap/sdkman-cli"
      "spicetify-cli"
      "uv"
      # keep-sorted end
    ];
    casks = [
      # keep-sorted start
      "betterdisplay"
      "chatterino"
      "flashspace"
      "google-chrome"
      "jetbrains-toolbox"
      "keepingyouawake"
      "obsidian"
      "raycast"
      "rectangle"
      "sentry-cli"
      "spotify"
      "telegram"
      "zed"
      # keep-sorted end
    ];
    taps = [
      # keep-sorted start
      "deezer/repo"
      "sdkman/tap"
      # keep-sorted end
    ];
  };

  # GUI apps inherit launchd's environment, not the shell's SDKMAN setup.
  launchd.user.agents.java-home.serviceConfig = {
    ProgramArguments = [
      "/bin/launchctl"
      "setenv"
      "JAVA_HOME"
      "/Users/msfjarvis/.sdkman/candidates/java/current"
    ];
    RunAtLoad = true;
  };

  launchd.daemons.keep-awake.serviceConfig = {
    ProgramArguments = [
      "/bin/sh"
      "-c"
      ''
        /usr/bin/pmset -a disablesleep 1 || exit 1
        exec /usr/bin/caffeinate -i -s
      ''
    ];
    RunAtLoad = true;
    KeepAlive = true;
  };

  # Only accept SSH logins for the primary user from the LAN or Tailscale.
  services.openssh = {
    enable = true;
    extraConfig = ''
      AllowUsers msfjarvis@10.0.0.0/24 msfjarvis@100.64.0.0/10 msfjarvis@fd7a:115c:a1e0::/48
    '';
  };

  programs.gnupg.agent.enable = true;
  programs.man.enable = true;

  # Allow sudo with Touch ID
  security.pam.services.sudo_local.touchIdAuth = true;

  security.sudo.extraConfig = ''
    Defaults    env_keep += "TERMINFO"
  '';

  ids.gids.nixbld = 350;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 4;
}
