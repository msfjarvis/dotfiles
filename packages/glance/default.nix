{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
let
  version = "0.8.8-unstable-2026-12-09";
in
buildGoModule {
  pname = "glance";
  inherit version;

  src = fetchFromGitHub {
    owner = "glanceapp";
    repo = "glance";
    rev = "2f28f8882da91fd3300aff77366346109e0968f4";
    hash = "sha256-SD+9W174sfxF0Hplc7PNO42dr6FKpji+Tjb9gjV2uoU=";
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
