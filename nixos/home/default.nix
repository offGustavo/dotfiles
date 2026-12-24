{ user, ... }:
{
  imports = [
    ./dotfiles.nix
    ./cursor.nix
    ./emacs.nix
  ];

  home.username = user;
  home.homeDirectory = "/home/${user}";

  # Do NOT change it, see the home-manager manual (home.stateVersion)
  home.stateVersion = "26.05";
}
