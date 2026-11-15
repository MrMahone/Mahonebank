-- Reine Tausch-Logik ohne WoW-API, damit sie außerhalb des Spiels testbar ist.
-- Vorgemerkt werden einzelne Stapel, nicht Item-IDs.
-- queues = { toBank = { entry… }, toBags = { entry… } }
-- entry  = { id, link, icon, count, bag, slot } (bag/slot: wo der Stapel zuletzt lag)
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

function Queue.FindStack(list, bag, slot)
	for i, e in ipairs(list) do
		if e.bag == bag and e.slot == slot then
			return i
		end
	end
end

function Queue.HasStack(queues, dir, bag, slot)
	return Queue.FindStack(queues[dir], bag, slot) ~= nil
end

-- Derselbe Stapel wird nur einmal vorgemerkt
function Queue.Add(queues, dir, entry)
	if Queue.HasStack(queues, dir, entry.bag, entry.slot) then
		return false
	end
	table.insert(queues[dir], entry)
	return true
end

function Queue.RemoveStack(queues, dir, bag, slot)
	local i = Queue.FindStack(queues[dir], bag, slot)
	if i then
		table.remove(queues[dir], i)
		return true
	end
	return false
end

function Queue.RemoveEntry(queues, dir, entry)
	for i, e in ipairs(queues[dir]) do
		if e == entry then
			table.remove(queues[dir], i)
			return true
		end
	end
	return false
end

-- Gibt true zurück, wenn der Stapel danach vorgemerkt ist
function Queue.Toggle(queues, dir, entry)
	if Queue.RemoveStack(queues, dir, entry.bag, entry.slot) then
		return false
	end
	Queue.Add(queues, dir, entry)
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

local function Key(bag, slot)
	return bag .. ":" .. slot
end

-- Ordnet jedem Eintrag einen Slot der Quelle zu; fehlt er im Ergebnis, ist der
-- Stapel verschwunden. Vorrang: exakt bag/slot mit gleicher ID, dann gleiche
-- ID und Anzahl, dann gleiche ID; jeder Slot wird nur einmal beansprucht.
-- arrived[id]: diese ID ist in diesem Besuch in die Quelle gewandert, dann nur
-- exakte Treffer, sonst würde der gerade abgelegte Stapel zurückwandern.
function Queue.Resolve(list, slots, arrived)
	local byKey, claimed, found = {}, {}, {}
	for _, s in ipairs(slots) do
		if s.id then
			byKey[Key(s.bag, s.slot)] = s
		end
	end
	for _, e in ipairs(list) do
		local s = byKey[Key(e.bag, e.slot)]
		if s and s.id == e.id and not claimed[s] then
			found[e], claimed[s] = s, true
		end
	end
	local function Pass(sameCount)
		for _, e in ipairs(list) do
			if not found[e] and not (arrived and arrived[e.id]) then
				for _, s in ipairs(slots) do
					if s.id == e.id and not claimed[s] and (not sameCount or s.count == e.count) then
						found[e], claimed[s] = s, true
						break
					end
				end
			end
		end
	end
	Pass(true)
	Pass(false)
	return found
end

local function ResolveDir(run, queues, dir, snap)
	return Queue.Resolve(queues[dir], snap[SOURCE[dir]], run and run.arrived[OTHER[dir]])
end

-- Entfernt verschwundene Stapel und führt bag/slot/count der übrigen nach
function Queue.Prune(queues, snap, run)
	local removed = 0
	for _, dir in ipairs(Queue.DIRS) do
		local found = ResolveDir(run, queues, dir, snap)
		local list = queues[dir]
		for i = #list, 1, -1 do
			local e, s = list[i], found[list[i]]
			if s then
				e.bag, e.slot, e.count = s.bag, s.slot, s.count
			else
				table.remove(list, i)
				removed = removed + 1
			end
		end
	end
	return removed
end

-- Zustand eines Bankbesuchs: Richtung des nächsten Zugs, übersprungene
-- Einträge, Zähler und angekommene IDs je Richtung
function Queue.NewRun()
	return {
		next = "toBank",
		skip = {},
		moved = { toBank = 0, toBags = 0 },
		arrived = { toBank = {}, toBags = {} },
	}
end

function Queue.Skip(run, entry)
	run.skip[entry] = true
end

-- Nächster Zug im Wechsel rein/raus. Ohne freien Platz im Ziel wird die
-- Richtung übersprungen. Rückgabe: move oder nil, busy (gelockte Stapel
-- vorhanden, Warten lohnt sich).
function Queue.NextMove(run, queues, snap)
	local anyBusy = false
	for _, dir in ipairs({ run.next, OTHER[run.next] }) do
		if (snap[FREE[dir]] or 0) > 0 then
			local found = ResolveDir(run, queues, dir, snap)
			for _, e in ipairs(queues[dir]) do
				local s = found[e]
				if s and not run.skip[e] then
					if not s.locked then
						run.next = OTHER[dir]
						return { dir = dir, entry = e, bag = s.bag, slot = s.slot, id = s.id, count = s.count }
					end
					anyBusy = true
				end
			end
		end
	end
	return nil, anyBusy
end

-- Bewertet einen Zug anhand des Quellslots danach (nil = leer).
-- "ok": bewegt, der Eintrag ist erledigt; "pending": noch gelockt, später
-- erneut prüfen; "failed": unverändert, Eintrag für diesen Besuch übersprungen.
function Queue.CheckMove(run, queues, move, after)
	if after and after.id == move.id and after.count == move.count then
		if after.locked then
			return "pending"
		end
		Queue.Skip(run, move.entry)
		return "failed"
	end
	run.moved[move.dir] = run.moved[move.dir] + 1
	run.arrived[move.dir][move.id] = true
	Queue.RemoveEntry(queues, move.dir, move.entry)
	return "ok"
end

-- Bilanz am Ende: eingelagert, geholt, liegen geblieben, übersprungen
function Queue.Summary(run, queues, snap)
	local left, failed = 0, 0
	for _, dir in ipairs(Queue.DIRS) do
		local found = ResolveDir(run, queues, dir, snap)
		for _, e in ipairs(queues[dir]) do
			if found[e] and not run.skip[e] then
				left = left + 1
			end
		end
	end
	for _ in pairs(run.skip) do
		failed = failed + 1
	end
	return run.moved.toBank, run.moved.toBags, left, failed
end

ns.Queue = Queue
return Queue
