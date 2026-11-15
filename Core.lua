local addonName, ns = ...
local L = ns.L

-- Account-weit
local defaults = {
	autoSwap = true,
}

-- Pro Charakter
local charDefaults = {
	cache = { slots = {} }, -- Bankinhalt beim letzten Besuch, time = Zeitstempel
	queues = { toBank = {}, toBags = {} },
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

SLASH_MAHONEBANK1 = "/mbank"
SLASH_MAHONEBANK2 = "/mahonebank"
SlashCmdList.MAHONEBANK = function(msg)
	if not ns.char then
		return
	end
	local cmd = msg:match("^(%S*)"):lower()
	if cmd == "" then
		ns.UI.ToggleDrop()
	elseif cmd == "bank" then
		ns.UI.ToggleBank()
	elseif cmd == "auto" then
		ns.db.autoSwap = not ns.db.autoSwap
		ns.Print(ns.db.autoSwap and L.AUTO_ON or L.AUTO_OFF)
		ns.UI.Refresh()
	elseif cmd == "clear" then
		ns.Queue.Clear(ns.char.queues)
		ns.Print(L.CLEARED)
		ns.UI.Refresh()
	elseif cmd == "dump" then
		ns.Containers.Dump()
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
	ApplyDefaults(MahonebankDB, defaults)
	ApplyDefaults(MahonebankCharDB, charDefaults)
	ns.db = MahonebankDB
	ns.char = MahonebankCharDB
	ns.UI.Init()
	ns.Swap.Init()
	self:UnregisterEvent("ADDON_LOADED")
end)
