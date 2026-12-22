{ ... }:
{
  nix = {
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 5d";
    };
  };

  nixpkgs.config.allowUnfree = true;

  # Run unpatched dynamic binaries (downloaded tools, LSPs installed by Mason, ...)
  programs.nix-ld.enable = true;

  # Run AppImages directly
  programs.appimage.enable = true;
}
