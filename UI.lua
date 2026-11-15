-- Knopf am Taschenfenster, Drop-Fenster und Bankfenster.
-- Nur eigene Frames und HookScript, keine Blizzard-Funktion wird ersetzt.
local _, ns = ...
local L = ns.L
local Queue = ns.Queue
local Containers = ns.Containers

local UI = {}
ns.UI = UI

local PAD = 12
local DROP_COLS, DROP_SIZE = 8, 32
local BANK_COLS, BANK_SIZE = 14, 34
local GAP = 4
local BAG_ICON = "Interface\\Icons\\INV_Misc_Bag_10_Blue"
local CHECK_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"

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

local function CreateItemButton(parent, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- grüner Rahmen für vorgemerkte Items
	b.mark = b:CreateTexture(nil, "BACKGROUND")
	b.mark:SetPoint("TOPLEFT", -2, 2)
	b.mark:SetPoint("BOTTOMRIGHT", 2, -2)
	b.mark:SetColorTexture(0.1, 0.9, 0.1, 1)
	b.mark:Hide()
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

local function GetButton(pool, i, parent, size)
	if not pool[i] then
		pool[i] = CreateItemButton(parent, size)
	end
	return pool[i]
end

local function SetButton(b, icon, link, count, marked)
	b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
	b.link = link
	b.count:SetText(count and count > 1 and count or "")
	b.mark:SetShown(marked and true or false)
	b.check:SetShown(marked and true or false)
	b:Show()
end

local function PlaceGrid(b, i, cols, size, x0, y0)
	local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", x0 + col * (size + GAP), y0 - row * (size + GAP))
end

local function HideFrom(pool, first)
	for i = first, #pool do
		pool[i]:Hide()
	end
end

-- Drop-Fenster ----------------------------------------------------------

local DROP_WIDTH = PAD * 2 + DROP_COLS * (DROP_SIZE + GAP) - GAP
local drop = MakeWindow("MahonebankDropFrame", DROP_WIDTH, 200, "Mahonebank")

-- Item vom Cursor übernehmen; es bleibt physisch in der Tasche
local function AcceptCursorItem()
	local kind, id, link = GetCursorInfo()
	if kind ~= "item" or not id then
		return
	end
	ClearCursor()
	local s = Containers.FindInBags(id)
	if not s then
		ns.Print(L.NOT_IN_BAGS)
		return
	end
	Queue.Add(ns.char.queues, "toBank", id, link or s.link, s.icon)
	UI.Refresh()
end

local function MakeSection(label, hint, acceptsDrop)
	local sec = {}
	sec.label = drop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	sec.zone = CreateFrame("Frame", nil, drop)
	sec.zone:SetWidth(DROP_WIDTH - PAD * 2)
	sec.zone:EnableMouse(true)
	local bg = sec.zone:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1, 0.05)
	sec.hint = sec.zone:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	sec.hint:SetPoint("CENTER")
	sec.hint:SetText(hint)
	sec.label:SetText(label)
	if acceptsDrop then
		sec.zone:SetScript("OnReceiveDrag", AcceptCursorItem)
		sec.zone:SetScript("OnMouseUp", AcceptCursorItem)
	end
	sec.acceptsDrop = acceptsDrop
	sec.buttons = {}
	return sec
end

local sections = {
	toBank = MakeSection(L.SEC_TOBANK, L.HINT_TOBANK, true),
	toBags = MakeSection(L.SEC_TOBAGS, L.HINT_TOBAGS, false),
}

local function OnQueueButtonClick(self, button)
	if self.acceptsDrop and GetCursorInfo() then
		AcceptCursorItem()
	elseif button == "RightButton" then
		Queue.Remove(ns.char.queues, self.dir, self.id)
		GameTooltip_Hide()
		UI.Refresh()
	end
end

