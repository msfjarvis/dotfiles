{
  buildGoModule,
  fetchFromForgejo,
}:
buildGoModule (finalAttrs: {
  pname = "calmail-mcp";
  version = "0-unstable-2026-12-22";

  src = fetchFromForgejo {
    domain = "git.msfjarvis.dev";
    owner = "msfjarvis";
    repo = "acceptable-vibes";
    rev = "4c3c12ca964946deb0f0da0978990127d6d65371";
    hash = "sha256-QXi/Jf9m49wOZw4WPC0T3GZodsPKRqNNcQXUWhpNTw4=";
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
