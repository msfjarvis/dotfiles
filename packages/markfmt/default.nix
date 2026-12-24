{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  gitMinimal,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "markfmt";
  version = "1.1.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "tnorbye";
    repo = "markfmt";
    tag = "v${finalAttrs.version}";
    hash = "sha256-hDwli228XJkkSRHchSYu8gk/72g75oPkAxWxqYbueB4=";
  };

  cargoHash = "sha256-B3GKk3/BmX7JFDKbtHJ55npbqRFGh8Vrjq8IOgCDzis=";

  nativeCheckInputs = [ gitMinimal ];

  checkFlags = [
    # Relies on the network
    "--skip=install_script_verifies_checksum_and_installs_binary"
    # Pokes at stdin/stdout
    "--skip=stdin_git_ranges_follow_renames_and_wrapper_excludes"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, standalone formatter for Markdown, Markdeep, and AI agent instruction/skill files (AGENTS.md, SKILL.md, etc)";
    homepage = "https://github.com/tnorbye/markfmt";
    changelog = "https://github.com/tnorbye/markfmt/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "markfmt";
  };
})
