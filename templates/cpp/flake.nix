{
  description = "devshell for a C++ project";

  inputs.nixpkgs.url = "https://nix-channels.msfjarvis.dev/nixpkgs/latest.tar.zst";

  inputs.systems.url = "github:msfjarvis/flake-systems";

  inputs.devshell.url = "github:numtide/devshell";
  inputs.devshell.inputs.nixpkgs.follows = "nixpkgs";

  outputs =
    {
      systems,
      nixpkgs,
      devshell,
      ...
    }:
    let
      eachSystem = nixpkgs.lib.genAttrs (import systems);
    in
    {
      devShells = eachSystem (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ devshell.overlays.default ];
          };
        in
        {
          default = pkgs.devshell.mkShell {
            bash = {
              interactive = "";
            };

            env = [
              {
                name = "DEVSHELL_NO_MOTD";
                value = 1;
              }
            ];

            packages = with pkgs; [
              busybox
              clang_13
              cmake
              lld_13
              openssl
              pkg-config
              zlib
            ];
          };
        }
      );
    };
}
