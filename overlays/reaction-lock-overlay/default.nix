{ lib, namespace, ... }:
_: prev: {
  reaction = lib.${namespace}.expireOverride {
    inherit lib;
    package = prev.reaction;
    expired = lib.versionAtLeast prev.reaction.version "2.7.1";
    message = "reaction >= 2.7.1 includes the database shutdown fix; remove the reaction lock overlay.";
    override =
      package:
      package.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./reaction-db-shutdown.patch ];
      });
  };
}
