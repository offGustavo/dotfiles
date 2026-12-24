#!/usr/bin/env bash

# Open in a floating terminal when started outside one (keybind, bar click)
[[ -t 0 && -t 1 ]] || exec fzf-menu --run "$0" "$@"

chosen=$(echo -e "Ativar Externo Direita\nAtivar Externo Acima\nDesativar Externo\nAtivar Interno\nDesativar Interno\nEspelhar\nApenas Externo\nApenas Interno" | fzf --no-preview --prompt "Escolha uma opção: ")

case "$chosen" in
"Ativar Externo Direita")
  xrandr --output HDMI-1-0 --mode 1920x1080 --preferred --right-of eDP-1
  ;;
"Ativar Externo Acima")
  xrandr --output HDMI-1-0 --mode 1920x1080 --preferred --above eDP-1
  ;;
"Desativar Externo")
  xrandr --output HDMI-1-0 --off
  ;;
"Desativar Interno")
  xrandr --output eDP-1 --off
  ;;
"Ativar Interno")
  xrandr --output eDP-1 --mode 1920x1080 --left-of HDMI-1-0
  ;;
"Espelhar")
  xrandr --output HDMI-1-0 --same-as eDP-1
  ;;
"Apenas Externo")
  xrandr --output eDP-1 --off --output HDMI-1-0 --mode 1920x1080
  ;;
"Apenas Interno")
  xrandr --output HDMI-1-0 --off --output eDP-1 --mode 1920x1080
  ;;
*)
  echo "Opção inválida"
  ;;
esac
