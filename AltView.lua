-- Reiter am Bankfenster: eigener Char (normale Bank) und je ein Reiter pro Twink.
-- Ein Twink-Reiter legt eine Ansicht mit dessen gespeicherter Bank oder Taschen über das Fenster.
-- Hängt an Blizzards Bankfenster (nur an der Bank) und am Mahonebank-Bankfenster (überall).
-- Nur eigene Frames und HookScript, am Blizzard-Fenster wird nichts ersetzt.
local _, ns = ...
local L = ns.L
local Alts = ns.Alts
local Layout = ns.Layout

local AltView = {}
ns.AltView = AltView

local TAB_SIZE = 36
local TAB_GAP = 6
local TAB_BORDER = "Interface\\Buttons\\UI-Quickslot2"
local CLASS_ICONS = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local OWN_ICON = "Interface\\Icons\\INV_Box_02"
local TITLE_HEIGHT = 24 -- Titelleiste bleibt frei (Schließen-Knopf, Verschieben)

local views = {} -- eine Ansicht je Fenster: { host, tabs, buttons, selected, mode, frame, … }

local function Items()
	return ns.UI.Items
end

local function ClassIcon(tex, class)
	local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
	if coords then
		tex:SetTexture(CLASS_ICONS)
		tex:SetTexCoord(unpack(coords))
	else
		tex:SetTexture(UNKNOWN_ICON)
		tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	end
end

local function ClassName(rec, key)
	local name = rec.name or key
	local color = rec.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[rec.class]
	if color and color.colorStr then
		return "|c" .. color.colorStr .. name .. "|r"
	end
	return name
end

-- Ansicht ---------------------------------------------------------------

local function GoldTooltip(self)
	local total, list = Alts.Gold(ns.db.chars)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddDoubleLine(L.ALT_GOLD_ALL, ns.Roster.FormatMoney(total), 1, 0.82, 0, 1, 1, 1)
	for _, entry in ipairs(list) do
		GameTooltip:AddDoubleLine(ClassName(entry, entry.key), ns.Roster.FormatMoney(entry.money), 1, 1, 1, 1, 1, 1)
	end
	GameTooltip:Show()
end

local function RefreshView(v)
	local rec = v.selected and ns.db.chars[v.selected]
	if not rec then
		return
	end
	local I = Items()
	local bankMode = v.mode == "bank"
	local containers = (bankMode and rec.bank or rec.bags) or {}
	local when = bankMode and rec.bankTime or rec.time
	v.header:SetText(L.ALT_TITLE:format(ClassName(rec, v.selected), bankMode and L.VIEW_BANK or L.VIEW_BAGS))
	if #containers > 0 and when then
		v.stand:SetText(L.CACHE_TIME:format(date(L.DATE_FORMAT, when)))
	else
		v.stand:SetText(bankMode and L.ALT_NOBANK or L.ALT_NOBAGS)
	end
	for m, b in pairs(v.modeButtons) do
		b:SetEnabled(m ~= v.mode)
	end
	local total = Alts.Gold(ns.db.chars)
	v.gold:SetText(L.ALT_GOLD:format(ns.Roster.FormatMoney(rec.money or 0), ns.Roster.FormatMoney(total)))
	local layout = Layout.Chain(containers)
	local step = I.SIZE + I.GAP
	local i = 0
	for _, c in ipairs(containers) do
		for slot = 1, c.size do
			i = i + 1
			local b = I.Get(v.buttons, i, v.content)
			local p = layout.map[Layout.Key(c.bag, slot)]
			b.hint = nil
			b:SetScript("OnClick", nil)
			I.Set(b, c.slots[slot], false)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", (p.col - 1) * step, (1 - p.row) * step)
		end
	end
	I.HideFrom(v.buttons, i + 1)
	v.content:SetSize(math.max(1, layout.cols * step), math.max(1, layout.rows * step))
	v.scroll:SetVerticalScroll(0)
end

