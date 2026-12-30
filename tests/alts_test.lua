-- Aufruf aus dem Projektordner: lua5.1 tests/alts_test.lua
local Alts = dofile("Alts.lua")

local failed = 0
local function eq(name, got, want)
	if got ~= want then
		failed = failed + 1
		print(("FAIL %s: erwartet %s, bekommen %s"):format(name, tostring(want), tostring(got)))
	end
end

local COPPER, LINEN = 2840, 2589

-- Container wie im Bank-Cache, leere Slots fehlen
local function containers(...)
	local list = {}
	for i, slots in ipairs({ ... }) do
		list[i] = { bag = i, size = 16, slots = slots }
	end
	return list
end

-- Zählen über mehrere Container und Stapel
local counts = Alts.Count(containers(
	{ [1] = { id = COPPER, count = 20 }, [5] = { id = LINEN, count = 3 } },
	{ [2] = { id = COPPER, count = 4 }, [3] = { id = 6948 } }
))
eq("count Kupfer", counts[COPPER], 24)
eq("count Leinen", counts[LINEN], 3)
eq("count ohne Anzahl = 1", counts[6948], 1)
eq("count leer", next(Alts.Count(nil)), nil)

local chars = {
	["Mahone-Realm"] = { name = "Mahone", realm = "Realm", class = "WARRIOR", money = 500000,
		bank = containers({ [1] = { id = COPPER, count = 2 } }),
		bags = containers({ [1] = { id = COPPER, count = 4 } }) },
	["Alpha-Realm"] = { name = "Alpha", realm = "Realm", class = "MAGE", money = 1200,
		bank = containers({ [1] = { id = COPPER, count = 22 } }) },
	["Zed-Realm"] = { name = "Zed", realm = "Realm", money = 900000,
		bags = containers({ [1] = { id = LINEN, count = 7 } }) },
	["Alpha-Other"] = { name = "Alpha", realm = "Other" },
}
for _, rec in pairs(chars) do
	Alts.EnsureCounts(rec)
end

-- Tooltip-Zeilen: eigener Char zuerst, nur wer das Item hat, Bank/Taschen getrennt
local lines = Alts.Lines(chars, COPPER, "Mahone-Realm")
eq("lines Anzahl", #lines, 2)
eq("lines 1 eigener Char", lines[1].key, "Mahone-Realm")
eq("lines 1 Bank", lines[1].bank, 2)
eq("lines 1 Taschen", lines[1].bags, 4)
eq("lines 2 Twink", lines[2].key, "Alpha-Realm")
eq("lines 2 Bank", lines[2].bank, 22)
eq("lines 2 Taschen", lines[2].bags, 0)
eq("lines anderer Blickwinkel", Alts.Lines(chars, COPPER, "Alpha-Realm")[1].key, "Alpha-Realm")
eq("lines niemand", #Alts.Lines(chars, 12345, "Mahone-Realm"), 0)

-- Gold: Summe, reichster zuerst, Chars ohne Gold zählen als 0
local total, list = Alts.Gold(chars)
eq("gold Summe", total, 1401200)
eq("gold 1", list[1].key, "Zed-Realm")
eq("gold 2", list[2].key, "Mahone-Realm")
eq("gold letzter", list[4].money, 0)

-- Reihenfolge der Liste
local keys = Alts.Keys(chars, "Zed-Realm")
eq("keys eigener zuerst", keys[1], "Zed-Realm")
eq("keys dann alphabetisch", keys[2], "Alpha-Other")

-- Suche für /mbank forget
eq("find Name eindeutig", Alts.Find(chars, "zed"), "Zed-Realm")
eq("find Name-Realm", Alts.Find(chars, "alpha-other"), "Alpha-Other")
local k, n = Alts.Find(chars, "alpha")
eq("find mehrdeutig", k, nil)
eq("find mehrdeutig Treffer", n, 2)
k, n = Alts.Find(chars, "nobody")
eq("find unbekannt", n, 0)

-- Neue Containerdaten ersetzen die Zählung erst, wenn sie neu berechnet wird
local rec = { bags = containers({ [1] = { id = COPPER, count = 1 } }) }
Alts.EnsureCounts(rec)
eq("ensure Taschen", rec.bagCount[COPPER], 1)
eq("ensure Bank leer", next(rec.bankCount), nil)

print(failed == 0 and "Alle Alts-Tests bestanden" or (failed .. " Alts-Test(s) fehlgeschlagen"))
os.exit(failed == 0 and 0 or 1)
