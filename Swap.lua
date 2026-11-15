-- Tausch-Engine: erkennt den Bankbesuch, pflegt den Bank-Cache und führt
-- die Züge aus Queue.NextMove einzeln aus, jeweils nach Rückmeldung des Clients.
local _, ns = ...
local L = ns.L
local Queue = ns.Queue
local Containers = ns.Containers

local Swap = {}
ns.Swap = Swap

ns.BANK_EVENTS = {
	"PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
	"PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
	"BANKFRAME_OPENED",
	"BANKFRAME_CLOSED",
	"BAG_UPDATE_DELAYED",
	"PLAYERBANKSLOTS_CHANGED",
}

local RESULT_TIMEOUT = 1.5 -- Sekunden bis zur Prüfung ohne BAG_UPDATE_DELAYED
local RETRY_DELAY = 0.5
local MAX_RETRIES = 3 -- Prüfungen eines noch gelockten Slots
local MAX_WAITS = 6 -- Wartezyklen bei belegtem Cursor oder gelockten Kandidaten

local run, move
local token, retries, waits = 0, 0, 0

function Swap.IsRunning()
	return run ~= nil
end

function Swap.Progress()
	if run then
		return run.moved.toBank, run.moved.toBags
	end
	return 0, 0
end

-- Verzögerter Aufruf, verfällt sobald sich token ändert
local function Later(delay, fn)
	local mine = token
	C_Timer.After(delay, function()
		if mine == token then
			fn()
		end
	end)
end

local function Stop()
	run, move = nil, nil
	token = token + 1
	ns.UI.Refresh()
end

function Swap.Abort(reason)
	if not run then
		return
	end
	Stop()
	if reason then
		ns.Print(reason)
	end
end

local function Finish(snap)
	local stored, fetched, left, failed = Queue.Summary(run, ns.char.queues, snap)
	Stop()
	if stored + fetched + left + failed == 0 then
		return
	end
	ns.Print(L.DONE:format(stored, fetched))
	if left > 0 then
		ns.Print(L.LEFT:format(left))
	end
	if failed > 0 then
		ns.Print(L.FAILED:format(failed))
	end
end

local Resume

local function Step()
	if not run then
		return
	end
	if not ns.bankOpen then
		return Swap.Abort(L.ABORT_CLOSED)
	end
	if InCombatLockdown() then
		return Swap.Abort(L.ABORT_COMBAT)
	end
	if GetCursorInfo() then
		waits = waits + 1
		if waits > MAX_WAITS then
			return Swap.Abort(L.ABORT_CURSOR)
		end
		return Later(RETRY_DELAY, Step)
	end
	local snap = Containers.Snapshot()
	Queue.Prune(ns.char.queues, snap, run)
	local nextMove, busy = Queue.NextMove(run, ns.char.queues, snap)
	if not nextMove then
		if busy and waits < MAX_WAITS then
			waits = waits + 1
			return Later(RETRY_DELAY, Step)
		end
		return Finish(snap)
	end
	waits, retries = 0, 0
	move = nextMove
	Containers.Use(move.bag, move.slot)
	ns.UI.Refresh()
	Later(RESULT_TIMEOUT, Resume)
end

-- Nach BAG_UPDATE_DELAYED oder Timeout: Quellslot prüfen, dann nächster Zug
Resume = function()
	if not move then
		return
	end
	token = token + 1
	local info = C_Container.GetContainerItemInfo(move.bag, move.slot)
	local after = info and { id = info.itemID, count = info.stackCount, locked = info.isLocked }
	if Queue.CheckMove(run, ns.char.queues, move, after) == "pending" then
		retries = retries + 1
		if retries <= MAX_RETRIES then
			return Later(RESULT_TIMEOUT, Resume)
		end
		Queue.Skip(run, move.entry)
	end
	move = nil
	Later(0, Step)
end

function Swap.Start(manual)
	if run then
		return
	end
	if not ns.bankOpen then
		if manual then
			ns.Print(L.BANK_NOT_OPEN)
		end
		return
	end
	if not Queue.HasWork(ns.char.queues) then
		if manual then
			ns.Print(L.NOTHING)
		end
		return
	end
	run = Queue.NewRun()
	waits, retries = 0, 0
	token = token + 1
	ns.UI.Refresh()
	Step()
end

-- Bank-Cache: alle Slots je Container mit Stand und freien Plätzen.
-- Liefert die Bank keine Slots, bleibt der alte Stand.
local function UpdateCache()
	local bank, variant = Containers.Bank()
	local containers, free, total = Containers.ReadContainers(bank)
	if total == 0 then
		return
	end
	local cache = ns.char.cache
	cache.containers, cache.free, cache.total, cache.variant = containers, free, total, variant
	cache.time = time()
end

-- Raster aus Blizzards Bankfenster übernehmen; ohne vollständigen Scan bleibt der alte
-- Stand, die gelesene Spaltenzahl dient dann der Verkettung als Rückfall
local function ScanLayout()
	local layout, info = Containers.ScanBankLayout()
	local cache = ns.char.cache
	if layout then
		cache.layout = layout
	end
	if info.cols then
		cache.layoutCols = layout and layout.cols or cache.layoutCols or info.cols
	end
	ns.UI.Refresh()
end

local function BankOpened()
	if ns.bankOpen then
		return
	end
	ns.bankOpen = true
	UpdateCache()
	ns.UI.Refresh()
	C_Timer.After(0.2, function()
		if ns.bankOpen then
			ScanLayout()
		end
	end)
	if ns.db.autoSwap and Queue.HasWork(ns.char.queues) then
		C_Timer.After(0.3, function()
			Swap.Start(false)
		end)
	end
end

local function BankClosed()
	if not ns.bankOpen then
		return
	end
	ns.bankOpen = false
	Swap.Abort(L.ABORT_CLOSED)
	ns.UI.Refresh()
end

local function IsBanker(kind)
	return Enum and Enum.PlayerInteractionType and kind == Enum.PlayerInteractionType.Banker
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, arg)
	if not ns.char then
		return
	end
	if event == "BANKFRAME_OPENED" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and IsBanker(arg)) then
		BankOpened()
	elseif event == "BANKFRAME_CLOSED" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and IsBanker(arg)) then
		BankClosed()
	elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" then
		if ns.bankOpen then
			UpdateCache()
			ScanLayout() -- z.B. anderer Bank-Tab sichtbar oder Knöpfe erst jetzt positioniert
		end
		if move then
			Resume()
		end
		ns.UI.Refresh()
	end
end)

-- Nicht jeder Client kennt jedes Event, unbekannte werden übersprungen
function Swap.Init()
	for _, event in ipairs(ns.BANK_EVENTS) do
		if Containers.EventExists(event) then
			pcall(events.RegisterEvent, events, event)
		end
	end
end
