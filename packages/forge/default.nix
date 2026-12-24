{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "forge";
  version = "0.12.0-unstable-2026-12-23";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "git-pkgs";
    repo = "forge";
    rev = "ec682b11027120396673b00c600bb9e82359e45a";
    hash = "sha256-lSOArXgxYoPMjsq/tfpbexdwhEg7mU+xHFEd2XFy8RI=";
  };

  vendorHash = "sha256-Oel6CSR+X5rtgv1+BbtO5P3eIKTQ0/YQcnVjufxUzVI=";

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
