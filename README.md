<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

![SmartVRAM – Traktor am Fluss im Morgenlicht. KI-generiertes Titelmotiv.](docs/assets/smartvram-hero.webp)

**Deutsch** · [English](README.en.md)　|　[Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) · [Messdaten](docs/benchmark.md) · [Fehler melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM für den Landwirtschafts-Simulator 25

**Mod für Farming Simulator · Experimentelle Beta 0.0.0.4 · PC · Lua**

Wenn der Blick übers Wasser dein Spiel ins Stocken bringt, können aufwendige Spiegelungen daran beteiligt sein. SmartVRAM probiert während der Fahrt aus, ob eine Stufe weniger hilft. Du brauchst dafür weder ein neues Menü noch ein Hardwareprofil.

## Was passiert im Spiel?

Stehen die **Bildschirmraumreflexionen (SSR) auf Ultra**, vergleicht die Mod drei kurze Abschnitte im laufenden Spiel. Sie wechselt von **Ultra auf Hoch und zurück auf Ultra**. Nur wenn die Spielupdates auf Hoch in beiden Vergleichen gleichmäßiger eintreffen und die weiteren Kriterien erfüllt sind, nutzt sie Hoch noch einmal für bis zu 60 Sekunden. Anschließend stellt sie Ultra wieder her. Auf anderen Ausgangsstufen greift sie nicht ein.

Der Tausch ist sichtbar. Auf Hoch können sich etwa die Spiegelungen am gegenüberliegenden Ufer verändern. Die Mod liest die Zeit zwischen Spielupdates aus. Sie misst weder die GPU-Auslastung noch den freien Grafikspeicher und ändert kein VRAM-Budget.

## Installation

Optional vor der Installation · [Original-ZIP mit Signatur und Prüfsummen prüfen](docs/verification.md)

1. Unter [Releases](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) die Datei **`FS25_SmartVRAM.zip`** aus den Assets wählen. Die automatisch erzeugten Quellcode-Archive sind keine installierbaren Mods.
2. LS25 beenden, frühere SmartVRAM-Testversionen entfernen und die ZIP ungeöffnet in `Dokumente\My Games\FarmingSimulator2025\mods` legen.
3. Beim Laden der Karte **SmartVRAM (Beta)** aktivieren. Für den ersten Versuch empfiehlt sich eine Spielstandkopie. ARS und Precision Farming werden nicht benötigt.

**Entfernen** · Spiel beenden und die ZIP aus dem Mods-Ordner nehmen. Bei einer Warnung über eine fehlgeschlagene Rückstellung das Spiel neu starten und die SSR-Stufe prüfen. Parallele Mods, die dieselbe Grafikoption steuern, während des Tests deaktivieren.

## Spielen, teilen und weiterentwickeln

**Kostenlos spielen** · Einzelspieler und Mehrspieler sind erlaubt, auch auf einem gemieteten Server. Du darfst das unveränderte Originalpaket deiner Spielgruppe über einen zugangsbeschränkten Serverdownload bereitstellen.

**Mod empfehlen** · Bitte teile den [offiziellen Downloadlink](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). Für öffentliche Reuploads, Spiegelserver, Modpacks oder die Veröffentlichung eigener Fassungen brauchst du nach der [Mod-Lizenz](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt) vorab die Erlaubnis der Rechteinhaber. Private Anpassungen und Pull Requests an dieses Projekt sind willkommen.

**Offenen Kern nutzen** · Die [Laufzeitbibliothek](mod/scripts/Runtime.lua) steht unabhängig unter der [EUPL-1.2](LICENSES/EUPL-1.2.txt). Du kannst sie nach diesen Bedingungen auch in eigenen Projekten verwenden und weitergeben. Die Bibliothek funktioniert ohne die SmartVRAM-Grafiklogik. [Lizenzübersicht](LICENSE) · [Kern separat testen](docs/development.md#open-core)

## Was wurde gemessen?

![Riverbend Springs bei 1080p. Displayed p95 in Millisekunden bei Ultra 15,541, Hoch 13,066, erneut Ultra 15,522.](docs/assets/ssr-present-aba.svg)

Am Fluss lag die angezeigte Bilddauer am 95. Perzentil auf Hoch rund **16 % niedriger** als in beiden Ultra-Abschnitten. Das gilt für **eine feste Kameraposition** auf Riverbend Springs mit der Entwicklungsversion 0.0.0.2. Daraus lässt sich kein allgemeiner FPS-, VRAM- oder Ladezeitgewinn ableiten.

**Teststand** · LS25 1.25.1.0, Engine 50093. Einzelspieler und selbst gehostete Sitzung mit Precision Farming 1.5.2.0 teilweise geprüft. Die vollständige Abnahme des neuen Pakets auf 1.26 mit PF 1.5.3.0 steht aus. Separate Clients, Dedicated Server und 4×/16×-Karten sind offen.

[Messaufbau und Messwerte](docs/benchmark.md) · [Funktionsweise und Build](docs/development.md)

## Rückmeldungen

Bei einem [Fehlerbericht](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues) helfen Spielversion, Karte, Spielmodus, SSR-Stufe, eine kurze Beschreibung und die passenden `[SmartVRAM]`-Zeilen aus der `log.txt`. Bitte persönliche Pfade, Namen und Serverdaten entfernen. [Sicherheitslücken vertraulich melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/security/advisories/new).

**KeilerHirsch Labs** · [Lizenzen](LICENSE) · [Bildnachweis und Herkunft](docs/credits.md)
