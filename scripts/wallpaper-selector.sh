#!/usr/bin/env bash
# wallpaper-selector.sh — Rofi-based wallpaper picker.
# Lists wallpapers from ~/Pictures/wallpapers, lets user select one.

set -euo pipefail

WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -d "$WALLPAPER_DIR" ]]; then
    notify-send -u critical "Wallpaper Selector" "Directory not found: $WALLPAPER_DIR"
    exit 1
fi

# List wallpapers (filename only for display)
wallpapers=$(find "$WALLPAPER_DIR" -type f \( -name "*.jpg" -o -name "*.jpeg" -o -name "*.png" -o -name "*.webp" -o -name "*.gif" \) | sort)

if [[ -z "$wallpapers" ]]; then
    notify-send -u critical "Wallpaper Selector" "No wallpapers found"
    exit 1
fi

# Show paths relative to the wallpaper root so theme folders and duplicate
# filenames in separate collections remain unambiguous.
display_list=$(printf '%s\n' "$wallpapers" | while IFS= read -r f; do
    printf '%s\n' "${f#"$WALLPAPER_DIR"/}"
done)

# Add "Random" option at top
display_list=$(printf "🎲 Random\n%s" "$display_list")

selected=$(echo "$display_list" | "$HOME/.config/rofi/launch.sh" -dmenu \
    -i \
    -p "Wallpaper" \
    -theme "$HOME/.config/rofi/theme-selector.rasi"
)

[[ -z "$selected" ]] && exit 0

if [[ "$selected" == "🎲 Random" ]]; then
    "$SCRIPT_DIR/wallpaper.sh" random
else
    full_path="$WALLPAPER_DIR/$selected"
    if [[ -f "$full_path" ]]; then
        "$SCRIPT_DIR/wallpaper.sh" "$full_path"
    else
        notify-send -u critical "Wallpaper Selector" "File not found: $selected"
        exit 1
    fi
fi

notify-send "Wallpaper" "Applied: $selected"
