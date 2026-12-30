<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

> [!IMPORTANT]
> **0.0.0.14 is a limited PC preview.** Faster loading requires the Ausseerland setup described below. Other 4× maps and 16× maps are on the roadmap.

![SmartVRAM – a map grid turns into fields with a tractor at work.](docs/assets/smartvram-hero.webp)

[Deutsch](README.md) · **English**　|　[Download 0.0.0.14](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.14-beta) · [Measurements](docs/benchmark.md) · [Report a bug](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM for Farming Simulator 25

**Load a 4× map. 60 percent. Get coffee. Still 60 percent.**

When you load a map, FS25 calculates the area and centre of each plot of land. On Ausseerland 4×, the game checks about 67 million grid cells one by one.

SmartVRAM takes over that calculation. Its algorithm groups cells from the same plot into rectangles. That saves millions of individual lookups. The map files and their resolution stay unchanged.

In our multiplayer host test on Ausseerland 4×, development build 0.0.0.13 got us into the game **nearly two minutes sooner**.

## What works today?

The 0.0.0.14 preview targets **Ausseerland 4× in single-player and when hosting multiplayer**. SmartVRAM runs automatically as the map loads. You don't need a map converter.

<details>
<summary>Will .14 work with my save? Show requirements and limitations</summary>

You need an existing, valid save in **slot 1** and these three active packages.

| Map and mods | Version |
| --- | --- |
| Ausseerland 4× | 1.4.0.9 |
| Precision Farming | 1.5.3.0 |
| Better Contracts | 1.3.0.7 |

If you're hosting, turn off discounts in Better Contracts. Saved farmland and Precision Farming data must match the map. SmartVRAM also checks the files themselves, so matching version numbers alone aren't enough.

New saves, other save slots, joining players and dedicated servers use the normal loader. Additional mods don't automatically disable the optimisation. We've only checked specific combinations.

If a check fails during preparation, SmartVRAM passes control back to the existing loader. **Once SmartVRAM takes over, an error can stop the load.** It won't run the loader a second time because that could create duplicate plots.

Check `log.txt` to see whether SmartVRAM calculated the farmland.

- Single-player · `[SmartVRAM] Farmland applied (local)`
- Multiplayer host · `[SmartVRAM] Farmland applied (host)`

</details>

## What did we measure?

| Ausseerland 4× · Multiplayer host | Standard FS25 loader | SmartVRAM 0.0.0.13 |
| --- | ---: | ---: |
| Farmland calculation | 118 seconds | 4 seconds |
| Map load to gameplay | 4 min 55 s | 2 min 57 s |

We compared one run per loader. Other loading stages and time spent waiting for input also affect the total. **We've only tested .14 offline so far.** [Measurements and setup](docs/benchmark.md)

## Installation

1. Download `FS25_SmartVRAM.zip` from the [0.0.0.14 preview](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.14-beta). GitHub's automatic source archives won't install as mods.
2. Close FS25 and remove older SmartVRAM versions. Place the unopened ZIP in `Documents\My Games\FarmingSimulator2025\mods`.
3. Back up your save. Enable **SmartVRAM (Beta)** when loading the map.

To uninstall, close FS25 and remove the ZIP from the mods folder.

## What's next?

For **0.0.0.15**, we're working on automatic map and save detection. The goal is to support any save slot, with or without Precision Farming and Better Contracts. We haven't released .15 yet.

After that, we plan to support more 4× maps, 16× maps, joining players and dedicated servers.

## Oh, one more thing …

I set out to fix long loading times on large maps. Somewhere along the way I ended up working on screen-space reflections (SSR).

With reflections set to **Ultra**, SmartVRAM measures the time between game updates. If needed, it briefly tries **High**. If High consistently improves update timing, the mod uses it for up to 60 seconds before restoring Ultra. Other starting settings and the VRAM budget stay unchanged.

Wasn't part of the plan. It's staying.

<details>
<summary>Notes on reflections</summary>

This feature works independently of the map. You may notice the change in reflections. Avoid other mods that control the same setting. If SmartVRAM warns that it couldn't restore the setting, restart FS25 and check the SSR level.

</details>

## Wait, haven't we met before?

Some of you may remember my **16x MapFix** and **Auto VRAM Optimizer**. SmartVRAM is the successor to both projects.

If you're looking for the developer of 16x MapFix, you'll find me in the credits on [KingMods](https://www.kingmods.net/en/fs25/mods/80334/16x-mapfix). On [Modhoster](https://www.modhoster.de/mods/16x-map-fix-tool), I introduced myself in the comments. 😉

## Free to play. Still mine.

The mod is free. Taking credit for writing it isn't part of the deal.

Please share the [official download link](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). You can [verify the KIPS signature](docs/verification.md#english) to check that you have an unmodified official package.

You can share the unchanged original package with your group for free through an access-controlled server download. Public reuploads, mirrors, mod packs and publication of renamed or modified copies require prior written permission from the rights holders. This also applies to protected parts of the farmland loader used in other published mods. [Mod licence](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt)

The [runtime library](mod/scripts/Runtime.lua) is available separately under the [EUPL-1.2](LICENSES/EUPL-1.2.txt). Private changes and pull requests are welcome. [Licence map](LICENSE)

## Community and feedback

I'm looking for feedback on 4× and 16× maps. These details help me narrow things down.

- Game version, map name and map version
- CPU, graphics card, RAM and VRAM
- Single-player, multiplayer host, joining player or dedicated server
- Load times with and without SmartVRAM, if already measured
- Active mods with versions and the save slot
- For issues, the relevant `[SmartVRAM]` lines from `log.txt`

Remove personal paths, names and server details. [Feedback and bug reports](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues) · [Report a security vulnerability privately](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/security/advisories/new)

If anyone at GIANTS is reading, my GitHub issues are open. 😉

**KeilerHirsch Labs · Bavaria, Germany** · [Development](docs/development.md) · [Artwork and credits](docs/credits.md)
