{
  lib,
  buildNpmPackage,
  importNpmLock,
  nodejs,
  makeWrapper,
}:
let
  manifest = builtins.fromJSON (builtins.readFile ./package.json);
in
buildNpmPackage {
  pname = "karakeep-mcp";
  inherit (manifest) version;
  src = ./.;
  npmDeps = importNpmLock { npmRoot = ./.; };
  inherit (importNpmLock) npmConfigHook;
  dontNpmBuild = true;
  nativeBuildInputs = [ makeWrapper ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/karakeep-mcp $out/bin
    cp -R node_modules $out/lib/karakeep-mcp/
    makeWrapper ${lib.getExe nodejs} $out/bin/karakeep-mcp \
      --add-flags "$out/lib/karakeep-mcp/node_modules/@karakeep/mcp/dist/index.js"
    runHook postInstall
  '';
  meta = {
    description = "Karakeep MCP server";
    homepage = "https://github.com/karakeep-app/karakeep";
    license = lib.licenses.mit;
    mainProgram = "karakeep-mcp";
  };
}
