{ lib, namespace, ... }:
_: prev: {
  # Silence warnings about existing files; the patch is specific to this version.
  megatools = lib.${namespace}.expireOverride {
    inherit lib;
    package = prev.megatools;
    expired = prev.megatools.version != "1.12.2";
    message = "megatools version changed from 1.12.2; review the existing-file warning patch.";
    override =
      package:
      package.overrideAttrs (_: {
        patches = [ ./megatools.patch ];
      });
  };
}
