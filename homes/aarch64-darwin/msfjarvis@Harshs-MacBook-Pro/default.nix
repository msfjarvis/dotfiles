{ namespace, ... }:
{
  snowfallorg.user = {
    enable = true;
    name = "msfjarvis";
  };

  profiles.${namespace} = {
    ghostty.enable = false;
    pi.enable = true;
  };

  home.stateVersion = "21.05";
}
