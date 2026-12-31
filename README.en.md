<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

![SmartVRAM – a map grid turns into fields with a tractor at work.](docs/assets/smartvram-hero.webp)

[Deutsch](README.md) · **English** · [Download 0.0.0.15](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.15)

# SmartVRAM for FS25

**SmartVRAM cuts loading times on the 4× map Ausseerland.** Version 0.0.0.15 works with existing saves in any standard save slot.

I used to have time for a coffee at 60%. In my [multiplayer host test with 0.0.0.13](docs/benchmark.md), I got into the game nearly two minutes sooner. The farmland calculation took 4 seconds instead of 118.

SmartVRAM groups cells from the same plot into rectangles instead of checking about 67 million points one by one. The map and its resolution stay unchanged.

## What do I need?

- Ausseerland 4× **1.4.0.9**, Precision Farming **1.5.3.0** and Better Contracts **1.3.0.7**.
- An existing single-player save or a multiplayer game you host yourself. Hosts need to turn off discounts in Better Contracts.

Close FS25, back up your save and replace the old mod. Put [FS25_SmartVRAM.zip](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/download/v0.0.0.15/FS25_SmartVRAM.zip) in `Documents\My Games\FarmingSimulator2025\mods` without unzipping it. Enable **SmartVRAM (Beta)** when loading your save. Done.

<details>
<summary>How do I know it worked?</summary>

Look for `[SmartVRAM] Farmland applied (local)` or `[SmartVRAM] Farmland applied (host)` in `log.txt`.

SmartVRAM checks the active files and, on the host, saved farmland and PF data. Other mods may interfere. New saves, other maps, joining players and dedicated servers use the standard farmland loader.

An unexpected error can stop loading. SmartVRAM won't start a second pass. I tested save slot selection offline.

</details>

## What about reflections?

I stumbled on this one while working on load times. It works on other maps too. With reflections set to **Ultra**, SmartVRAM briefly tries **High** when needed. If game updates are smoother, it keeps High for up to 60 seconds before restoring Ultra. You may notice the change. Avoid running another mod that controls reflections at the same time.

## Roadmap

More 4× and 16× maps, new saves, multiplayer clients and dedicated servers. Support for setups without Precision Farming or Better Contracts too.

Then there are the other 4,320,890 mods. At least that's what it feels like. 😉

## Free to play. Still mine.

SmartVRAM is the successor to my **16x MapFix** and **Auto VRAM Optimizer** mods. If you're looking for the developer of 16x MapFix, you'll also find me in the [comments on Modhoster](https://www.modhoster.de/mods/16x-map-fix-tool).

Please share the [official download link](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). Public reuploads and mod packs need my prior written permission. The open runtime core is licensed under the EUPL-1.2.

[Licence and exceptions](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt) · [Licence overview](LICENSE) · [Verify the signature](docs/verification.md#english) · [Report a bug](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues) · [Credits](docs/credits.md)

**KeilerHirsch Labs · Bavaria**
