<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

![SmartVRAM – a tractor by a river at sunrise. AI-generated cover artwork.](docs/assets/smartvram-hero.webp)

[Deutsch](README.md) · **English**　|　[Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) · [Measurements](docs/benchmark.md) · [Report a bug](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM for Farming Simulator 25

**Mod for Farming Simulator · Experimental beta 0.0.0.4 · PC · Lua**

If your game stutters when you turn towards water, reflections may be part of the cost. SmartVRAM tries a lower quality setting while you play and checks whether it helps. There is no setup menu or hardware profile to configure.

## What changes during play?

With **screen-space reflections (SSR) on Ultra**, the mod compares three short periods of play at **Ultra, High and Ultra again**. If High improves update timing against both Ultra periods and meets the other checks, the mod uses High again for up to 60 seconds before restoring Ultra. Other starting quality levels are left alone.

You may notice a difference in reflections across the water. SmartVRAM times game updates. It does not read GPU load or available graphics memory, or change a VRAM budget.

## Installation

Optional before installing · [Verify the ZIP signature and checksums](docs/verification.md#english)

1. Open [Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) and choose **`FS25_SmartVRAM.zip`** under Assets. The automatic source archives cannot be installed as mods.
2. Close FS25, remove earlier SmartVRAM test builds and place the unopened ZIP in `Documents\My Games\FarmingSimulator2025\mods`.
3. Enable **SmartVRAM (Beta)** when loading your map. Try a copy of a save first. Neither ARS nor Precision Farming is required.

**Removal** · Exit the game and remove the ZIP. If a restoration warning appears, restart the game and check the SSR setting. Disable other mods that change the same setting during testing.

## Play, share and develop

**Play for free** · Single-player and multiplayer are covered, including rented servers. You can provide the unchanged official package to players in your group through an access-controlled server download.

**Share the link** · Please point others to the [official downloads](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). Public reuploads, mirrors, mod packs and publication of modified editions require prior permission under the [mod licence](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt). Private changes and pull requests to this project are welcome.

**Reuse the open core** · The [runtime library](mod/scripts/Runtime.lua) is independently available under the [EUPL-1.2](LICENSES/EUPL-1.2.txt). You can use and share it under those terms in your own projects. It runs without SmartVRAM's graphics logic. [Licence map](LICENSE) · [Test the core separately](docs/development.md#open-core)

## What did we measure?

![Riverbend Springs at 1080p. Displayed p95 in milliseconds was 15.541 on Ultra, 13.066 on High and 15.522 on Ultra again.](docs/assets/ssr-present-aba.svg)

At the river, the 95th percentile of displayed frame duration was about **16% lower** on High than in either Ultra window. This result is for **one fixed camera position** in Riverbend Springs on development build 0.0.0.2. It does not establish a general FPS gain, lower VRAM use or shorter loading times.

**Test coverage** · FS25 1.25.1.0, engine 50093. Partial single-player and self-hosted results with Precision Farming 1.5.2.0. The new package still needs full in-game verification on 1.26 with PF 1.5.3.0. Separate clients, dedicated servers and 4×/16× maps remain unverified.

[Method and data](docs/benchmark.md) · [How it works and how to build](docs/development.md)

## Feedback

For a [bug report](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues), include the game version, map, game mode, SSR setting, steps to reproduce and relevant `[SmartVRAM]` lines from `log.txt`. Remove personal paths, names and server details. [Report a security vulnerability privately](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/security/advisories/new).

**KeilerHirsch Labs** · [Licences](LICENSE) · [Artwork and credits](docs/credits.md)
