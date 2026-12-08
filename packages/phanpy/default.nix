{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  defaultUrl ? "https://fedi.msfjarvis.dev",
}:
buildNpmPackage {
  pname = "phanpy";
  version = "2026.11.30.d173716-unstable-2026-12-08";

  src = fetchFromGitHub {
    owner = "cheeaun";
    repo = "phanpy";
    rev = "01a6904ed7c152c5b8fdf36711290fa295c39fd4";
    hash = "sha256-k95+Us68uA6XuwqKYWR5MIElebJDYSjM/DGjhajb9iA=";
  };

  npmDepsHash = "sha256-IOhkmltElTerG/QzMqbhZGhT8neoRa9uplwK7TZxc4o=";

  postPatch = ''
    # Apply patches here so nix-update can refresh npmDepsHash before building.
    # Rebased copy of PR 1096.
    patch -p1 < ${./0001-add-a-2-in-1-fav-boost-button.patch}
    # Fix for the scrolling bug.
    patch -p1 < ${./0002-fix-carousel-make-carousels-focusable-so-keyboard-sc.patch}

    substituteInPlace vite.config.js \
      --replace-fail "            name: 'messages:extract:clean'," $'            name: \'messages:extract:clean\',\n            build: false,'
  '';

  npmRebuildFlags = [ "--ignore-scripts" ];

  installPhase = ''
    mkdir $out
    pushd dist || exit 1
    cp -vR ./ $out/
  '';

  PHANPY_WEBSITE = lib.optionalString (defaultUrl != null) defaultUrl;

  meta = {
    description = "A minimalistic opinionated Mastodon web client ";
    homepage = "https://github.com/cheeaun/phanpy";
    license = lib.licenses.mit;
  };
}
