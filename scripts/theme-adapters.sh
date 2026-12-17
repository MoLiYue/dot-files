#!/usr/bin/env bash
# Maintain same-directory theme adapters for symlinked application configs.

set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
THEME_LINK="$CONFIG_HOME/theme-current"
DEFAULT_THEME="$CONFIG_HOME/themes/catppuccin-mocha/apps"
STATE_FILE="$CONFIG_HOME/current-theme"

theme_is_complete() {
    local theme_dir="$1" required
    local -a required_files=(
        waybar.css rofi.rasi kitty.conf tmux.conf nvim.lua swaync.css hyprland.lua
        fcitx5/theme.conf fcitx5/panel.svg fcitx5/highlight.svg
        fcitx5/prev.svg fcitx5/next.svg fcitx5/arrow.svg fcitx5/radio.svg
        fcitx5/tray.conf
    )
    for required in "${required_files[@]}"; do
        [[ -s "$theme_dir/$required" ]] || return 1
    done
}

activate_default_theme() {
    if ! theme_is_complete "$DEFAULT_THEME"; then
        printf 'Default theme is incomplete: %s\n' "$DEFAULT_THEME" >&2
        return 1
    fi

    local theme_tmp="${THEME_LINK}.tmp.$$"
    local state_tmp="${STATE_FILE}.tmp.$$"
    rm -f -- "$theme_tmp"
    ln -s -- "$DEFAULT_THEME" "$theme_tmp"
    if ! mv -fT -- "$theme_tmp" "$THEME_LINK"; then
        rm -f -- "$theme_tmp"
        return 1
    fi

    printf '%s\n' catppuccin-mocha > "$state_tmp"
    mv -fT -- "$state_tmp" "$STATE_FILE"
}

link_adapter() {
    local source="$1" destination="$2" adapter_tmp
    mkdir -p "$(dirname "$destination")"

    if [[ -e "$destination" && ! -L "$destination" ]]; then
        printf 'Refusing to replace non-symlink theme adapter: %s\n' "$destination" >&2
        return 1
    fi

    if [[ -L "$destination" && "$(readlink "$destination")" == "$source" ]]; then
        return
    fi

    adapter_tmp="${destination}.tmp.$$"
    rm -f -- "$adapter_tmp"
    ln -s -- "$source" "$adapter_tmp"
    if ! mv -fT -- "$adapter_tmp" "$destination"; then
        rm -f -- "$adapter_tmp"
        return 1
    fi
}

if ! theme_is_complete "$THEME_LINK"; then
    activate_default_theme
fi

active_dir="$(readlink -f -- "$THEME_LINK")"
if ! theme_is_complete "$active_dir"; then
    printf 'Active theme could not be resolved: %s\n' "$THEME_LINK" >&2
    exit 1
fi

# Resolve the active directory before linking. The adapters remain usable even
# if theme-current is later missing, and none of their targets contain `..`.
set_fcitx5_option() {
    local key="$1" value="$2" config_file="$3"
    if grep -Eq "^[[:space:]]*${key}[[:space:]]*=" "$config_file"; then
        sed --follow-symlinks -i -E \
            "s|^[[:space:]]*${key}[[:space:]]*=.*$|${key}=${value}|" "$config_file"
    else
        printf '%s=%s\n' "$key" "$value" >> "$config_file"
    fi
}

configure_fcitx5() {
    local active_dir="$1"
    local config_file="$CONFIG_HOME/fcitx5/conf/classicui.conf"
    local tray_file="$active_dir/fcitx5/tray.conf"
    local tray_text_color="" tray_outline_color="" key value

    while IFS='=' read -r key value; do
        case "$key" in
            TrayTextColor) tray_text_color="$value" ;;
            TrayOutlineColor) tray_outline_color="$value" ;;
        esac
    done < "$tray_file"

    if [[ ! "$tray_text_color" =~ ^#[[:xdigit:]]{6}([[:xdigit:]]{2})?$ ]] ||
        [[ ! "$tray_outline_color" =~ ^#[[:xdigit:]]{6}([[:xdigit:]]{2})?$ ]]; then
        printf 'Invalid Fcitx tray colors: %s\n' "$tray_file" >&2
        return 1
    fi

    mkdir -p "$(dirname "$config_file")"
    touch "$config_file"
    set_fcitx5_option Theme mlyue "$config_file"
    # Keep the optional dark-mode selector on the same synchronized theme, but
    # do not add newer settings to older Fcitx configurations unnecessarily.
    if grep -Eq '^[[:space:]]*ThemeDark[[:space:]]*=' "$config_file"; then
        set_fcitx5_option ThemeDark mlyue "$config_file"
    fi
    set_fcitx5_option TrayTextColor "$tray_text_color" "$config_file"
    set_fcitx5_option TrayOutlineColor "$tray_outline_color" "$config_file"
}

link_adapter "$active_dir/waybar.css" "$CONFIG_HOME/waybar/colors.css"
link_adapter "$active_dir/rofi.rasi" "$CONFIG_HOME/rofi/colors.rasi"
link_adapter "$active_dir/kitty.conf" "$CONFIG_HOME/kitty/colors.conf"
link_adapter "$active_dir/tmux.conf" "$CONFIG_HOME/tmux/colors.conf"
link_adapter "$active_dir/nvim.lua" "$CONFIG_HOME/nvim/lua/themes/current.lua"
link_adapter "$active_dir/swaync.css" "$CONFIG_HOME/swaync/colors.css"
link_adapter "$active_dir/fcitx5" "$DATA_HOME/fcitx5/themes/mlyue"
configure_fcitx5 "$active_dir"
