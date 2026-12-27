-- Core configuration, autostart and environment

local function try(f)
    local ok, err = pcall(f)
    if not ok then
        local h = io.open((os.getenv("HOME") or "") .. "/.cache/hypr-lua-errors.log", "a")
        if h then h:write(tostring(err) .. "\n"); h:close() end
    end
end

local hud_tokens = {
    palette = {
        background    = "rgba(161616ff)",
        surface_high  = "rgba(2a2a2aff)",
        neutral       = "rgba(c6c6c6ff)",
        text          = "rgba(dde1e6ff)",
        muted         = "rgba(6f6f6fff)",
        cyan          = "rgba(08bdbaff)",
        violet        = "rgba(be95ffff)",
        pink          = "rgba(ee5396ff)",
        blue          = "rgba(82cfffff)",
        white         = "rgba(ffffffff)",
        dim           = "rgba(8d8d8dff)",
        text_high     = "rgba(f2f4f8ff)",
        black         = "rgba(000000ff)",
    },
    borders = {
        active_border   = "rgba(be95ffff)",
        active_gradient = { colors = { "rgba(08bdbaff)", "rgba(be95ffff)" }, angle = 45 },
        inactive_border = "rgba(6f6f6faa)",
    },
    shadow = {
        enabled      = true,
        range        = 4,
        render_power = 2,
        color        = 0xee161616,
    },
    blur = {
        enabled   = true,
        size      = 3,
        passes    = 2,
        vibrancy  = 0.1696,
        noise     = 0.02,
        contrast  = 1.0,
    },
    focus = {
        inactive_opacity = 1.0,
        dim_inactive     = false,
        dim_strength     = 0.0,
    },
    gaps = {
        ["in"]  = 6,
        ["out"] = 12,
    },
    radii = { 8, 12, 16 },
    motion = {
        durations = {
            fast   = 1.2,
            normal = 1.6,
            slow   = 2.2,
        },
        curves = {
            expressive = { {0.38, 1.21}, {0.22, 1.0} },
            standard   = { {0.25, 1.0},  {0.5, 1.0}  },
            spring     = { {0.34, 1.56}, {0.64, 1.0} },
        },
    },
    dock = {
        width          = 54,
        exclusive_zone = 54,
        radius         = 16,
    },
}

local function with_alpha(rgba_str, alpha)
    return rgba_str:sub(1, -4) .. alpha .. ")"
end

try(function()
    local tokens_path = (os.getenv("HOME") or "") .. "/.config/hypr/hud-tokens.lua"
    local ok, loaded = pcall(dofile, tokens_path)
    if ok and type(loaded) == "table" then
        hud_tokens = loaded
    else
        local h = io.open((os.getenv("HOME") or "") .. "/.cache/hypr-lua-errors.log", "a")
        if h then h:write("hud-tokens.lua load failed: " .. tostring(loaded) .. "\n"); h:close() end
    end
end)

try(function()
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
end)
try(function()
    hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto", scale = 1 })
end)
try(function()
    hl.monitor({ output = "DP-1", mode = "preferred", position = "auto", scale = 1 })
end)
try(function()
    hl.monitor({ output = "DP-2", mode = "preferred", position = "auto", scale = 1 })
end)
try(function()
    hl.on("monitor.added", function()
        hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
    end)
end)

local home = os.getenv("HOME") or ""

local terminal    = "alacritty"
local fileManager = "dolphin"
local menu        = home .. "/.local/bin/dmenu"
local mod         = "SUPER"
local qs          = home .. "/.local/bin/qs"
local ipc         = qs .. " -c inkit ipc call "

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE >/dev/null 2>&1; systemctl --user reset-failed quickshell.service >/dev/null 2>&1; systemctl --user start quickshell.service")
    hl.exec_cmd("bash -c 'pgrep -f \"[w]l-paste --type text --watch cliphist store\" >/dev/null || setsid wl-paste --type text --watch cliphist store >/dev/null 2>&1 &'")
    hl.exec_cmd("bash -c 'pgrep -f \"[w]l-paste --type image --watch cliphist store\" >/dev/null || setsid wl-paste --type image --watch cliphist store >/dev/null 2>&1 &'")
    hl.exec_cmd("bash -c 'pgrep -f \"[i]nk-cursor-warp\" >/dev/null || setsid " .. home .. "/.local/bin/ink-cursor-warp >/dev/null 2>&1 &'")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets,pkcs11,ssh")
    hl.exec_cmd(home .. "/.local/bin/ink-power-profile restore")
    hl.exec_cmd(home .. "/.local/bin/proton-user-watchdog")
    -- Privacy by default on boot: BT + camera + mic start disabled;
    -- the user re-enables them manually (dock buttons / QS toggles).
    hl.exec_cmd("bluetoothctl power off")
    hl.exec_cmd("bash -c 'for i in $(seq 60); do " .. home .. "/.local/bin/noctalia-camera-toggle off >/dev/null 2>&1 && break; sleep 0.5; done'")
    hl.exec_cmd("bash -c 'for i in $(seq 10); do wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1 2>/dev/null && break; sleep 0.5; done'")
