# History

## 0.1.0

First release.

- **Drop & Swap window:** queue single stacks for your next bank visit, in a 6-column grid with empty slots that always keeps one free row
  - Bank Out (top): click a stack in the bank window to take it to your bags
  - Bank In (bottom): Alt+click a stack in your bags (combined or separate bags) or drag it into the window; queued stacks get a check mark in your bags
  - Right-click an entry to remove it
- **Automatic swap** on your bank visit, one move at a time, alternating in and out so a full bank still works. A direction without free space is skipped, stacks that refuse to move are skipped for this visit, and a short summary is shown in chat
- Options in the Drop & Swap window (collapsible) and in its own settings panel (Esc → Options → AddOns → Mahonebank, `/mbank options`): "Swap automatically", "Always open bank too", "Open with bags" (all default on); "Swap now" button
- The Drop & Swap window opens and closes with your bags (not at merchants, mailbox, auction house or trade); opened by hand it stays open
- **Bank window:** cached bank contents of your last visit, per character, with all slots including empty ones and "Free: x / y". It shows one combined grid like Blizzard's bank window: all bank containers in a row, 8 columns, empty slots in place
- Bag window button, key binding, `/mbank` commands (`bank`, `auto`, `bags`, `options`, `clear`, `reset`, `dump`, `help`)
- `/mbank dump` prints bank structure, grid size and bag button state for troubleshooting