local function BuildView(v)
	local I = Items()
	local host = v.host
	local f = CreateFrame("Frame", nil, host)
	f:SetPoint("TOPLEFT", 2, -TITLE_HEIGHT)
	f:SetPoint("BOTTOMRIGHT", -2, 2)
	f:SetFrameLevel(host:GetFrameLevel() + 100) -- über den Item-Knöpfen des Fensters
	f:EnableMouse(true) -- Klicks nicht an die verdeckte Bank durchreichen
	f:EnableMouseWheel(true)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0.05, 0.05, 0.06, 0.97)
	f:Hide()
	v.frame = f

	v.header = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	v.header:SetPoint("TOPLEFT", I.PAD, -I.PAD)
	v.stand = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	v.stand:SetPoint("TOPLEFT", v.header, "BOTTOMLEFT", 0, -4)

	v.modeButtons = {}
	local prev
	for _, m in ipairs({ "bags", "bank" }) do
		local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		b:SetSize(72, 22)
		b:SetText(m == "bank" and L.VIEW_BANK or L.VIEW_BAGS)
		if prev then
			b:SetPoint("RIGHT", prev, "LEFT", -4, 0)
		else
			b:SetPoint("TOPRIGHT", -I.PAD, -I.PAD + 2)
		end
		b:SetScript("OnClick", function()
			v.mode = m
			RefreshView(v)
		end)
		v.modeButtons[m], prev = b, b
	end

	v.gold = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	v.gold:SetPoint("BOTTOMLEFT", I.PAD, I.PAD)
	local goldHover = CreateFrame("Frame", nil, f)
	goldHover:SetAllPoints(v.gold)
	goldHover:EnableMouse(true)
	goldHover:SetScript("OnEnter", GoldTooltip)
	goldHover:SetScript("OnLeave", GameTooltip_Hide)

	v.scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
	v.scroll:SetPoint("TOPLEFT", I.PAD, -I.PAD - 40)
	v.scroll:SetPoint("BOTTOMRIGHT", -I.PAD - 24, I.PAD + 20)
	v.content = CreateFrame("Frame", nil, v.scroll)
	v.content:SetSize(1, 1)
	v.scroll:SetScrollChild(v.content)
end

-- Reiter ----------------------------------------------------------------

local function TabTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if not self.key then
		GameTooltip:AddLine(L.ALT_OWN)
	else
		local rec = ns.db.chars[self.key] or {}
		GameTooltip:AddLine(ClassName(rec, self.key))
		if rec.realm then
			GameTooltip:AddLine(rec.realm, 0.6, 0.6, 0.6)
		end
		GameTooltip:AddDoubleLine(L.ALT_GOLD_ONE, ns.Roster.FormatMoney(rec.money or 0), 1, 0.82, 0, 1, 1, 1)
		local bank = rec.bankTime and date(L.DATE_FORMAT, rec.bankTime) or L.CHARS_NOBANK
		GameTooltip:AddDoubleLine(L.VIEW_BANK, bank, 1, 0.82, 0, 1, 1, 1)
	end
	GameTooltip:Show()
end

local function UpdateTabs(v)
	for _, tab in ipairs(v.tabs) do
		tab:SetChecked(tab.key == v.selected)
	end
	v.frame:SetShown(v.selected ~= nil)
	if v.selected then
		RefreshView(v)
	end
end

