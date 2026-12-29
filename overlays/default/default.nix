{ inputs, ... }:
_: prev: {
  inherit (inputs.firefox.packages.${prev.stdenv.hostPlatform.system}) firefox-nightly-bin;
  qbittorrent = prev.qbittorrent.override { guiSupport = false; };

  # Copyparty still requires the old name even with withMagic = false.
  pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
    (pyFinal: _: { magic = pyFinal.file-magic; })
  ];

  llm-agents =
    let
      llmPackages = inputs.llm-agents.packages.${prev.stdenv.hostPlatform.system};
    in
    {
      inherit (llmPackages)
        herdr
        mcporter
        plannotator
        rtk
        skills
        ;
      pi = llmPackages.pi.override { useBun = false; };
    };
}
