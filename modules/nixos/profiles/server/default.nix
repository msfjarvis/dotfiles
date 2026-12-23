{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.profiles.${namespace}.server;
  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    types
    ;
  inherit (lib.${namespace}) ports;
in
{
  options.profiles.${namespace}.server = {
    enable = mkEnableOption "server profile";
    adapterName = mkOption {
      type = types.str;
      description = "Name of the network adapter to configure for exit node performance";
    };
    microVM = mkEnableOption "microVM specific optimizations";
    securityBackend = mkOption {
      type = types.enum [
        "reaction"
        "fail2ban"
      ];
      default = "reaction";
      description = "Exactly one log-ban daemon is enabled.";
    };
    tailscaleExitNode = mkEnableOption "Run this machine as a Tailscale exit node";
  };
  config = mkIf cfg.enable {
    # Enable Tailscale
    profiles.${namespace}.tailscale.enable = !cfg.microVM;

    snowfallorg.users.msfjarvis.home.config = {
      services.gpg-agent.pinentry.package = pkgs.pinentry-curses;
    };

    # Disable a bunch of stuff that's unnecessary on servers
    documentation = {
      enable = false;
      info.enable = false;
      doc.enable = false;
      nixos.enable = false;
    };
    environment.stub-ld.enable = lib.mkForce false;
    programs.less.lessopen = lib.mkForce null;
    programs.nano.enable = false;
    fonts.fontconfig.enable = false;
    xdg = {
      autostart.enable = false;
      icons.enable = false;
      menus.enable = false;
      mime.enable = false;
      sounds.enable = false;
    };
    services.logrotate.enable = false;
    services.udisks2.enable = false;
    boot.bcache.enable = false;
    appstream.enable = false;
    powerManagement.enable = false;
    stylix.enable = false;

    # Install terminfo into all servers so that ghostty works
    # Do not use enableAllTerminfo since it can contain broken packages
    environment.systemPackages = lib.optionals (!cfg.microVM) [
      pkgs.net-tools
      pkgs.ghostty.terminfo
      pkgs.tmux.terminfo
    ];
    security.sudo.keepTerminfo = true;

    networking = {
      # Hard-coded value from srvos, placed here to break priority conflicts between srvos and microvm.nix
      hostId = lib.mkForce "8425e349";
      useNetworkd = true;
      nftables.enable = true;
      firewall = {
        # Open HTTP(S) ports
        allowedTCPPorts = [
          80
          443
        ];
        # Torrent clients
        allowedTCPPortRanges = [
          ports.torrent_range
        ];
      };
    };

    services.journald.settings.Journal = {
      SystemMaxUse = "200M";
    };

    systemd.enableStrictShellChecks = true;

    # Keep guest kernels independent of host hardening and their hypervisor's needs.
    boot.kernel.sysctl = lib.mkIf (!cfg.microVM) {
      "kernel.dmesg_restrict" = 1;
      "kernel.kptr_restrict" = 2;
      "kernel.perf_event_paranoid" = 3;
      "kernel.unprivileged_bpf_disabled" = 1;
      "net.core.bpf_jit_harden" = 2;
      "net.ipv4.conf.all.accept_redirects" = 0;
      "net.ipv4.conf.all.send_redirects" = 0;
      "net.ipv4.tcp_syncookies" = 1;
      "vm.unprivileged_userfaultfd" = 0;
    };

    console = {
      font = "Lat2-Terminus16";
      keyMap = lib.mkForce "us";
      useXkbConfig = true;
    };

    # Automatically log into my user account
    services.getty.autologinUser = lib.mkForce "msfjarvis";

    # Enable SSH
    programs.mosh.enable = !cfg.microVM;
    services.openssh = {
      enable = true;
      package = pkgs.openssh_hpn;
      settings = {
        KbdInteractiveAuthentication = cfg.microVM;
        PasswordAuthentication = cfg.microVM;
      };
    };
    users.users.root.openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHEykZdEDb8opMyzQMWei91G8+haD1KLhttjNLVOoSPw"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJAEOFlF6JRh88JkFUnxaPVv6LxGP7ervltThqHAOzu1"
    ];

    services.${namespace} = {
      reaction.enable = cfg.securityBackend == "reaction";
      fail2ban = {
        enable = cfg.securityBackend == "fail2ban";
        cloudflare.enable = false;
      };
    };

    services.rex = {
      loginServer = {
        enable = !cfg.microVM;
        accounts.msfjarvis.principals = [ "tailscale:msfjarvis@gmail.com" ];
        socketActivation = false;
        tailscaleServe.enable = !cfg.microVM;
      };
    };
    users.users.msfjarvis = {
      extraGroups = [ "rex" ];
    };

    nix.settings.trusted-users = lib.mkForce [ "root" ];

    security.sudo.wheelNeedsPassword = lib.mkForce true;

    # Must be enabled due to https://github.com/tailscale/tailscale/issues/4254.
    services.resolved.enable = true;

    sops.secrets.server-oauth-secret = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/tailscale/secrets.yaml";
      owner = "msfjarvis";
    };
    services.tailscale = {
      authKeyFile = config.sops.secrets.server-oauth-secret.path;
      extraUpFlags = [
        "--accept-risk=lose-ssh"
        "--ssh"
        "--accept-dns=false" # I don't want my servers to use NextDNS
      ]
      ++ lib.optionals cfg.tailscaleExitNode [ "--advertise-exit-node" ];
      useRoutingFeatures = if cfg.tailscaleExitNode then "both" else "client";
    };

    services.networkd-dispatcher = lib.mkIf cfg.tailscaleExitNode {
      enable = true;
      rules."50-tailscale" = {
        onState = [ "routable" ];
        script = ''
          #!${pkgs.runtimeShell}
          ${lib.getExe pkgs.ethtool} -K ${cfg.adapterName} rx-udp-gro-forwarding on rx-gro-list off
        '';
      };
    };
  };
}
