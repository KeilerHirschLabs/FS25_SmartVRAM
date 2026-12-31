<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

# Build and runtime

[Deutsch](../README.md) · [English](../README.en.md) · [Measurements](benchmark.md)

Run these commands from the repository root with Lua 5.1 and Python 3.12. They require no game installation.

```sh
lua tests/runtime.lua
lua tests/policy.lua
lua tests/farmland.lua
python -B tools/build.py
```

The builder writes `dist/FS25_SmartVRAM.zip` and `dist/SHA256SUMS`. It checks the descriptor, Lua load order, icon signature, licence map, both licence texts and per-file licence identifiers, then verifies each archive member against its input. Use the same Python and zlib versions for byte comparisons. The checked-in icon can be regenerated with `python -B tools/generate_icon.py`.

## Open core

[Runtime.lua](../mod/scripts/Runtime.lua) provides role checks, setting ownership, readback and restoration. It only needs an engine context and an action supplied by its caller. It neither imports the product modules nor chooses a graphics setting.

To try it independently, copy these three files into an empty directory, preserving relative paths.

- `mod/scripts/Runtime.lua`
- `tests/runtime.lua`
- `LICENSES/EUPL-1.2.txt`

Run `lua tests/runtime.lua --core-only` from that directory. The test uses an in-memory numeric setting. See the [licence map](../LICENSE) before distributing other components.

## Ladeoptimierung

Version 0.0.0.15 beschleunigt die Grundstücksberechnung auf Ausseerland 4× 1.4.0.9 mit Precision Farming 1.5.3.0 und Better Contracts 1.3.0.7. Einzelspieler und Multiplayer-Hosts können jeden normalen Speicherplatz mit einem bestehenden Spielstand nutzen. Am Host müssen die Rabatte deaktiviert sein und die gespeicherten Grundstücks- und PF-Daten zur Karte passen. SmartVRAM prüft auch die aktiven Dateien. Weitere Mods können das Ergebnis beeinflussen.

Die Meldung `[SmartVRAM] Farmland applied (local)` oder `[SmartVRAM] Farmland applied (host)` in der `log.txt` bestätigt, dass die Mod die Berechnung übernommen hat. Eine kürzere Ladezeit allein belegt das nicht. Auf anderen Karten, bei neuen Spielständen, auf beitretenden Clients und auf dedizierten Servern bleibt der normale Grundstückslader aktiv.

Die freie Slotwahl wurde offline geprüft. Bei unerwarteten Fehlern während der Übernahme kann der Ladevorgang abbrechen. SmartVRAM startet in diesem Fall keinen zweiten Durchlauf. Die Anpassung der Spiegelungen ist unabhängig davon. Der Wechsel kann sichtbar sein. Vermeide andere Mods, die dieselbe Einstellung verändern.

## Farmland loading

The builder bundles the [farmland modules](../mod/farmland/) into `scripts/FarmlandLoader.lua`. The loader checks the game mode, save slot, map and active mod files against the [supported profile](../mod/farmland/profile.lua). It runs in single-player or on a player host. Joining clients and dedicated servers keep the standard loader.

Version 0.0.0.15 supports Ausseerland 4× 1.4.0.9 with Precision Farming 1.5.3.0 and Better Contracts 1.3.0.7. It accepts existing saves in standard numbered folders under the active profile. A supplied slot index must agree with the directory. Hosts need discounts turned off and matching farmland and PF data. Other mods may interfere. New saves and other maps use the standard farmland loader.

Save slot selection was tested offline. Look for `[SmartVRAM] Farmland applied (local)` or `[SmartVRAM] Farmland applied (host)` in `log.txt` to confirm that the mod handled the calculation. A faster load alone doesn't confirm this. Reflection adjustments work independently. They can be visible. Avoid other mods controlling the same setting.

For each rectangle, the mod checks how many cells share a farmland ID. It counts a uniform rectangle in one step and subdivides mixed areas or reads individual cells. A normal refusal during preparation can return to the previous loader while the context and manager checks remain valid. Unexpected exceptions, a detected change during preparation or an error after takeover stop the attempt without replay. The checks cover direct manager fields and the four initially empty farmland collections. They cannot detect all side effects in other mods.

## Adaptive reflections

The game must expose both Ultra and High with distinct names and working capability checks. A running, unfrozen mission with no visible GUI and an Ultra baseline is required. The mod is designed to stay passive on dedicated servers.

1. Warm up for 15 seconds and sample game update intervals for 15 seconds. Below 12 ms p95, skip the write and wait 120 seconds.
2. Try High and restore Ultra. Each subsequent window starts after three seconds of settling and spans 15 seconds. Each needs at least 120 samples.
3. Accept High only when its p95 is at least 5% lower than both Ultra values and the improvement exceeds the drift between them. The median must be no worse than either baseline and p99 no worse than the poorer baseline.
4. On success, use High again for up to 60 seconds and restore Ultra. Wait 120 seconds before another trial. A failed benefit check ends trials for the session.

The runtime checks whether it still owns the change. If a confirmed change is already back on Ultra before restoration, it stops tuning. A rejected initial write is handled separately. A transient restore read or write failure stops new trials and permits up to three further recovery attempts after 6, 18 and 54 more update callbacks, respectively. If updates pause, so do retries. Each attempt rechecks scope and the current value. The adapter verifies its quality mapping before any write. Persistent failure produces a warning. Teardown can still attempt cleanup. An unresolved teardown disables further trials until restart. A second mod setting the same High value cannot be distinguished from an owned change by readback alone.

The thresholds are experimental. A change of scenery may affect the comparison. Lua tests simulate engine behavior and cannot verify actual callback order, graphics Apply, exit or multiplayer synchronization.