end)

hl.env("PATH", home .. "/.local/bin:/usr/local/bin:" .. (os.getenv("PATH") or "/usr/bin:/bin"))
hl.env("XCURSOR_THEME", "Qogir-Dark")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Qogir-Dark")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("TERMINAL", "alacritty")


-- Appearance, animations and keybindings
try(function()
    hl.config({
        general = {
            gaps_in          = hud_tokens.gaps["in"],
            gaps_out         = hud_tokens.gaps["out"],
            border_size      = 1,
            col              = {
                active_border   = "rgba(9edddbe0)",
                inactive_border = "rgba(7491ab55)",
            },
            resize_on_border = true,
            extend_border_grab_area = 8,
            hover_icon_on_border = true,
            resize_corner = 0, -- use the corner nearest the pointer
            allow_tearing    = false,
            layout           = "dwindle",
        },
    })
end)

try(function()
    hl.config({
        render = {
            direct_scanout = 0,
        },
    })
end)

try(function()
    hl.config({
        decoration = {
            rounding         = hud_tokens.radii[3] or 16,
            rounding_power   = 2,
            active_opacity   = 1.0,
            inactive_opacity = hud_tokens.focus.inactive_opacity,
            dim_inactive     = hud_tokens.focus.dim_inactive,
            dim_strength     = hud_tokens.focus.dim_strength,
            shadow           = hud_tokens.shadow,
            blur             = hud_tokens.blur,
        },
    })
end)

try(function() hl.config({ animations = { enabled = true } }) end)

try(function()
    hl.curve("expressive",     { type = "bezier", points = hud_tokens.motion.curves.expressive })
    hl.curve("standard",      { type = "bezier", points = hud_tokens.motion.curves.standard })
    hl.curve("spring",        { type = "bezier", points = hud_tokens.motion.curves.spring })
    hl.curve("easeOutQuart",   { type = "bezier", points = hud_tokens.motion.curves.standard })
    hl.curve("easeOutQuint",   { type = "bezier", points = hud_tokens.motion.curves.standard })
    hl.curve("easeInOutCubic", { type = "bezier", points = hud_tokens.motion.curves.standard })
    hl.curve("quick",          { type = "bezier", points = hud_tokens.motion.curves.standard })

    hl.curve("inkGlide", { type = "bezier", points = {{0.16, 1.0}, {0.30, 1.0}} })
    hl.animation({ leaf = "global",           enabled = true,  speed = 3,   bezier = "inkGlide" })
    hl.animation({ leaf = "borderangle",      enabled = false, speed = 1,   bezier = "linear" })
    function inkWindowMotion(factor)
        hl.animation({ leaf = "border",      enabled = true, speed = 3 * factor,   bezier = "easeOutQuart" })
        hl.animation({ leaf = "windows",     enabled = true, speed = 2.6 * factor, bezier = "inkGlide" })
        hl.animation({ leaf = "windowsIn",   enabled = true, speed = 2.6 * factor, bezier = "inkGlide", style = "popin 94%" })
        hl.animation({ leaf = "windowsOut",  enabled = true, speed = 1.4 * factor, bezier = "easeOutQuart", style = "popin 96%" })
        hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.6 * factor, bezier = "inkGlide" })
    end
    inkWindowMotion(1)
    hl.animation({ leaf = "fadeIn",           enabled = true,  speed = 3,   bezier = "easeOutQuart" })
    hl.animation({ leaf = "fadeOut",          enabled = true,  speed = 2.5, bezier = "easeOutQuart" })
    hl.animation({ leaf = "fade",             enabled = true,  speed = 3,   bezier = "quick" })
    hl.animation({ leaf = "layers",           enabled = true,  speed = 2.6, bezier = "inkGlide" })
    hl.animation({ leaf = "layersIn",         enabled = true,  speed = 1.4, bezier = "inkGlide", style = "fade" })
    hl.animation({ leaf = "layersOut",        enabled = true,  speed = 1.4, bezier = "easeOutQuart", style = "popin 97%" })
    hl.animation({ leaf = "zoomFactor",       enabled = true,  speed = 3,   bezier = "quick" })
    hl.curve("inkStageArrival", { type = "bezier", points = {{0.25, 0.80}, {0.25, 1.0}} })
    hl.animation({ leaf = "workspaces",       enabled = true,  speed = 2.2, bezier = "inkStageArrival", style = "slidefadevert 9%" })
    hl.animation({ leaf = "specialWorkspace", enabled = true,  speed = 2.6, bezier = "inkGlide", style = "slidefade 12%" })
