{ inputs, user, ... }:
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # Files that are in the way of a new link (e.g. the old `dot link`
    # symlinks) are renamed to <file>.hm-backup instead of failing the switch.
    backupFileExtension = "hm-backup";
    extraSpecialArgs = { inherit inputs user; };
    users.${user} = ../../home;
  };
}
