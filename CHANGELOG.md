# Mahonebank 0.2.1

- Bank window now uses the same grid as the real bank: number of columns, slot order and fill direction are read from Blizzard's bank window on each visit, empty slots stay in place. Several tabs or bank bags are shown below each other
- Without a read layout (e.g. first start after the update) the bank window falls back to 8 columns until you visit the bank
- The window width follows the column count instead of being stretched
- `/mbank dump` reports the layout detection (source frame, columns × rows, fill direction, first slots)

# Mahonebank 0.2.0

- **Per stack instead of per item:** every queue entry is one concrete stack, in both directions. Clicking a stack in the bank window queues exactly that stack; other stacks of the same item stay where they are
- **Alt+click** an item in your bags (combined or separate bags) to queue that stack for the bank, Alt+click again to unqueue; queued stacks get a check mark. Dragging still works
- Drop & Swap window: fixed 6-column grid with empty slots, always one free row, grows as you add items
- "Swap automatically" and "Swap now" moved into the Drop & Swap window, new option "Always open bank too" (default on)
- Bank window shows all bank slots in order, including empty ones, and "Free: x / y"
- Fixed: section headers showed no arrow (the font has no "→"); they now use icons
- Queues and bank cache from 0.1.0 are discarded once (new format)

# Mahonebank 0.1.0

- First version
- Drop & Swap window: drag items from your bags (→ Bank), queue bank items from the bank window (→ Bags)
- Bank window shows the cached bank contents of your last visit, per character
- Automatic swap on bank visit (toggle in the bank window or `/mbank auto`), "Swap now" button otherwise
- Alternates in and out, skips a direction without free space, skips items that refuse to move
- Bag window button, `/mbank` commands, key binding, `/mbank dump` for bank diagnostics