end)

try(function()
    hl.config({
        misc = {
            vrr                          = 0,
            force_default_wallpaper      = 0,
            disable_hyprland_logo        = true,
            mouse_move_enables_dpms      = false,
            key_press_enables_dpms       = true,
            enable_swallow               = true,
            swallow_regex                = "^(Alacritty|kitty)$",
            focus_on_activate            = true,
            layers_hog_keyboard_focus    = false,
            animate_manual_resizes       = false,
            animate_mouse_windowdragging = false,
            allow_session_lock_restore   = true,
        },
    })
end)

try(function()
    hl.config({
        input = {
            kb_layout    = "us",
            follow_mouse = 1,
            sensitivity  = 0,
            touchpad = {
                natural_scroll       = false,
                tap_to_click         = true,
                drag_lock            = false,
                disable_while_typing = true,
                clickfinger_behavior = false,
            },
        },
    })
end)

try(function() hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" }) end)
try(function()
    hl.gesture({ fingers = 3, direction = "vertical", action = function()
        hl.exec_cmd(ipc .. "search toggle")
    end })
    hl.gesture({ fingers = 4, direction = "up", action = function()
        hl.dispatch(hl.dsp.workspace.toggle_special("magic"))
    end })
end)

-- Cheatsheet text (SUPER + slash), "Category: description". Binds themselves are unchanged.
local bindInfo = {
    ["SUPER + Q"] = "Apps: Terminal",
    ["SUPER + E"] = "Apps: Files",
    ["SUPER + B"] = "Apps: Brave browser",
    ["SUPER + T"] = "Apps: Quick task",
    ["SUPER + SHIFT + N"] = "Apps: Notepad",
    ["SUPER + SHIFT + Return"] = "Apps: Scratchpad terminal",
    ["SUPER + G"] = "Apps: Game layer menu",
    ["SUPER + Super_L"] = "Shell: Tap for the workspace Stage",
    ["SUPER + Space"] = "Shell: Search",
    ["SUPER + D"] = "Shell: Search",
    ["SUPER + Tab"] = "Shell: Workspace overview",
    ["ALT + Tab"] = "Shell: Workspace overview",
    ["SUPER + A"] = "Shell: Control center",
    ["SUPER + N"] = "Shell: Control center",
    ["SUPER + SHIFT + V"] = "Shell: Clipboard history",
    ["SUPER + period"] = "Shell: Emoji picker",
    ["SUPER + W"] = "Shell: Wallpapers",
    ["SUPER + SHIFT + W"] = "Shell: Next wallpaper",
    ["SUPER + SHIFT + D"] = "Shell: Light or dark theme",
    ["SUPER + comma"] = "Shell: Settings",
    ["SUPER + slash"] = "Shell: This cheatsheet",
    ["SUPER + SHIFT + P"] = "Shell: Session menu",
    ["SUPER + SHIFT + R"] = "Shell: Restart the shell",
    ["SUPER + C"] = "Windows: Close window",
    ["SUPER + V"] = "Windows: Float window",
    ["SUPER + P"] = "Windows: Pseudo-tile window",
    ["SUPER + SHIFT + T"] = "Windows: Pin window",
    ["SUPER + SHIFT + L"] = "Windows: Switch layout",
    ["SUPER + left"] = "Windows: Focus left",
    ["SUPER + mouse:272"] = "Windows: Move window",
    ["SUPER + mouse:273"] = "Windows: Resize window",
    ["SUPER + R"] = "Windows: Resize mode · arrows or HJKL · Shift fine, Ctrl large",
    ["SUPER + CTRL + left"] = "Windows: Narrow window",
    ["SUPER + CTRL + right"] = "Windows: Widen window",
    ["SUPER + CTRL + up"] = "Windows: Shorten window",
    ["SUPER + CTRL + down"] = "Windows: Lengthen window",
    ["resize:1"] = "Resize: One third width",
    ["resize:2"] = "Resize: Half width",
    ["resize:3"] = "Resize: Two thirds width",
    ["resize:E"] = "Resize: Equalise split",
    ["resize:Return"] = "Resize: Leave resize mode",
    ["resize:escape"] = "Resize: Leave resize mode",
    ["Caps_Lock"] = "Devices: Refresh Caps Lock indicator",
    ["SUPER + SHIFT + G"] = "Windows: Look mode, then H J K L",
    ["SUPER + 1"] = "Workspaces: Go to workspace 1",
    ["SUPER + SHIFT + 1"] = "Workspaces: Move window to workspace 1",
    ["SUPER + grave"] = "Workspaces: Special workspace",
    ["SUPER + SHIFT + grave"] = "Workspaces: Move window to special workspace",
    ["SUPER + mouse_down"] = "Workspaces: Next workspace",
    ["SUPER + mouse_up"] = "Workspaces: Previous workspace",
    ["SUPER + S"] = "Capture: Screenshot",
    ["SUPER + SHIFT + S"] = "Capture: Screenshot mode: R area, W window, S screen",
    ["Print"] = "Capture: Screenshot",
    ["F10"] = "Capture: Screenshot",
    ["SUPER + SHIFT + M"] = "Devices: Mute microphone",
    ["SUPER + SHIFT + C"] = "Devices: Camera on or off",
    ["F4"] = "Devices: Play or pause",
    ["F5"] = "Devices: Keyboard light",
    ["SUPER + ALT + F10"] = "Devices: Keyboard light",
    ["F6"] = "Devices: Brightness down",
    ["F7"] = "Devices: Brightness up",
    ["F8"] = "Devices: Virtual display",
    ["SUPER + F8"] = "Devices: Power profile",
    ["SUPER + F9"] = "Devices: G-Mode",
    ["SUPER + F11"] = "Devices: Home network status",
    ["SUPER + F12"] = "Devices: Open home share",
    ["SUPER + ALT + P"] = "Phone: Phone workspace",
    ["SUPER + ALT + V"] = "Phone: Paste clipboard to phone",
    ["SUPER + ALT + SHIFT + V"] = "Phone: Share clipboard to phone",
}
do
    local rawBind = hl.bind
    pcall(function()
        hl.bind = function(keys, action, opts)
            local info = bindInfo[keys]
            if info and not (opts and opts.description) then
                local copy = { description = info }
                for k, v in pairs(opts or {}) do copy[k] = v end
                opts = copy
            end
            if opts then return rawBind(keys, action, opts) end
            return rawBind(keys, action)
        end
    end)
end

-- Intentional duplicates: SUPER+A and SUPER+N toggle the right sidebar; SUPER+D and SUPER+Space toggle Quickshell search.
-- SUPER+V toggles floating; SUPER+SHIFT+V toggles clipboard. SUPER+F9 toggles G-Mode; SUPER+ALT+F10 controls keyboard backlight; F10 takes a screenshot.
hl.bind(mod .. " + Q", hl.dsp.exec_cmd("systemd-run --user --scope -p MemoryHigh=6G -- " .. terminal))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("systemd-run --user --scope -p MemoryHigh=6G -- " .. fileManager))
-- SUPER+R enters the resize submap (defined below)
try(function() hl.bind("Caps_Lock", hl.dsp.global("quickshell:inkCapsLock"), { non_consuming = true, ignore_mods = true }) end)
hl.bind(mod .. " + D", hl.dsp.exec_cmd("qs -c inkit ipc call search toggle"))
hl.bind(mod .. " + T", hl.dsp.exec_cmd(home .. "/.local/bin/ink-tasks --quick"))
try(function() hl.window_rule({ name = "ink-task-editor", match = { class = "^ink-tasks$" }, float = true, center = true }) end)
hl.bind(mod .. " + B", hl.dsp.exec_cmd("systemd-run --user --scope -- brave"))
try(function() hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd(home .. "/.local/bin/noctalia-wallpaper --next")) end)
try(function() hl.bind(mod .. " + C", hl.dsp.window.close()) end)
try(function() hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" })) end)
try(function() hl.bind(mod .. " + P", hl.dsp.window.pseudo()) end)

try(function() hl.bind(mod .. " + SHIFT + M", hl.dsp.exec_cmd(home .. "/.local/bin/noctalia-mic-toggle")) end)
try(function() hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd(home .. "/.local/bin/noctalia-camera-toggle")) end)
try(function() hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd(qs .. " -c inkit restart")) end)

