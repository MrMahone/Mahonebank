# Mahonebank 0.1.0

First release.

- **Drop & Swap window:** queue single stacks for your next bank visit, in a 6-column grid with empty slots that always keeps one free row
  - Bank Out (top): click a stack in the bank window to take it to your bags
  - Bank In (bottom): Alt+click a stack in your bags (combined or separate bags) or drag it into the window; queued stacks get a check mark in your bags
  - Right-click an entry to remove it
- **Automatic swap** on your bank visit, one move at a time, alternating in and out so a full bank still works. A direction without free space is skipped, stacks that refuse to move are skipped for this visit, and a short summary is shown in chat
- Options in the Drop & Swap window and in its own settings panel (Esc → Options → AddOns → Mahonebank, `/mbank options`): "Swap automatically", "Always open bank too", "Open with bags" (all default on); "Swap now" button
- The Drop & Swap window opens and closes with your bags; opened by hand it stays open
- **Bank window:** cached bank contents of your last visit, per character, with all slots including empty ones and "Free: x / y". It uses one combined grid exactly like Blizzard's bank window (columns, order and fill direction are read on each visit); without a read layout it chains main bank and bank bags in 8 columns
- Bag window button, key binding, `/mbank` commands (`bank`, `auto`, `bags`, `options`, `clear`, `reset`, `dump`, `help`)
- `/mbank dump` prints bank structure and grid detection for troubleshooting