local bankButton = CreateFrame("Button", nil, drop, "UIPanelButtonTemplate")
bankButton:SetSize(70, 22)
bankButton:SetPoint("BOTTOMRIGHT", -PAD, PAD - 4)
bankButton:SetText(L.BTN_BANK)
bankButton:SetScript("OnClick", function()
	UI.ToggleBank()
end)

local status = drop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", PAD, PAD + 2)
status:SetWidth(DROP_WIDTH - PAD * 2 - 76)
status:SetJustifyH("LEFT")

-- Anzahl für "→ Tasche" aus dem Bank-Cache
local function CountInCache(id)
	local n = 0
	for _, s in ipairs(ns.char.cache.slots) do
		if s.id == id then
			n = n + s.count
		end
	end
	return n
end

local function RefreshSection(dir, y)
	local sec = sections[dir]
	sec.label:ClearAllPoints()
	sec.label:SetPoint("TOPLEFT", PAD, y)
	y = y - 16
	local list = ns.char.queues[dir]
	local rows = math.max(1, math.ceil(#list / DROP_COLS))
	sec.zone:ClearAllPoints()
	sec.zone:SetPoint("TOPLEFT", PAD, y)
	sec.zone:SetHeight(rows * (DROP_SIZE + GAP) - GAP)
	sec.hint:SetShown(#list == 0)
	for i, e in ipairs(list) do
		local b = GetButton(sec.buttons, i, sec.zone, DROP_SIZE)
		b.dir, b.id, b.acceptsDrop = dir, e.id, sec.acceptsDrop
		b.hint = L.TIP_REMOVE
		b:SetScript("OnClick", OnQueueButtonClick)
		if sec.acceptsDrop then
			b:SetScript("OnReceiveDrag", AcceptCursorItem)
		end
		local count = dir == "toBank" and Containers.CountInBags(e.id) or CountInCache(e.id)
		SetButton(b, e.icon, e.link, count, false)
		b.count:SetText(count) -- Gesamtanzahl immer zeigen, auch 1 und 0
		PlaceGrid(b, i, DROP_COLS, DROP_SIZE, 0, 0)
	end
	HideFrom(sec.buttons, #list + 1)
	return y - rows * (DROP_SIZE + GAP) - 6
end

local function RefreshDrop()
	local y = RefreshSection("toBank", -30)
	y = RefreshSection("toBags", y)
	drop:SetHeight(-y + 30 + PAD)
	local q = ns.char.queues
	if ns.Swap.IsRunning() then
		status:SetText(L.STATUS_RUN:format(ns.Swap.Progress()))
	elseif Queue.HasWork(q) then
		status:SetText(L.STATUS_NEXT:format(#q.toBank, #q.toBags))
	else
		status:SetText(L.STATUS_EMPTY)
	end
end

drop:SetScript("OnShow", RefreshDrop)

-- Bankfenster -----------------------------------------------------------

local BANK_INNER = BANK_COLS * (BANK_SIZE + GAP) - GAP
local bank = MakeWindow("MahonebankBankFrame", BANK_INNER + PAD * 2 + 24, 460, L.BANK_TITLE)

local stand = bank:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
stand:SetPoint("TOPLEFT", PAD, -32)

local swapButton = CreateFrame("Button", nil, bank, "UIPanelButtonTemplate")
swapButton:SetSize(120, 22)
swapButton:SetPoint("TOPRIGHT", -PAD, -28)
swapButton:SetText(L.SWAP_NOW)
swapButton:SetScript("OnClick", function()
	ns.Swap.Start(true)
end)

local autoCheck = CreateFrame("CheckButton", nil, bank, "UICheckButtonTemplate")
autoCheck:SetSize(24, 24)
autoCheck:SetPoint("RIGHT", swapButton, "LEFT", -150, 0)
autoCheck:SetScript("OnClick", function(self)
	ns.db.autoSwap = self:GetChecked() and true or false
end)
local autoLabel = bank:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
autoLabel:SetPoint("LEFT", autoCheck, "RIGHT", 2, 0)
autoLabel:SetText(L.AUTO)

local scroll = CreateFrame("ScrollFrame", nil, bank, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", PAD, -58)
scroll:SetPoint("BOTTOMRIGHT", -PAD - 24, PAD)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(BANK_INNER, 1)
scroll:SetScrollChild(content)

local bankButtons = {}

local function OnBankButtonClick(self, button)
	if button ~= "LeftButton" then
		return
	end
	Queue.Toggle(ns.char.queues, "toBags", self.id, self.link, self.iconID)
	UI.Refresh()
end

local function RefreshBank()
	local cache = ns.char.cache
	if cache.time then
		stand:SetText(L.CACHE_TIME:format(date(L.DATE_FORMAT, cache.time)))
	else
		stand:SetText(L.CACHE_NEVER)
	end
	autoCheck:SetChecked(ns.db.autoSwap)
	swapButton:SetEnabled(ns.bankOpen and Queue.HasWork(ns.char.queues) and not ns.Swap.IsRunning() or false)
	local q = ns.char.queues
	for i, s in ipairs(cache.slots) do
		local b = GetButton(bankButtons, i, content, BANK_SIZE)
		b.id, b.iconID, b.hint = s.id, s.icon, L.TIP_TOGGLE
		b:SetScript("OnClick", OnBankButtonClick)
		SetButton(b, s.icon, s.link, s.count, Queue.Has(q, "toBags", s.id))
		PlaceGrid(b, i, BANK_COLS, BANK_SIZE, 0, 0)
	end
	HideFrom(bankButtons, #cache.slots + 1)
	content:SetHeight(math.max(1, math.ceil(#cache.slots / BANK_COLS) * (BANK_SIZE + GAP)))
end

bank:SetScript("OnShow", RefreshBank)

-- Knopf am Taschenfenster -----------------------------------------------

local bagButton = CreateFrame("Button", "MahonebankBagButton", UIParent)
bagButton:SetSize(20, 20)
bagButton:Hide()
local bagIcon = bagButton:CreateTexture(nil, "ARTWORK")
bagIcon:SetAllPoints()
bagIcon:SetTexture(BAG_ICON)
bagButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
bagButton:SetScript("OnClick", function()
	UI.ToggleDrop()
end)
bagButton:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText("Mahonebank")
	GameTooltip:AddLine(L.TIP_BAGBUTTON, 1, 1, 1)
	GameTooltip:Show()
end)
bagButton:SetScript("OnLeave", GameTooltip_Hide)

-- Links neben den Schließen-Knopf des gerade sichtbaren Taschenfensters
local function DockTo(frame)
	local close = frame.CloseButton or (frame:GetName() and _G[frame:GetName() .. "CloseButton"])
	bagButton:SetParent(frame)
	bagButton:SetFrameLevel(frame:GetFrameLevel() + 10)
	bagButton:ClearAllPoints()
	if close then
		bagButton:SetPoint("RIGHT", close, "LEFT", -2, 0)
	else
		bagButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -26, -4)
	end
	bagButton.owner = frame
	bagButton:Show()
end

local function HookBagFrame(frame)
	if not frame or not frame.HookScript then
		return
	end
	frame:HookScript("OnShow", DockTo)
	frame:HookScript("OnHide", function(self)
		if bagButton.owner == self then
			bagButton.owner = nil
			bagButton:Hide()
		end
	end)
	if frame:IsShown() then
		DockTo(frame)
	end
end

-- Öffentlich ------------------------------------------------------------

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
end

function UI.ResetPositions()
	wipe(ns.char.pos)
	RestorePosition(drop)
	RestorePosition(bank)
end

function UI.Init()
	RestorePosition(drop)
	RestorePosition(bank)
	HookBagFrame(ContainerFrameCombinedBags)
	HookBagFrame(ContainerFrame1)
end
