-- Knopf am Taschenfenster, Alt+Klick auf Taschen-Items, Drop-Fenster und Bankfenster.
-- Nur eigene Frames, eigene Texturen und HookScript, keine Blizzard-Funktion wird ersetzt.
local _, ns = ...
local L = ns.L
local Queue = ns.Queue
local Containers = ns.Containers
local Layout = ns.Layout

local UI = {}
ns.UI = UI

local PAD = 12
local SIZE = 37 -- Slotgröße wie in den Blizzard-Taschen
local GAP = 4
local DROP_COLS = 6
local MIN_BANK_WIDTH = 380 -- Platz für Stand und Frei-Anzeige im Kopf und 8 Spalten der Twink-Ansicht
local BAG_BUTTON_SIZE = 18 -- passt in die Titelleiste des Taschenfensters
local BAG_BUTTON_BORDER = "Interface\\Buttons\\UI-Quickslot2"
local BANK_ICON = "Interface\\Icons\\INV_Box_02"
local BAGS_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
local HEAD_ICON = 18
-- Pfeil als Textur, die WoW-Schriften haben kein "→"; erster Pfad, den der Client kennt
local ARROW_SIZE = 22
local CHECK_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local EMPTY_ATLAS = "bags-item-slot64"
local EMPTY_TEXTURE = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"

local DEFAULT_POS = {
	MahonebankDropFrame = { "CENTER", "CENTER", 300, 0 },
	MahonebankBankFrame = { "CENTER", "CENTER", -150, 0 },
}

-- Fensterposition -------------------------------------------------------

local function RestorePosition(frame)
	local pos = ns.char.pos[frame:GetName()] or DEFAULT_POS[frame:GetName()]
	frame:ClearAllPoints()
	frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
end

local function SavePosition(frame)
	local point, _, relPoint, x, y = frame:GetPoint()
	ns.char.pos[frame:GetName()] = { point, relPoint, x, y }
end

local function MakeWindow(name, width, height, title)
	local f = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(width, height)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	if f.SetDontSavePosition then
		f:SetDontSavePosition(true) -- Position liegt in MahonebankCharDB, nicht im Layout-Cache
	end
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SavePosition(self)
	end)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.title:SetPoint("TOP", 0, -5)
	f.title:SetText(title)
	f:Hide()
	tinsert(UISpecialFrames, name) -- Escape schließt
	return f
end

local function MakeCheck(parent, label, onClick)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	c:SetScript("OnClick", onClick)
	c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") -- am Knopf, damit es mit ihm verschwindet
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	return c
end

-- Options-Checkboxen: Drop-Fenster und Einstellungs-Panel zeigen dieselbe Einstellung
local optionChecks = {}

local function SyncOptions()
	for _, c in ipairs(optionChecks) do
		c:SetChecked(ns.db[c.option] and true or false)
	end
end

-- Einziger Weg, eine Option zu ändern; hält alle Checkboxen synchron
function UI.SetOption(key, value)
	ns.db[key] = value and true or false
	SyncOptions()
end

