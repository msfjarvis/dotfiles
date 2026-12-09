{ config, lib, ... }:
let
  useHostAgeKey = builtins.elem config.networking.hostName [
    "matara"
    "melody"
    "wailord"
  ];
in
{
  sops.age.keyFile = lib.mkIf useHostAgeKey "/var/lib/sops-nix/host-age-pq.txt";
  sops.age.sshKeyPaths = lib.mkForce (
    if useHostAgeKey then [ ] else [ "/etc/ssh/ssh_host_ed25519_key" ]
  );
  sops.gnupg.sshKeyPaths = lib.mkForce [ ];
}
