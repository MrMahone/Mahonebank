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
local placed, rows = Layout.Place(l, 24)
eq("place fehlender Slot darunter", placed[5].row .. "," .. placed[5].col, "4,1")
eq("place zweiter fehlender", placed[12].row .. "," .. placed[12].col, "4,2")
eq("place Zeilen", rows, 4)

-- Richtung nur aus benachbarten Slots: 1 und 9 stehen übereinander, 9 und 10 nebeneinander
local sparse = grid(10, 8)
l = Layout.FromPoints({ sparse[1], sparse[9], sparse[10] })
eq("richtung mit lücke", l.order, "rows")

-- Ungültige Punkte (Knopf noch nicht positioniert) werden ignoriert
eq("ohne Punkte", Layout.FromPoints({ { slot = 1 } }), nil)

-- Rückfall: 8 Spalten zeilenweise
l = Layout.Default(28)
eq("default Spalten", l.cols, 8)
eq("default Zeilen", l.rows, 4)
eq("default Slot 9", at(l, 9), "2,1")
eq("default Richtung", l.order, "rows")

if failed > 0 then
	print(failed .. " Test(s) fehlgeschlagen")
	os.exit(1)
end
print("Alle Layout-Tests bestanden")
