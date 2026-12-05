{ lib, namespace, ... }:
_: prev: {
  multi-scrobbler = lib.${namespace}.expireOverride {
    inherit lib;
    package = prev.multi-scrobbler;
    expired = lib.versionAtLeast prev.multi-scrobbler.version "0.21.4";
    message = "multi-scrobbler >= 0.21.4 is in Nixpkgs; remove the multi-scrobbler overlay.";
    override =
      package:
      let
        src = prev.fetchFromGitHub {
          owner = "FoxxMD";
          repo = "multi-scrobbler";
          tag = "0.21.4";
          hash = "sha256-w/S+gzowl8vaDpIWD5AY7ZwxXFHo9ezG0nS1rFNE1jk=";
        };
      in
      package.overrideAttrs {
        version = "0.21.4";
        inherit src;
        npmDeps = prev.fetchNpmDeps {
          inherit src;
          name = "multi-scrobbler-0.21.4-npm-deps";
          fetcherVersion = 2;
          hash = "sha256-b+U2MZrKoSW9uM07KcMDRvmSr2weNXYkhx/hGsKY+kQ=";
        };
      };
  };
}
