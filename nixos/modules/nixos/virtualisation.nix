{ pkgs, ... }:
let
  # Make distrobox find its helper scripts in the system profile
  distrobox = pkgs.distrobox.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      for file in $out/bin/*; do
        sed -i 's|distrobox_path="$(dirname "$(realpath "$0")")"|distrobox_path="/run/current-system/sw/bin"|g' "$file"
        sed -i 's|distrobox_path="$(dirname "$(readlink -f "$0")")"|distrobox_path="/run/current-system/sw/bin"|g' "$file"
      done
    '';
  });
in
{
  virtualisation = {
    containers.enable = true;
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true; # containers can resolve each other
    };
    # libvirtd.enable = true;
    spiceUSBRedirection.enable = true;
  };

  programs.virt-manager.enable = true;

  environment.systemPackages = [
    distrobox
    pkgs.podman-compose
    pkgs.gnome-boxes
  ];
}
