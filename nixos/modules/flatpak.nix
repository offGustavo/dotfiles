# Flatpak apps, managed declaratively by nix-flatpak
# (https://github.com/gmodena/nix-flatpak). Apps are installed by the
# flatpak-managed-install service after every `nixos-rebuild switch`.
{ inputs, ... }:
{
  imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

  services.flatpak = {
    enable = true;

    # Flathub is nix-flatpak's default remote, no need to declare it

    packages = [
      "app.zen_browser.zen"
      "com.discordapp.Discord"
      "com.obsproject.Studio"
      # "com.spotify.Client"
      "org.inkscape.Inkscape"
      "org.kde.kdenlive"
      "org.nickvision.tubeconverter"
    ];

    # Update apps weekly in the background, not on every rebuild
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };

    # Apps installed by hand with `flatpak install` are left alone.
    # Set this to true to make the list above the only source of truth.
    uninstallUnmanaged = true;
  };
}