local shot = home .. "/.local/bin/noctalia-screenshot"
try(function() hl.bind(mod .. " + S", hl.dsp.exec_cmd(shot)) end)
try(function() hl.bind(mod .. " + SHIFT + S", hl.dsp.submap("screenshot")) end)
try(function() hl.bind("Print", hl.dsp.exec_cmd(shot)) end)

try(function()
    hl.bind(mod .. " + Space",     hl.dsp.exec_cmd(ipc .. "search toggle"))
    hl.bind(mod .. " + A",         hl.dsp.exec_cmd(ipc .. "sidebarRight toggle"))
    hl.bind(mod .. " + N",         hl.dsp.exec_cmd(ipc .. "sidebarRight toggle"))
    hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd(ipc .. "theme toggleLightDark"))
    hl.bind(mod .. " + comma",     hl.dsp.exec_cmd(qs .. " -p " .. home .. "/.config/quickshell/inkit/settings.qml"))
    hl.bind(mod .. " + slash",     hl.dsp.exec_cmd(ipc .. "cheatsheet toggle"))
    hl.bind("ALT + Tab",           hl.dsp.exec_cmd(ipc .. "search workspacesToggle"))
end)

-- Optional personal feature (only bound when the script exists on this machine).
try(function()
    local gamelayer = home .. "/Documents/gamelayer.py"
    local fh = io.open(gamelayer, "r")
    if fh then fh:close(); hl.bind(mod .. " + G", hl.dsp.exec_cmd("python3 " .. gamelayer .. " menu")) end
end)
try(function() hl.bind(mod .. " + F8",  hl.dsp.exec_cmd(home .. "/.local/bin/ink-power-profile toggle")) end)
try(function() hl.bind(mod .. " + F9",  hl.dsp.exec_cmd(home .. "/.local/bin/ink-gmode-toggle")) end)
try(function() hl.bind(mod .. " + ALT + F10", hl.dsp.exec_cmd(home .. "/.local/bin/ink-keyboard-light")) end)

