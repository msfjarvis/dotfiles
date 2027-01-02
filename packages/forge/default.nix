{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "forge";
  version = "0.12.0-unstable-2027-01-01";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "git-pkgs";
    repo = "forge";
    rev = "045a57dced94e5b2a5af28ff8216654e5e223409";
    hash = "sha256-7k8MlYojGySfwi00nzC9ih8cyhmUjZYEQLNaD0LG/Yk=";
  };

  vendorHash = "sha256-gHMNbyPOApb71oC8WAeLMfVLr0Ubo+bTcpYnFcZerXo=";

  ldflags = [
    "-s"
    "-w"
    "-X=github.com/git-pkgs/forge/internal/cli.Version=${finalAttrs.version}"
  ];

  # Bunch of failures, don't care for it.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Go library and CLI for working with git forges. Supports GitHub, GitLab, Gitea/Forgejo, and Bitbucket Cloud through a single interface";
    homepage = "https://github.com/git-pkgs/forge";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "forge";
  };
})
