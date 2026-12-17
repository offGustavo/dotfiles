#!/bin/sh

# Green text on a yellow background
printf "\033[32;31mGreen on Yellow\033[3m\n"

for i in {0..255}; do
    printf "\e[38;5;%sm%3d \e[0m" "$i" "$i"
    if [ $(( (i + 1) % 16 )) -eq 0 ]; then echo; fi
done
 
