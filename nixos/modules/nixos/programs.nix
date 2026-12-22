# TODO: Rename this file to secure.nix?
{ ... }:
{
  programs = {
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
  };
}
