-- Reine Raster-Ableitung ohne WoW-API, damit sie außerhalb des Spiels testbar ist.
-- Aus Bildschirmpositionen der Blizzard-Bankknöpfe werden Zeile und Spalte je Slot.
-- layout = { cols, rows, order = "rows"|"cols"|"?", map = { [slot] = { row, col } } }
local _, ns = ...
ns = ns or {}

local Layout = {}
Layout.DEFAULT_COLS = 8 -- Rückfall ohne gelesenes Layout, wie die Bank in Forever
Layout.TOLERANCE = 5 -- Pixel Lücke, bis zu der Positionen als gleiche Spalte/Zeile gelten

-- Gruppiert Werte zu Bändern; ein neues Band beginnt, wenn der Abstand zum
-- vorigen Wert die Toleranz übersteigt. Rückgabe: { {min, max}, … } in Sortierfolge.
local function Bands(values, tol, descending)
	local sorted = {}
	for i, v in ipairs(values) do
		sorted[i] = v
	end
	table.sort(sorted, descending and function(a, b) return a > b end or nil)
	local bands, prev = {}, nil
	for _, v in ipairs(sorted) do
		if not prev or math.abs(v - prev) > tol then
			bands[#bands + 1] = { min = v, max = v }
		end
		local band = bands[#bands]
		band.min, band.max = math.min(band.min, v), math.max(band.max, v)
		prev = v
	end
	return bands
end

local function BandIndex(bands, v)
	for i, band in ipairs(bands) do
		if v >= band.min and v <= band.max then
			return i
		end
	end
end

-- Füllrichtung am ersten Paar aufeinanderfolgender Slots in gleicher Zeile oder Spalte
function Layout.Order(map)
	local slots = {}
	for slot in pairs(map) do
		slots[#slots + 1] = slot
	end
	table.sort(slots)
	for i = 2, #slots do
		local a, b = map[slots[i - 1]], map[slots[i]]
		if slots[i] == slots[i - 1] + 1 then
			if a.row == b.row then
				return "rows"
			elseif a.col == b.col then
				return "cols"
			end
		end
	end
	return "?"
end

-- points = { { slot, x, y }, … } mit x = links, y = oben (WoW: y wächst nach oben).
-- Zeile 1 ist oben, Spalte 1 links. Ohne gültige Punkte nil.
function Layout.FromPoints(points, tol)
	tol = tol or Layout.TOLERANCE
	local xs, ys, valid = {}, {}, {}
	for _, p in ipairs(points) do
		if p.slot and p.x and p.y then
			valid[#valid + 1] = p
			xs[#xs + 1], ys[#ys + 1] = p.x, p.y
		end
	end
	if #valid == 0 then
		return nil
	end
	local colBands, rowBands = Bands(xs, tol, false), Bands(ys, tol, true)
	local map = {}
	for _, p in ipairs(valid) do
		map[p.slot] = { row = BandIndex(rowBands, p.y), col = BandIndex(colBands, p.x) }
	end
	return { cols = #colBands, rows = #rowBands, order = Layout.Order(map), map = map }
end

-- Zeilenweise mit fester Spaltenzahl
function Layout.Default(size, cols)
	cols = cols or Layout.DEFAULT_COLS
	local map = {}
	for slot = 1, size do
		map[slot] = { row = math.floor((slot - 1) / cols) + 1, col = (slot - 1) % cols + 1 }
	end
	return { cols = cols, rows = math.ceil(size / cols), order = "rows", map = map }
end

-- Position für jeden Slot 1..size; im Layout fehlende Slots kommen zeilenweise darunter
function Layout.Place(layout, size)
	local cols = math.max(layout.cols, 1)
	local placed, extra = {}, 0
	for slot = 1, size do
		local p = layout.map[slot]
		if p then
			placed[slot] = p
		else
			placed[slot] = { row = layout.rows + math.floor(extra / cols) + 1, col = extra % cols + 1 }
			extra = extra + 1
		end
	end
	return placed, layout.rows + math.ceil(extra / cols), cols
end

ns.Layout = Layout
return Layout
