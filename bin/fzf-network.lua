#!/usr/bin/env lua
--
-- Network menu with fzf, using nmcli.
--
-- Usage: fzf-network.lua [--status]

-- Quote a string for the shell
local function q(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

-- Run a command and return its output, trimmed
local function exec_cmd(cmd)
	local handle = io.popen(cmd)
	local result = handle:read("a")
	handle:close()
	return (result:gsub("^%s*(.-)%s*$", "%1"))
end

-- Show `items` in fzf and return the chosen line (nil if cancelled)
local function pick(prompt, items)
	local out = os.tmpname()
	local fzf = io.popen("fzf --no-preview --prompt " .. q(prompt .. " ") .. " >" .. q(out), "w")
	fzf:write(table.concat(items, "\n"), "\n")
	fzf:close()
	local f = io.open(out)
	local selected = f and f:read("l")
	if f then
		f:close()
	end
	os.remove(out)
	if selected and selected ~= "" then
		return selected
	end
end

-- Read a line without echoing it
local function read_password(prompt)
	io.write(prompt, " ")
	io.flush()
	os.execute("stty -echo")
	local line = io.read("l")
	os.execute("stty echo")
	io.write("\n")
	return line
end

local function get_network_info()
	local connections = {}
	local active_connections = {}

	local active_output = exec_cmd("nmcli -t -e no -f TYPE,DEVICE,NAME connection show --active")
	for line in active_output:gmatch("[^\n]+") do
		local type, device, name = line:match("^([^:]*):([^:]*):(.*)$")
		if name and name ~= "" then
			active_connections[name] = { type = type, device = device, active = true }
		end
	end

	local all_output = exec_cmd("nmcli -t -e no -f TYPE,NAME connection show")
	for line in all_output:gmatch("[^\n]+") do
		local type, name = line:match("^([^:]*):(.*)$")
		if name and name ~= "" then
			table.insert(connections, { name = name, type = type, active = active_connections[name] ~= nil })
		end
	end

	return connections, active_connections
end

local function get_wifi_networks()
	local networks = {}
	if exec_cmd("nmcli radio wifi"):match("disabled") then
		return networks
	end

	local seen = {}
	local wifi_output = exec_cmd("nmcli -t -e no -f SSID,SIGNAL,SECURITY,IN-USE device wifi list")
	for line in wifi_output:gmatch("[^\n]+") do
		-- Parse from the right, the SSID may contain ":"
		local ssid, signal, security, in_use = line:match("^(.*):(%d*):([^:]*):(.?)$")
		-- One entry per SSID (it may be seen from several access points)
		if ssid and ssid ~= "" then
			if seen[ssid] then
				seen[ssid].connected = seen[ssid].connected or in_use == "*"
			else
				seen[ssid] = {
					ssid = ssid,
					signal = tonumber(signal) or 0,
					security = security ~= "" and security or "--",
					connected = in_use == "*",
				}
				table.insert(networks, seen[ssid])
			end
		end
	end

	return networks
end

local function connect_to_wifi(ssid)
	local saved = exec_cmd("nmcli -t -e no -f NAME connection show")
	for line in saved:gmatch("[^\n]+") do
		if line == ssid then
			os.execute("nmcli connection up " .. q(ssid))
			return
		end
	end

	local password = read_password("Senha para " .. ssid .. ":")
	if password and password ~= "" then
		os.execute("nmcli device wifi connect " .. q(ssid) .. " password " .. q(password))
	else
		os.execute("nmcli device wifi connect " .. q(ssid))
	end
end

local function toggle_connection(conn)
	os.execute("nmcli connection " .. (conn.active and "down " or "up ") .. q(conn.name))
end

local function toggle_wifi()
	local status = exec_cmd("nmcli radio wifi")
	os.execute("nmcli radio wifi " .. (status:match("enabled") and "off" or "on"))
end

local function open_connection_editor()
	if os.execute("command -v nm-connection-editor >/dev/null") then
		os.execute("setsid -f nm-connection-editor >/dev/null 2>&1")
	else
		-- We're already in a terminal
		os.execute("nmtui")
	end
end

local function signal_bars(signal)
	if signal > 75 then
		return "▂▄▆█"
	elseif signal > 50 then
		return "▂▄▆ "
	elseif signal > 25 then
		return "▂▄  "
	end
	return "▂   "
end

local function show_menu()
	local items, actions = {}, {}
	local function add(label, action)
		table.insert(items, label)
		actions[label] = action
	end

	local connections = get_network_info()
	local wifi_networks = get_wifi_networks()

	for _, network in ipairs(wifi_networks) do
		add(
			string.format(
				"%s %s (%s) [%d%% %s]",
				network.connected and "✓" or " ",
				network.ssid,
				network.security,
				network.signal,
				signal_bars(network.signal)
			),
			function()
				connect_to_wifi(network.ssid)
			end
		)
	end

	for _, conn in ipairs(connections) do
		add(string.format("%s %s (%s)", conn.active and "✓" or " ", conn.name, conn.type), function()
			toggle_connection(conn)
		end)
	end

	add("Ativar/Desativar Wi-Fi", toggle_wifi)
	add("Abrir Editor de Conexões", open_connection_editor)

	local selected = pick("Gerenciador de Rede:", items)
	if selected and actions[selected] then
		actions[selected]()
	end
end

-- For status bars
local function show_status()
	local _, active_connections = get_network_info()
	for name, info in pairs(active_connections) do
		if info.type == "802-11-wireless" then
			print(" " .. name)
			return
		elseif info.type == "802-3-ethernet" then
			print(" " .. name)
			return
		end
	end
	print(" Offline")
end

if arg[1] == "--status" then
	show_status()
	os.exit(0)
end

-- Open in a floating terminal when started outside one (keybind, bar click)
if not os.execute("[ -t 0 ] && [ -t 1 ]") then
	local ok = os.execute("exec fzf-menu --run " .. q(arg[0]))
	os.exit(ok and 0 or 1)
end

show_menu()
