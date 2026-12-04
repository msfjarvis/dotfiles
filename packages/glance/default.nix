{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
let
  version = "0.8.8-unstable-2026-11-29";
in
buildGoModule {
  pname = "glance";
  inherit version;

  src = fetchFromGitHub {
    owner = "glanceapp";
    repo = "glance";
    rev = "287788a31b84e2c71996b8b0aa0f3f398b794dd1";
    hash = "sha256-zPkO2cqGV8sxfkyoZrXs6ugAUdA9jvBc5cwSklw8sg8=";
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
