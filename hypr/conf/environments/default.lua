hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Let GTK choose native Wayland text input even if im-config set a module.
hl.env("GTK_IM_MODULE", "")
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")

local cursor_theme = "Bibata-Modern-Ice"
local home = os.getenv("HOME")
local data_home = os.getenv("XDG_DATA_HOME") or (home .. "/.local/share")
local user_icons = data_home .. "/icons"
local cursor_index = io.open(user_icons .. "/" .. cursor_theme .. "/index.theme", "r")
    or io.open("/usr/share/icons/" .. cursor_theme .. "/index.theme", "r")
if cursor_index then
    cursor_index:close()
    hl.env("XCURSOR_THEME", cursor_theme)
    local cursor_path = os.getenv("XCURSOR_PATH")
    if not cursor_path or cursor_path == "" then
        cursor_path = home .. "/.icons:/usr/local/share/icons:/usr/share/icons:/usr/share/pixmaps"
    end
    if not (":" .. cursor_path .. ":"):find(":" .. user_icons .. ":", 1, true) then
        cursor_path = user_icons .. ":" .. cursor_path
    end
    hl.env("XCURSOR_PATH", cursor_path)
end
hl.env("XCURSOR_SIZE", "24")
