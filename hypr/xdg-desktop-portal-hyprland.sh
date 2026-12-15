#!/usr/bin/env bash
set -e

activation_vars=(WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_DATA_DIRS)
for name in XCURSOR_THEME XCURSOR_SIZE XCURSOR_PATH; do
    if [[ -v $name ]]; then
        activation_vars+=("$name")
    fi
done
dbus-update-activation-environment --systemd "${activation_vars[@]}"
systemctl --user start xdg-desktop-portal-hyprland.service
systemctl --user restart xdg-desktop-portal.service
