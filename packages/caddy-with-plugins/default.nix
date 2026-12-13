{ caddy, ... }:
caddy.withPlugins {
  plugins = [
    # keep-sorted start
    "github.com/caddyserver/transform-encoder@v0.0.0-20260423033309-ba4124974830"
    "github.com/greenpau/caddy-security@v0.0.0-20261201020358-053009de7fe4"
    "github.com/porech/caddy-maxmind-geolocation@v0.0.0-20250305164927-9066f91c9696"
    "github.com/rsp2k/caddy-gitea-pages@v0.0.0-20250609073252-9bb99965619a"
    "github.com/tailscale/caddy-tailscale@v0.0.0-20261209051128-6aee672bb174"
    "pkg.jsn.cam/caddy-defender@v0.0.0-20261213125834-65bd130068ce"
    # keep-sorted end
  ];
  hash = "sha256-mb7mgJuWVSYj+sjDy5njR3+/sA3iLL16QBjxmqhUBvI=";
}
