<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

![SmartVRAM – Faster loading on Ausseerland 4× for multiplayer hosts. A map grid turns into fields with a tractor at work.](docs/assets/smartvram-hero.webp)

[Deutsch](README.md) · **English**　|　[Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) · [Measurements](docs/benchmark.md) · [Report a bug](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM for Farming Simulator 25

**Load Ausseerland 4× faster in single-player or when hosting multiplayer.**

FS25 calculates the area and centre of each plot of land when you load a map. SmartVRAM groups cells from the same plot into rectangles. That saves millions of individual lookups and leaves the map files untouched.

## When does it work?

The **0.0.0.14 PC beta** currently supports this setup in **save slot 1**.

| Map and active mods | Version |
| --- | --- |
| Ausseerland 4× | 1.4.0.9 |
| Precision Farming | 1.5.3.0 |
| Better Contracts | 1.3.0.7 |

SmartVRAM checks the files during loading. If they differ, FS25 uses its standard farmland loader. Other maps, joining players and dedicated servers also use the standard loader.

To check whether the optimisation ran, look for `[SmartVRAM] Farmland applied (host)` or `[SmartVRAM] Farmland applied (local)` in `log.txt`.

## How much time did it save?

On an Ausseerland 4× multiplayer host, the farmland calculation took **4 seconds instead of 118**. The time from map load to gameplay dropped from **4:55 to 2:57**.

We compared one run with the standard loader and one with SmartVRAM 0.0.0.13. Version 0.0.0.14 has only been checked offline. [Measurements and setup](docs/benchmark.md)

## Installation

1. Download **`FS25_SmartVRAM.zip`** from [Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). [Verify the signature and checksums](docs/verification.md#english)
2. Close FS25. Remove older SmartVRAM versions. Place the unopened ZIP in `Documents\My Games\FarmingSimulator2025\mods`.
3. Enable **SmartVRAM (Beta)** when loading your map. Try a copy of your save first.

To uninstall, close FS25 and remove the ZIP from the mods folder.

## Reflections during play

This feature works independently of the map. If screen-space reflections (SSR) are set to **Ultra**, SmartVRAM briefly tries **High**. If game updates become more consistent, it uses High for up to 60 seconds before restoring Ultra. Other starting settings stay unchanged.

Reflections may look different. If you see a restore warning, restart FS25 and check the SSR setting. Avoid running other mods that change the same setting. SmartVRAM leaves the VRAM budget unchanged.

## Play, share and develop

**Play for free** · Single-player and multiplayer are covered, including rented servers. You can provide the unchanged official package to players in your group through an access-controlled server download.

**Share the link** · Please point others to the [official downloads](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases).

**Public reuploads, mirrors and mod packs require prior written permission from the rights holders.** This also covers renamed or modified copies and publishing parts of the farmland loader in other mods. [Mod licence, section 3](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt). Private changes and pull requests to this project are welcome.

**Reuse the open core** · The [runtime library](mod/scripts/Runtime.lua) is independently available under the [EUPL-1.2](LICENSES/EUPL-1.2.txt). You can use and share it under those terms in your own projects. It runs without SmartVRAM's graphics logic. [Licence map](LICENSE) · [Test the core separately](docs/development.md#open-core)

## Report a bug

Include the game version, map, mod versions, game mode and save slot in your [bug report](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues). Describe what happened. Include the relevant `[SmartVRAM]` lines from `log.txt`. Remove personal paths, names and server details. [Report a security vulnerability privately](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/security/advisories/new).

**KeilerHirsch Labs** · [Build and runtime](docs/development.md) · [Licences](LICENSE) · [Artwork and credits](docs/credits.md)
