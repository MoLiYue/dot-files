hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
    hl.exec_cmd("udiskie --config ~/.config/udiskie/config.yml --menu-update-workaround")
    hl.exec_cmd("systemctl --user start mpd.service")
    hl.exec_cmd("~/.config/scripts/desktop-ui.sh")
    hl.exec_cmd([[
        if [ -x "$HOME/.local/share/hypr-fcitx5/bin/fcitx5" ]; then
            exec "$HOME/.local/share/hypr-fcitx5/bin/fcitx5" -d --replace
        fi
        exec fcitx5 -d --replace
    ]])
    hl.exec_cmd("~/.config/hypr/xdg-desktop-portal-hyprland.sh")
end)
