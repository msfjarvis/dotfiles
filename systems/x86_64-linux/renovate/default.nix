{
  lib,
  namespace,
  ...
}:
let
  vm = lib.${namespace}.microvms.renovate;
in
{
  networking.hostName = "renovate";
  time.timeZone = "Asia/Kolkata";

  profiles.${namespace} = {
    microvm-guest = {
      enable = true;
      inherit (vm) mac_addr tap_if vsock;
      network = {
        publicOnly = true;
        dnsServers = [
          "1.1.1.1"
          "8.8.8.8"
        ];
      };
    };
    # Keep the guest isolated from server credentials and host secrets.
    server.enable = lib.mkForce false;
  };
  sops.secrets = lib.mkForce { };
  services.cloudflared.certificateFile = lib.mkForce "/dev/null";
  nix.settings.netrc-file = lib.mkForce "/dev/null";

  users.users.msfjarvis = {
    isNormalUser = true;
    group = "users";
  };

  microvm.vcpu = 1;
  microvm.mem = 1024;
  microvm.volumes = [
    {
      mountPoint = "/var/lib";
      image = "renovate-lib.img";
      size = 2048;
    }
    {
      mountPoint = "/var/cache";
      image = "renovate-cache.img";
      size = 2048;
    }
  ];
  microvm.shares = lib.mkForce [
    {
      source = "/nix/store";
      mountPoint = "/nix/.ro-store";
      tag = "ro-store";
      proto = "virtiofs";
      readOnly = true;
    }
    {
      source = "/run/secrets/renovate";
      mountPoint = "/run/secrets/renovate";
      tag = "renovate-secrets";
      proto = "virtiofs";
      readOnly = true;
    }
  ];
  services.openssh.openFirewall = lib.mkForce false;

  services.${namespace}.renovate = {
    enable = true;
    tokenFile = "/run/secrets/renovate/token";
    githubTokenFile = "/run/secrets/renovate/github-token";
  };
}
