{ pkgs, user, ... }:
let
  defaultGroups = [
    "networkmanager"
    "wheel"
    "input"
    "uinput"
    # "libvirtd"
  ];
in
{
  programs.fish.enable = true;

  users.users = {
    ${user} = {
      isNormalUser = true;
      description = user;
      extraGroups = defaultGroups;
      shell = pkgs.fish;
    };

    # peixe = {
    #   isNormalUser = true;
    #   description = "Peixe";
    #   extraGroups = defaultGroups;
    # };
    #
    # pexe = {
    #   isNormalUser = true;
    #   description = "Pexe";
    #   extraGroups = defaultGroups;
    # };
  };
}
