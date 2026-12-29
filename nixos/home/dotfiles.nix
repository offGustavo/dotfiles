# Symlinks from $HOME into this repository (replaces `dot link` + MANIFEST).
#
# Links use mkOutOfStoreSymlink, so they point at the working tree and not at
# a copy in the Nix store: editing a config takes effect immediately, no
# rebuild needed. A rebuild is only needed to add or remove a link.
{ config, lib, ... }:
let
  dotfiles = "${config.home.homeDirectory}/dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";

  # Repo path -> link with the same name
  linkAll = paths: lib.genAttrs paths (path: { source = link path; });

  # Every script in ../../bin goes to ~/.local/bin (git-tracked files only,
  # since the flake only sees tracked files)
  scripts = builtins.attrNames (builtins.readDir ../../bin);
in
{
  # ~/.config/<name>
  xdg.configFile =
    linkAll [
      "awesome"
      "bat"
      "btop"
      "fastfetch"
      "fish"
      "git"
      "gtk-3.0"
      "gtk-4.0"
      "kitty"
      "mango"
      "hypr"
      "mangobar"
      "niri"
      "nvim"
      "emacs"
      "quickshell"
      "rofi"
      "swaync"
      "waybar"
      "wezterm"
      "yazi"
    ]
    // {
      "kanata".source = link "kanata/kanata";
      "vis/visrc.lua".source = link "visrc.lua";
    };

  # ~/<name>
  home.file =
    linkAll [
      ".gtkrc-2.0"
      ".rgrc"
      ".tmux.conf"
      ".vimrc"
      ".XCompose"
    ]
    // {
      ".local/bin/dot".source = link "dot";
    }
    // lib.listToAttrs (
      map (name: lib.nameValuePair ".local/bin/${name}" { source = link "bin/${name}"; }) scripts
    );
}
