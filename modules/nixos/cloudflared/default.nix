{
  config,
  lib,
  namespace,
  ...
}:
{
  sops.secrets.cf-tunnel-cert = lib.${namespace}.mkSecret {
    file = "secrets/${config.networking.hostName}/cloudflare-tunnel-cert/secrets.pem";
  };
  services.cloudflared = {
    certificateFile = config.sops.secrets.cf-tunnel-cert.path or "/dev/null";
  };
}
