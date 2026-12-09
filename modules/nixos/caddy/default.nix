{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.services.caddy;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
in
{
  options.services.caddy = {
    applyDefaults = mkEnableOption { description = "apply the default settings for Caddy"; };
    tailscaleNodes = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            tags = mkOption {
              type = types.listOf (types.strMatching "tag:[a-zA-Z0-9-]+");
              description = "Tags used when registering this Tailscale node.";
            };
            authKeyEnv = mkOption {
              type = types.strMatching "[A-Za-z_][A-Za-z0-9_]*";
              description = "Environment variable containing the node's Tailscale OAuth secret.";
            };
          };
        }
      );
      default = { };
      description = "Named Caddy Tailscale nodes with registration overrides.";
    };
    pocketIdApplications = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            domain = mkOption {
              type = types.str;
              description = "Domain of the proxied service";
            };
            clientIdEnvVar = mkOption {
              type = types.str;
              description = "Environment variable name containing the client ID";
            };
            clientSecretEnvVar = mkOption {
              type = types.str;
              description = "Environment variable name containing the client secret";
            };
            extraAuthorizationPolicy = mkOption {
              type = types.str;
              default = "";
              description = "Extra authorization policy directives to be prepended to the default values";
            };
          };
        }
      );
      default = { };
      description = "Applications to protect with Pocket ID OIDC via caddy-security";
    };
  };
  config = mkIf cfg.applyDefaults {
    systemd.services.caddy = {
      after = [ "tailscaled-autoconnect.service" ];
      wants = [ "tailscaled-autoconnect.service" ];
      serviceConfig = {
        RestartPreventExitStatus = lib.mkForce "";
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        MemoryDenyWriteExecute = false;
        CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
        AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
        SystemCallFilter = [
          "@system-service"
          "~@privileged"
        ];
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
          "AF_NETLINK"
        ];
        ReadWritePaths = [ "/var/log/caddy" ];
      };
    };

    # Disable MPTCP for CVE-2026-98432
    # Caddy is directly vulnerable due to Go runtime binding MPTCP sockets
    # Restarting caddy required after changing this
    boot.kernel.sysctl = {
      "net.mptcp.enabled" = 0;
    };

    sops.secrets.services-oauth-secret-env = {
      sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/tailscale/secrets.yaml";
      owner = config.services.caddy.user;
      restartUnits = [ "caddy.service" ];
    };
    services.caddy = {
      enableReload = false; # I think caddy-tailscale breaks this
      package = pkgs.${namespace}.caddy-with-plugins;
      environmentFile = config.sops.secrets.services-oauth-secret-env.path;
      logFormat = ''
        output file /var/log/caddy/caddy_main.log {
          roll_size 100MiB
          roll_keep 5
          roll_keep_for 100d
        }
        format json
        level INFO
      '';
      globalConfig = ''
        metrics
        key_type p384
        cert_lifetime 30d
        servers {
          # Cloudflare proxy ranges from https://www.cloudflare.com/ips-v4 and https://www.cloudflare.com/ips-v6
          trusted_proxies static 173.245.48.0/20 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22 141.101.64.0/18 108.162.192.0/18 190.93.240.0/20 188.114.96.0/20 197.234.240.0/22 198.41.128.0/17 162.158.0.0/15 104.16.0.0/13 104.24.0.0/14 172.64.0.0/13 131.0.72.0/22 2400:cb00::/32 2606:4700::/32 2803:f800::/32 2405:b500::/32 2405:8100::/32 2a06:98c0::/29 2c0f:f248::/32
          trusted_proxies_strict
          client_ip_headers CF-Connecting-IP CF-Connecting-IPv6 X-Forwarded-For
        }
        tailscale {
          tags "tag:services"
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (name: node: ''
              ${name} {
                tags ${lib.concatStringsSep " " node.tags}
                auth_key {env.${node.authKeyEnv}}
              }
            '') cfg.tailscaleNodes
          )}
        }
        order authenticate before respond
        ${lib.optionalString (config.services.caddy.pocketIdApplications != { }) ''
          security {
            ${lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: app: ''
                oauth identity provider ${name} {
                  delay_start 3
                  realm ${name}
                  driver generic
                  client_id {${app.clientIdEnvVar}}
                  client_secret {${app.clientSecretEnvVar}}
                  scopes openid email profile
                  base_auth_url https://auth.msfjarvis.dev
                  metadata_url https://auth.msfjarvis.dev/.well-known/openid-configuration
                }

                authentication portal ${name}_portal {
                  crypto default token lifetime 3600
                  enable identity provider ${name}
                  trust login redirect uri domain exact ${app.domain} path prefix /
                  cookie insecure off
                  transform user {
                    match realm ${name}
                    action add role authp/user
                  }
                }

                authorization policy ${name}_policy {
                  ${app.extraAuthorizationPolicy}
                  set auth url /caddy-security/oauth2/${name}
                  allow roles authp/user
                  inject headers with claims
                }
              '') config.services.caddy.pocketIdApplications
            )}
          }
        ''}
      '';
      extraConfig = ''
        (blackholeCrawlers) {
          defender drop {
            ranges aliyun vpn aws deepseek githubcopilot gcloud azurepubliccloud openai mistral vultr digitalocean linode huawei
          }
        }
      '';
    };
  };
}