try(function()
    hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
    hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
    hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
    hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))
end)

try(function()
    hl.bind(mod .. " + Super_L", hl.dsp.exec_cmd(ipc .. "inkStage modTap"), { release = true, non_consuming = true })
    hl.bind(mod .. " + Super_R", hl.dsp.exec_cmd(ipc .. "inkStage modTap"), { release = true, non_consuming = true })
end)

try(function()
    for i = 1, 10 do
        local key = i % 10
        hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
        hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
    end
end)

try(function()
    hl.bind(mod .. " + grave",         hl.dsp.workspace.toggle_special("magic"))
    hl.bind(mod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }))
    hl.bind(mod .. " + mouse_down",    hl.dsp.focus({ workspace = "e+1" }))
    hl.bind(mod .. " + mouse_up",      hl.dsp.focus({ workspace = "e-1" }))
end)

try(function()
    hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
    hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
end)

try(function()
    hl.bind(mod .. " + SHIFT + L", function()
        local cur = hl.get_config("general.layout")
        local next = (cur == "master") and "dwindle" or "master"
        hl.config({ general = { layout = next } })
    end)
    hl.bind(mod .. " + SHIFT + T", hl.dsp.window.pin())
    hl.bind(mod .. " + SHIFT + Return", hl.dsp.exec_cmd(home .. "/.local/bin/ink-scratchpad"))
end)

