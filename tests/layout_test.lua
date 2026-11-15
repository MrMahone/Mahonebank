-- Aufruf aus dem Projektordner: lua5.1 tests/layout_test.lua
local Layout = dofile("Layout.lua")

local failed = 0
local function eq(name, got, want)
	if got ~= want then
		failed = failed + 1
		print(("FAIL %s: erwartet %s, bekommen %s"):format(name, tostring(want), tostring(got)))
	end
end

local function cell(layout, bag, slot)
	local p = layout.map[Layout.Key(bag, slot)]
	return p and (p.row .. "," .. p.col) or "-"
end

-- Forever-Bank: Container 6 mit 48, 7 mit 6, 8 mit 8 Slots, fortlaufend in 8 Spalten
local l = Layout.Chain({ { bag = 6, size = 48 }, { bag = 7, size = 6 }, { bag = 8, size = 8 } })
eq("kette Spalten", l.cols, 8)
eq("kette Zeilen", l.rows, 8)
eq("kette erster", cell(l, 6, 1), "1,1")
eq("kette Zeile 2", cell(l, 6, 9), "2,1")
eq("kette Hauptbank letzter", cell(l, 6, 48), "6,8")
eq("kette Zeile 7 Fach 7 erster", cell(l, 7, 1), "7,1")
eq("kette Zeile 7 Fach 7 letzter", cell(l, 7, 6), "7,6")
eq("kette Zeile 7 Fach 8 erster", cell(l, 8, 1), "7,7")
eq("kette Zeile 7 Fach 8 zweiter", cell(l, 8, 2), "7,8")
eq("kette Zeile 8 Fach 8 dritter", cell(l, 8, 3), "8,1")
eq("kette Zeile 8 Fach 8 letzter", cell(l, 8, 8), "8,6")
eq("kette kein Slot zu viel", cell(l, 8, 9), "-")

-- Reihenfolge folgt der übergebenen Liste
l = Layout.Chain({ { bag = 8, size = 2 }, { bag = 6, size = 1 } })
eq("reihenfolge", cell(l, 6, 1), "1,3")

-- Ein Container, unvollständige letzte Zeile
l = Layout.Chain({ { bag = -1, size = 28 } })
eq("ein Container Zeilen", l.rows, 4)
eq("ein Container letzter", cell(l, -1, 28), "4,4")

-- Leere Bank (noch nie besucht)
l = Layout.Chain({})
eq("leer Zeilen", l.rows, 0)
eq("leer Spalten", l.cols, 8)
eq("leer Karte", next(l.map), nil)

if failed > 0 then
	print(failed .. " Test(s) fehlgeschlagen")
	os.exit(1)
end
print("Alle Layout-Tests bestanden")
