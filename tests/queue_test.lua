-- Aufruf aus dem Projektordner: lua5.1 tests/queue_test.lua
local Queue = dofile("Queue.lua")

local failed = 0
local function eq(name, got, want)
	if got ~= want then
		failed = failed + 1
		print(("FAIL %s: erwartet %s, bekommen %s"):format(name, tostring(want), tostring(got)))
	end
end

local function slot(bag, s, id, count, locked)
	return { bag = bag, slot = s, id = id, count = count or 1, locked = locked or false }
end

-- Eintrag für den Stapel, der gerade in diesem Slot liegt
local function stack(s)
	return { id = s.id, count = s.count, bag = s.bag, slot = s.slot }
end

local function queues(toBank, toBags)
	local q = Queue.New()
	for _, s in ipairs(toBank or {}) do
		Queue.Add(q, "toBank", stack(s))
	end
	for _, s in ipairs(toBags or {}) do
		Queue.Add(q, "toBags", stack(s))
	end
	return q
end

-- Führt einen Zug im Snapshot aus: Slot wandert ins Ziel, freie Plätze verschieben sich
local nextFree = 100
local function apply(snap, move)
	local from = move.dir == "toBank" and snap.bags or snap.bank
	local to = move.dir == "toBank" and snap.bank or snap.bags
	for i, s in ipairs(from) do
		if s.bag == move.bag and s.slot == move.slot then
			table.remove(from, i)
			nextFree = nextFree + 1
			table.insert(to, slot(move.dir == "toBank" and 6 or 0, nextFree, s.id, s.count))
			break
		end
	end
	if move.dir == "toBank" then
		snap.freeBank, snap.freeBags = snap.freeBank - 1, snap.freeBags + 1
	else
		snap.freeBags, snap.freeBank = snap.freeBags - 1, snap.freeBank + 1
	end
end

