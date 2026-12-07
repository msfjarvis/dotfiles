{
  buildGoModule,
  fetchFromForgejo,
}:
buildGoModule (finalAttrs: {
  pname = "calmail-mcp";
  version = "unstable-2026-12-07";

  src = fetchFromForgejo {
    domain = "git.msfjarvis.dev";
    owner = "msfjarvis";
    repo = "acceptable-vibes";
    rev = "54932274073c807713a11636ef172ca37da235ac";
    hash = "sha256-6T5fZ7S1FRgespcT584Voz+BYqYCbcORw6fpbPiQJcM=";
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
