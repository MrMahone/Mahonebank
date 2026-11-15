-- Reine Raster-Ableitung ohne WoW-API, damit sie außerhalb des Spiels testbar ist.
-- Die Bank wird als EIN Raster über alle Container gezeigt, wie in Blizzards Bankfenster.
-- layout = { cols, rows, order = "rows"|"cols"|"?", map = { [key] = { row, col, seq } } }
-- key = "container:slot", seq = laufende Nummer in Bank-Reihenfolge
local _, ns = ...
ns = ns or {}

local Layout = {}
Layout.DEFAULT_COLS = 8 -- Rückfall ohne gelesenes Raster, wie die Bank in Forever
Layout.TOLERANCE = 5 -- Pixel Lücke, bis zu der Positionen als gleiche Spalte/Zeile gelten

function Layout.Key(bag, slot)
	return bag .. ":" .. slot
end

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

-- Einträge nach laufender Nummer sortiert
function Layout.Sorted(layout)
	local list = {}
	for key, p in pairs(layout.map) do
		list[#list + 1] = { key = key, row = p.row, col = p.col, seq = p.seq }
	end
	table.sort(list, function(a, b) return a.seq < b.seq end)
	return list
end

-- Füllrichtung am ersten Paar aufeinanderfolgender Nummern in gleicher Zeile oder Spalte
function Layout.Order(layout)
	local list = Layout.Sorted(layout)
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if b.seq == a.seq + 1 then
			if a.row == b.row then
				return "rows"
			elseif a.col == b.col then
				return "cols"
			end
		end
	end
	return "?"
end

-- points = { { key, seq, x, y }, … } mit x = links, y = oben (WoW: y wächst nach oben).
-- Ohne key/seq gilt slot als beides. Zeile 1 ist oben, Spalte 1 links. Ohne gültige Punkte nil.
function Layout.FromPoints(points, tol)
	tol = tol or Layout.TOLERANCE
	local xs, ys, valid = {}, {}, {}
	for _, p in ipairs(points) do
		if (p.key or p.slot) and p.x and p.y then
			valid[#valid + 1] = p
			xs[#xs + 1], ys[#ys + 1] = p.x, p.y
		end
	end
	if #valid == 0 then
		return nil
	end
	local colBands, rowBands = Bands(xs, tol, false), Bands(ys, tol, true)
	local layout = { cols = #colBands, rows = #rowBands, map = {} }
	for _, p in ipairs(valid) do
		layout.map[p.key or p.slot] = { row = BandIndex(rowBands, p.y), col = BandIndex(colBands, p.x), seq = p.seq or p.slot }
	end
	layout.order = Layout.Order(layout)
	return layout
end

-- Zwei Einträge in derselben Zelle: die Positionen bilden kein gemeinsames Raster
-- (z.B. getrennte Fenster je Bankfach)
function Layout.HasOverlap(layout)
	local cells = {}
	for _, p in pairs(layout.map) do
		local cell = p.row .. ":" .. p.col
		if cells[cell] then
			return true
		end
		cells[cell] = true
	end
	return false
end

-- Rückfall: Container in gegebener Reihenfolge fortlaufend aneinander, zeilenweise.
-- containers = { { bag, size }, … }
function Layout.Chain(containers, cols)
	cols = cols or Layout.DEFAULT_COLS
	local layout = { cols = cols, rows = 0, order = "rows", map = {} }
	local seq = 0
	for _, c in ipairs(containers) do
		for slot = 1, c.size do
			local row = math.floor(seq / cols) + 1
			layout.map[Layout.Key(c.bag, slot)] = { row = row, col = seq % cols + 1, seq = seq + 1 }
			layout.rows = row
			seq = seq + 1
		end
	end
	return layout
end

-- Wählt das Raster für die Anzeige: das gelesene, wenn es jeden Slot enthält,
-- sonst die Verkettung mit der gelesenen Spaltenzahl. Rückgabe: layout, "live"|"chain"
function Layout.Choose(scanned, containers, cols)
	if scanned then
		local complete = true
		for _, c in ipairs(containers) do
			for slot = 1, c.size do
				complete = complete and scanned.map[Layout.Key(c.bag, slot)] ~= nil
			end
		end
		if complete then
			return scanned, "live"
		end
	end
	return Layout.Chain(containers, cols), "chain"
end

ns.Layout = Layout
return Layout
