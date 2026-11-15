-- Aufruf aus dem Projektordner: lua5.1 tests/layout_test.lua
local Layout = dofile("Layout.lua")

local failed = 0
local function eq(name, got, want)
	if got ~= want then
		failed = failed + 1
		print(("FAIL %s: erwartet %s, bekommen %s"):format(name, tostring(want), tostring(got)))
	end
end

local function at(layout, slot)
	local p = layout.map[slot]
	return p and (p.row .. "," .. p.col) or "-"
end

-- Bank-Knöpfe im Abstand 41 px, oben links bei (100, 500); y wächst nach oben
local function grid(size, cols, byColumn, rowsForCols, jitter)
	local points = {}
	for slot = 1, size do
		local row, col
		if byColumn then
			row, col = (slot - 1) % rowsForCols, math.floor((slot - 1) / rowsForCols)
		else
			row, col = math.floor((slot - 1) / cols), (slot - 1) % cols
		end
		local j = jitter and ((slot % 3) - 1) * jitter or 0
		points[#points + 1] = { slot = slot, x = 100 + col * 41 + j, y = 500 - row * 41 - j }
	end
	return points
end

-- Zeilenweise, 8 Spalten
local l = Layout.FromPoints(grid(98, 8))
eq("zeilen Spalten", l.cols, 8)
eq("zeilen Zeilen", l.rows, 13)
eq("zeilen Richtung", l.order, "rows")
eq("zeilen Slot 1", at(l, 1), "1,1")
eq("zeilen Slot 8", at(l, 8), "1,8")
eq("zeilen Slot 9", at(l, 9), "2,1")
eq("zeilen Slot 98", at(l, 98), "13,2")

-- Spaltenweise: 7 Zeilen pro Spalte, 14 Spalten
l = Layout.FromPoints(grid(98, nil, true, 7))
eq("spalten Spalten", l.cols, 14)
eq("spalten Zeilen", l.rows, 7)
eq("spalten Richtung", l.order, "cols")
eq("spalten Slot 2", at(l, 2), "2,1")
eq("spalten Slot 8", at(l, 8), "1,2")

-- Toleranz: ±2 px Versatz (bis 4 px Abstand) bleibt im selben Raster, ±4 px nicht
l = Layout.FromPoints(grid(16, 8, false, nil, 2))
eq("toleranz Spalten", l.cols, 8)
eq("toleranz Zeilen", l.rows, 2)
eq("toleranz Slot 10", at(l, 10), "2,2")
l = Layout.FromPoints(grid(16, 8, false, nil, 4))
eq("zu viel Versatz", l.cols > 8, true)
eq("eigene Toleranz", Layout.FromPoints(grid(16, 8, false, nil, 4), 9).cols, 8)

-- Lücken: fehlende Slots ändern das Raster der übrigen nicht
local points = grid(24, 8)
table.remove(points, 12) -- Slot 12
table.remove(points, 5) -- Slot 5
l = Layout.FromPoints(points)
eq("lücken Spalten", l.cols, 8)
eq("lücken Slot 6", at(l, 6), "1,6")
eq("lücken Slot 13", at(l, 13), "2,5")
eq("lücken Slot 5 fehlt", at(l, 5), "-")
eq("lücken Richtung", l.order, "rows")

-- Richtung nur aus benachbarten Slots: 1 und 9 stehen übereinander, 9 und 10 nebeneinander
local sparse = grid(10, 8)
l = Layout.FromPoints({ sparse[1], sparse[9], sparse[10] })
eq("richtung mit lücke", l.order, "rows")

-- Ungültige Punkte (Knopf noch nicht positioniert) werden ignoriert
eq("ohne Punkte", Layout.FromPoints({ { slot = 1 } }), nil)

-- Forever-Bank: Hauptbank 48, Fach 5 mit 6, Fach 6 mit 8 Slots
local bank = { { bag = -1, size = 48 }, { bag = 5, size = 6 }, { bag = 6, size = 8 } }
local function cell(layout, bag, slot)
	local p = layout.map[Layout.Key(bag, slot)]
	return p and (p.row .. "," .. p.col) or "-"
end

-- Rückfall-Verkettung: fortlaufend, Zeile 7 gemischt aus beiden Fächern
l = Layout.Chain(bank)
eq("kette Spalten", l.cols, 8)
eq("kette Zeilen", l.rows, 8)
eq("kette Hauptbank letzter", cell(l, -1, 48), "6,8")
eq("kette Fach 5 erster", cell(l, 5, 1), "7,1")
eq("kette Fach 5 letzter", cell(l, 5, 6), "7,6")
eq("kette Fach 6 erster", cell(l, 6, 1), "7,7")
eq("kette Fach 6 zweiter", cell(l, 6, 2), "7,8")
eq("kette Fach 6 dritter", cell(l, 6, 3), "8,1")
eq("kette Fach 6 letzter", cell(l, 6, 8), "8,6")
eq("kette Richtung", l.order, "rows")
eq("kette eigene Spalten", Layout.Chain(bank, 7).rows, 9)

-- Globales Raster aus Positionen über mehrere Container
local function pointsFrom(layout, swap)
	local pts = {}
	for key, p in pairs(layout.map) do
		local row, col = p.row, p.col
		if swap then
			row, col = col, row
		end
		pts[#pts + 1] = { key = key, seq = p.seq, x = 100 + (col - 1) * 41, y = 500 - (row - 1) * 41 }
	end
	return pts
end
l = Layout.FromPoints(pointsFrom(Layout.Chain(bank)))
eq("global Spalten", l.cols, 8)
eq("global Zeilen", l.rows, 8)
eq("global Fach 6 zweiter", cell(l, 6, 2), "7,8")
eq("global Fach 6 dritter", cell(l, 6, 3), "8,1")
eq("global Richtung", l.order, "rows")
eq("global keine Überlappung", Layout.HasOverlap(l), false)
-- Blizzard füllt anders (spaltenweise): das Raster folgt den Positionen
l = Layout.FromPoints(pointsFrom(Layout.Chain(bank), true))
eq("global spaltenweise Spalten", l.cols, 8)
eq("global spaltenweise Fach 5 erster", cell(l, 5, 1), "1,7")
eq("global spaltenweise Richtung", l.order, "cols")
eq("letzter in Sortierung", Layout.Sorted(l)[62].key, "6:8")

-- Überlappung: zwei Slots an derselben Stelle (getrennte Fenster)
l = Layout.FromPoints({
	{ key = "-1:1", seq = 1, x = 100, y = 500 },
	{ key = "5:1", seq = 2, x = 101, y = 499 },
})
eq("überlappung", Layout.HasOverlap(l), true)

-- Auswahl: vollständiges gelesenes Raster, sonst Verkettung mit gelesener Spaltenzahl
local scanned = Layout.FromPoints(pointsFrom(Layout.Chain(bank), true))
local chosen, origin = Layout.Choose(scanned, bank, 8)
eq("wahl live", origin, "live")
eq("wahl live Raster", cell(chosen, 5, 1), "1,7")
local bigger = { bank[1], bank[2], { bag = 6, size = 12 } } -- Fach getauscht, mehr Slots
chosen, origin = Layout.Choose(scanned, bigger, 8)
eq("wahl unvollständig", origin, "chain")
eq("wahl kette Spalten", chosen.cols, 8)
eq("wahl kette Zeilen", chosen.rows, 9)
chosen, origin = Layout.Choose(nil, bank, nil)
eq("wahl ohne Scan", origin .. " " .. chosen.cols, "chain 8")

if failed > 0 then
	print(failed .. " Test(s) fehlgeschlagen")
	os.exit(1)
end
print("Alle Layout-Tests bestanden")
