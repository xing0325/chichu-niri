# Only sourced by interactive Kitty shells. Keep Pure's Git and status logic.
set -g pure_color_primary f6f2e8
set -g pure_color_success ff671f
set -g pure_color_mute b6aaa0
set -g pure_color_info ffa064
set -g pure_symbol_prompt '❯'
set -g fish_color_command ff8a4c
set -g fish_color_param f6f2e8
set -g fish_color_autosuggestion 999088

function fish_greeting
    set -l art "$HOME/.config/kitty/choose-life.png"
    if test "$COLUMNS" -lt 55; or test "$LINES" -lt 18
        set_color -b ff570b 10100f --bold
        printf '  01   Choose Life.  '
        set_color normal
        printf '\n'
        return
    end
    if not kitten icat --stdin=no --transfer-mode=stream --align=left --fit=both "$art" 2>/dev/null
        set_color ff671f --bold
        printf '01   Trainspotting   /   Choose Life.\n'
        set_color normal
    end
    printf '\n'
    command fastfetch --config "$HOME/.config/kitty/credits.jsonc"
end
