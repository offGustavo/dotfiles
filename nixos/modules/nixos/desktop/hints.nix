# Hints: keyboard-driven GUI navigation (https://github.com/AlfredoSequeida/hints)
{ inputs, user, ... }:
{
  imports = [ inputs.hints.nixosModules.default ];

  services.hints = {
    enable = true;
    users = [ user ]; # uinput group, to synthesise clicks
  };
}
