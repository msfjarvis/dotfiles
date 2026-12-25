{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  defaultUrl ? "https://fedi.msfjarvis.dev",
}:
buildNpmPackage {
  pname = "phanpy";
  version = "2026.11.30.d173716-unstable-2026-12-25";

  src = fetchFromGitHub {
    owner = "cheeaun";
    repo = "phanpy";
    rev = "288e044e10dfb555f9ae457cd11e5915fea1a1c2";
    hash = "sha256-xP3pcIL1OgaL0naH5N0/V7l24awpVWQCCTcREjGY990=";
  };

  npmDepsHash = "sha256-wMYtMesUk0R5418pn8naXQ2QiIjWzNq3GQslcML/sOU=";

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
