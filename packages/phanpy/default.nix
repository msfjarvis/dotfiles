{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  defaultUrl ? "https://fedi.msfjarvis.dev",
}:
buildNpmPackage {
  pname = "phanpy";
  version = "2026.11.30.d173716-unstable-2026-12-17";

  src = fetchFromGitHub {
    owner = "cheeaun";
    repo = "phanpy";
    rev = "cd3d8ab03f334d78751f5217ca18403c31da3e96";
    hash = "sha256-eIaUfpGkiuqhi0uw+uuWtpK1HZexGSkndHvLGwSnjaM=";
  };

  npmDepsHash = "sha256-+2MYeBL4VzrpcI8IJHWZwgTiXtigy4xi+dgLkA4WN20=";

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