local function MakeOptionCheck(parent, key, label)
	local c = MakeCheck(parent, label, function(self)
		UI.SetOption(key, self:GetChecked())
	end)
	c.option = key
	optionChecks[#optionChecks + 1] = c
	return c
end

-- Item-Knöpfe -----------------------------------------------------------

local function ShowTooltip(self)
	if not self.link then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink(self.link)
	if self.hint then
		GameTooltip:AddLine(self.hint, 0.5, 0.8, 1)
	end
	GameTooltip:Show()
end

-- Leerer Slot: Atlas nur, wenn der Client ihn kennt; dunkle Fläche darunter als Rückfall
local function SetEmptySlot(tex)
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(EMPTY_ATLAS) then
		tex:SetAtlas(EMPTY_ATLAS)
	else
		tex:SetTexture(EMPTY_TEXTURE)
	end
end

local function CreateItemButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- grüner Rahmen für vorgemerkte Stapel
	b.mark = b:CreateTexture(nil, "BACKGROUND", nil, -2)
	b.mark:SetPoint("TOPLEFT", -2, 2)
	b.mark:SetPoint("BOTTOMRIGHT", 2, -2)
	b.mark:SetColorTexture(0.1, 0.9, 0.1, 1)
	b.mark:Hide()
	b.shade = b:CreateTexture(nil, "BACKGROUND", nil, -1)
	b.shade:SetAllPoints()
	b.shade:SetColorTexture(0, 0, 0, 0.5)
	b.empty = b:CreateTexture(nil, "BACKGROUND", nil, 0)
	b.empty:SetAllPoints()
	SetEmptySlot(b.empty)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.check = b:CreateTexture(nil, "OVERLAY")
	b.check:SetSize(14, 14)
	b.check:SetPoint("TOPRIGHT", 2, 2)
	b.check:SetTexture(CHECK_ICON)
	b.check:Hide()
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", -2, 2)
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	b:SetScript("OnEnter", ShowTooltip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

local function GetButton(pool, i, parent)
	if not pool[i] then
		pool[i] = CreateItemButton(parent)
	end
	return pool[i]
end

-- item = { icon, link, count } oder nil für einen leeren Platzhalter
local function SetButton(b, item, marked)
	b.link = item and item.link
	b.icon:SetShown(item ~= nil)
	b.icon:SetTexture(item and (item.icon or "Interface\\Icons\\INV_Misc_QuestionMark") or nil)
	b.count:SetText(item and item.count and item.count > 1 and item.count or "")
	b.mark:SetShown(marked and true or false)
	b.check:SetShown(marked and true or false)
	b:Show()
end

local function PlaceGrid(b, pos, cols)
	local col, row = pos % cols, math.floor(pos / cols)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", col * (SIZE + GAP), -row * (SIZE + GAP))
end

local function HideFrom(pool, first)
	for i = first, #pool do
		pool[i]:Hide()
	end
end

-- Für die Twink-Ansicht (AltView.lua)
UI.Items = { Get = GetButton, Set = SetButton, HideFrom = HideFrom, SIZE = SIZE, GAP = GAP, PAD = PAD }

local function GridHeight(rows)
	return rows * (SIZE + GAP) - GAP
end

-- Drop-Fenster ----------------------------------------------------------

local DROP_INNER = DROP_COLS * (SIZE + GAP) - GAP
-- Fußbereich: Knopfzeile, Optionen-Schalter, (aufgeklappt) drei Checkboxen, Statuszeile
local function BottomHeight()
	return PAD + (ns.db.showOptions and 142 or 68)
end
local drop = MakeWindow("MahonebankDropFrame", DROP_INNER + PAD * 2, 300, L.DROP_TITLE)

local function BagEntry(s)
	return { id = s.id, link = s.link, icon = s.icon, count = s.count, bag = s.bag, slot = s.slot }
end

-- Gezogenes Item übernehmen; der Quellstapel bleibt physisch in der Tasche
local function AcceptCursorItem()
	local kind, id, link = GetCursorInfo()
	if kind ~= "item" or not id then
		return
	end
	local s = Containers.FindDragSource(id, function(slot)
		return Queue.HasStack(ns.char.queues, "toBank", slot.bag, slot.slot)
	end)
	ClearCursor()
	if not s then
		ns.Print(L.NOT_IN_BAGS)
		return
	end
	local entry = BagEntry(s)
	entry.link = entry.link or link
	Queue.Add(ns.char.queues, "toBank", entry)
	UI.Refresh()
end

local function HeadIcon(path)
	local tex = drop:CreateTexture(nil, "ARTWORK")
	tex:SetSize(HEAD_ICON, HEAD_ICON)
	tex:SetTexture(path)
	tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	return tex
end

-- Pfeil als großes »/« – beide Zeichen liegen in Windows-1252, anders als →
local function HeadArrow(pointsLeft)
	local fs = drop:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	local font, _, flags = fs:GetFont()
	fs:SetFont(font, ARROW_SIZE, flags)
	fs:SetText(pointsLeft and "\194\171" or "\194\187")
	return fs
end

-- Kopfzeile: Bank links, Tasche rechts, der Pfeil zeigt die Richtung.
-- side "LEFT": [Bank][→][Tasche] Text, linksbündig; "RIGHT": Text [Bank][←][Tasche], rechtsbündig
local function MakeSection(dir, label, hint, side)
	local sec = { dir = dir, side = side, acceptsDrop = dir == "toBank", buttons = {} }
	sec.bankIcon = HeadIcon(BANK_ICON)
	sec.arrow = HeadArrow(side == "RIGHT")
	sec.bagsIcon = HeadIcon(BAGS_ICON)
	sec.label = drop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	sec.label:SetText(label)
	sec.hint = drop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	sec.hint:SetText(hint)
	sec.arrow:SetPoint("LEFT", sec.bankIcon, "RIGHT", 2, 0)
	sec.bagsIcon:SetPoint("LEFT", sec.arrow, "RIGHT", 2, 0)
	if side == "LEFT" then
		sec.anchor = sec.bankIcon
		sec.label:SetPoint("LEFT", sec.bagsIcon, "RIGHT", 6, 0)
		sec.hint:SetPoint("TOPLEFT", sec.bankIcon, "BOTTOMLEFT", 0, -2)
		sec.hint:SetJustifyH("LEFT")
	else
		-- rechts verankert: Tasche außen, Pfeil und Bank davor
		sec.arrow:ClearAllPoints()
		sec.bagsIcon:ClearAllPoints()
		sec.anchor = sec.bagsIcon
		sec.arrow:SetPoint("RIGHT", sec.bagsIcon, "LEFT", -2, 0)
		sec.bankIcon:SetPoint("RIGHT", sec.arrow, "LEFT", -2, 0)
		sec.label:SetPoint("RIGHT", sec.bankIcon, "LEFT", -6, 0)
		sec.hint:SetPoint("TOPRIGHT", sec.bagsIcon, "BOTTOMRIGHT", 0, -2)
		sec.hint:SetJustifyH("RIGHT")
	end
	sec.zone = CreateFrame("Frame", nil, drop)
	sec.zone:SetWidth(DROP_INNER)
	sec.zone:EnableMouse(true)
	if sec.acceptsDrop then
		sec.zone:SetScript("OnReceiveDrag", AcceptCursorItem)
		sec.zone:SetScript("OnMouseUp", AcceptCursorItem)
	end
	return sec
end

-- Oben Bank Out (aus der Bank in die Tasche), unten Bank In (in die Bank)
local sections = {
	MakeSection("toBags", L.SEC_TOBAGS, L.HINT_TOBAGS, "LEFT"),
	MakeSection("toBank", L.SEC_TOBANK, L.HINT_TOBANK, "RIGHT"),
}

local function OnQueueButtonClick(self, button)
	if self.acceptsDrop and GetCursorInfo() then
		AcceptCursorItem()
	elseif button == "RightButton" and self.entry then
		Queue.RemoveEntry(ns.char.queues, self.dir, self.entry)
		GameTooltip_Hide()
		UI.Refresh()
	end
end

local status = drop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetWidth(DROP_INNER)
status:SetJustifyH("LEFT")

local dropChecks = {
	MakeOptionCheck(drop, "autoSwap", L.AUTO),
	MakeOptionCheck(drop, "bankWithDrop", L.BANK_WITH_DROP),
	MakeOptionCheck(drop, "openWithBags", L.OPEN_WITH_BAGS),
}

-- Aufklapp-Schalter für die Optionen, Zustand account-weit gemerkt
local optionsToggle = CreateFrame("Button", nil, drop)
optionsToggle:SetSize(14, 14)
optionsToggle:SetPoint("BOTTOMLEFT", PAD, PAD + 26)
optionsToggle:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
local optionsLabel = optionsToggle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
optionsLabel:SetPoint("LEFT", optionsToggle, "RIGHT", 4, 0)
optionsLabel:SetText(L.OPTIONS)

local function LayoutFooter()
	local open = ns.db.showOptions
	local tex = open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up"
	optionsToggle:SetNormalTexture(tex)
	for i, check in ipairs(dropChecks) do
		check:ClearAllPoints()
		check:SetPoint("BOTTOMLEFT", PAD - 4, PAD + 46 + (#dropChecks - i) * 24)
		check:SetShown(open)
	end
	status:ClearAllPoints()
	status:SetPoint("BOTTOMLEFT", PAD, PAD + (open and 122 or 48))
end

optionsToggle:SetScript("OnClick", function()
	ns.db.showOptions = not ns.db.showOptions
	UI.Refresh()
end)

local bankButton = CreateFrame("Button", nil, drop, "UIPanelButtonTemplate")
bankButton:SetSize(80, 22)
bankButton:SetPoint("BOTTOMLEFT", PAD, PAD - 4)
bankButton:SetText(L.BTN_BANK)
bankButton:SetScript("OnClick", function()
	UI.ToggleBank()
end)

local swapButton = CreateFrame("Button", nil, drop, "UIPanelButtonTemplate")
swapButton:SetSize(120, 22)
swapButton:SetPoint("BOTTOMRIGHT", -PAD, PAD - 4)
swapButton:SetText(L.SWAP_NOW)
swapButton:SetScript("OnClick", function()
	ns.Swap.Start(true)
end)

-- Festes Raster: immer eine freie Reihe unter dem letzten Eintrag
local function RefreshSection(sec, y)
	sec.anchor:ClearAllPoints()
	if sec.side == "LEFT" then
		sec.anchor:SetPoint("TOPLEFT", PAD, y)
	else
		sec.anchor:SetPoint("TOPRIGHT", -PAD, y)
	end
	y = y - HEAD_ICON - 16
	local list = ns.char.queues[sec.dir]
	local rows = math.floor(#list / DROP_COLS) + 1
	sec.zone:ClearAllPoints()
	sec.zone:SetPoint("TOPLEFT", PAD, y)
	sec.zone:SetHeight(GridHeight(rows))
	for i = 1, rows * DROP_COLS do
		local b = GetButton(sec.buttons, i, sec.zone)
		local e = list[i]
		b.dir, b.entry, b.acceptsDrop = sec.dir, e, sec.acceptsDrop
		b.hint = L.TIP_REMOVE
		b:SetScript("OnClick", OnQueueButtonClick)
		if sec.acceptsDrop then
			b:SetScript("OnReceiveDrag", AcceptCursorItem)
		end
		local item
		if e then
			local count = sec.dir == "toBank" and Containers.CountAt(e.bag, e.slot, e.id) or e.count
			item = { icon = e.icon, link = e.link, count = count }
		end
		SetButton(b, item, false)
		if item then
			b.count:SetText(item.count or "") -- Anzahl immer zeigen, auch 1
		end
		PlaceGrid(b, i - 1, DROP_COLS)
	end
	HideFrom(sec.buttons, rows * DROP_COLS + 1)
	return y - GridHeight(rows) - 10
end

local function RefreshDrop()
	local y = -30
	for _, sec in ipairs(sections) do
		y = RefreshSection(sec, y)
	end
	LayoutFooter()
	drop:SetHeight(-y + BottomHeight())
	local q = ns.char.queues
	if ns.Swap.IsRunning() then
		local stored, fetched = ns.Swap.Progress()
		status:SetText(L.STATUS_RUN:format(fetched, stored))
	elseif Queue.HasWork(q) then
		status:SetText(L.STATUS_NEXT:format(#q.toBags, #q.toBank))
	else
		status:SetText(L.STATUS_EMPTY)
	end
	SyncOptions()
	swapButton:SetEnabled(ns.bankOpen and Queue.HasWork(q) and not ns.Swap.IsRunning() or false)
end

-- Bankfenster -----------------------------------------------------------

local bank = MakeWindow("MahonebankBankFrame", MIN_BANK_WIDTH, 540, L.BANK_TITLE)

local stand = bank:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
stand:SetPoint("TOPLEFT", PAD, -32)
local freeText = bank:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
freeText:SetPoint("LEFT", stand, "RIGHT", 16, 0)

local scroll = CreateFrame("ScrollFrame", nil, bank, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", PAD, -50)
scroll:SetPoint("BOTTOMRIGHT", -PAD - 24, PAD)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(1, 1)
scroll:SetScrollChild(content)

local bankButtons = {}

local function OnBankButtonClick(self, button)
	if button ~= "LeftButton" or not self.item then
		return
	end
	local item = self.item
	Queue.Toggle(ns.char.queues, "toBags", {
		id = item.id, link = item.link, icon = item.icon, count = item.count, bag = self.bag, slot = self.slot,
	})
	UI.Refresh()
end

-- Alle Bank-Slots in EINEM Raster wie in Blizzards Bankfenster, leere Slots an ihrer Stelle
local function RefreshBank()
	local cache = ns.char.cache
	if cache.time then
		stand:SetText(L.CACHE_TIME:format(date(L.DATE_FORMAT, cache.time)))
		freeText:SetText(L.CACHE_FREE:format(cache.free or 0, cache.total or 0))
	else
		stand:SetText(L.CACHE_NEVER)
		freeText:SetText("")
	end
	local q = ns.char.queues
	local layout = Layout.Chain(cache.containers)
	local i = 0
	for _, c in ipairs(cache.containers) do
		for slot = 1, c.size do
			i = i + 1
			local b = GetButton(bankButtons, i, content)
			local item = c.slots[slot]
			local p = layout.map[Layout.Key(c.bag, slot)]
			b.bag, b.slot, b.item = c.bag, slot, item
			b.hint = L.TIP_TOGGLE
			b:SetScript("OnClick", OnBankButtonClick)
			SetButton(b, item, item and Queue.HasStack(q, "toBags", c.bag, slot))
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", (p.col - 1) * (SIZE + GAP), (1 - p.row) * (SIZE + GAP))
		end
	end
	HideFrom(bankButtons, i + 1)
	local inner = layout.cols * (SIZE + GAP) - GAP
	content:SetSize(inner, math.max(1, layout.rows * (SIZE + GAP)))
	bank:SetWidth(math.max(MIN_BANK_WIDTH, inner + PAD * 2 + 24))
end

bank:SetScript("OnShow", RefreshBank)

drop:SetScript("OnShow", function()
	RefreshDrop()
	if ns.db.bankWithDrop then
		bank:Show()
	end
end)
local openedByBags = false -- Drop-Fenster wurde von den Taschen geöffnet und schließt mit ihnen

drop:SetScript("OnHide", function()
	openedByBags = false
	if ns.db.bankWithDrop then
		bank:Hide()
	end
end)

-- Alt+Klick auf Taschen-Items -------------------------------------------

local hookedButtons = {} -- Blizzard-Item-Knopf -> eigene Markierung

local function ButtonSlot(button)
	local ok, bag = pcall(function()
		if button.GetBagID then
			return button:GetBagID()
		end
		return button:GetParent():GetID()
	end)
	if ok then
		return bag, button:GetID()
	end
end

-- Post-Hook: bag/slot erst zur Klickzeit lesen, Knöpfe werden recycelt
local function OnBagItemClick(button, mouse)
	if mouse ~= "LeftButton" or not IsAltKeyDown() then
		return
	end
	local bag, slot = ButtonSlot(button)
	if not Containers.IsBag(bag) or not slot then
		return
	end
	if GetCursorInfo() then
		ClearCursor()
	end
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) then
		return
	end
	Queue.Toggle(ns.char.queues, "toBank", {
		id = info.itemID, link = info.hyperlink, icon = info.iconFileID, count = info.stackCount or 1,
		bag = bag, slot = slot,
	})
	UI.Refresh()
end

local function HookItemButton(button)
	if hookedButtons[button] or not button.HookScript then
		return
	end
	button:HookScript("OnClick", OnBagItemClick)
	local mark = button:CreateTexture(nil, "OVERLAY", nil, 7)
	mark:SetSize(14, 14)
	mark:SetPoint("TOPLEFT", -2, 2)
	mark:SetTexture(CHECK_ICON)
	mark:Hide()
	hookedButtons[button] = mark
end

local bagFrames = {}

-- Neue Knöpfe hooken und die Häkchen der vorgemerkten Stapel setzen
local function UpdateBagButtons()
	if not ns.char then
		return
	end
	for _, frame in ipairs(bagFrames) do
		if frame:IsShown() then
			Containers.ForEachItemButton(frame, HookItemButton)
		end
	end
	local q = ns.char.queues
	for button, mark in pairs(hookedButtons) do
		local marked = false
		if button:IsVisible() then
			local bag, slot = ButtonSlot(button)
			marked = Containers.IsBag(bag) and Queue.HasStack(q, "toBank", bag, slot)
		end
		mark:SetShown(marked and true or false)
	end
end

-- Knopf am Taschenfenster -----------------------------------------------

-- Bank-Icon wie im Drop-Fenster, dunkle Fläche und Aktionsknopf-Rahmen darum
local bagButton = CreateFrame("Button", "MahonebankBagButton", UIParent)
bagButton:SetSize(BAG_BUTTON_SIZE, BAG_BUTTON_SIZE)
bagButton:Hide()
local bagBack = bagButton:CreateTexture(nil, "BACKGROUND")
bagBack:SetPoint("TOPLEFT", -2, 2)
bagBack:SetPoint("BOTTOMRIGHT", 2, -2)
bagBack:SetColorTexture(0, 0, 0, 0.8)
local bagIcon = bagButton:CreateTexture(nil, "ARTWORK")
bagIcon:SetAllPoints()
bagIcon:SetTexture(BANK_ICON)
bagIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
local bagBorder = bagButton:CreateTexture(nil, "OVERLAY")
bagBorder:SetPoint("CENTER")
bagBorder:SetSize(BAG_BUTTON_SIZE * 1.8, BAG_BUTTON_SIZE * 1.8)
bagBorder:SetTexture(BAG_BUTTON_BORDER)
bagButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
bagButton:SetScript("OnClick", function()
	UI.ToggleDrop()
end)
bagButton:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText("Mahonebank")
	GameTooltip:AddLine(L.TIP_BAGBUTTON, 1, 1, 1)
	GameTooltip:AddLine(L.TIP_ALTCLICK, 0.5, 0.8, 1, true)
	GameTooltip:Show()
end)
bagButton:SetScript("OnLeave", GameTooltip_Hide)

-- Links neben den Schließen-Knopf des gerade sichtbaren Taschenfensters
local function DockTo(frame)
	local close = frame.CloseButton or (frame:GetName() and _G[frame:GetName() .. "CloseButton"])
	bagButton:SetParent(frame)
	-- Rahmen und Titelleiste liegen in Forever höher als frame+10, daher über den Schließen-Knopf heben
	bagButton:SetFrameStrata(frame:GetFrameStrata())
	bagButton:SetFrameLevel(math.max(frame:GetFrameLevel(), close and close:GetFrameLevel() or 0) + 10)
	bagButton:ClearAllPoints()
	if close then
		bagButton:SetPoint("RIGHT", close, "LEFT", -2, 0)
	else
		bagButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -26, -4)
	end
	bagButton.owner = frame
	bagButton:Show()
end

local dockFrames = {} -- Reihenfolge = Vorrang: kombinierter Rucksack vor der Einzeltasche

-- An das erste wirklich sichtbare Taschenfenster docken. IsVisible statt IsShown:
-- im Kombi-Modus kann ContainerFrame1 "shown" sein, ohne zu sehen zu sein.
local function Redock()
	for _, frame in ipairs(dockFrames) do
		if frame:IsVisible() then
			if bagButton.owner ~= frame or not bagButton:IsShown() then
				DockTo(frame)
			end
			return
		end
	end
	bagButton.owner = nil
	bagButton:Hide()
end

-- Sofort und nochmal im nächsten Frame, falls Blizzard die Fenster nacheinander umschaltet
local function RedockSoon()
	Redock()
	C_Timer.After(0, Redock)
end

local function OnBagFrameShow()
	UpdateBagButtons()
	C_Timer.After(0, UpdateBagButtons) -- Knöpfe werden teils erst nach OnShow belegt
end

-- Ist noch irgendein Taschenfenster des Spielers offen? (Bankfächer zählen nicht)
local function AnyBagFrameShown()
	for _, frame in ipairs(bagFrames) do
		if frame:IsShown() and (frame == ContainerFrameCombinedBags or Containers.IsBag(frame:GetID())) then
			return true
		end
	end
	return false
end

-- Fenster, die die Taschen mitöffnen, ohne dass Drop & Swap gebraucht wird
local INTERACTION_TYPES = { "Merchant", "MailInfo", "Auctioneer", "TradePartner", "GuildBanker", "VoidStorageBanker", "ItemUpgrade", "ScrappingMachine" }
local INTERACTION_FRAMES = { "MerchantFrame", "MailFrame", "AuctionHouseFrame", "AuctionFrame", "TradeFrame", "GuildBankFrame" }

-- Händler, Post, AH usw. offen? Die Bank selbst zählt nicht, dort ist das Fenster gewollt.
local function OtherInteractionActive()
	if ns.bankOpen then
		return false
	end
	local types = Enum and Enum.PlayerInteractionType
	if ns.interaction ~= nil and types then
		for _, key in ipairs(INTERACTION_TYPES) do
			if types[key] ~= nil and types[key] == ns.interaction then
				return true
			end
		end
	end
	for _, name in ipairs(INTERACTION_FRAMES) do
		local frame = _G[name]
		if frame and frame:IsShown() then
			return true
		end
	end
	return false
end

-- Erst im nächsten Frame entscheiden: Interaktions-Event und Taschen-OnShow kommen in wechselnder Reihenfolge
local function OpenWithBags()
	if not ns.db.openWithBags or drop:IsShown() then
		return
	end
	C_Timer.After(0, function()
		if drop:IsShown() or not AnyBagFrameShown() or OtherInteractionActive() then
			return
		end
		drop:Show()
		openedByBags = true
	end)
end

-- Erst im nächsten Frame prüfen: beim Umschalten der Taschen geht eins zu und das nächste auf
local function CloseWithBags()
	C_Timer.After(0, function()
		if openedByBags and not AnyBagFrameShown() then
			drop:Hide()
		end
	end)
end

local function HookBagFrame(frame, dock)
	if not frame or not frame.HookScript then
		return
	end
	bagFrames[#bagFrames + 1] = frame
	frame:HookScript("OnShow", OnBagFrameShow)
	frame:HookScript("OnHide", CloseWithBags)
	if dock then
		dockFrames[#dockFrames + 1] = frame
		frame:HookScript("OnShow", OpenWithBags)
		frame:HookScript("OnShow", RedockSoon)
		frame:HookScript("OnHide", RedockSoon)
		Redock()
	end
end

-- Öffentlich ------------------------------------------------------------

-- Manuell geöffnet bleibt das Fenster offen: OpenWithBags markiert nur, was es selbst öffnet
function UI.ToggleDrop()
	drop:SetShown(not drop:IsShown())
end

function UI.ToggleBank()
	bank:SetShown(not bank:IsShown())
end

function UI.Refresh()
	if not ns.char then
		return
	end
	if drop:IsShown() then
		RefreshDrop()
	end
	if bank:IsShown() then
		RefreshBank()
	end
	UpdateBagButtons()
end

-- Für /mbank dump: wo der Bagknopf hängt und ob er zu sehen ist
function UI.DumpBagButton()
	local owner = bagButton.owner
	local tex = (bagIcon.GetTextureFileID and bagIcon:GetTextureFileID()) or (bagIcon:GetTexture())
	ns.Print(("Bag button: owner=%s shown=%s visible=%s pos=%s,%s level=%s strata=%s texture=%s"):format(
		owner and (owner:GetName() or "?") or "none", tostring((bagButton:IsShown())), tostring((bagButton:IsVisible())),
		tostring((bagButton:GetLeft())), tostring((bagButton:GetTop())), tostring((bagButton:GetFrameLevel())),
		tostring((bagButton:GetFrameStrata())), tostring(tex)))
	if owner then
		local close = owner.CloseButton
		ns.Print(("Bag frame level: frame=%s strata=%s close=%s"):format(tostring((owner:GetFrameLevel())),
			tostring((owner:GetFrameStrata())), close and tostring((close:GetFrameLevel())) or "no CloseButton"))
	end
	local frames = {}
	for _, frame in ipairs(dockFrames) do
		frames[#frames + 1] = ("%s shown=%s visible=%s"):format(frame:GetName() or "?",
			tostring((frame:IsShown())), tostring((frame:IsVisible())))
	end
	ns.Print("Bag frames: " .. (#frames > 0 and table.concat(frames, ", ") or "none found"))
end

function UI.ResetPositions()
	wipe(ns.char.pos)
	RestorePosition(drop)
	RestorePosition(bank)
end

-- Einstellungs-Panel (Esc → Optionen → AddOns) ------------------------

local panel = CreateFrame("Frame", "MahonebankOptionsPanel")
local category

local function BuildPanel()
	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText(L.DROP_TITLE)
	local y = -48
	for _, opt in ipairs({ { "autoSwap", L.AUTO }, { "bankWithDrop", L.BANK_WITH_DROP }, { "openWithBags", L.OPEN_WITH_BAGS }, { "tooltip", L.TOOLTIP } }) do
		MakeOptionCheck(panel, opt[1], opt[2]):SetPoint("TOPLEFT", 12, y)
		y = y - 28
	end
	local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	reset:SetSize(220, 22)
	reset:SetPoint("TOPLEFT", 16, y - 8)
	reset:SetText(L.RESET_POSITIONS)
	reset:SetScript("OnClick", function()
		UI.ResetPositions()
		ns.Print(L.RESET)
	end)
	local help = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	help:SetPoint("TOPLEFT", 16, y - 48)
	help:SetWidth(560)
	help:SetJustifyH("LEFT")
	help:SetText(table.concat(L.HELP, "\n"))
	panel:SetScript("OnShow", SyncOptions)
end

-- Neue Settings-API, sonst die alte Interface-Optionen-Liste
local function RegisterPanel()
	if Settings and Settings.RegisterCanvasLayoutCategory then
		category = Settings.RegisterCanvasLayoutCategory(panel, "Mahonebank")
		Settings.RegisterAddOnCategory(category)
	elseif InterfaceOptions_AddCategory then
		panel.name = "Mahonebank"
		InterfaceOptions_AddCategory(panel)
	end
end

function UI.OpenOptions()
	if category and Settings and Settings.OpenToCategory then
		local id = category.GetID and category:GetID() or category.ID
		pcall(Settings.OpenToCategory, id)
	elseif InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(panel)
	end
end

function UI.Init()
	RestorePosition(drop)
	RestorePosition(bank)
	BuildPanel()
	RegisterPanel()
	HookBagFrame(ContainerFrameCombinedBags, true)
	HookBagFrame(ContainerFrame1, true)
	for i = 2, NUM_CONTAINER_FRAMES or 13 do
		HookBagFrame(_G["ContainerFrame" .. i], false)
	end
	UpdateBagButtons()
end
