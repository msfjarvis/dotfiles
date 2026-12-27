{ caddy, ... }:
caddy.withPlugins {
  plugins = [
    # keep-sorted start
    "github.com/caddyserver/transform-encoder@v0.0.0-20261214190648-aa38ba9fac31"
    "github.com/greenpau/caddy-security@v0.0.0-20261201020358-053009de7fe4"
    "github.com/porech/caddy-maxmind-geolocation@v0.0.0-20250305164927-9066f91c9696"
    "github.com/rsp2k/caddy-gitea-pages@v0.0.0-20250609073252-9bb99965619a"
    "github.com/tailscale/caddy-tailscale@v0.0.0-20261209051128-6aee672bb174"
    "pkg.jsn.cam/caddy-defender@v0.0.0-20261227051910-2d26c9aed715"
    # keep-sorted end
  ];
  hash = "sha256-D56PaVRZ4VBmD3w4UPrc4L4W7oBD1n1Zc787yAhFCBU=";
}
