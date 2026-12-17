hl.window_rule({
    match = { class = "^kitty$" },
    opacity = "0.96 0.96",
    workspace = "1",
})

hl.window_rule({
    match = { class = "^waybar-tool$" },
    float = true,
    -- Kitty 0.51+ may restore a remembered maximized state on startup.
    fullscreen_state = "0 0",
    size = { 720, 480 },
    move = { "monitor_w - window_w - 16", 56 },
})

hl.window_rule({
    match = { class = "^waybar-network$" },
    float = true,
    fullscreen_state = "0 0",
    size = { 1000, 640 },
    move = { "monitor_w - window_w - 16", 56 },
})

hl.window_rule({
    match = { class = "(?i)^(satty|com[.]gabm[.]satty)$" },
    float = true,
    center = true,
})

hl.window_rule({
    match = { class = "^pot$", initial_title = "^(Translate|Translator|OCR|Screenshot Translate)$" },
    float = true,
    center = true,
    size = { 560, 420 },
})

hl.window_rule({
    match = { class = "(?i)^(com[.]pylogmon[.])?manggo$" },
    float = true,
    center = true,
})

hl.window_rule({
    match = {
        class = "^xdg-desktop-portal-(gnome|gtk|kde)$",
        initial_title = "(?i)^(file upload|upload files?|open( files?)?|(choose|select) files?( to upload)?|文件上传|上传文件|打开(文件)?|选择(要上传的)?文件)$",
    },
    float = true,
    center = true,
})

hl.window_rule({
    match = { class = "^(firefox|firefox_firefox|zen|zen-browser)$" },
    workspace = "2",
})

hl.window_rule({
    match = { class = "fcitx" },
    pseudo = true,
})

hl.window_rule({
    match = { title = ".*feh.*" },
    workspace = "10",
})

hl.window_rule({
    match = {
        class = "^(org[.]telegram[.]desktop|telegram-desktop|TelegramDesktop|telegramdesktop|QQ|qq)$",
    },
    workspace = "3",
})

hl.window_rule({
    match = { class = "(?i)^(wxwork([.]exe)?|wecom|com[.]qq[.]weixin[.]work[.]deepin)$" },
    workspace = "3",
    no_shadow = true,
})

local wecom_class = "com.qq.weixin.work.deepin"
local wecom_hidden_window_tag = "wecom-hidden-window"

hl.window_rule({
    match = { tag = wecom_hidden_window_tag },
    opacity = "0 override 0 override 0 override",
    no_focus = true,
    no_blur = true,
    no_shadow = true,
    border_size = 0,
})

local function hide_wecom_auxiliary_window(window)
    if window.class ~= wecom_class or not window.xwayland or not window.floating
        or window.title ~= "" or window.initial_title ~= "" then
        return
    end

    local size = window.size
    local hide = hl.dsp.window.tag({ tag = "+" .. wecom_hidden_window_tag, window = window })
    -- Wine's standalone tray window has a fixed size of 160×20 at scale 1.
    if size.x == 160 and size.y == 20 then
        hl.dispatch(hide)
        return
    end

    for _, main in ipairs(hl.get_windows({ class = wecom_class })) do
        if main.pid == window.pid and (main.initial_title == "企业微信" or main.initial_title == "WeCom") then
            local main_size = main.size
            local is_title_bar = size.y == 28 and size.x == main_size.x
            -- The main window and login window use 18 px and 36 px shadow margins respectively.
            local inset = (size.x - main_size.x) / 2
            local is_shadow = (inset == 18 or inset == 36) and size.y == main_size.y + 2 * inset
            if is_title_bar or is_shadow then
                hl.dispatch(hide)
                return
            end
        end
    end
end

local function hide_wecom_auxiliary_windows()
    for _, window in ipairs(hl.get_windows({ class = wecom_class })) do
        hide_wecom_auxiliary_window(window)
    end
end

hl.on("window.open", function(window)
    if window.class == wecom_class then
        hide_wecom_auxiliary_window(window)
        -- Wine can finish positioning the shadow and title bar after mapping them.
        hl.timer(hide_wecom_auxiliary_windows, { timeout = 200, type = "oneshot" })
    end
end)
hl.on("config.reloaded", hide_wecom_auxiliary_windows)

hl.window_rule({
    match = { class = "^(code|Code|code-url-handler|com[.]microsoft[.]VSCode)$" },
    workspace = "4",
})

hl.window_rule({
    match = { class = "(?i)^(org[.]remmina[.]remmina|remmina)$" },
    workspace = "5",
})

hl.window_rule({
    match = { class = "(?i)^sunlogin(client)?$" },
    float = true,
    center = true,
})

hl.window_rule({
    match = { class = "(?i)^(org[.]pwmt[.]zathura|zathura|sioyek)$" },
    workspace = "6",
})

hl.window_rule({
    match = { class = "^com[.]_0xtangerine[.]yesplaymusic$" },
    workspace = "6",
})

hl.window_rule({
    match = { class = "^(steam|steam_app_[0-9]+)$" },
    workspace = "6",
})

hl.window_rule({
    match = { class = "^VirtualBox Manager$" },
    workspace = "7",
})

hl.window_rule({
    match = { class = "(?i)^rustdesk$" },
    workspace = "9",
})
