{ systems }:
let
  valid =
    system:
    let
      service = system.config.systemd.services.caddy.serviceConfig;
    in
    service.ProtectSystem == "strict"
    && service.ProtectHome
    && service.PrivateTmp
    && service.PrivateDevices
    && service.ProtectClock
    && service.ProtectControlGroups
    && service.ProtectHostname
    && service.ProtectKernelLogs
    && service.ProtectKernelModules
    && service.ProtectKernelTunables
    && service.RestrictNamespaces
    && service.RestrictRealtime
    && service.RestrictSUIDSGID
    && service.LockPersonality
    && service.NoNewPrivileges
    && !service.MemoryDenyWriteExecute
    && service.CapabilityBoundingSet == [ "CAP_NET_BIND_SERVICE" ]
    && service.AmbientCapabilities == [ "CAP_NET_BIND_SERVICE" ]
    &&
      service.SystemCallFilter == [
        "@system-service"
        "~@privileged"
      ]
    &&
      service.RestrictAddressFamilies == [
        "AF_UNIX"
        "AF_INET"
        "AF_INET6"
        "AF_NETLINK"
      ]
    && builtins.elem "/var/lib/caddy" service.ReadWritePaths
    && builtins.elem "/var/log/caddy" service.ReadWritePaths;
in
assert builtins.all valid systems;
true
