# Mahonebank – Drop & Swap

Bank helper for World of Warcraft: Forever. Drag items from your bags into the Drop & Swap window
(→ Bank) or click items in the cached bank view (→ Bags). On your next bank visit they are swapped
automatically, one move at a time, alternating in and out so a full bank still works.

Open it with the bag icon on your bag window, `/mbank` or a key binding. `/mbank help` lists all commands.

## Development
- `lua5.1 tests/queue_test.lua` – tests for the swap planner
- `./package.sh` – local zip in `dist/`
- Release: bump `CHANGELOG.md`, then `git tag vX.Y.Z && git push --tags` – GitHub Actions builds and uploads via the BigWigs packager.

License: MIT