inkResizeStep = 10
try(function()
    local directions = { left = {-1, 0, "H"}, right = {1, 0, "L"}, up = {0, -1, "K"}, down = {0, 1, "J"} }
    local function nudge(dir, scale)
        return function()
            local px = math.max(1, math.floor(inkResizeStep * scale + 0.5))
            hl.dispatch(hl.dsp.window.resize({ x = dir[1] * px, y = dir[2] * px, relative = true }))
        end
    end
    for arrow, dir in pairs(directions) do
        hl.bind(mod .. " + CTRL + " .. arrow, nudge(dir, 1), { repeating = true })
    end
    hl.define_submap("resize", function()
        local function bind(key, action, repeating)
            hl.bind(key, action, { description = bindInfo["resize:" .. key], repeating = repeating or false })
        end
        for arrow, dir in pairs(directions) do
            for prefix, scale in pairs({ [""] = 1, ["SHIFT + "] = 0.25, ["CTRL + "] = 4 }) do
                for _, key in ipairs({arrow, dir[3]}) do
                    bindInfo["resize:" .. prefix .. key] = "Resize: " .. arrow .. (scale < 1 and " (fine)" or scale > 1 and " (large)" or "")
                    bind(prefix .. key, nudge(dir, scale), true)
                end
            end
        end
        for i, fraction in ipairs({1/3, 1/2, 2/3}) do
            bind(tostring(i), function()
                local w = hl.get_active_window()
                if not w then return end
                local m = w.monitor or hl.get_active_monitor()
                if not m then return end
                local width = math.floor(m.width / m.scale * fraction + 0.5)
                hl.dispatch(hl.dsp.window.resize({ x = width - (w.size.x or w.size[1]), y = 0, relative = true }))
            end)
        end
        bind("E", function()
            local master = hl.get_config("general.layout") == "master"
            hl.dispatch(hl.dsp.layout(master and "mfact exact 0.5" or "splitratio exact 1"))
        end)
        bind("escape", hl.dsp.submap("reset"))
        bind("Return", hl.dsp.submap("reset"))
    end)
    hl.bind(mod .. " + R", hl.dsp.submap("resize"))

    hl.define_submap("look", function()
        hl.bind("h", hl.dsp.exec_cmd(home .. "/.local/bin/ink-look gaps-"))
        hl.bind("l", hl.dsp.exec_cmd(home .. "/.local/bin/ink-look gaps+"))
        hl.bind("j", hl.dsp.exec_cmd(home .. "/.local/bin/ink-look opacity-"))
        hl.bind("k", hl.dsp.exec_cmd(home .. "/.local/bin/ink-look opacity+"))
        hl.bind("r", hl.dsp.exec_cmd(home .. "/.local/bin/ink-look reset"))
        hl.bind("escape", hl.dsp.submap("reset"))
    end)
    hl.bind(mod .. " + SHIFT + G", hl.dsp.submap("look"))

    hl.define_submap("screenshot", function()
        hl.bind("r", hl.dsp.exec_cmd(shot .. " region"))
        hl.bind("w", hl.dsp.exec_cmd(shot .. " window"))
        hl.bind("s", hl.dsp.exec_cmd(shot .. " full"))
        hl.bind("escape", hl.dsp.submap("reset"))
    end)
end)

try(function()
    local names = { ["1"]="main", ["2"]="code", ["3"]="web", ["4"]="chat", ["5"]="media", ["6"]="files", ["7"]="notes", ["8"]="misc", ["9"]="misc2", ["10"]="misc3" }
    for ws, name in pairs(names) do
        hl.workspace_rule({ workspace = ws, default_name = name })
    end
    hl.workspace_rule({ workspace = "1", layout = "dwindle", animation = "slidefadevert 9%" })
end)

