{
  lib,
  python3,
  fetchFromGitHub,
}:

let
  src = fetchFromGitHub {
    owner = "Cyberdrop-DL";
    repo = "cyberdrop-dl";
    fetchSubmodules = true;
    rev = "85a962dc7a8cf8a31225e397dab9477d9b369280";
    hash = "sha256-OwsseNYQXaje81P38B4n9j4Bufv8hWItOLQjzWROmOk=";
  };
in
python3.pkgs.buildPythonApplication {
  pname = "cyberdrop-dl";
  version = "10.17.3-unstable-2026-12-05";
  inherit src;

  pyproject = true;

  pythonRelaxDeps = true;

  postPatch = ''
    # uv_build cannot package a symlink to a directory.
    rm cyberdrop_dl/aiosqlite
    cp -r vendor/aiosqlite/aiosqlite cyberdrop_dl/aiosqlite
    sed -ie 's/requires = \["uv_build[^"]*"]/requires = ["uv_build"]/' pyproject.toml
  '';

  build-system = [
    python3.pkgs.uv-build
  ];

  dependencies = with python3.pkgs; [
    aiodns
    aiofiles
    aiohttp
    aiolimiter
    aiosqlite
    async-mega-py
    backports-zstd
    beautifulsoup4
    certifi
    curl-cffi
    cyclopts
    dateparser
    imagesize
    inquirer
    jeepney
    m3u8
    markdown
    myjdapi
    packaging
    propcache
    psutil
    pycares
    pycryptodome
    pydantic
    pyyaml
    questionary
    readchar
    rich
    send2trash
    truststore
    urllib3
    wassima
    xxhash
    yarl
  ];

  pythonImportsCheck = [
    "cyberdrop_dl"
    "cyberdrop_dl.aiosqlite"
    "cyberdrop_dl.__main__"
  ];

  meta = {
    description = "Bulk Gallery Downloader for Cyberdrop.me and Other Sites";
    homepage = "https://github.com/Cyberdrop-DL/cyberdrop-dl";
    changelog = "https://github.com/Cyberdrop-DL/cyberdrop-dl/blob/${src.rev}/CHANGELOG.md";
    license = lib.licenses.gpl3Only;
    maintainers = [ ];
    mainProgram = "cyberdrop-dl";
  };
}
