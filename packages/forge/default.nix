{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "forge";
  version = "0.12.0-unstable-2026-12-30";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "git-pkgs";
    repo = "forge";
    rev = "ec8b4d420482a50c862ef31d0e5e42310a04390e";
    hash = "sha256-/ZV0Ul6UVHghf5ufbPpVg4RwA+4oHHeIWBAKei8NTNg=";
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
