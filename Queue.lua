-- Reine Tausch-Logik ohne WoW-API, damit sie außerhalb des Spiels testbar ist.
-- queues = { toBank = { {id, link, icon}, … }, toBags = { … } }
-- snap   = { bags = {slot…}, bank = {slot…}, freeBags = n, freeBank = n }
-- slot   = { bag, slot, id, count, locked }
local _, ns = ...
ns = ns or {}

local Queue = {}
Queue.DIRS = { "toBank", "toBags" }

local OTHER = { toBank = "toBags", toBags = "toBank" }
local SOURCE = { toBank = "bags", toBags = "bank" }
local FREE = { toBank = "freeBank", toBags = "freeBags" }

function Queue.New()
	return { toBank = {}, toBags = {} }
end

function Queue.Find(list, id)
	for i, e in ipairs(list) do
		if e.id == id then
			return i
		end
	end
end

function Queue.Has(queues, dir, id)
	return Queue.Find(queues[dir], id) ~= nil
end

-- Eine Item-ID steht höchstens in einer Richtung, sonst würde sie hin und her wandern
function Queue.Add(queues, dir, id, link, icon)
	Queue.Remove(queues, OTHER[dir], id)
	if Queue.Has(queues, dir, id) then
		return false
	end
	table.insert(queues[dir], { id = id, link = link, icon = icon })
	return true
end

function Queue.Remove(queues, dir, id)
	local i = Queue.Find(queues[dir], id)
	if i then
		table.remove(queues[dir], i)
		return true
	end
	return false
end

-- Gibt true zurück, wenn die ID danach vorgemerkt ist
function Queue.Toggle(queues, dir, id, link, icon)
	if Queue.Remove(queues, dir, id) then
		return false
	end
	Queue.Add(queues, dir, id, link, icon)
	return true
end

function Queue.Clear(queues)
	for _, dir in ipairs(Queue.DIRS) do
		for i = #queues[dir], 1, -1 do
			queues[dir][i] = nil
		end
	end
end

function Queue.HasWork(queues)
	return #queues.toBank > 0 or #queues.toBags > 0
end

local function Present(slots)
	local present = {}
	for _, s in ipairs(slots) do
		if s.id then
			present[s.id] = true
		end
	end
	return present
end

-- Entfernt Einträge, von denen keine Instanz mehr in der Quelle liegt
function Queue.Prune(queues, snap)
	local removed = 0
	for _, dir in ipairs(Queue.DIRS) do
		local present = Present(snap[SOURCE[dir]])
		local list = queues[dir]
		for i = #list, 1, -1 do
			if not present[list[i].id] then
				table.remove(list, i)
				removed = removed + 1
			end
		end
	end
	return removed
end

-- Zustand eines Bankbesuchs: Richtung des nächsten Zugs, Skip-Liste, Zähler
function Queue.NewRun()
	return {
		next = "toBank",
		skip = { toBank = {}, toBags = {} },
		moved = { toBank = 0, toBags = 0 },
	}
end

function Queue.Skip(run, dir, id)
	run.skip[dir][id] = true
end

-- Liefert den ersten freien Kandidaten und ob gelockte Kandidaten warten
local function Candidate(run, queues, dir, snap)
	local busy = false
	for _, s in ipairs(snap[SOURCE[dir]]) do
		if s.id and not run.skip[dir][s.id] and Queue.Has(queues, dir, s.id) then
			if not s.locked then
				return s, busy
			end
			busy = true
		end
	end
	return nil, busy
end

-- Nächster Zug im Wechsel rein/raus. Ohne freien Platz im Ziel wird die
-- Richtung übersprungen. Rückgabe: move oder nil, busy (gelockte Kandidaten
-- vorhanden, Warten lohnt sich).
function Queue.NextMove(run, queues, snap)
	local anyBusy = false
	for _, dir in ipairs({ run.next, OTHER[run.next] }) do
		if (snap[FREE[dir]] or 0) > 0 then
			local s, busy = Candidate(run, queues, dir, snap)
			if s then
				run.next = OTHER[dir]
				return { dir = dir, bag = s.bag, slot = s.slot, id = s.id, count = s.count }
			end
			anyBusy = anyBusy or busy
		end
	end
	return nil, anyBusy
end

-- Bewertet einen Zug anhand des Quellslots danach (nil = leer).
-- "ok": etwas hat sich bewegt; "pending": noch gelockt, später erneut prüfen;
-- "failed": unverändert, die ID wird für diesen Besuch übersprungen.
function Queue.CheckMove(run, move, after)
	if after and after.id == move.id and after.count == move.count then
		if after.locked then
			return "pending"
		end
		Queue.Skip(run, move.dir, move.id)
		return "failed"
	end
	run.moved[move.dir] = run.moved[move.dir] + 1
	return "ok"
end

-- Bilanz am Ende: eingelagert, geholt, liegen geblieben, übersprungen
function Queue.Summary(run, queues, snap)
	local left, failed = 0, 0
	for _, dir in ipairs(Queue.DIRS) do
		local present = Present(snap[SOURCE[dir]])
		for _, e in ipairs(queues[dir]) do
			if present[e.id] and not run.skip[dir][e.id] then
				left = left + 1
			end
		end
		for _ in pairs(run.skip[dir]) do
			failed = failed + 1
		end
	end
	return run.moved.toBank, run.moved.toBags, left, failed
end

ns.Queue = Queue
return Queue
