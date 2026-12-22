{ ... }:
{
  networking.networkmanager.enable = true;

  services.openssh.enable = true;

  programs.kdeconnect.enable = true;
  networking.firewall.allowedUDPPorts = [
    # KDE Connect
    59100
    59200
    59716
  ];
}
