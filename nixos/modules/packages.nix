# General-purpose packages that don't belong to a more specific module
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # Terminal
    kitty
    # ghostty
    wezterm

    # Shell Tools
    fastfetch
    pokeget-rs
    ripgrep
    fd
    fzf
    bat
    eza
    lsd
    zoxide
    btop
    killall
    moreutils
    wget
    zip
    unzip
    gzip
    p7zip

    # System
    sbctl # Secure Boot keys
    kanata
    gparted
    mission-center
    appimage-run

    # Apps
    vivaldi
    bitwarden-desktop
    obs-studio
    gradia
    keypunch
    spotify
  ];
}
