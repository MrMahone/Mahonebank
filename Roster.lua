-- Account-weite Daten aller Charaktere: Taschen, Bank und Gold je Char,
-- Item-Tooltip mit den Beständen je Char, Gold-Übersicht.
local _, ns = ...
local L = ns.L
local Alts = ns.Alts
local Containers = ns.Containers

local Roster = {}
ns.Roster = Roster

local BAG_DELAY = 1 -- Sekunden, BAG_UPDATE_DELAYED kommt beim Sortieren/Plündern gehäuft

local key, rec -- eigener Charakter, erst nach dem Betreten der Welt bekannt

-- Forever liefert teils einen leeren normalisierten Namen, dann der Anzeigename ohne Leerzeichen
local function Realm()
	local realm = GetNormalizedRealmName and GetNormalizedRealmName()
	if not realm or realm == "" then
		realm = (GetRealmName() or ""):gsub("%s", "")
	end
	return realm
end

function Roster.CurrentKey()
	return key
end

local function SaveBags()
	if not rec then
		return
	end
	-- Beim Ausloggen und kurz nach dem Einloggen liefert der Client keine Taschen: alten Stand behalten
	local containers, _, total = Containers.ReadContainers(Containers.Bags())
	if total == 0 then
		return
	end
	rec.bags = containers
	rec.bagCount = Alts.Count(rec.bags)
	rec.time = time()
end

local function SaveMoney()
	if rec then
		rec.money = GetMoney()
	end
end

-- Aufgerufen, wenn der Bank-Cache des eigenen Chars neu gelesen wurde (Swap.lua)
function Roster.SaveBank()
	local cache = ns.char.cache
	if not rec or not cache.time then
		return
	end
	rec.bank = cache.containers
	rec.bankCount = Alts.Count(rec.bank)
	rec.bankTime = cache.time
end

local function Init()
	local name, realm = UnitName("player"), Realm()
	key = realm ~= "" and name .. "-" .. realm or name
	-- 0.2.0-Entwicklungsstand: Schlüssel "Name-" ohne Realm übernehmen
	local old = name .. "-"
	if key ~= old and ns.db.chars[old] and not ns.db.chars[key] then
		ns.db.chars[key], ns.db.chars[old] = ns.db.chars[old], nil
	end
	ns.db.chars[key] = ns.db.chars[key] or {}
	rec = ns.db.chars[key]
	rec.name, rec.realm = name, realm ~= "" and realm or nil
	rec.class = select(2, UnitClass("player"))
	for _, other in pairs(ns.db.chars) do
		Alts.EnsureCounts(other)
	end
	-- Bankstand aus früheren Besuchen übernehmen
	if not rec.bankTime then
		Roster.SaveBank()
	end
	SaveBags()
	SaveMoney()
end

-- Anzeige ---------------------------------------------------------------

local function ColoredName(line)
	local name = line.name or line.key
	if line.realm and line.realm ~= Realm() then
		name = name .. "-" .. line.realm
	end
	local color = line.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[line.class]
	if color and color.colorStr then
		return "|c" .. color.colorStr .. name .. "|r"
	end
	return name
end

function Roster.FormatMoney(copper)
	if GetMoneyString then
		return GetMoneyString(copper, true)
	elseif C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
		return C_CurrencyInfo.GetCoinTextureString(copper)
	end
	return ("%dg %ds %dc"):format(math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
end

local function Stock(line)
	local parts = {}
	if line.bank > 0 then
		parts[#parts + 1] = L.TT_BANK:format(line.bank)
	end
	if line.bags > 0 then
		parts[#parts + 1] = L.TT_BAGS:format(line.bags)
	end
	return table.concat(parts, ", ")
end

local function ItemID(tooltip, data)
	if data and type(data.id) == "number" then
		return data.id
	end
	local _, link = tooltip:GetItem()
	return link and tonumber(link:match("item:(%d+)"))
end

local function AddLines(tooltip, data)
	if not (rec and ns.db.tooltip) or tooltip:IsForbidden() then
		return
	end
	-- Vergleichs-Tooltips (ausgerüstetes Item) nicht doppelt beschriften
	local name = tooltip:GetName() or ""
	if name:find("^ShoppingTooltip") then
		return
	end
	local id = ItemID(tooltip, data)
	if not id then
		return
	end
	local lines = Alts.Lines(ns.db.chars, id, key)
	if #lines == 0 then
		return
	end
	tooltip:AddLine(" ")
	for _, line in ipairs(lines) do
		tooltip:AddDoubleLine(ColoredName(line), Stock(line), 1, 1, 1, 1, 1, 1)
	end
	tooltip:Show()
end

local function HookTooltips()
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddLines)
	else
		for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do
			if tip and tip:HasScript("OnTooltipSetItem") then
				tip:HookScript("OnTooltipSetItem", AddLines)
			end
		end
	end
end

-- Slash-Befehle ----------------------------------------------------------

function Roster.PrintGold()
	local total, list = Alts.Gold(ns.db.chars)
	ns.Print(L.GOLD_TOTAL:format(Roster.FormatMoney(total)))
	for _, entry in ipairs(list) do
		ns.Print("  " .. ColoredName(entry) .. ": " .. Roster.FormatMoney(entry.money))
	end
end

function Roster.PrintChars()
	for _, k in ipairs(Alts.Keys(ns.db.chars, key)) do
		local other = ns.db.chars[k]
		local bank = other.bankTime and date(L.DATE_FORMAT, other.bankTime) or L.CHARS_NOBANK
		ns.Print(L.CHARS_LINE:format(ColoredName({ key = k, name = other.name, realm = other.realm, class = other.class }), bank))
	end
end

function Roster.Forget(query)
	if query == "" then
		ns.Print(L.FORGET_USAGE)
		return
	end
	local k, n = Alts.Find(ns.db.chars, query)
	if not k then
		ns.Print((n or 0) > 1 and L.FORGET_AMBIGUOUS:format(query) or L.FORGET_UNKNOWN:format(query))
	elseif k == key then
		ns.Print(L.FORGET_SELF)
	else
		ns.db.chars[k] = nil
		ns.Print(L.FORGET_DONE:format(k))
	end
end

-- Events -----------------------------------------------------------------

local bagsPending = false

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_ENTERING_WORLD" then
		if not rec then
			Init()
			-- Taschen sind beim Betreten der Welt oft noch leer
			C_Timer.After(3, SaveBags)
		end
	elseif event == "BAG_UPDATE_DELAYED" then
		if rec and not bagsPending then
			bagsPending = true
			C_Timer.After(BAG_DELAY, function()
				bagsPending = false
				SaveBags()
			end)
		end
	elseif event == "PLAYER_MONEY" then
		SaveMoney()
	elseif event == "PLAYER_LOGOUT" then
		SaveBags()
		SaveMoney()
	end
end)

function Roster.Init()
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_MONEY", "PLAYER_LOGOUT" }) do
		events:RegisterEvent(event)
	end
	HookTooltips()
end
