{
  pkgs,
  inputs,
  ...
}:
pkgs.runCommand "format-check"
  {
    nativeBuildInputs = [
      (pkgs.treefmt.withConfig ./../../treefmt.nix)
      pkgs.git
    ];
  }
  ''
    export HOME=$NIX_BUILD_TOP/home
    mkdir -p "$HOME"
    export GIT_AUTHOR_NAME=Nix GIT_AUTHOR_EMAIL=nix@localhost
    export GIT_COMMITTER_NAME=Nix GIT_COMMITTER_EMAIL=nix@localhost
    export LANG=${if pkgs.stdenv.hostPlatform.isDarwin then "en_US.UTF-8" else "C.UTF-8"}
    export LC_ALL="$LANG"
    cp --preserve=mode,timestamps -r ${inputs.self} source
    cd source
    chmod -R u+w .
    git init --quiet
    git add .
    git commit -m init --quiet
    treefmt --no-cache
    git diff --exit-code
    touch "$out"
  ''