try(function() hl.bind("F4",                     hl.dsp.exec_cmd("playerctl play-pause")) end)
try(function() hl.bind("F5",                     hl.dsp.exec_cmd(home .. "/.local/bin/ink-keyboard-light")) end)
try(function() hl.bind("XF86KbdLightOnOff",      hl.dsp.exec_cmd(home .. "/.local/bin/ink-keyboard-light")) end)
try(function() hl.bind("F6",                     hl.dsp.exec_cmd("qs -c inkit ipc call brightness decrement")) end)
try(function() hl.bind("XF86MonBrightnessDown",   hl.dsp.exec_cmd("qs -c inkit ipc call brightness decrement")) end)
try(function() hl.bind("F7",                     hl.dsp.exec_cmd("qs -c inkit ipc call brightness increment")) end)
try(function() hl.bind("XF86MonBrightnessUp",     hl.dsp.exec_cmd("qs -c inkit ipc call brightness increment")) end)
try(function() hl.bind("F8",                     hl.dsp.exec_cmd(home .. "/.local/bin/noctalia-vmon-toggle")) end)
try(function() hl.bind("XF86Display",            hl.dsp.exec_cmd(home .. "/.local/bin/noctalia-vmon-toggle")) end)
try(function() hl.bind("F10",                    hl.dsp.exec_cmd(shot)) end)
try(function() hl.bind("XF86Calculator",         hl.dsp.exec_cmd([[kitty --class=calculator -T "Calculator" -e qalc]])) end)
try(function() hl.bind("XF86Launch1",            hl.dsp.exec_cmd([[kitty --class=calculator -T "Calculator" -e qalc]])) end)

try(function()
    hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+ -l 1.0"))
    hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
    hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
    hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(home .. "/.local/bin/noctalia-mic-toggle"))
end)

try(function()
    hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"))
    hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"))
    hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"))
    hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"))
end)


-- Window and layer rules
try(function()
    hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })
end)

try(function()
    hl.window_rule({
        name = "fix-xwayland-drags",
        match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
        no_focus = true,
    })
end)

try(function()
    hl.window_rule({ name = "move-hyprland-run", match = { class = "hyprland-run" }, move = "20 monitor_h-120", float = true })
end)


try(function()
    hl.window_rule({ match = { class = "dev.noctalia.Noctalia" }, float = true, size = { 1080, 920 } })
end)
try(function()
    hl.window_rule({ match = { class = "ai-companion" }, float = true, size = { 560, 860 }, move = "1290 80" })
end)
try(function()
    hl.window_rule({ match = { class = "brave-web.whatsapp.com.*" }, float = true, size = { 1100, 850 } })
end)
try(function()
    hl.window_rule({ match = { class = "calculator" }, float = true, size = { 500, 600 } })
end)
try(function()
    hl.window_rule({ match = { class = "pavucontrol" }, float = true, size = { 800, 600 } })
end)
try(function()
    hl.window_rule({ match = { class = "blueman-manager" }, float = true, size = { 700, 600 } })
end)
-- Keep the standalone look until InkWindows supplies the live theme.
local fallbackRules = {}
local function fallbackRule(spec)
    fallbackRules[#fallbackRules + 1] = hl.window_rule(spec)
end
function inkUseWindowTheme()
    for _, rule in ipairs(fallbackRules) do rule:set_enabled(false) end
    fallbackRules = {}
end
try(function()
    fallbackRule({
        match = { float = true },
        border_color = with_alpha(hud_tokens.palette.violet, "aa") .. " " .. with_alpha(hud_tokens.palette.violet, "77"),
    })
end)

try(function()
    fallbackRule({ name = "dolphin-themed", match = { class = "org.kde.dolphin" }, rounding = hud_tokens.radii[3] })
end)
try(function()
    fallbackRule({ name = "obsidian-themed", match = { class = "obsidian" }, rounding = hud_tokens.radii[3] })
end)
try(function()
    fallbackRule({ name = "spotify-themed", match = { class = "spotify" }, rounding = hud_tokens.radii[3] })
end)
try(function()
    hl.window_rule({ name = "float-dialogs", match = { title = "(Open|Save|Preferences|Settings|Confirm|Properties|Choose).*" }, float = true, center = true, size = { 900, 650 } })
end)
try(function()
    hl.window_rule({ name = "float-portals", match = { class = "xdg-desktop-portal.*" }, float = true, center = true })
end)
try(function()
    hl.window_rule({ name = "float-pinentry", match = { class = "pinentry" }, float = true, center = true })
end)
try(function()
    hl.window_rule({ name = "float-polkit", match = { class = ".*polkit.*" }, float = true, center = true })
end)
try(function()
    hl.window_rule({ name = "float-obs-dialogs", match = { class = "com.obsproject.Studio", title = ".*(Settings|Properties|Filters|Add|Edit).*" }, float = true, center = true, size = { 900, 700 } })
end)
try(function()
    hl.window_rule({ name = "float-obs-main", match = { class = "com.obsproject.Studio" }, float = true, size = { 1280, 800 } })
end)
try(function()
    hl.window_rule({ name = "gamelayer-immediate", match = { class = "wofi|rofi", title = "^Games$" }, immediate = true })
end)
try(function()
    fallbackRule({ name = "pinned-border", match = { pin = true }, border_color = with_alpha(hud_tokens.palette.cyan, "ff") .. " " .. with_alpha(hud_tokens.palette.violet, "77") })
end)

try(function()
    hl.layer_rule({
        name = "quickshell",
        match = { namespace = "^quickshell:.*$" },
        no_anim = false,
        ignore_alpha = 0.5,
        blur = true,
        blur_popups = true,
    })
    hl.layer_rule({ name = "ink-stage-motion", match = { namespace = "^ink-stage-(strip|flight)$" }, no_anim = true })
end)
-- Prepare the animation only on Super down. The existing release bindings
-- decide whether to show it. No key data leaves the compositor.
try(function()
    hl.on("input.keyboard.key", function(event)
        if type(event) ~= "table" then return end
        if event.keycode ~= 125 and event.keycode ~= 126 then return end
        if event.state == 1 or event.state == "pressed" or event.pressed == true then
            hl.dispatch(hl.dsp.global("quickshell:inkPrepareStage"))
        end
    end)
end)
try(function() hl.bind("XF86PerformanceMode", hl.dsp.exec_cmd("sh -c 'flock -n /tmp/gkey.lock sh -c \"" .. home .. "/.local/bin/ink-gmode-toggle; sleep 0.4\"'")) end)
try(function() hl.bind(mod .. " + F11", hl.dsp.exec_cmd(home .. "/.local/bin/homenet-status --notify")) end)
try(function() hl.bind(mod .. " + F12", hl.dsp.exec_cmd("/usr/local/bin/homenet-open-share")) end)

try(function() hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd(ipc .. "search clipboardToggle")) end)
try(function() hl.bind(mod .. " + period",    hl.dsp.global("quickshell:overviewEmojiToggle")) end)
try(function() hl.bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd(ipc .. "session toggle")) end)
try(function() hl.bind(mod .. " + W",         hl.dsp.exec_cmd(ipc .. "wallpaperSelector toggle")) end)
try(function() hl.bind(mod .. " + Tab",       hl.dsp.exec_cmd(ipc .. "search workspacesToggle")) end)
try(function() hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd(home .. "/.local/bin/pad")) end)


