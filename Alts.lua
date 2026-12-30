-- Account-weite Charakterdaten ohne WoW-API, damit es außerhalb des Spiels testbar ist.
-- chars = { [key] = { name, realm, class, money, time, bags, bank, bankTime, bagCount, bankCount } }
-- key = "Name-Realm", bags/bank = Container wie im Bank-Cache, *Count = { [itemID] = Anzahl }
local _, ns = ...
ns = ns or {}

local Alts = {}

-- Summiert alle Stapel der Container je Item-ID
function Alts.Count(containers)
	local counts = {}
	for _, c in ipairs(containers or {}) do
		for _, item in pairs(c.slots or {}) do
			counts[item.id] = (counts[item.id] or 0) + (item.count or 1)
		end
	end
	return counts
end

-- Ergänzt fehlende Zählungen (ältere Daten, gerade geladene Container)
function Alts.EnsureCounts(rec)
	rec.bagCount = rec.bagCount or Alts.Count(rec.bags)
	rec.bankCount = rec.bankCount or Alts.Count(rec.bank)
end

-- Eigener Charakter zuerst, dann alphabetisch nach Name und Realm
local function Order(chars, current)
	local keys = {}
	for key in pairs(chars) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b)
		if (a == current) ~= (b == current) then
			return a == current
		end
		return a < b
	end)
	return keys
end

-- Tooltip-Zeilen für ein Item: { key, name, realm, class, bank, bags }, nur Chars, die es haben
function Alts.Lines(chars, id, current)
	local lines = {}
	for _, key in ipairs(Order(chars, current)) do
		local rec = chars[key]
		local bank = rec.bankCount and rec.bankCount[id] or 0
		local bags = rec.bagCount and rec.bagCount[id] or 0
		if bank + bags > 0 then
			lines[#lines + 1] = { key = key, name = rec.name, realm = rec.realm, class = rec.class, bank = bank, bags = bags }
		end
	end
	return lines
end

-- Gesamtgold und Liste { key, name, realm, class, money }, reichster zuerst
function Alts.Gold(chars)
	local total, list = 0, {}
	for key, rec in pairs(chars) do
		local money = rec.money or 0
		total = total + money
		list[#list + 1] = { key = key, name = rec.name, realm = rec.realm, class = rec.class, money = money }
	end
	table.sort(list, function(a, b)
		if a.money ~= b.money then
			return a.money > b.money
		end
		return a.key < b.key
	end)
	return total, list
end

-- Sortierte Schlüssel, eigener Charakter zuerst
function Alts.Keys(chars, current)
	return Order(chars, current)
end

-- Sucht einen Char per "Name" oder "Name-Realm" (Groß-/Kleinschreibung egal).
-- Liefert key, oder nil und die Anzahl der Treffer (0 = keiner, >1 = mehrdeutig).
function Alts.Find(chars, query)
	query = query:lower()
	local found, n = nil, 0
	for key, rec in pairs(chars) do
		if key:lower() == query then
			return key
		end
		if (rec.name or ""):lower() == query then
			found, n = key, n + 1
		end
	end
	if n == 1 then
		return found
	end
	return nil, n
end

ns.Alts = Alts
return Alts
