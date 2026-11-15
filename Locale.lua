local _, ns = ...

-- enUS ist Standard, andere Sprachen überschreiben einzelne Einträge.
-- Nur Zeichen aus Windows-1252 verwenden: "→" u.ä. fehlen in den WoW-Schriften.
local L = {
	BINDING_TOGGLE = "Drop & Swap window",
	TIP_BAGBUTTON = "Click: Drop & Swap window",
	TIP_ALTCLICK = "Alt+click an item in your bags: queue that stack for Bank In",
	DROP_TITLE = "Mahonebank – Drop & Swap",
	-- Markenbegriffe, in allen Sprachen gleich
	SEC_TOBANK = "Bank In",
	SEC_TOBAGS = "Bank Out",
	HINT_TOBANK = "Alt+click in bags or drag here",
	HINT_TOBAGS = "Click in the bank window",
	TIP_REMOVE = "Right-click: remove",
	TIP_TOGGLE = "Click: queue this stack for Bank Out / unqueue",
	BTN_BANK = "Bank",
	STATUS_EMPTY = "Nothing queued.",
	STATUS_NEXT = "Next bank visit: %d out, %d in",
	STATUS_RUN = "Swapping … %d out, %d in",
	BANK_TITLE = "Mahonebank – Bank",
	CACHE_TIME = "As of: %s",
	CACHE_NEVER = "Never visited – open the bank once",
	CACHE_FREE = "Free: %d / %d",
	DATE_FORMAT = "%Y-%m-%d %H:%M",
	AUTO = "Swap automatically",
	BANK_WITH_DROP = "Always open bank too",
	OPEN_WITH_BAGS = "Open with bags",
	OPTIONS = "Options",
	RESET_POSITIONS = "Reset window positions",
	SWAP_NOW = "Swap now",
	NOT_IN_BAGS = "Only items from your bags can be queued.",
	BANK_NOT_OPEN = "The bank is not open.",
	NOTHING = "Nothing queued.",
	DONE = "Drop & Swap: %d fetched (Bank Out), %d stored (Bank In).",
	LEFT = "%d stayed behind (no space).",
	FAILED = "%d could not be moved and were skipped for this visit.",
	ABORT_CLOSED = "Swap aborted: bank closed.",
	ABORT_COMBAT = "Swap aborted: in combat.",
	ABORT_CURSOR = "Swap aborted: the cursor is holding something.",
	AUTO_ON = "Automatic swap on.",
	AUTO_OFF = "Automatic swap off.",
	BAGS_ON = "Drop & Swap window opens with your bags.",
	BAGS_OFF = "Drop & Swap window no longer opens with your bags.",
	CLEARED = "Queues cleared.",
	RESET = "Window positions reset.",
	HELP = {
		"Bank Out (top): click stacks in the bank window to take them to your bags.",
		"Bank In (bottom): Alt+click stacks in your bags or drag them into the window. Right-click an entry to remove it.",
		"On your next bank visit everything is swapped automatically.",
		"/mbank  toggle the Drop & Swap window",
		"/mbank bank  toggle the bank window",
		"/mbank auto  toggle automatic swap",
		"/mbank bags  toggle opening with your bags",
		"/mbank clear  clear both queues",
		"/mbank reset  reset window positions",
		"/mbank options  open the settings panel",
		"/mbank dump  debug info about the bank",
	},
}

local locales = {
	deDE = {
		BINDING_TOGGLE = "Drop-Fenster",
		TIP_BAGBUTTON = "Klick: Drop-&-Swap-Fenster",
		TIP_ALTCLICK = "Alt+Klick auf ein Item in der Tasche: diesen Stapel für Bank In vormerken",
		DROP_TITLE = "Mahonebank – Drop & Swap",
		HINT_TOBANK = "Alt+Klick in der Tasche oder ziehen",
		HINT_TOBAGS = "Im Bankfenster anklicken",
		TIP_REMOVE = "Rechtsklick: entfernen",
		TIP_TOGGLE = "Klick: diesen Stapel für Bank Out vormerken / aufheben",
		BTN_BANK = "Bank",
		STATUS_EMPTY = "Nichts vorgemerkt.",
		STATUS_NEXT = "Nächster Bankbesuch: %d raus, %d rein",
		STATUS_RUN = "Tausche … %d raus, %d rein",
		BANK_TITLE = "Mahonebank – Bank",
		CACHE_TIME = "Stand: %s",
		CACHE_NEVER = "Noch nie besucht – einmal die Bank öffnen",
		CACHE_FREE = "Frei: %d / %d",
		DATE_FORMAT = "%d.%m.%Y %H:%M",
		AUTO = "Automatisch tauschen",
		BANK_WITH_DROP = "Bank immer mit öffnen",
		OPEN_WITH_BAGS = "Mit Taschen öffnen",
		OPTIONS = "Optionen",
		RESET_POSITIONS = "Fensterpositionen zurücksetzen",
		SWAP_NOW = "Jetzt tauschen",
		NOT_IN_BAGS = "Nur Items aus den Taschen können vorgemerkt werden.",
		BANK_NOT_OPEN = "Die Bank ist nicht geöffnet.",
		NOTHING = "Nichts vorgemerkt.",
		DONE = "Drop & Swap: %d geholt (Bank Out), %d eingelagert (Bank In).",
		LEFT = "%d blieben liegen (kein Platz).",
		FAILED = "%d ließen sich nicht bewegen und wurden für diesen Besuch übersprungen.",
		ABORT_CLOSED = "Tausch abgebrochen: Bank geschlossen.",
		ABORT_COMBAT = "Tausch abgebrochen: im Kampf.",
		ABORT_CURSOR = "Tausch abgebrochen: Der Mauszeiger hält etwas.",
		AUTO_ON = "Automatisches Tauschen an.",
		AUTO_OFF = "Automatisches Tauschen aus.",
		BAGS_ON = "Drop-Fenster öffnet mit den Taschen.",
		BAGS_OFF = "Drop-Fenster öffnet nicht mehr mit den Taschen.",
		CLEARED = "Vormerkungen gelöscht.",
		RESET = "Fensterpositionen zurückgesetzt.",
		HELP = {
			"Bank Out (oben): Stapel im Bankfenster anklicken, sie kommen in die Tasche.",
			"Bank In (unten): Stapel per Alt+Klick in der Tasche oder durch Ziehen vormerken. Rechtsklick auf einen Eintrag entfernt ihn.",
			"Beim nächsten Bankbesuch wird alles automatisch getauscht.",
			"/mbank  Drop-Fenster ein/aus",
			"/mbank bank  Bankfenster ein/aus",
			"/mbank auto  automatisches Tauschen ein/aus",
			"/mbank bags  mit Taschen öffnen ein/aus",
			"/mbank clear  beide Vormerklisten leeren",
			"/mbank reset  Fensterpositionen zurücksetzen",
			"/mbank options  Einstellungen öffnen",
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
