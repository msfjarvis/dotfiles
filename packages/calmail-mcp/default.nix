{
  buildGoModule,
  fetchFromForgejo,
}:
buildGoModule (finalAttrs: {
  pname = "calmail-mcp";
  version = "0-unstable-2026-12-30";

  src = fetchFromForgejo {
    domain = "git.msfjarvis.dev";
    owner = "msfjarvis";
    repo = "acceptable-vibes";
    rev = "5570369f8ebf568ab07f6774947ed6b7edba6197";
    hash = "sha256-u5pqvFQ9WBYMHwEKhGzLGvhJ520/0t85fyMUUpoYaN0=";
  };

  sourceRoot = "${finalAttrs.src.name}/calmail-mcp";
  vendorHash = "sha256-rWLX2iFDlKmGK47qErAGQF5v4pDhWpbYcoDNh2KIbyw=";
  subPackages = [ "." ];

  meta = {
    description = "MCP server for CalDAV calendars and IMAP mail";
    homepage = "https://git.msfjarvis.dev/msfjarvis/acceptable-vibes/src/branch/main/calmail-mcp";
    mainProgram = "calmail-mcp";
  };
})