-- Spielt einen Besuch bis zum Ende durch, liefert die Zugfolge
local function play(run, q, snap, limit)
	local order = {}
	for _ = 1, limit or 20 do
		Queue.Prune(q, snap, run)
		local m = Queue.NextMove(run, q, snap)
		if not m then
			break
		end
		order[#order + 1] = (m.dir == "toBank" and "rein" or "raus") .. m.id .. "@" .. m.slot
		apply(snap, m)
		Queue.CheckMove(run, q, m, nil)
	end
	return table.concat(order, " ")
end

-- Verwaltung: Stapel einzeln, doppelt verhindert, Toggle
local q = Queue.New()
eq("add neu", Queue.Add(q, "toBank", { id = 10, count = 5, bag = 0, slot = 1 }), true)
eq("add doppelt", Queue.Add(q, "toBank", { id = 10, count = 5, bag = 0, slot = 1 }), false)
eq("add zweiter Stapel", Queue.Add(q, "toBank", { id = 10, count = 5, bag = 0, slot = 2 }), true)
eq("add Anzahl", #q.toBank, 2)
eq("toggle aus", Queue.Toggle(q, "toBank", { id = 10, bag = 0, slot = 1 }), false)
eq("toggle aus genau der Stapel", Queue.HasStack(q, "toBank", 0, 2), true)
eq("toggle an", Queue.Toggle(q, "toBank", { id = 10, bag = 0, slot = 1 }), true)
eq("haswork", Queue.HasWork(q), true)
Queue.Clear(q)
eq("clear", Queue.HasWork(q), false)

-- Nur der vorgemerkte Stapel wandert, der zweite mit gleicher ID bleibt
local bars1, bars2 = slot(6, 1, 7, 20), slot(6, 2, 7, 20)
q = queues({}, { bars2 })
local snap = { bags = {}, bank = { bars1, bars2 }, freeBags = 5, freeBank = 5 }
eq("einzelner Stapel", play(Queue.NewRun(), q, snap), "raus7@2")
eq("anderer Stapel bleibt", #snap.bank, 1)
eq("anderer Stapel Slot", snap.bank[1].slot, 1)

-- Wechsel rein/raus
q = queues({ slot(0, 1, 1), slot(0, 2, 2) }, { slot(6, 1, 3), slot(6, 2, 4) })
snap = {
	bags = { slot(0, 1, 1), slot(0, 2, 2), slot(0, 3, 9) },
	bank = { slot(6, 1, 3), slot(6, 2, 4), slot(6, 3, 8) },
	freeBags = 5, freeBank = 5,
}
local run = Queue.NewRun()
eq("Wechsel Reihenfolge", play(run, q, snap), "rein1@1 raus3@1 rein2@2 raus4@2")
local stored, fetched, left, skipped = Queue.Summary(run, q, snap)
eq("Wechsel Bilanz", stored .. "/" .. fetched .. "/" .. left .. "/" .. skipped, "2/2/0/0")
eq("Wechsel Queues leer", Queue.HasWork(q), false)

-- Auflösung: exakt, dann gleiche Anzahl, dann gleiche ID, sonst verschwunden
local function resolved(list, slots, arrived)
	local found = Queue.Resolve(list, slots, arrived)
	local out = {}
	for _, e in ipairs(list) do
		out[#out + 1] = found[e] and found[e].slot or "-"
	end
	return table.concat(out, ",")
end
local slots = { slot(0, 1, 5, 3), slot(0, 2, 5, 20), slot(0, 3, 5, 7), slot(0, 4, 8, 1) }
eq("exakt", resolved({ { id = 5, count = 99, bag = 0, slot = 3 } }, slots), "3")
eq("gleiche Anzahl vor beliebig", resolved({ { id = 5, count = 20, bag = 0, slot = 4 } }, slots), "2")
eq("beliebig mit gleicher ID", resolved({ { id = 5, count = 99, bag = 1, slot = 1 } }, slots), "1")
eq("verschwunden", resolved({ { id = 6, count = 1, bag = 0, slot = 1 } }, slots), "-")
eq("exakt beansprucht zuerst", resolved({
	{ id = 5, count = 7, bag = 2, slot = 9 },
	{ id = 5, count = 7, bag = 0, slot = 3 },
}, slots), "1,3")
eq("jeder Slot nur einmal", resolved({
	{ id = 8, count = 1, bag = 0, slot = 4 },
	{ id = 8, count = 1, bag = 0, slot = 9 },
}, slots), "4,-")
eq("angekommen nur exakt", resolved({
	{ id = 5, count = 3, bag = 0, slot = 1 },
	{ id = 5, count = 20, bag = 9, slot = 9 },
}, slots, { [5] = true }), "1,-")

-- Prune: verschwundene Einträge weg, verschobene nachgeführt
q = queues({ slot(0, 1, 1, 4), slot(0, 2, 2) }, { slot(6, 1, 3) })
snap = { bags = { slot(0, 5, 1, 4, true) }, bank = { slot(6, 1, 3) }, freeBags = 1, freeBank = 1 }
eq("prune Anzahl", Queue.Prune(q, snap), 1)
eq("prune nachgeführt Slot", q.toBank[1].slot, 5)
eq("prune verschwunden", Queue.HasStack(q, "toBank", 0, 2), false)
eq("prune toBags bleibt", #q.toBags, 1)

-- Gerade eingelagerter Stapel wird nicht vom Gegeneintrag zurückgeholt
q = queues({ slot(0, 1, 7, 20) }, {})
Queue.Add(q, "toBags", { id = 7, count = 20, bag = 6, slot = 9 }) -- Stapel dort inzwischen weg
snap = { bags = { slot(0, 1, 7, 20) }, bank = {}, freeBags = 5, freeBank = 5 }
eq("kein Zurückwandern", play(Queue.NewRun(), q, snap), "rein7@1")
eq("Gegeneintrag entfernt", #q.toBags, 0)

-- Volles Ziel: Richtung wird übersprungen, Rausholen schafft Platz in der Bank
q = queues({ slot(0, 1, 1) }, { slot(6, 1, 3) })
snap = { bags = { slot(0, 1, 1) }, bank = { slot(6, 1, 3) }, freeBags = 3, freeBank = 0 }
eq("Bank voll erst raus", play(Queue.NewRun(), q, snap), "raus3@1 rein1@1")

-- Beide Ziele voll: kein Zug, Bilanz zählt die liegen gebliebenen Stapel
q = queues({ slot(0, 1, 1), slot(0, 2, 2) }, { slot(6, 1, 3) })
snap = { bags = { slot(0, 1, 1), slot(0, 2, 2) }, bank = { slot(6, 1, 3) }, freeBags = 0, freeBank = 0 }
run = Queue.NewRun()
local m, busy = Queue.NextMove(run, q, snap)
eq("voll kein Zug", m, nil)
eq("voll nicht busy", busy, false)
stored, fetched, left = Queue.Summary(run, q, snap)
eq("voll liegen", left, 3)

-- Verschwundene Stapel zählen nicht als liegen geblieben
q = queues({ slot(0, 1, 1) }, { slot(6, 1, 3) })
snap = { bags = {}, bank = {}, freeBags = 0, freeBank = 0 }
stored, fetched, left = Queue.Summary(Queue.NewRun(), q, snap)
eq("verschwunden nicht liegen", left, 0)

-- Gelockter Stapel: kein Zug, aber busy; ein freier Stapel geht vor
q = queues({ slot(0, 1, 1) })
snap = { bags = { slot(0, 1, 1, 1, true) }, bank = {}, freeBags = 0, freeBank = 2 }
m, busy = Queue.NextMove(Queue.NewRun(), q, snap)
eq("gelockt kein Zug", m, nil)
eq("gelockt busy", busy, true)
Queue.Add(q, "toBank", stack(slot(0, 2, 1)))
snap.bags[2] = slot(0, 2, 1)
m = Queue.NextMove(Queue.NewRun(), q, snap)
eq("gelockt nimmt anderen Stapel", m and m.slot, 2)

-- Gescheiterter Zug: Eintrag wird übersprungen, nicht endlos wiederholt
q = queues({ slot(0, 1, 1, 5), slot(0, 2, 2) })
snap = { bags = { slot(0, 1, 1, 5), slot(0, 2, 2) }, bank = {}, freeBags = 0, freeBank = 5 }
run = Queue.NewRun()
m = Queue.NextMove(run, q, snap)
eq("pending", Queue.CheckMove(run, q, m, { id = 1, count = 5, locked = true }), "pending")
eq("failed", Queue.CheckMove(run, q, m, { id = 1, count = 5, locked = false }), "failed")
eq("failed bleibt vorgemerkt", #q.toBank, 2)
m = Queue.NextMove(run, q, snap)
eq("nach Skip anderer Stapel", m and m.id, 2)
apply(snap, m)
eq("Teilstapel ok", Queue.CheckMove(run, q, m, { id = 2, count = 0 }), "ok")
eq("ok erledigt Eintrag", #q.toBank, 1)
m = Queue.NextMove(run, q, snap)
eq("nach Skip Ende", m, nil)
stored, fetched, left, skipped = Queue.Summary(run, q, snap)
eq("Skip Bilanz", stored .. "/" .. left .. "/" .. skipped, "1/0/1")

if failed > 0 then
	print(failed .. " Test(s) fehlgeschlagen")
	os.exit(1)
end
print("Alle Queue-Tests bestanden")
