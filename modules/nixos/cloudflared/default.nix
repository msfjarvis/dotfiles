{ config, lib, ... }:
{
  sops.secrets.cf-tunnel-cert = {
    sopsFile = lib.snowfall.fs.get-file "secrets/${config.networking.hostName}/cloudflare-tunnel-cert/secrets.pem";
    format = "binary";
  };
  services.cloudflared = {
    certificateFile = config.sops.secrets.cf-tunnel-cert.path or "/dev/null";
  };
}
