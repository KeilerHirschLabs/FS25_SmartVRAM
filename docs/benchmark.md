<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

# SmartVRAM · Messwerte / Measurements

[Deutsch](../README.md) · [English](../README.en.md)

## Ausseerland 4× · Multiplayer-Host · 29–30 December 2026

| Messung / Measurement | LS25 standard loader | SmartVRAM 0.0.0.13 |
| --- | ---: | ---: |
| Grundstücksberechnung / Farmland calculation | 118.06 s | 3.98 s |
| Kartenstart bis Spielbeginn / Map load to gameplay | 295.17 s | 177.07 s |

**DE** · Je ein Ladevorgang auf dem selbst gehosteten Server. Die erste Zeile misst die Berechnung der Grundstücke. Die zweite umfasst den gesamten Zeitraum vom Laden der Karte bis zum Spielbeginn. Auch andere Ladephasen und Eingaben beeinflussen diese Zeit. Die Werte gelten für diese beiden Läufe. Für 0.0.0.14, beitretende Spieler und dedizierte Server liegen hier keine Ladezeiten vor.

**EN** · One run per loader on a player-hosted game. The first row measures the farmland calculation. The second covers the full interval from map load to gameplay, including other loading phases and any wait for player input. These timings apply to the two runs shown. We have no timings here for 0.0.0.14, joining clients or dedicated servers.

## Riverbend Springs · SSR · 7 December 2026

[SSR data (CSV)](riverbend.csv)

**Einordnung** · Eine feste Kamera blickte aufs Wasser. Auf Hoch waren die Spiegelungen sichtbar anders. Die Bilddauer am 95. Perzentil sank in dieser Szene gegenüber beiden Ultra-Abschnitten um rund 16 %. Die Messung gilt für den DEV-Build 0.0.0.2. Ein Vergleich bei identischer Kamerafahrt und die aktuelle Ingame-Abnahme der Beta fehlen.

![Two p95 frame duration comparisons with a common 0–20 ms axis](assets/ssr-present-aba.svg)

| Phase | SSR | Frames | Present p95 | Displayed p95 | GPU busy median |
| --- | --- | ---: | ---: | ---: | ---: |
| A1 | Ultra | 942 | 18.012 ms | 15.541 ms | 14.736 ms |
| B | High | 1,130 | 14.545 ms | 13.066 ms | 12.231 ms |
| A2 | Ultra | 941 | 17.118 ms | 15.522 ms | 14.671 ms |

### Method

One stationary single-player scene facing water, FS25 1.25.1.0 on Windows, engine build 50093, 1920 × 1080 with DLSS off. Three 14-second PresentMon windows inside the mod's A1/B/A2 log markers, same process and swapchain. GPU load and core clock medians in all three windows were 100% and 1920 MHz. PresentMon was used for this experiment only.

Displayed p95 is the frame duration at the 95th percentile. Lower is better. The change from each Ultra window to High is calculated separately as `100 × (1 − B / A)`. The reductions are 15.9% and 15.8%. The mod itself observes Lua update timing, which is a different measurement.

### Limits

High changed visible reflections. These samples do not establish moving image quality, a universal frame rate improvement, less VRAM use or faster loading. No separate multiplayer client or dedicated server was measured. The development package restored Ultra after its active period. A menu restoration was also observed on a self-hosted game. Neither observation verifies a direct exit during an active change on a newer game build.
