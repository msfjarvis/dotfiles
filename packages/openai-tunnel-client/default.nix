{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:
let
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  arch =
    {
      x86_64-linux = "amd64";
      aarch64-linux = "arm64";
    }
    .${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation {
  pname = "openai-tunnel-client";
  inherit (sources) version;
  src = fetchurl {
    url = "https://github.com/openai/tunnel-client/releases/download/v${sources.version}/tunnel-client-runtime-v${sources.version}-linux-${arch}.zip";
    sha256 = sources.${stdenvNoCC.hostPlatform.system};
  };
  nativeBuildInputs = [ unzip ];
  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    unzip "$src" tunnel-client-runtime
    install -Dm755 tunnel-client-runtime "$out/bin/tunnel-client-runtime"
    runHook postInstall
  '';
  meta = {
    description = "OpenAI Secure MCP Tunnel runtime";
    homepage = "https://github.com/openai/tunnel-client";
    license = lib.licenses.asl20;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "tunnel-client-runtime";
  };
}
