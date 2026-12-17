#!/usr/bin/env bash
# Set a wallpaper and optionally activate a Matugen-generated color theme.

set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}/mlyue-theme"
WALLPAPER_THEME="$CACHE_HOME/wallpaper"
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}"
WALLPAPER_STATE="$CONFIG_HOME/current-wallpaper"
THEME_STATE="$CONFIG_HOME/current-theme"
THEME_LINK="$CONFIG_HOME/theme-current"
THEME_DIR="${THEME_DIR:-$CONFIG_HOME/themes}"
MATUGEN_MODE="${MATUGEN_MODE:-dark}"
MATUGEN_SOURCE_COLOR_INDEX="${MATUGEN_SOURCE_COLOR_INDEX:-0}"
GENERATE_THEME=true
QUIET=false

activate_theme_dir() {
    local required
    local -a required_files=(
        waybar.css rofi.rasi kitty.conf tmux.conf nvim.lua swaync.css hyprland.lua
        fcitx5/theme.conf fcitx5/panel.svg fcitx5/highlight.svg
        fcitx5/prev.svg fcitx5/next.svg fcitx5/arrow.svg fcitx5/radio.svg
        fcitx5/tray.conf
    )
    for required in "${required_files[@]}"; do
        [[ -s "$WALLPAPER_THEME/$required" ]] || {
            echo "Matugen output missing: $WALLPAPER_THEME/$required" >&2
            return 1
        }
    done

    local link_tmp="${THEME_LINK}.tmp.$$"
    rm -f -- "$link_tmp"
    ln -s -- "$WALLPAPER_THEME" "$link_tmp"
    mv -fT -- "$link_tmp" "$THEME_LINK"
}

reload_apps() {
    # Nix wrappers can rename long-running processes (for example .waybar-wrapped).
    killall -SIGUSR2 waybar 2>/dev/null || true
    killall -SIGUSR2 .waybar-wrapped 2>/dev/null || true
    pkill -USR1 kitty 2>/dev/null || true
    timeout 2s swaync-client --reload-css 2>/dev/null || true
    if command -v fcitx5-remote >/dev/null 2>&1; then
        timeout 2s fcitx5-remote -r >/dev/null 2>&1 || true
    fi
    "$CONFIG_HOME/scripts/reload-terminal-themes.sh" || true
}

reload_hyprland() {
    hyprctl eval "local c = dofile([=[$THEME_LINK/hyprland.lua]=]); hl.config({ general = { col = { active_border = { colors = c.active_border }, inactive_border = c.inactive_border } } })" \
        2>/dev/null || true
}

theme_for_wallpaper() {
    local img="$1" relative theme_name
    case "$img" in
        "$WALLPAPER_DIR"/*) ;;
        *) return 0 ;;
    esac

    relative="${img#"$WALLPAPER_DIR"/}"
    [[ "$relative" == */* ]] || return 0
    theme_name="${relative%%/*}"
    if [[ -f "$THEME_DIR/$theme_name/colors.sh" ]]; then
        printf '%s\n' "$theme_name"
    fi
}

choose_wallpaper() {
    local requested="${1:-}"
    if [[ -n "$requested" && "$requested" != "random" ]]; then
        [[ -f "$requested" ]] || { echo "Wallpaper not found: $requested" >&2; return 1; }
        printf '%s\n' "$requested"
        return
    fi

    if [[ -z "$requested" && -f "$WALLPAPER_STATE" ]]; then
        local saved
        saved="$(<"$WALLPAPER_STATE")"
        if [[ -f "$saved" ]]; then
            printf '%s\n' "$saved"
            return
        fi
    fi

    [[ -d "$WALLPAPER_DIR" ]] || return 1
    local -a candidates=()
    mapfile -t candidates < <(
        find "$WALLPAPER_DIR" -type f \
            \( -name '*.jpg' -o -name '*.jpeg' -o -name '*.png' -o -name '*.webp' -o -name '*.gif' \)
    )
    ((${#candidates[@]} > 0)) || return 1

    # Avoid selecting the current image twice in a row when alternatives exist.
    if [[ "$requested" == random && -f "$WALLPAPER_STATE" && ${#candidates[@]} -gt 1 ]]; then
        local saved candidate
        local -a alternatives=()
        saved="$(<"$WALLPAPER_STATE")"
        for candidate in "${candidates[@]}"; do
            [[ "$candidate" == "$saved" ]] || alternatives+=("$candidate")
        done
        candidates=("${alternatives[@]}")
    fi

    printf '%s\n' "${candidates[@]}" | shuf -n 1
}

set_wallpaper() {
    local img="$1"
    # Process names may be rewritten by Nix wrappers, so query the socket instead.
    if ! awww query >/dev/null 2>&1; then
        awww-daemon &
        sleep 0.5
    fi

    awww img "$img" \
        --transition-type grow \
        --transition-duration 4 \
        --transition-fps 120 \
        --transition-step 40 \
        --transition-bezier 0.4,0,0.1,1
    printf '%s\n' "$img" > "$WALLPAPER_STATE"
}

apply_wallpaper_theme() {
    local img="$1"
    mkdir -p "$WALLPAPER_THEME"

    if ! matugen image "$img" --mode "$MATUGEN_MODE" \
        --config "$CONFIG_HOME/matugen/config.toml" \
        --source-color-index "$MATUGEN_SOURCE_COLOR_INDEX"; then
        notify-send -u critical "Theme Error" "Matugen could not generate wallpaper colors" 2>/dev/null || true
        return 1
    fi

    activate_theme_dir
    "$CONFIG_HOME/scripts/theme-adapters.sh"
    printf '%s\n' wallpaper > "$THEME_STATE"

    reload_hyprland
    reload_apps
}

case "${1:-}" in
    --restore)
        GENERATE_THEME=false
        QUIET=true
        shift
        ;;
    --set-only)
        GENERATE_THEME=false
        QUIET=true
        shift
        ;;
    --quiet)
        QUIET=true
        shift
        ;;
esac

requested="${1:-}"
img="$(choose_wallpaper "$requested")" || {
    [[ -z "$requested" ]] && exit 0
    exit 1
}

set_wallpaper "$img"
if [[ "$GENERATE_THEME" == true ]]; then
    theme_name="$(theme_for_wallpaper "$img")"
    if [[ -n "$theme_name" ]]; then
        current_theme=""
        if [[ -s "$THEME_STATE" ]]; then
            current_theme="$(<"$THEME_STATE")"
        fi
        if [[ "$current_theme" != "$theme_name" ]]; then
            "$CONFIG_HOME/scripts/apply-theme.sh" --restore --no-wallpaper "$theme_name"
        fi
        if [[ "$QUIET" == false ]]; then
            notify-send "Wallpaper" "Using $theme_name colors for $(basename "$img")" 2>/dev/null || true
        fi
    else
        apply_wallpaper_theme "$img"
        if [[ "$QUIET" == false ]]; then
            notify-send "Theme Applied" "Generated colors from $(basename "$img")" 2>/dev/null || true
        fi
    fi
fi
