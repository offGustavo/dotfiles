{ ... }:
let
  ptBR = "pt_BR.UTF-8";
in
{
  time.timeZone = "America/Sao_Paulo";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = ptBR;
    LC_IDENTIFICATION = ptBR;
    LC_MEASUREMENT = ptBR;
    LC_MONETARY = ptBR;
    LC_NAME = ptBR;
    LC_NUMERIC = ptBR;
    LC_PAPER = ptBR;
    LC_TELEPHONE = ptBR;
    LC_TIME = ptBR;
  };

  console.keyMap = "us-acentos";
  services.xserver.xkb = {
    layout = "us";
    variant = "intl";
  };
}
