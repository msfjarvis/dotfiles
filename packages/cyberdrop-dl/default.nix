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
    rev = "fff71bcb646a1c587bdc40ca8eaaa159cde5b85c";
    hash = "sha256-nKNr8pH1mRzWs6CFafZQuQn4IFHRHerFeHTEavbxx5A=";
  };
in
python3.pkgs.buildPythonApplication {
  pname = "cyberdrop-dl";
  version = "10.18.0-unstable-2026-12-28";
  inherit src;

  pyproject = true;

  # hatch-vcs only needs Git to populate the commit URL.
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail '"hatch-vcs>=0.4.0", ' "" \
      --replace-fail 'dynamic = ["urls"]' "" \
      --replace-fail '[tool.hatch.metadata.hooks.vcs.urls]' '[project.urls]' \
      --replace-fail '{commit_hash}' '${src.rev}'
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
