<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

![SmartVRAM – Schneller laden auf Ausseerland 4×. Ein Kartenraster geht in Felder über. Rechts arbeitet ein Traktor.](docs/assets/smartvram-hero.webp)

**Deutsch** · [English](README.en.md)　|　[Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) · [Messdaten](docs/benchmark.md) · [Fehler melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM für den Landwirtschafts-Simulator 25

**Ausseerland 4× schneller laden. Im Einzelspieler und als Multiplayer-Host.**

Beim Laden berechnet LS25 die Größe und den Mittelpunkt jedes Grundstücks. SmartVRAM fasst Rasterpunkte desselben Grundstücks zu Rechtecken zusammen. So spart das Spiel Millionen Einzelabfragen. Die Karte bleibt unverändert.

## Wann greift die Ladeoptimierung?

Für die Ladeoptimierung in der **PC-Beta 0.0.0.14** brauchst du **Spielstand 1** und diese Versionen.

| Karte und aktive Mods | Version |
| --- | --- |
| Ausseerland 4× | 1.4.0.9 |
| Precision Farming | 1.5.3.0 |
| Better Contracts | 1.3.0.7 |

SmartVRAM prüft die Dateien beim Laden. Bei einer Abweichung lädt LS25 die Grundstücke wie gewohnt. Das gilt auch für andere Karten, beitretende Spieler und dedizierte Server.

In der `log.txt` erkennst du die aktive Optimierung an `[SmartVRAM] Farmland applied (host)` oder im Einzelspieler an `[SmartVRAM] Farmland applied (local)`.

## Was hat der Host-Test ergeben?

Im Host-Vergleich auf Ausseerland 4× dauerte die Grundstücksberechnung **4 statt 118 Sekunden**. Vom Start des Kartenladens bis ins Spiel vergingen **2:57 statt 4:55 Minuten**.

Wir haben zwei Ladevorgänge verglichen. Der erste lief mit der Standardberechnung, der zweite mit SmartVRAM 0.0.0.13. Version 0.0.0.14 haben wir bisher nur offline geprüft. [Messwerte und Testaufbau](docs/benchmark.md)

## Installation

1. Lade **`FS25_SmartVRAM.zip`** aus den [Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). [Signatur und Prüfsummen prüfen](docs/verification.md)
2. Beende LS25. Entferne ältere SmartVRAM-Versionen. Lege die ZIP ungeöffnet in `Dokumente\My Games\FarmingSimulator2025\mods`.
3. Aktiviere **SmartVRAM (Beta)** beim Laden. Nutze für den ersten Start eine Kopie deines Spielstands.

Zum Entfernen beendest du LS25 und nimmst die ZIP aus dem Mods-Ordner.

## Spiegelungen im Spiel

Diese Funktion arbeitet unabhängig von der Karte. Stehen die Bildschirmraumreflexionen (SSR) auf **Ultra**, testet SmartVRAM kurz **Hoch**. Laufen die Spielupdates damit gleichmäßiger, nutzt die Mod Hoch für bis zu 60 Sekunden. Danach stellt sie Ultra wieder ein. Andere Ausgangsstufen bleiben unverändert.

Spiegelungen können sich sichtbar ändern. Bei einer Warnung zur Rückstellung starte LS25 neu und prüfe die SSR-Stufe. Vermeide andere Mods, die dieselbe Einstellung ändern. SmartVRAM ändert das VRAM-Budget nicht.

## Spielen, teilen und weiterentwickeln

**Kostenlos spielen** · Einzelspieler und Mehrspieler sind erlaubt, auch auf einem gemieteten Server. Du darfst das unveränderte Originalpaket deiner Spielgruppe über einen zugangsbeschränkten Serverdownload bereitstellen.

**Mod empfehlen** · Bitte teile den [offiziellen Downloadlink](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases).

**Öffentliche Reuploads, Spiegelserver und Modpacks brauchen vorab die Erlaubnis der Rechteinhaber in Textform.** Das gilt auch für umbenannte oder veränderte Kopien und für die Veröffentlichung von Teilen des Grundstücksladers in anderen Mods. [Mod-Lizenz, Abschnitt 3](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt). Private Anpassungen und Pull Requests an dieses Projekt sind willkommen.

**Offenen Kern nutzen** · Die [Laufzeitbibliothek](mod/scripts/Runtime.lua) steht unabhängig unter der [EUPL-1.2](LICENSES/EUPL-1.2.txt). Du kannst sie nach diesen Bedingungen auch in eigenen Projekten verwenden und weitergeben. Die Bibliothek funktioniert ohne die SmartVRAM-Grafiklogik. [Lizenzübersicht](LICENSE) · [Kern separat testen](docs/development.md#open-core)

## Fehler melden

Nenne im [Fehlerbericht](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues) die Spielversion, Karte, Mod-Versionen, Spielmodus und Spielstandnummer. Beschreibe kurz, was passiert ist. Füge die passenden `[SmartVRAM]`-Zeilen aus der `log.txt` bei. Entferne persönliche Pfade, Namen und Serverdaten. [Sicherheitslücken vertraulich melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/security/advisories/new).

**KeilerHirsch Labs** · [Funktionsweise und Build](docs/development.md) · [Lizenzen](LICENSE) · [Bildnachweis](docs/credits.md)
