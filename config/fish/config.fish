source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

alias agyy 'agy --dangerously-skip-permissions'


# Kitty-only poster and prompt
if status is-interactive; and test "$TERM" = xterm-kitty; and set -q KITTY_WINDOW_ID
    source "$HOME/.config/kitty/choose-life.fish"
end
