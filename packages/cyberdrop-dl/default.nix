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
    rev = "0810f659fb5bd5110069a2981212e806ed7bd3da";
    hash = "sha256-Ags6c8trfG8owEFvK8FaHAHbI+Spiq+uqXxvXGV4i5k=";
  };
in
python3.pkgs.buildPythonApplication {
  pname = "cyberdrop-dl";
  version = "10.18.0-unstable-2026-12-30";
  inherit src;

  pyproject = true;

  # Supply the revision to the metadata hook without a Git checkout.
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail 'commit = ""' 'commit = "${src.rev}"'
  '';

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
