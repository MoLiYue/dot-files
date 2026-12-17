#!/usr/bin/env bash
set -euo pipefail

data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
status=0
families=(
    'FiraCode Nerd Font'
    'FiraCode Nerd Font Mono'
    'JetBrains Mono'
    'JetBrainsMono Nerd Font'
    'LXGW WenKai Mono'
    'Maple Mono NF CN'
    'Symbols Nerd Font'
    'FontAwesome'
    'Noto Sans'
)

for family in "${families[@]}"; do
    matched="$(fc-match -f '%{family}' "$family")"
    if [[ ",$matched," == *",$family,"* ]]; then
        printf 'OK  %s\n' "$family"
    else
        printf 'Missing font %s (Fontconfig matched %s)\n' "$family" "$matched" >&2
        status=1
    fi
done

for theme in Papirus Papirus-Dark; do
    index="$data_dir/icons/$theme/index.theme"
    if [[ -r "$index" ]]; then
        printf 'OK  %s\n' "$index"
    else
        printf 'Missing icon theme: %s\n' "$index" >&2
        status=1
    fi
done

exit "$status"
