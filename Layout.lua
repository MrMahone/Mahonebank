-- Raster des Bankfensters ohne WoW-API, damit es außerhalb des Spiels testbar ist.
-- Alle Bank-Container fortlaufend aneinander, zeilenweise, wie Blizzards Bank in Forever.
-- layout = { cols, rows, map = { [key] = { row, col } } }, key = "container:slot"
local _, ns = ...
ns = ns or {}

local Layout = {}
Layout.COLS = 8

function Layout.Key(bag, slot)
	return bag .. ":" .. slot
end

-- containers = { { bag, size }, … } in Bank-Reihenfolge
function Layout.Chain(containers)
	local cols = Layout.COLS
	local layout = { cols = cols, rows = 0, map = {} }
	local n = 0
	for _, c in ipairs(containers) do
		for slot = 1, c.size do
			layout.map[Layout.Key(c.bag, slot)] = { row = math.floor(n / cols) + 1, col = n % cols + 1 }
			n = n + 1
		end
	end
	layout.rows = math.ceil(n / cols)
	return layout
end

ns.Layout = Layout
return Layout
