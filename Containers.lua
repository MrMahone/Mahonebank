-- Ermittelt Taschen- und Bank-Container. Die Bank-Struktur von Forever ist
-- unbekannt, deshalb Bank-Tabs (Retail 11.2+) mit Rückfall auf die klassische Bank.
local _, ns = ...

local Containers = {}
ns.Containers = Containers

local function Range(first, last)
	local list = {}
	for bag = first, last do
		list[#list + 1] = bag
	end
	return list
end

local function CharacterBankType()
	return Enum and Enum.BankType and Enum.BankType.Character
end

-- Quelle für "→ Bank": alle Taschen inklusive Reagenzientasche
function Containers.Bags()
	return Range(0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
end

-- Ziel für "→ Tasche": nur normale Taschen, die Reagenzientasche nimmt nicht alles
function Containers.BagTargets()
	return Range(0, NUM_BAG_SLOTS or 4)
end

local function BankTabs()
	local bankType = CharacterBankType()
	if bankType == nil or not (C_Bank and C_Bank.FetchPurchasedBankTabIDs) then
		return
	end
	local ok, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, bankType)
	if ok and type(ids) == "table" and #ids > 0 then
		return ids
	end
end

local function ClassicBank()
	local bagIndex = Enum and Enum.BagIndex or {}
	local list = { bagIndex.Bank or BANK_CONTAINER or -1 }
	-- Retail zählt die Bankfächer hinter der Reagenzientasche, Classic direkt hinter den Taschen
	local first = bagIndex.BankBag_1 or (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
	for i = 0, (NUM_BANKBAGSLOTS or 0) - 1 do
		list[#list + 1] = first + i
	end
	return list
end

-- Liefert die Bank-Container und die erkannte Variante ("tabs" oder "classic")
function Containers.Bank()
	local tabs = BankTabs()
	if tabs then
		return tabs, "tabs"
	end
	return ClassicBank(), "classic"
end

function Containers.NumSlots(bag)
	return C_Container.GetContainerNumSlots(bag) or 0
end

-- Belegte Slots als Liste { bag, slot, id, count, locked, link, icon }
function Containers.ReadSlots(list)
	local slots = {}
	for _, bag in ipairs(list) do
		for slot = 1, Containers.NumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				slots[#slots + 1] = {
					bag = bag,
					slot = slot,
					id = info.itemID,
					count = info.stackCount or 1,
					locked = info.isLocked and true or false,
					link = info.hyperlink,
					icon = info.iconFileID,
				}
			end
		end
	end
	return slots
end

function Containers.FreeSlots(list)
	local free = 0
	for _, bag in ipairs(list) do
		free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
	end
	return free
end

-- Momentaufnahme für Queue.NextMove
function Containers.Snapshot()
	local bank = Containers.Bank()
	return {
		bags = Containers.ReadSlots(Containers.Bags()),
		bank = Containers.ReadSlots(bank),
		freeBags = Containers.FreeSlots(Containers.BagTargets()),
		freeBank = Containers.FreeSlots(bank),
	}
end

-- Bankinhalt für den Cache: pro Container alle Slots, leere bleiben nil
function Containers.ReadContainers(list)
	local containers, free, total = {}, 0, 0
	for _, bag in ipairs(list) do
		local c = { bag = bag, size = Containers.NumSlots(bag), slots = {} }
		for slot = 1, c.size do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				c.slots[slot] = { id = info.itemID, link = info.hyperlink, count = info.stackCount or 1, icon = info.iconFileID }
			else
				free = free + 1
			end
		end
		total = total + c.size
		containers[#containers + 1] = c
	end
	return containers, free, total
end

function Containers.IsBag(bag)
	return bag ~= nil and bag >= 0 and bag <= (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
end

-- Quellslot eines gezogenen Items: beim Ziehen ist er gelockt.
-- Ohne gelockten Treffer der erste Stapel, für den skip(slot) nicht gilt.
function Containers.FindDragSource(id, skip)
	local fallback
	for _, s in ipairs(Containers.ReadSlots(Containers.Bags())) do
		if s.id == id then
			if s.locked then
				return s
			end
			if not fallback and not (skip and skip(s)) then
				fallback = s
			end
		end
	end
	return fallback
end

-- Aktuelle Anzahl in einem Slot, falls dort noch diese Item-ID liegt
function Containers.CountAt(bag, slot, id)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if info and info.itemID == id then
		return info.stackCount or 1
	end
end

-- Bei offener Bank verschiebt UseContainerItem zwischen Tasche und Bank
function Containers.Use(bag, slot)
	local bankType = CharacterBankType()
	if bankType ~= nil then
		C_Container.UseContainerItem(bag, slot, nil, bankType)
	else
		C_Container.UseContainerItem(bag, slot)
	end
end

-- Item-Knöpfe eines Blizzard-Containerframes, nur lesend
function Containers.ForEachItemButton(frame, fn)
	if frame.EnumerateValidItems then
		local ok = pcall(function()
			for _, button in frame:EnumerateValidItems() do
				fn(button)
			end
		end)
		if ok then
			return
		end
	end
	if type(frame.Items) == "table" then
		for _, button in ipairs(frame.Items) do
			fn(button)
		end
		return
	end
	local name = frame:GetName()
	for i = 1, 200 do
		local button = name and _G[name .. "Item" .. i]
		if not button then
			break
		end
		fn(button)
	end
end

local function TryCall(obj, method)
	local fn = obj[method]
	if type(fn) == "function" then
		local ok, v = pcall(fn, obj)
		if ok then
			return v
		end
	end
end

local function MainBank()
	return Enum and Enum.BagIndex and Enum.BagIndex.Bank or BANK_CONTAINER or -1
end

-- Blizzard-Frames, die Bankknöpfe enthalten können; bag = Rückfall für Knöpfe ohne eigene Angabe
local function BankSources()
	local sources = {}
	if BankPanel then
		sources[#sources + 1] = { name = "BankPanel", frame = BankPanel }
	end
	if BankFrame then
		sources[#sources + 1] = { name = "BankFrame", frame = BankFrame, bag = MainBank() }
	end
	for i = 1, NUM_CONTAINER_FRAMES or 13 do
		local frame = _G["ContainerFrame" .. i]
		if frame then
			sources[#sources + 1] = { name = "ContainerFrame" .. i, frame = frame, bag = TryCall(frame, "GetID") }
		end
	end
	return sources
end

-- Liest die Bildschirmpositionen aller sichtbaren Blizzard-Bankknöpfe und leitet
-- daraus EIN Raster über alle Bank-Container ab, nur lesend.
-- Rückgabe: layout (nil, wenn nicht jeder Slot positioniert ist oder die Positionen
-- kein gemeinsames Raster bilden), info = { found, expected, cols, sources, perBag }
function Containers.ScanBankLayout()
	local seqBase, expected = {}, 0
	for _, bag in ipairs(Containers.Bank()) do
		seqBase[bag] = expected
		expected = expected + Containers.NumSlots(bag)
	end
	local points, seen, perBag, sources, positioned = {}, {}, {}, {}, true
	for _, source in ipairs(BankSources()) do
		if source.frame:IsVisible() then
			Containers.ForEachItemButton(source.frame, function(button)
				if not button:IsVisible() then
					return
				end
				local bag = TryCall(button, "GetBankTabID") or TryCall(button, "GetContainerID")
					or TryCall(button, "GetBagID") or source.bag
				local slot = TryCall(button, "GetContainerSlotID") or TryCall(button, "GetID")
				if not (bag and slot and seqBase[bag]) then
					return
				end
				local key = ns.Layout.Key(bag, slot)
				if seen[key] then
					return
				end
				seen[key] = true
				local x, y = button:GetLeft(), button:GetTop()
				positioned = positioned and x ~= nil and y ~= nil
				points[#points + 1] = { key = key, seq = seqBase[bag] + slot, x = x, y = y }
				perBag[bag] = (perBag[bag] or 0) + 1
				sources[source.name] = true
			end)
		end
	end
	local info = { found = #points, expected = expected, perBag = perBag, sources = {} }
	for name in pairs(sources) do
		info.sources[#info.sources + 1] = name
	end
	table.sort(info.sources)
	local layout = ns.Layout.FromPoints(points)
	info.cols = layout and layout.cols
	if not layout or not positioned or #points ~= expected or ns.Layout.HasOverlap(layout) then
		return nil, info
	end
	return layout, info
end

local probe
function Containers.EventExists(event)
	if C_EventUtils and C_EventUtils.IsEventValid then
		return C_EventUtils.IsEventValid(event) and true or false
	end
	probe = probe or CreateFrame("Frame")
	local ok = pcall(probe.RegisterEvent, probe, event)
	if ok then
		probe:UnregisterEvent(event)
	end
	return ok
end

local function Join(t)
	if type(t) ~= "table" then
		return tostring(t)
	end
	local parts = {}
	for k, v in pairs(t) do
		parts[#parts + 1] = type(k) == "number" and tostring(v) or (tostring(k) .. "=" .. tostring(v))
	end
	return "{" .. table.concat(parts, ", ") .. "}"
end

-- Für den ersten Ingame-Test: was der Client tatsächlich anbietet
function Containers.Dump()
	local P = ns.Print
	local bank, variant = Containers.Bank()
	P("Variante: " .. variant .. ", Bank offen: " .. tostring(ns.bankOpen and true or false))
	P(("NUM_BAG_SLOTS=%s NUM_TOTAL_EQUIPPED_BAG_SLOTS=%s NUM_BANKBAGSLOTS=%s BANK_CONTAINER=%s"):format(
		tostring(NUM_BAG_SLOTS), tostring(NUM_TOTAL_EQUIPPED_BAG_SLOTS),
		tostring(NUM_BANKBAGSLOTS), tostring(BANK_CONTAINER)))
	local bagIndex = Enum and Enum.BagIndex
	P("Enum.BagIndex: " .. (bagIndex and ("Bank=%s BankBag_1=%s CharacterBankTab_1=%s"):format(
		tostring(bagIndex.Bank), tostring(bagIndex.BankBag_1), tostring(bagIndex.CharacterBankTab_1)) or "fehlt"))
	P("Enum.BankType: " .. Join(Enum and Enum.BankType))
	if C_Bank and C_Bank.FetchViewableBankTypes then
		P("FetchViewableBankTypes: " .. Join(select(2, pcall(C_Bank.FetchViewableBankTypes))))
	else
		P("C_Bank.FetchViewableBankTypes fehlt")
	end
	if C_Bank and C_Bank.FetchPurchasedBankTabIDs and CharacterBankType() ~= nil then
		P("FetchPurchasedBankTabIDs(Character): "
			.. Join(select(2, pcall(C_Bank.FetchPurchasedBankTabIDs, CharacterBankType()))))
	else
		P("C_Bank.FetchPurchasedBankTabIDs oder Enum.BankType fehlt")
	end
	local parts = {}
	for _, bag in ipairs(bank) do
		parts[#parts + 1] = ("%d:%d/%d"):format(bag, Containers.NumSlots(bag),
			C_Container.GetContainerNumFreeSlots(bag) or 0)
	end
	P("Bank-Container (id:Slots/frei): " .. table.concat(parts, " "))
	parts = {}
	for _, bag in ipairs(Containers.Bags()) do
		parts[#parts + 1] = ("%d:%d/%d"):format(bag, Containers.NumSlots(bag),
			C_Container.GetContainerNumFreeSlots(bag) or 0)
	end
	P("Taschen (id:Slots/frei): " .. table.concat(parts, " "))
	parts = {}
	for _, event in ipairs(ns.BANK_EVENTS) do
		parts[#parts + 1] = event .. "=" .. tostring(Containers.EventExists(event))
	end
	P("Events: " .. table.concat(parts, " "))
	P("Enum.PlayerInteractionType.Banker = " .. tostring(Enum and Enum.PlayerInteractionType
		and Enum.PlayerInteractionType.Banker))
	Containers.DumpLayout()
	ns.UI.DumpBagButton()
end

local function LayoutEntries(list)
	local parts = {}
	for _, e in ipairs(list) do
		parts[#parts + 1] = ("%s->(%d,%d)"):format(e.key, e.row, e.col)
	end
	return table.concat(parts, " ")
end

-- Layout-Erkennung: Live-Scan bei offener Bank, dann das Raster, das angezeigt wird
function Containers.DumpLayout()
	local P = ns.Print
	local cache = ns.char and ns.char.cache
	local frames = {}
	for _, source in ipairs(BankSources()) do
		if source.frame:IsVisible() then
			frames[#frames + 1] = source.name
		end
	end
	P("Sichtbare Bank-Quellen: " .. (#frames > 0 and table.concat(frames, " ") or "keine")
		.. " (BankPanel=" .. tostring(BankPanel ~= nil) .. ", BankFrame=" .. tostring(BankFrame ~= nil) .. ")")
	local live, info = Containers.ScanBankLayout()
	local counts = {}
	for _, bag in ipairs(Containers.Bank()) do
		counts[#counts + 1] = ("%d: %d/%d"):format(bag, info.perBag[bag] or 0, Containers.NumSlots(bag))
	end
	P(("Live-Scan: %d/%d Knöpfe aus %s, %s"):format(info.found, info.expected,
		#info.sources > 0 and table.concat(info.sources, " ") or "-",
		live and "vollständiges Raster" or "kein vollständiges Raster"))
	P("Knöpfe je Container (gefunden/Slots): " .. table.concat(counts, ", "))
	if not cache then
		return
	end
	local layout, origin = ns.Layout.Choose(live or cache.layout, cache.containers, cache.layoutCols)
	if origin == "live" then
		origin = live and "live" or "Cache"
	else
		origin = ("Rückfall Verkettung, %d Spalten%s"):format(layout.cols,
			cache.layoutCols and " (gelesen)" or " (Standard)")
	end
	local list = ns.Layout.Sorted(layout)
	P(("Raster gesamt: %d×%d, %s, %s"):format(layout.cols, layout.rows,
		layout.order == "rows" and "zeilenweise" or layout.order == "cols" and "spaltenweise" or "Richtung ?", origin))
	P("Erste: " .. LayoutEntries({ list[1], list[2], list[3] }))
	P("Letzte: " .. LayoutEntries({ list[#list - 2], list[#list - 1], list[#list] }))
end
