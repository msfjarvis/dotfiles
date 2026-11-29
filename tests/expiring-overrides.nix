{ lib }:
let
  repoLib = lib.extend (_: _: { jarvis = import ../lib; });
  args = {
    lib = repoLib;
    namespace = "jarvis";
    inputs = { };
  };
  package = version: {
    inherit version;
    patches = [ "original" ];
    overrideAttrs = f: (package version) // (f { patches = [ "original" ]; });
  };
  mega =
    version:
    (import ../overlays/megatools-overlay args null { megatools = package version; }).megatools;
  reaction =
    version:
    (import ../overlays/reaction-lock-overlay args null { reaction = package version; }).reaction;
in
assert (mega "1.12.2").patches == [ ../overlays/megatools-overlay/megatools.patch ];
assert (mega "1.12.3").patches == [ "original" ];
assert (mega "1.12.1").patches == [ "original" ];
assert
  (reaction "2.7.0").patches == [
    "original"
    ../overlays/reaction-lock-overlay/reaction-db-shutdown.patch
  ];
assert (reaction "2.7.1").patches == [ "original" ];
assert (reaction "2.8.0").patches == [ "original" ];
# An expired override must not be evaluated.
assert repoLib.jarvis.expireOverride {
  lib = repoLib;
  package = true;
  expired = true;
  message = "test override expired";
  override = _: throw "expired override was evaluated";
};
true
