local _, ns = ...

-- enUS ist Standard, andere Sprachen überschreiben einzelne Einträge.
-- Nur Zeichen aus Windows-1252 verwenden: "→" u.ä. fehlen in den WoW-Schriften.
local L = {
	BINDING_TOGGLE = "Drop & Swap window",
	TIP_BAGBUTTON = "Click: Drop & Swap window",
	TIP_ALTCLICK = "Alt+click an item in your bags: queue that stack for the bank",
	DROP_TITLE = "Mahonebank – Drop & Swap",
	SEC_TOBANK = "» Bank",
	SEC_TOBAGS = "» Bags",
	HINT_TOBANK = "Alt+click in bags or drag here",
	HINT_TOBAGS = "Click in the bank window",
	TIP_REMOVE = "Right-click: remove",
	TIP_TOGGLE = "Click: queue this stack for your bags / unqueue",
	BTN_BANK = "Bank",
	STATUS_EMPTY = "Nothing queued.",
	STATUS_NEXT = "Next bank visit: %d in, %d out",
	STATUS_RUN = "Swapping … %d stored, %d fetched",
	BANK_TITLE = "Mahonebank – Bank",
	CACHE_TIME = "As of: %s",
	CACHE_NEVER = "Never visited – open the bank once",
	CACHE_FREE = "Free: %d / %d",
	TAB = "Tab %d",
	DATE_FORMAT = "%Y-%m-%d %H:%M",
	AUTO = "Swap automatically",
	BANK_WITH_DROP = "Always open bank too",
	SWAP_NOW = "Swap now",
	NOT_IN_BAGS = "Only items from your bags can be queued.",
	BANK_NOT_OPEN = "The bank is not open.",
	NOTHING = "Nothing queued.",
	DONE = "Drop & Swap: %d stored, %d fetched.",
	LEFT = "%d stayed behind (no space).",
	FAILED = "%d could not be moved and were skipped for this visit.",
	ABORT_CLOSED = "Swap aborted: bank closed.",
	ABORT_COMBAT = "Swap aborted: in combat.",
	ABORT_CURSOR = "Swap aborted: the cursor is holding something.",
	AUTO_ON = "Automatic swap on.",
	AUTO_OFF = "Automatic swap off.",
	CLEARED = "Queues cleared.",
	RESET = "Window positions reset.",
	HELP = {
		"Queue stacks for the bank: Alt+click them in your bags or drag them into the window.",
		"Queue stacks for your bags: click them in the bank window. Right-click an entry to remove it.",
		"On your next bank visit everything is swapped automatically.",
		"/mbank  toggle the Drop & Swap window",
		"/mbank bank  toggle the bank window",
		"/mbank auto  toggle automatic swap",
		"/mbank clear  clear both queues",
		"/mbank reset  reset window positions",
		"/mbank dump  debug info about the bank",
	},
}

local locales = {
	deDE = {
		BINDING_TOGGLE = "Drop-Fenster",
		TIP_BAGBUTTON = "Klick: Drop-&-Swap-Fenster",
		TIP_ALTCLICK = "Alt+Klick auf ein Item in der Tasche: diesen Stapel für die Bank vormerken",
		DROP_TITLE = "Mahonebank – Drop & Swap",
		SEC_TOBANK = "» Bank",
		SEC_TOBAGS = "» Tasche",
		HINT_TOBANK = "Alt+Klick in der Tasche oder ziehen",
		HINT_TOBAGS = "Im Bankfenster anklicken",
		TIP_REMOVE = "Rechtsklick: entfernen",
		TIP_TOGGLE = "Klick: diesen Stapel für die Tasche vormerken / aufheben",
		BTN_BANK = "Bank",
		STATUS_EMPTY = "Nichts vorgemerkt.",
		STATUS_NEXT = "Nächster Bankbesuch: %d rein, %d raus",
		STATUS_RUN = "Tausche … %d eingelagert, %d geholt",
		BANK_TITLE = "Mahonebank – Bank",
		CACHE_TIME = "Stand: %s",
		CACHE_NEVER = "Noch nie besucht – einmal die Bank öffnen",
		CACHE_FREE = "Frei: %d / %d",
		TAB = "Tab %d",
		DATE_FORMAT = "%d.%m.%Y %H:%M",
		AUTO = "Automatisch tauschen",
		BANK_WITH_DROP = "Bank immer mit öffnen",
		SWAP_NOW = "Jetzt tauschen",
		NOT_IN_BAGS = "Nur Items aus den Taschen können vorgemerkt werden.",
		BANK_NOT_OPEN = "Die Bank ist nicht geöffnet.",
		NOTHING = "Nichts vorgemerkt.",
		DONE = "Drop & Swap: %d eingelagert, %d geholt.",
		LEFT = "%d blieben liegen (kein Platz).",
		FAILED = "%d ließen sich nicht bewegen und wurden für diesen Besuch übersprungen.",
		ABORT_CLOSED = "Tausch abgebrochen: Bank geschlossen.",
		ABORT_COMBAT = "Tausch abgebrochen: im Kampf.",
		ABORT_CURSOR = "Tausch abgebrochen: Der Mauszeiger hält etwas.",
		AUTO_ON = "Automatisches Tauschen an.",
		AUTO_OFF = "Automatisches Tauschen aus.",
		CLEARED = "Vormerkungen gelöscht.",
		RESET = "Fensterpositionen zurückgesetzt.",
		HELP = {
			"Stapel für die Bank vormerken: Alt+Klick in der Tasche oder ins Fenster ziehen.",
			"Stapel für die Tasche vormerken: im Bankfenster anklicken. Rechtsklick auf einen Eintrag entfernt ihn.",
			"Beim nächsten Bankbesuch wird alles automatisch getauscht.",
			"/mbank  Drop-Fenster ein/aus",
			"/mbank bank  Bankfenster ein/aus",
			"/mbank auto  automatisches Tauschen ein/aus",
			"/mbank clear  beide Vormerklisten leeren",
			"/mbank reset  Fensterpositionen zurücksetzen",
			"/mbank dump  Debug-Infos zur Bank",
		},
	},
}

local override = locales[GetLocale()]
if override then
	for k, v in pairs(override) do
		L[k] = v
	end
end

BINDING_HEADER_MAHONEBANK = "Mahonebank"
BINDING_NAME_MAHONEBANK_TOGGLE = L.BINDING_TOGGLE

ns.L = L
