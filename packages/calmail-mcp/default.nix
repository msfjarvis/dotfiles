{
  buildGoModule,
  fetchFromForgejo,
}:
buildGoModule (finalAttrs: {
  pname = "calmail-mcp";
  version = "0-unstable-2026-12-08";

  src = fetchFromForgejo {
    domain = "git.msfjarvis.dev";
    owner = "msfjarvis";
    repo = "acceptable-vibes";
    rev = "579cbe159a304c1e2860d686606b79ca243b5f86";
    hash = "sha256-mXgDL12OakBeUwYb1ht6lYLy/7r6JfXezDthGsEUQW4=";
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
