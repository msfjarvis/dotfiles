{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
let
  version = "0.8.8-unstable-2026-12-07";
in
buildGoModule {
  pname = "glance";
  inherit version;

  src = fetchFromGitHub {
    owner = "glanceapp";
    repo = "glance";
    rev = "e18ac7a0513ada1a88d878a545801509bcec7695";
    hash = "sha256-pHA6Ylhibrxl4LxNG+EUukGMXOTRNxcSoXJ5gwWaCjM=";
  };

  patches = [
    ./0001-fix-lobsters-allow-excluding-tags.patch
  ];

  vendorHash = "sha256-btFhC33IwzldCtPi9lqGz7tNG6wqujjIlp11Iqi24qk=";

  excludedPackages = [ "build-and-ship" ];

  ldflags = [
    "-s"
    "-w"
  ];

  meta = with lib; {
    description = "A self-hosted dashboard that puts all your feeds in one place";
    homepage = "https://github.com/glanceapp/glance";
    license = licenses.agpl3Only;
    maintainers = [ ];
    mainProgram = "glance";
  };
}
