{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # Editors
    claude-code

    # Toolchains
    gcc
    gnumake
    cmake
    rustc
    cargo
    rustup
    go
    lua
    luarocks
    nodejs
    python3

    # Language servers & formatters
    lua-language-server
    stylua
    nil
    bash-language-server
    marksman
    rust-analyzer
    typescript-language-server

    # Tools
    git
    tree-sitter
    universal-ctags
    jq
  ];
}
