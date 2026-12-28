{ pkgs, inputs, ... }:
{

  # Editors
  environment.systemPackages = with pkgs; [
    emacs
    # neovide
    # helix
    # vim-full
    # vim
    # vis

    tmux
  ];

  programs = {
    neovim = {
      enable = true;
      package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
    };

    # vim = {
    #   enable = false;
    #   defaultEditor = true;
    #   viAlias = true;
    # };

  };
}
