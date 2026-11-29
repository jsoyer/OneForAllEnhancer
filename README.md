# OneForAll Enhancer

<img src="Assets/Icon.png" alt="OneForAll Enhancer shield icon" width="80">

OneForAll Enhancer is a companion addon for **WoW Forever**. It adds merchant restocking, a combat shield display, and quality-of-life features to **OneForAll**.

## Requirements

- WoW Forever. The addon declares interface version `16001`.
- The **OneForAll** addon installed and enabled.

## Installation

1. Download `OneForAllEnhancer-<version>.zip` from the [latest release](https://github.com/pacokeks/OneForAllEnhancer/releases/latest).
2. Extract the archive. It contains a folder named `OneForAllEnhancer`.
3. Move it into `_forever_/Interface/AddOns/`. The game should find the manifest at `_forever_/Interface/AddOns/OneForAllEnhancer/OneForAllEnhancer.toc`.
4. Enable **OneForAll** and **OneForAll Enhancer** in the game's **AddOns** list. If the game was open during installation, restart the client.

## Usage

Type `/ofaenhancer` in chat to open **OneForAll → Quality of Life → Restocking**. The other Enhancer controls are in OneForAll's settings.

## Features

- **Merchant restocking** keeps selected supplies topped up to per-character targets. Hold **Shift** while opening a merchant to skip automatic purchases for that visit.
- **ShieldBoard** displays absorb shields and class timers. Enable and configure it under **Quality of Life → Combat**.
- **Dungeon and map tools** show rare spawn locations on dungeon maps, track flight-point status, and add world map fog tint and fade options.
- **Wishlist** can group items by source and open the overview in a movable window.
- **Minimap button collector** groups addon buttons behind a movable toggle and lets you choose which buttons stay on the minimap.
- **Tooltips and chat** can show player talent summaries, display quest reward vendor prices, and restore chat history across reloads and logins.

## Reporting issues

Open an issue with your WoW Forever client version, the OneForAll and Enhancer versions, steps to reproduce, and any Lua error or screenshot that shows the problem.

## License and credits

OneForAll Enhancer is by Merdos and is licensed under **GPL-3.0-or-later**. See [LICENSE](LICENSE). The rare spawn data uses CMaNGOS Classic DB, and ShieldBoard draws inspiration from Billie Jeanne's ShieldBoard and nanShield.