-- PhoneBridge (added 2026-12-12): toggle-only phone workspace + PhoneBridge rules.
-- SUPER+SHIFT+P stays bound to session toggle (payload launch chord intentionally not rebound).
try(function() hl.bind(mod .. " + ALT + P", hl.dsp.exec_cmd(home .. "/.local/bin/phone-bridge-toggle")) end)
try(function() hl.bind(mod .. " + ALT + V", hl.dsp.exec_cmd("/usr/bin/python3 " .. home .. "/.config/phonebridge/phoneclip/transfer.py")) end)
try(function() hl.bind(mod .. " + ALT + SHIFT + V", hl.dsp.exec_cmd("/usr/bin/python3 " .. home .. "/.config/phonebridge/phoneclip/transfer.py --share")) end)
try(function()
    local bridge = "/usr/bin/python3 " .. home .. "/.config/phonebridge/phoneclip/"
    local paste = hl.bind("CTRL + V", hl.dsp.exec_cmd(bridge .. "transfer.py --smart"), {description="Paste into Phone"})
    local send = hl.bind("Return", hl.dsp.exec_cmd(bridge .. "enter.py"), {description="Phone chat Return"})
    local function updatePhoneKeys()
        local w = hl.get_active_window()
        local pixel = w and w.class == "scrcpy" and w.title:find("PhoneBridge · REAL", 1, true) == 1
        paste:set_enabled(pixel == true)
        send:set_enabled(pixel == true)
    end
    hl.on("window.active", updatePhoneKeys)
    updatePhoneKeys()
end)
try(function()
    -- scrcpy reports each video-size change to rotate-mirror.py.
    hl.window_rule({ match = { title = "^PhoneBridge.*" }, float = true })
end)
try(function()
    hl.window_rule({ match = { title = "^PhoneBridge.*" }, center = true })
end)
try(function()
    hl.window_rule({ match = { title = "^PhoneBridge.*" }, workspace = "special:phone" })
end)
