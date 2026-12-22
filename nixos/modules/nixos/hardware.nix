{ pkgs, ... }:
{
  hardware.graphics.enable = true;

  # QMK / VIA keyboards
  hardware.keyboard.qmk.enable = true;
  services.udev.packages = [ pkgs.via ];
  environment.systemPackages = with pkgs; [
    qmk
    via
  ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true; # show battery charge of connected devices
        FastConnectable = true; # faster connections, more power usage
      };
      Policy.AutoEnable = true; # enable controllers as soon as they are found
    };
  };

  services.printing.enable = true;
}
