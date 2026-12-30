local addonName, ns = ...
local L = ns.L

-- Account-weit
local defaults = {
	autoSwap = true,
	bankWithDrop = true, -- Bankfenster öffnet und schließt mit dem Drop-Fenster
	openWithBags = true, -- Drop-Fenster öffnet und schließt mit den Taschen
	showOptions = false, -- Optionen im Drop-Fenster aufgeklappt
	tooltip = true, -- Item-Tooltip zeigt Bestände aller Chars
	chars = {}, -- Taschen, Bank und Gold aller Chars, siehe Alts.lua
}

-- Pro Charakter
local charDefaults = {
	-- Bankinhalt beim letzten Besuch: containers = { {bag, size, slots = {[slot] = item}} },
	-- free/total = freie und alle Plätze, time = Zeitstempel
	cache = { containers = {} },
	queues = { toBank = {}, toBags = {} }, -- vorgemerkte Stapel
	pos = {}, -- Fensterpositionen nach Framename
}

function ns.Print(msg)
	print("|cffffd100Mahonebank|r: " .. msg)
end

-- Aufgerufen aus Bindings.xml
function Mahonebank_Toggle()
	if ns.char then
		ns.UI.ToggleDrop()
	end
end

local function ApplyDefaults(db, defs)
	for k, v in pairs(defs) do
		if db[k] == nil then
			db[k] = type(v) == "table" and {} or v
		end
		if type(v) == "table" and type(db[k]) == "table" then
			ApplyDefaults(db[k], v)
		end
	end
end

-- Daten aus Entwicklungsständen: Queues pro Item-ID, Cache ohne Container,
-- gelesene Bank-Raster (die Erkennung ist entfallen)
local function Migrate(db)
	if db.cache and not db.cache.containers then
		db.cache = nil
	end
	if db.cache then
		db.cache.layouts, db.cache.layout, db.cache.layoutCols, db.cache.variant = nil, nil, nil, nil
	end
	for _, dir in ipairs({ "toBank", "toBags" }) do
		local list = db.queues and db.queues[dir]
		if list then
			for i = #list, 1, -1 do
				if list[i].bag == nil then
					table.remove(list, i)
				end
			end
		end
	end
end

SLASH_MAHONEBANK1 = "/mbank"
SLASH_MAHONEBANK2 = "/mahonebank"
SlashCmdList.MAHONEBANK = function(msg)
	if not ns.char then
		return
	end
	local cmd, arg = msg:match("^(%S*)%s*(.-)%s*$")
	cmd = cmd:lower()
	if cmd == "" then
		ns.UI.ToggleDrop()
	elseif cmd == "bank" then
		ns.UI.ToggleBank()
	elseif cmd == "auto" then
		ns.UI.SetOption("autoSwap", not ns.db.autoSwap)
		ns.Print(ns.db.autoSwap and L.AUTO_ON or L.AUTO_OFF)
	elseif cmd == "bags" then
		ns.UI.SetOption("openWithBags", not ns.db.openWithBags)
		ns.Print(ns.db.openWithBags and L.BAGS_ON or L.BAGS_OFF)
	elseif cmd == "options" then
		ns.UI.OpenOptions()
	elseif cmd == "clear" then
		ns.Queue.Clear(ns.char.queues)
		ns.Print(L.CLEARED)
		ns.UI.Refresh()
	elseif cmd == "gold" then
		ns.Roster.PrintGold()
	elseif cmd == "chars" then
		ns.Roster.PrintChars()
	elseif cmd == "forget" then
		ns.Roster.Forget(arg)
	elseif cmd == "tooltip" then
		ns.UI.SetOption("tooltip", not ns.db.tooltip)
		ns.Print(ns.db.tooltip and L.TOOLTIP_ON or L.TOOLTIP_OFF)
	elseif cmd == "dump" then
		ns.Containers.Dump()
		ns.AltView.Dump()
	elseif cmd == "reset" then
		ns.UI.ResetPositions()
		ns.Print(L.RESET)
	else
		for _, line in ipairs(L.HELP) do
			ns.Print(line)
		end
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, _, name)
	if name ~= addonName then
		return
	end
	MahonebankDB = MahonebankDB or {}
	MahonebankCharDB = MahonebankCharDB or {}
	Migrate(MahonebankCharDB)
	ApplyDefaults(MahonebankDB, defaults)
	ApplyDefaults(MahonebankCharDB, charDefaults)
	ns.db = MahonebankDB
	ns.char = MahonebankCharDB
	ns.UI.Init()
	ns.Swap.Init()
	ns.Roster.Init()
	ns.AltView.Init()
	self:UnregisterEvent("ADDON_LOADED")
end)
