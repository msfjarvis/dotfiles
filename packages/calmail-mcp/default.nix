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
    rev = "f62e40898b98f3d5607c9d74e6083fcc059f2618";
    hash = "sha256-7YxrBDVY2eGflrY69D7hkk6dT+/wFUWQy7k7ArW0UNc=";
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
