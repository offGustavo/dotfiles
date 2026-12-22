{ pkgs, inputs, ... }:
{

  # Editors
  environment.systemPackages = with pkgs; [
    # emacs
    # neovide
    # helix
    # vim
    # vim-full
    # vis

    tmux
  ];

  programs = {
    neovim = {
      enable = true;
      package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultEditor = true;
      viAlias = true;
      vimAlias = false;
    };

    # vim = {
    #   enable = false;
    #   defaultEditor = true;
    #   viAlias = true;
    # };

  };
}