local function GetTab(v, i)
	if v.tabs[i] then
		return v.tabs[i]
	end
	local tab = CreateFrame("CheckButton", nil, v.host)
	tab:SetSize(TAB_SIZE, TAB_SIZE)
	tab:SetFrameLevel(v.host:GetFrameLevel() + 110)
	tab.icon = tab:CreateTexture(nil, "ARTWORK")
	tab.icon:SetAllPoints()
	local border = tab:CreateTexture(nil, "OVERLAY")
	border:SetTexture(TAB_BORDER)
	border:SetPoint("TOPLEFT", -TAB_SIZE * 0.3, TAB_SIZE * 0.3)
	border:SetPoint("BOTTOMRIGHT", TAB_SIZE * 0.3, -TAB_SIZE * 0.3)
	-- Eigene Texturen mit Blend-Modus: SetCheckedTexture(pfad, "ADD") ignoriert den Modus,
	-- dann deckt der schwarze Hintergrund des Leuchtens das Symbol ab
	local highlight = tab:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	highlight:SetBlendMode("ADD")
	highlight:SetAllPoints()
	tab:SetHighlightTexture(highlight)
	local checked = tab:CreateTexture(nil, "OVERLAY", nil, 1)
	checked:SetTexture("Interface\\Buttons\\CheckButtonHilight")
	checked:SetBlendMode("ADD")
	checked:SetAllPoints()
	tab:SetCheckedTexture(checked)
	tab:SetScript("OnClick", function(self)
		v.selected = self.key
		UpdateTabs(v)
	end)
	tab:SetScript("OnEnter", TabTooltip)
	tab:SetScript("OnLeave", GameTooltip_Hide)
	v.tabs[i] = tab
	return tab
end

-- Rechter Rand von Blizzards Bankfach-Reitern, falls es welche gibt; unsere Spalte kommt daneben
local function BlizzardTabsRight(host)
	local right = host:GetRight() or 0
	local panel = host.BankPanel
	local pool = panel and panel.bankTabPool
	if pool and pool.EnumerateActive then
		for tab in pool:EnumerateActive() do
			if tab:IsShown() and tab:GetRight() then
				right = math.max(right, tab:GetRight())
			end
		end
	end
	local purchase = panel and panel.PurchaseTab
	if purchase and purchase:IsShown() and purchase:GetRight() then
		right = math.max(right, purchase:GetRight())
	end
	return right - (host:GetRight() or 0)
end

local function LayoutTabs(v)
	local current = ns.Roster.CurrentKey()
	local keys = { false } -- eigener Reiter zuerst
	for _, key in ipairs(Alts.Keys(ns.db.chars, current)) do
		if key ~= current then
			keys[#keys + 1] = key
		end
	end
	-- Ohne Twinks keine Reiter, den eigenen allein braucht niemand
	local count = #keys > 1 and #keys or 0
	local x = BlizzardTabsRight(v.host) + TAB_GAP
	for i = 1, count do
		local key = keys[i]
		local tab = GetTab(v, i)
		tab.key = key or nil
		if key then
			ClassIcon(tab.icon, ns.db.chars[key].class)
		else
			tab.icon:SetTexture(OWN_ICON)
			tab.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		end
		tab:ClearAllPoints()
		tab:SetPoint("TOPLEFT", v.host, "TOPRIGHT", x, -TITLE_HEIGHT - (i - 1) * (TAB_SIZE + TAB_GAP))
		tab:Show()
	end
	for i = count + 1, #v.tabs do
		v.tabs[i]:Hide()
	end
	if v.selected and not ns.db.chars[v.selected] then
		v.selected = nil
	end
	UpdateTabs(v)
end

local function Attach(host)
	if not host or not host.HookScript then
		return
	end
	local v = { host = host, tabs = {}, buttons = {}, mode = "bank" }
	BuildView(v)
	host:HookScript("OnShow", function()
		v.selected = nil
		LayoutTabs(v)
		-- Blizzards Bankfach-Reiter stehen erst nach dessen eigenem OnShow
		C_Timer.After(0, function()
			LayoutTabs(v)
		end)
	end)
	host:HookScript("OnHide", function()
		v.selected = nil
		v.frame:Hide()
	end)
	views[#views + 1] = v
end

function AltView.Init()
	Attach(BankFrame)
	Attach(MahonebankBankFrame)
end

-- Für /mbank dump
function AltView.Dump()
	for _, v in ipairs(views) do
		ns.Print(("Alt tabs: host=%s shown=%s tabs=%d blizzardTabsRight=%s"):format(v.host:GetName() or "?",
			tostring((v.host:IsShown())), #v.tabs, tostring(BlizzardTabsRight(v.host))))
	end
	if #views == 0 then
		ns.Print("Alt tabs: no bank window found")
	end
end
