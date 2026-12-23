local mainMod = "ALT" -- primary modifier
local sub1Mod = "SUPER" -- secondary modifier
local sub2Mod = "CTRL" -- tertiary modifier

local menu = "rofi -show combi -combi-modes window,drun,run,filebrowser -modes combi -matching fuzzy"
local menu_windows = "rofi -show window -matching fuzzy"
-- local terminal = "kitty"
local terminal = "ghostty"
local browser = "firefox"
local filemanager = "thunar" -- dolphin, thunar

local function chord(mod, key)
	return mod .. " + " .. key
end

local function bind_mods(mods, key, dsp, opts)
	for _, mod in ipairs(mods) do
		hl.bind(chord(mod, key), dsp, opts)
	end
end

--- Focus an existing window by class (case-insensitive match), or launch command.
--- `match_class` is compared case-insensitively to client class;
--- `match_mode` controls class matching: `"exact"` (default, equality) or
--- `"contains"` (substring match, e.g. `ghostty` matches `com.mitchellh.ghostty`).
--- When multiple windows match, cycles through them in order; each press
--- focuses the next matching window.
local function focus_or_raise(match_class, command, match_mode)
	match_mode = match_mode or "exact"
	local needle = string.lower(match_class)
	local last_index = 0
	return function()
		local windows = hl.get_windows()
		local matches = {}
		for i, w in ipairs(windows) do
			local class = string.lower(w.class or "")
			local matched
			if match_mode == "contains" then
				matched = string.find(class, needle, 1, true) ~= nil
			else
				matched = class == needle
			end
			if matched then
				table.insert(matches, i)
			end
		end
		if #matches == 0 then
			hl.exec_cmd(command)
			return
		end
		-- if the active window matches, start from it so we always jump to the next one
		local start = last_index
		local active = hl.get_active_window()
		if active then
			for pos, idx in ipairs(matches) do
				if windows[idx].address == active.address then
					start = pos
					break
				end
			end
		end
		-- advance to the next match (wraps around); restart from beginning if list shrank
		if start < 1 or start > #matches then
			start = 0
		end
		last_index = start % #matches + 1
		local w = windows[matches[last_index]]
		hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
	end
end

-- Quit hyprland
hl.bind(
	chord(sub1Mod, "CTRL + Q"),
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")
)
-- Lock screen
hl.bind(chord(sub1Mod, "L"), hl.dsp.exec_cmd("hyprlock"))

-- Application launchers
hl.bind(chord(mainMod, "SPACE"), hl.dsp.exec_cmd(menu))
hl.bind(chord(sub1Mod, "W"), hl.dsp.exec_cmd(menu_windows))

hl.bind(chord(mainMod, "CTRL + E"), focus_or_raise("emacs", "emacs"))
hl.bind(
	chord(mainMod, "CTRL + S"),
	focus_or_raise("org.localsend.localsend_app", "localsend")
)
hl.bind(chord(mainMod, "CTRL + I"), focus_or_raise("emacs", "igcemacs"))
hl.bind(chord(mainMod, "CTRL + K"), focus_or_raise(terminal, terminal, "contains"))
hl.bind(chord(mainMod, "CTRL + T"), hl.dsp.exec_cmd(terminal))
hl.bind(chord(mainMod, "CTRL + F"), focus_or_raise(browser, browser))
hl.bind(chord(mainMod, "CTRL + N"), focus_or_raise(filemanager, filemanager))
hl.bind(chord(mainMod, "SHIFT + T"), hl.dsp.exec_cmd(terminal .. " btop"))

-- Window management
hl.bind(chord(mainMod, "CTRL + C"), hl.dsp.window.close())
hl.bind(chord(sub1Mod, "S"), hl.dsp.window.float({ action = "toggle" }))
bind_mods({ sub2Mod, mainMod }, "SHIFT + F", hl.dsp.window.fullscreen())

-- Screenshot
hl.bind(chord(mainMod, "SHIFT + S"), hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"))
hl.bind(chord(mainMod, "SHIFT + W"), hl.dsp.exec_cmd("hyprshot -m window"))
hl.bind(chord(mainMod, "CTRL + A"), hl.dsp.exec_cmd("flameshot gui"))

-- Clipboard (yay -S clipvault)
hl.bind(
	chord(mainMod, "V"),
	hl.dsp.exec_cmd("clipvault list | rofi -dmenu -display-columns 2 | clipvault get | wl-copy")
)

-- yay -S clipcat
-- hl.bind(chord(mainMod, "V"), hl.dsp.exec_cmd("clipcat-menu insert"))

-- Cycle workspaces / last window
hl.bind(chord(mainMod, "GRAVE"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(chord(mainMod, "TAB"), function()
	if #hl.get_workspaces() >= 3 then
		hl.dispatch(hl.dsp.focus({ last = true }))
	else
		hl.dispatch(hl.dsp.focus({ workspace = "e+1" }))
	end
end)

-- Cycle through windows in the current workspace
bind_mods({ mainMod, sub1Mod }, "J", hl.dsp.window.cycle_next())
bind_mods({ mainMod, sub1Mod }, "K", hl.dsp.window.cycle_next({ next = false }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window: SHIFT for 1-8, CTRL for 9-0
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(chord(mainMod, key), hl.dsp.focus({ workspace = i }))

	local move_mod = i <= 8 and "SHIFT" or "CTRL"
	hl.bind(chord(mainMod, move_mod .. " + " .. key), hl.dsp.window.move({ workspace = i }))
end

-- Scroll / arrow through existing workspaces
hl.bind(chord(mainMod, "mouse_down"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(chord(mainMod, "mouse_up"), hl.dsp.focus({ workspace = "e-1" }))
hl.bind(chord(sub1Mod, "RIGHT"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(chord(sub1Mod, "LEFT"), hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with sub1Mod + LMB/RMB and dragging
hl.bind(chord(sub1Mod, "mouse:272"), hl.dsp.window.drag(), { mouse = true })
hl.bind(chord(sub1Mod, "mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- swapwithmaster for master layout
bind_mods({ mainMod, sub1Mod }, "M", hl.dsp.layout("swapwithmaster master ignoremaster"))

-- Resize submap
bind_mods({ mainMod }, "SHIFT + R", hl.dsp.submap("resize"))

hl.define_submap("resize", function()
	local deltas = {
		h = { -10, 0 },
		j = { 0, 10 },
		k = { 0, -10 },
		l = { 10, 0 },
	}
	for key, d in pairs(deltas) do
		hl.bind(key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
	end
	hl.bind("escape", hl.dsp.submap("reset"))
end)

-- Debug: dump client list
hl.bind(chord(mainMod, "CTRL + D"), hl.dsp.exec_cmd("hyprctl clients > " .. os.getenv("HOME") .. "/test/test.txt"))
