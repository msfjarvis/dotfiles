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
    rev = "ab1e60054a16b8c4413e3375f65e89a1d194d7cc";
    hash = "sha256-jWqfu+7skDCWs4b1FIEXqT6pmD9oanxswEbpaqx9vac=";
  };
in
python3.pkgs.buildPythonApplication {
  pname = "cyberdrop-dl";
  version = "10.18.0-unstable-2026-12-23";
  inherit src;

  pyproject = true;

  pythonRelaxDeps = true;

  build-system = [
    python3.pkgs.hatchling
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
