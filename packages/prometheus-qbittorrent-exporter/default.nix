{
  lib,
  python3,
  fetchFromGitHub,
}:

python3.pkgs.buildPythonApplication (finalAttrs: {
  pname = "prometheus-qbittorrent-exporter";
  version = "1.8.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "esanchezm";
    repo = "prometheus-qbittorrent-exporter";
    tag = finalAttrs.version;
    hash = "sha256-P+2ctijmP+kMvSW/8/MKrj6z1RdmfKjPTAamFZn6i6k=";
  };

  build-system = [ python3.pkgs.pdm-backend ];

  # Upstream's 1.8.0 tag still declares 1.7.0 in pyproject.toml.
  nativeBuildInputs = [ python3.pkgs.pyprojectVersionPatchHook ];

  propagatedBuildInputs = with python3.pkgs; [
    prometheus-client
    python-json-logger
    qbittorrent-api
  ];

  pythonImportsCheck = [ "qbittorrent_exporter" ];

  meta = with lib; {
    description = "A prometheus exporter for qbittorrent written in Python. Simple. Works. Docker image";
    homepage = "https://github.com/esanchezm/prometheus-qbittorrent-exporter";
    license = licenses.gpl3Only;
    maintainers = [ ];
    mainProgram = "qbittorrent-exporter";
  };
})
