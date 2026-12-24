# Doom Emacs, built by Nix (nix-doom-emacs-unstraightened).
#
# Doom and every package in doom/packages.el are built into the Nix store, so
# there is no ~/.config/emacs checkout and no `doom sync`. The config in
# ../../doom is copied into the store too: after editing it (or packages.el
# and init.el), rebuild the system for the change to take effect. Files must
# be git-tracked for the flake to see them.
{ inputs, pkgs, ... }:
{
  imports = [ inputs.nix-doom-emacs-unstraightened.homeModule ];

  programs.doom-emacs = {
    enable = true;
    doomDir = ../../doom;
    # X11 build (not pgtk): EXWM needs X
    emacs = pkgs.emacs;
    # Doom doesn't install tree-sitter grammars itself under Nix
    extraPackages = epkgs: [ epkgs.treesit-grammars.with-all-grammars ];
  };

  # Tools the config calls out to
  home.packages = with pkgs; [
    fd
    ripgrep
    (aspellWithDicts (d: [ d.en ])) # :checkers spell
    # language servers for the +lsp modules in doom/init.el
    clang-tools
    pyright
    rust-analyzer
    gopls
    typescript-language-server
    vscode-langservers-extracted # html, css, json
    bash-language-server
    jdt-language-server
    nixd
  ];
}
