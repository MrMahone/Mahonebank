# Mahonebank – Drop & Swap

Bank helper for World of Warcraft: Forever. Queue single stacks in the Drop & Swap window:
**Bank Out** (top) – click stacks in the cached bank view to take them to your bags;
**Bank In** (bottom) – Alt+click stacks in your bags or drag them into the window.
On your next bank visit they are swapped automatically, one move at a time, alternating in and out so a full bank still works.

It opens together with your bags (can be turned off; not at merchants, mailbox, auction house or trade), or with the bag icon on your bag window, `/mbank` or a key binding.
Settings: Esc → Options → AddOns → Mahonebank, or `/mbank options`. `/mbank help` lists all commands.

## Development
- `lua5.1 tests/queue_test.lua` – tests for the swap planner
- `lua5.1 tests/layout_test.lua` – tests for the bank window grid
- `./package.sh` – local zip in `dist/`
- Release: bump `CHANGELOG.md`, then `git tag vX.Y.Z && git push --tags` – GitHub Actions builds and uploads via the BigWigs packager.

License: MIT
