# source /usr/share/cachyos-fish-config/cachyos-config.fish

# Keybinds
# set --global fish_key_bindings fish_vi_key_bindings
#  if status is-interactive
# bind -M default \ca beginning-of-line
# bind -M insert \ca beginning-of-line
# bind -M default \ce end-of-line
# bind -M insert \ce end-of-line
# bind -M default \cb backward-char
# bind -M insert \cb backward-char
# bind -M default \cf forward-char
# bind -M insert \cf forward-char
# bind -M default \cq backward-bigword
# bind -M insert \cq backward-bigword
# bind -M default \cw forward-bigword
# bind -M insert \cw forward-bigword
# bind -M default \cz complete-and-search
# bind -M insert \cz complete-and-search
# end

# Zoxide
zoxide init fish | source

bind -a alt-G lazygit
function zoxide_cd
    # set -l use_fuzzel 0
    #
    # if string match -qi "*Hyprland*" "$XDG_CURRENT_DESKTOP"
    #     set use_fuzzel 1
    # end
    #
    # if test $use_fuzzel -eq 1
    # set -l dir (zoxide query -l -s | rofi -dmenu | awk "{print \$2}")
    # else
    set -l dir (zoxide query -l | fzf --preview 'eza --icons -la {}')
    # end

    if test -n "$dir"
        commandline "cd '$dir'"
        commandline -f execute
    end
end

bind -a alt-Z zoxide_cd

bind -a alt-G lazygit

bind -a alt-o fzf-nvim.sh

function yazi_cd
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    command yazi $argv --cwd-file="$tmp"
    if read -z cwd <"$tmp"; and [ "$cwd" != "$PWD" ]; and test -d "$cwd"
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

bind -a alt-Y yazi_cd

# Nvim
set -gx EDITOR nvim

# Man pages.
set -gx MANPAGER 'nvim +Man!'

# Edit File with Sudo
alias svim='sudoedit'

# alias vim=nvim
# alias vi=nvim

# Genga
alias gengar="pokeget --hide-name gengar | fastfetch --file-raw - -c ~/.config/fastfetch/gengar.jsonc"
alias glalie="pokeget --hide-name glalie | fastfetch --file-raw - -c ~/.config/fastfetch/gengar.jsonc"

# overwrite greeting
function fish_greeting
    # gengar
end

# Keyboard
# cat /proc/bus/input/devices | rg --context 10 "Translated"
alias kboff="sudo echo 1 | sudo tee /sys/class/input/event0/device/inhibited"
alias kbon="sudo echo 0 | sudo tee /sys/class/input/event0/device/inhibited"

#### CachyOs Aliases

# Cleanup orphaned packages
alias cleanup='sudo pacman -Rns (pacman -Qtdq)'

# Get the error messages from journalctl
alias jctl="journalctl -p 3 -xb"

# Get fastest mirrors
alias mirror="sudo cachyos-rate-mirrors"

alias tarnow='tar -acf '
alias untar='tar -zxvf '

# ## Useful aliases
# # Replace ls with lsd
# alias ls='lsd -al --color=always --group-directories-first --hyperlink=always' # preferred listing
# alias la='lsd -a  --color=always --group-directories-first --hyperlink=always' # all files and dirs
# alias ll='lsd -l  --color=always --group-directories-first --hyperlink=always' # long format
# alias lt='lsd --tree --color=always --group-directories-first --hyperlink=always'
# alias l.="lsd -a | grep -e '^\.'" # show only dotfiles

# ## Useful aliases
# # Replace ls with eza
alias ls='eza -al --color=always --group-directories-first --icons=always --hyperlink' # preferred listing
alias la='eza -a  --color=always --group-directories-first --icons=always --hyperlink' # all files and dirs
alias ll='eza -l  --color=always --group-directories-first --icons=always --hyperlink' # long format
alias lt='eza -aT --color=always --group-directories-first --icons=always --hyperlink' # tree listing
alias lc='eza --code --color=always --group-directories-first --icons=always --hyperlink' # tree listing
alias l.="eza -a | grep -e '^\.'" # show only dotfiles

# # Dotfiles
# alias dot='cd $HOME/dotfiles/'
# abbr --add dot 'GIT_DIR=$HOME/.dotfiles GIT_WORK_TREE=$HOME git'
# abbr --add dotui 'GIT_DIR=$HOME/.dotfiles GIT_WORK_TREE=$HOME lazygit'
# abbr --add doted 'GIT_DIR=$HOME/.dotfiles GIT_WORK_TREE=$HOME nvim'
# abbr --add dothide 'GIT_DIR=$HOME/.dotfiles GIT_WORK_TREE=$HOME git config --local status.showUntrackedFiles no'

alias emacs='emacs -nw'
abbr --add zed 'zeditor'

alias :e.='nvim .'
alias :e="emacsclient -t -a ''"
set -x EDITOR "emacsclient -t -a ''"
set -x VISUAL "emacsclient -c -a ''"
alias e="emacsclient -t -nw -a ''"

# Change go PATH
set -x GOPATH "$HOME/.go"
set -x GOBIN "$GOPATH/bin"

# Append common directories for executable files to $PATH
fish_add_path ~/.local/bin ~/.cargo/bin ~/Applications/depot_tools $HOME/.go/bin $HOME/.nix-profile/bin /home/gustavo/.local/share/bob/nvim-bin/

function fish_prompt --description 'Write out the prompt'
    # Salva o último comando executado (por sessão)
    set -gx NVIM_LAST_CMD (history --max=1)

    set -l last_status $status
    set -l normal (set_color normal)
    set -l status_color (set_color brgreen)
    set -l cwd_color (set_color $fish_color_cwd)
    set -l vcs_color (set_color brpurple)
    set -l prompt_status ""

    # Since we display the prompt on a new line allow the directory names to be longer.
    set -q fish_prompt_pwd_dir_length
    or set -lx fish_prompt_pwd_dir_length 0

    # Color the prompt differently when we're root
    set -l suffix '❯'
    if functions -q fish_is_root_user; and fish_is_root_user
        if set -q fish_color_cwd_root
            set cwd_color (set_color $fish_color_cwd_root)
        end
        set suffix '#'
    end

    # Color the prompt in red on error
    if test $last_status -ne 0
        set status_color (set_color $fish_color_error)
        set prompt_status $status_color "[" $last_status "]" $normal
    end

    echo -s (prompt_login) ' ' $cwd_color (prompt_pwd) $vcs_color (fish_vcs_prompt) $normal ' ' $prompt_status
    echo -n -s $status_color $suffix ' ' $normal
end

# Ripgrep
export RIPGREP_CONFIG_PATH="$HOME/.rgrc"

export FZF_DEFAULT_OPTS="
  --ansi
  --multi
  --layout=default
  --height=45%
  --min-height=15
  --margin=0
  --info=inline-right
  --color=base16
  --border=none
  --input-border=none
  --list-border=none
  --preview-border=left
  --preview 'bat --color=always --style=numbers --line-range=:300 {}'
  --preview-window 'right,55%,hidden'
  --bind alt-a:toggle-all
  --bind alt-o:toggle-preview
  --bind ctrl-d:preview-half-page-down
  --bind ctrl-u:preview-half-page-up
"

fzf --fish | source

function start-kanata
    if tmux has-session -t kanata 2>/dev/null
        tmux attach -t kanata
    else
        tmux new-session -s kanata -c "$HOME/.config/kanata"
        tmux send-keys -t kanata "kanata -c $HOME/.config/kanata/kanata.kbd" C-m
    end
end
