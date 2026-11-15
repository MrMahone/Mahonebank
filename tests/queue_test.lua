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

local function queues(toBank, toBags)
	local q = Queue.New()
	for _, id in ipairs(toBank or {}) do
		Queue.Add(q, "toBank", id)
	end
	for _, id in ipairs(toBags or {}) do
		Queue.Add(q, "toBags", id)
	end
	return q
end

-- Führt einen Zug im Snapshot aus: Slot wandert ins Ziel, freie Plätze verschieben sich
local function apply(snap, move)
	local from = move.dir == "toBank" and snap.bags or snap.bank
	local to = move.dir == "toBank" and snap.bank or snap.bags
	for i, s in ipairs(from) do
		if s.bag == move.bag and s.slot == move.slot then
			table.remove(from, i)
			table.insert(to, s)
			break
		end
	end
	if move.dir == "toBank" then
		snap.freeBank, snap.freeBags = snap.freeBank - 1, snap.freeBags + 1
	else
		snap.freeBags, snap.freeBank = snap.freeBags - 1, snap.freeBank + 1
	end
end

-- Verwaltung: Add/Toggle/Remove, keine ID in beiden Richtungen
local q = Queue.New()
eq("add neu", Queue.Add(q, "toBank", 10, "l10", "i10"), true)
eq("add doppelt", Queue.Add(q, "toBank", 10), false)
eq("add Anzahl", #q.toBank, 1)
eq("add link", q.toBank[1].link, "l10")
Queue.Add(q, "toBags", 10)
eq("Richtungswechsel toBank leer", #q.toBank, 0)
eq("Richtungswechsel toBags", Queue.Has(q, "toBags", 10), true)
eq("toggle aus", Queue.Toggle(q, "toBags", 10), false)
eq("toggle an", Queue.Toggle(q, "toBags", 10), true)
eq("haswork", Queue.HasWork(q), true)
Queue.Clear(q)
eq("clear", Queue.HasWork(q), false)

-- Wechsel rein/raus
q = queues({ 1, 2 }, { 3, 4 })
local snap = {
	bags = { slot(0, 1, 1), slot(0, 2, 2), slot(0, 3, 9) },
	bank = { slot(6, 1, 3), slot(6, 2, 4), slot(6, 3, 8) },
	freeBags = 5, freeBank = 5,
}
local run = Queue.NewRun()
local order = {}
for _ = 1, 10 do
	local m = Queue.NextMove(run, q, snap)
	if not m then
		break
	end
	order[#order + 1] = (m.dir == "toBank" and "rein" or "raus") .. m.id
	apply(snap, m)
	Queue.CheckMove(run, m, nil)
end
eq("Wechsel Reihenfolge", table.concat(order, " "), "rein1 raus3 rein2 raus4")
local stored, fetched, left, skipped = Queue.Summary(run, q, snap)
eq("Wechsel eingelagert", stored, 2)
eq("Wechsel geholt", fetched, 2)
eq("Wechsel liegen", left, 0)
eq("Wechsel übersprungen", skipped, 0)

-- Eine Richtung leer: die andere läuft trotzdem durch
q = queues({ 1 }, {})
snap = { bags = { slot(0, 1, 1), slot(0, 2, 1) }, bank = {}, freeBags = 0, freeBank = 5 }
run = Queue.NewRun()
local m = Queue.NextMove(run, q, snap)
apply(snap, m)
m = Queue.NextMove(run, q, snap)
eq("einseitig zweiter Zug", m and m.dir, "toBank")
eq("einseitig zweiter Slot", m and m.slot, 2)

-- Volles Ziel: Richtung wird übersprungen, Rausholen schafft Platz in der Bank
q = queues({ 1 }, { 3 })
snap = { bags = { slot(0, 1, 1) }, bank = { slot(6, 1, 3) }, freeBags = 3, freeBank = 0 }
run = Queue.NewRun()
m = Queue.NextMove(run, q, snap)
eq("Bank voll erst raus", m and m.dir, "toBags")
apply(snap, m)
Queue.CheckMove(run, m, nil)
m = Queue.NextMove(run, q, snap)
eq("danach rein", m and m.dir, "toBank")

-- Beide Ziele voll: kein Zug, Bilanz zählt die liegen gebliebenen IDs
q = queues({ 1, 2 }, { 3 })
snap = { bags = { slot(0, 1, 1), slot(0, 2, 2) }, bank = { slot(6, 1, 3) }, freeBags = 0, freeBank = 0 }
run = Queue.NewRun()
local busy
m, busy = Queue.NextMove(run, q, snap)
eq("voll kein Zug", m, nil)
eq("voll nicht busy", busy, false)
stored, fetched, left = Queue.Summary(run, q, snap)
eq("voll liegen", left, 3)

-- Gelockter Kandidat: kein Zug, aber busy
q = queues({ 1 })
snap = { bags = { slot(0, 1, 1, 1, true) }, bank = {}, freeBags = 0, freeBank = 2 }
m, busy = Queue.NextMove(Queue.NewRun(), q, snap)
eq("gelockt kein Zug", m, nil)
eq("gelockt busy", busy, true)
snap.bags[2] = slot(0, 2, 1)
m = Queue.NextMove(Queue.NewRun(), q, snap)
eq("gelockt nimmt nächsten Slot", m and m.slot, 2)

-- Gescheiterter Zug: ID wird übersprungen, nicht endlos wiederholt
q = queues({ 1, 2 })
snap = { bags = { slot(0, 1, 1, 5), slot(0, 2, 2) }, bank = {}, freeBags = 0, freeBank = 5 }
run = Queue.NewRun()
m = Queue.NextMove(run, q, snap)
eq("pending", Queue.CheckMove(run, m, { id = 1, count = 5, locked = true }), "pending")
eq("failed", Queue.CheckMove(run, m, { id = 1, count = 5, locked = false }), "failed")
m = Queue.NextMove(run, q, snap)
eq("nach Skip andere ID", m and m.id, 2)
apply(snap, m)
eq("Teilstapel ok", Queue.CheckMove(run, { dir = "toBank", id = 2, count = 5 }, { id = 2, count = 3 }), "ok")
m = Queue.NextMove(run, q, snap)
eq("nach Skip Ende", m, nil)
stored, fetched, left, skipped = Queue.Summary(run, q, snap)
eq("Skip zählt übersprungen", skipped, 1)
eq("Skip zählt nicht als liegen", left, 0)

-- Prune: Eintrag weg, sobald keine Instanz mehr in der Quelle liegt
q = queues({ 1, 2 }, { 3, 4 })
snap = { bags = { slot(0, 1, 1, 1, true) }, bank = { slot(6, 1, 4) }, freeBags = 1, freeBank = 1 }
eq("prune Anzahl", Queue.Prune(q, snap), 2)
eq("prune gelockt bleibt", Queue.Has(q, "toBank", 1), true)
eq("prune toBank weg", Queue.Has(q, "toBank", 2), false)
eq("prune toBags weg", Queue.Has(q, "toBags", 3), false)
eq("prune toBags bleibt", Queue.Has(q, "toBags", 4), true)

-- Ende: nach vollständigem Tausch ist nach Prune nichts mehr zu tun
q = queues({ 1 }, { 3 })
snap = { bags = { slot(0, 1, 1) }, bank = { slot(6, 1, 3) }, freeBags = 1, freeBank = 1 }
run = Queue.NewRun()
for _ = 1, 5 do
	Queue.Prune(q, snap)
	m = Queue.NextMove(run, q, snap)
	if not m then
		break
	end
	apply(snap, m)
	Queue.CheckMove(run, m, nil)
end
Queue.Prune(q, snap)
eq("Ende kein Zug", m, nil)
eq("Ende Queues leer", Queue.HasWork(q), false)
stored, fetched = Queue.Summary(run, q, snap)
eq("Ende Bilanz", stored .. "/" .. fetched, "1/1")

if failed > 0 then
	print(failed .. " Test(s) fehlgeschlagen")
	os.exit(1)
end
print("Alle Queue-Tests bestanden")
