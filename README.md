<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

> [!IMPORTANT]
> **0.0.0.14 ist eine eingeschränkte PC-Vorabversion.** Die Ladeoptimierung greift nur mit der unten beschriebenen Ausseerland-Konfiguration. Andere 4×-Karten und 16×-Karten stehen auf der Roadmap.

![SmartVRAM – ein Kartenraster geht in Felder über. Rechts arbeitet ein Traktor.](docs/assets/smartvram-hero.webp)

**Deutsch** · [English](README.en.md)　|　[Download 0.0.0.14](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.14-beta) · [Messdaten](docs/benchmark.md) · [Fehler melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM für den Landwirtschafts-Simulator 25

**4×-Karte laden. 60 Prozent. Kaffee holen. Immer noch 60 Prozent.**

Beim Laden berechnet LS25 für jedes Grundstück die Fläche und den Mittelpunkt. Auf Ausseerland 4× geht das Spiel dafür rund 67 Millionen Rasterpunkte einzeln durch.

SmartVRAM übernimmt diese Berechnung mit einem eigenen Algorithmus. Er fasst Rasterpunkte desselben Grundstücks zu Rechtecken zusammen. Das spart Millionen Einzelabfragen. Die Karte und ihre Auflösung bleiben unverändert.

Auf Ausseerland 4× waren wir im Host-Test mit der Entwicklungsversion 0.0.0.13 **knapp zwei Minuten früher im Spiel**.

## Was geht schon?

Die Vorabversion 0.0.0.14 ist für **Ausseerland 4× im Einzelspieler und als Multiplayer-Host** ausgelegt. SmartVRAM arbeitet beim Laden automatisch. Du brauchst keinen Kartenkonverter.

<details>
<summary>Passt die .14 zu meinem Spielstand? Voraussetzungen und Grenzen anzeigen</summary>

Du brauchst einen bestehenden, gültigen Spielstand auf **Speicherplatz 1** und diese drei aktiven Pakete.

| Karte und Mods | Version |
| --- | --- |
| Ausseerland 4× | 1.4.0.9 |
| Precision Farming | 1.5.3.0 |
| Better Contracts | 1.3.0.7 |

Als Host musst du die Rabatte in Better Contracts ausschalten. Die gespeicherten Grundstücks- und Precision-Farming-Daten müssen zur Karte passen. SmartVRAM prüft auch die Dateien selbst. Die Versionsnummern allein reichen daher nicht aus.

Neue Spielstände, andere Speicherplätze, beitretende Spieler und dedizierte Server nutzen den normalen Ladeweg. Zusätzliche Mods schließen die Optimierung nicht automatisch aus. Wir haben ihre Kompatibilität nur für einzelne Kombinationen geprüft.

Scheitert eine Prüfung während der Vorbereitung, übergibt SmartVRAM an den bisherigen Lader. **Nach der Übernahme kann ein Fehler das Laden abbrechen.** SmartVRAM startet dann keinen zweiten Durchlauf, damit es Grundstücke nicht doppelt anlegt.

In der `log.txt` siehst du, ob SmartVRAM die Grundstücke berechnet hat.

- Einzelspieler · `[SmartVRAM] Farmland applied (local)`
- Multiplayer-Host · `[SmartVRAM] Farmland applied (host)`

</details>

## Was haben wir gemessen?

| Ausseerland 4× · Multiplayer-Host | LS25-Standard | SmartVRAM 0.0.0.13 |
| --- | ---: | ---: |
| Grundstücksberechnung | 118 Sekunden | 4 Sekunden |
| Vom Laden der Karte bis ins Spiel | 4 min 55 s | 2 min 57 s |

Für den Vergleich haben wir die Karte zweimal geladen. Einmal mit dem LS25-Standard und einmal mit SmartVRAM 0.0.0.13. Auch andere Ladephasen und die Wartezeit auf Eingaben beeinflussen die Gesamtzeit. **Die .14 haben wir bisher nur offline geprüft.** [Messwerte und Testaufbau](docs/benchmark.md)

## Installation

1. Lade `FS25_SmartVRAM.zip` unter [0.0.0.14 – Vorabversion](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.14-beta) herunter. Die von GitHub erzeugten Quellcode-Archive sind keine installierbaren Mods.
2. Beende LS25 und entferne ältere SmartVRAM-Versionen. Lege die ZIP ungeöffnet in `Dokumente\My Games\FarmingSimulator2025\mods`.
3. Sichere deinen Spielstand. Aktiviere **SmartVRAM (Beta)** beim Laden.

Zum Entfernen beendest du LS25 und nimmst die ZIP aus dem Mods-Ordner.

## Wie geht’s weiter?

Für die **0.0.0.15** arbeiten wir daran, Karte und Spielstand automatisch zu erkennen. Ziel ist, dass du jeden Speicherplatz nutzen kannst, mit oder ohne Precision Farming und Better Contracts. Die .15 ist noch nicht freigegeben.

Danach stehen weitere 4×-Karten, 16×-Karten und die Unterstützung von beitretenden Spielern und dedizierten Servern auf dem Plan.

## Ach ja, da war noch was …

Eigentlich wollte ich nur die Ladezeiten großer Karten in den Griff bekommen. Dabei ist mir die Optimierung der Bildschirmraumreflexionen (SSR) dazwischengekommen.

Stehen die Spiegelungen auf **Ultra**, misst SmartVRAM die Zeit zwischen den Spielupdates. Bei Bedarf testet die Mod kurz **Hoch**. Bringt das wiederholt gleichmäßigere Spielupdates, nutzt sie Hoch für bis zu 60 Sekunden. Danach stellt sie Ultra wieder ein. Andere Ausgangsstufen und das VRAM-Budget bleiben unverändert.

War ursprünglich gar nicht geplant. Bleibt drin.

<details>
<summary>Hinweise zu den Spiegelungen</summary>

Diese Funktion arbeitet unabhängig von der Karte. Der Wechsel kann sichtbar sein. Vermeide andere Mods, die dieselbe Grafikoption steuern. Falls SmartVRAM vor einer fehlgeschlagenen Rückstellung warnt, starte LS25 neu und prüfe die SSR-Stufe.

</details>

## Moment mal, kennen wir uns nicht?

Einige von euch kennen vielleicht noch meinen **16x MapFix** und den **Auto VRAM Optimizer**. SmartVRAM ist der gemeinsame Nachfolger beider Projekte.

Beim 16x MapFix findet ihr mich auf [KingMods](https://www.kingmods.net/en/fs25/mods/80334/16x-mapfix) in den Credits. Auf [Modhoster](https://www.modhoster.de/mods/16x-map-fix-tool) habe ich mich in den Kommentaren als Entwickler vorgestellt. 😉

## Kostenlos. Aber nicht herrenlos.

Die Mod ist kostenlos. Die Urheberschaft gibt es allerdings nicht gratis dazu.

Bitte teilt den [offiziellen Downloadlink](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). Mit der [KIPS-Signatur](docs/verification.md) könnt ihr prüfen, ob ihr ein unverändertes Originalpaket habt.

Eurer Spielgruppe dürft ihr das unveränderte Original über einen zugangsbeschränkten Serverdownload kostenlos bereitstellen. Öffentliche Reuploads, Spiegelserver, Modpacks und die Veröffentlichung umbenannter oder veränderter Kopien brauchen vorab die Erlaubnis der Rechteinhaber in Textform. Das gilt auch für geschützte Teile des Grundstücksladers in anderen veröffentlichten Mods. [Mod-Lizenz](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt)

Die [Laufzeitbibliothek](mod/scripts/Runtime.lua) steht separat unter der [EUPL-1.2](LICENSES/EUPL-1.2.txt). Private Anpassungen und Pull Requests sind willkommen. [Lizenzübersicht](LICENSE)

## Community und Feedback

Für die Weiterentwicklung suche ich Rückmeldungen zu 4×- und 16×-Karten. Diese Angaben helfen mir dabei.

- Spielversion, Kartenname und Kartenversion
- CPU, Grafikkarte, RAM und VRAM
- Einzelspieler, Multiplayer-Host, beitretender Spieler oder dedizierter Server
- Ladezeit mit und ohne SmartVRAM, falls bereits gemessen
- Aktive Mods mit Versionen und die Spielstandnummer
- Bei Problemen die passenden `[SmartVRAM]`-Zeilen aus der `log.txt`

Entferne persönliche Pfade, Namen und Serverdaten. [Feedback und Fehler melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues) · [Sicherheitslücken vertraulich melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/security/advisories/new)

Falls jemand bei GIANTS mitliest – meine GitHub-Issues sind offen. 😉

**KeilerHirsch Labs · Bavaria, Germany** · [Entwicklung](docs/development.md) · [Bildnachweis](docs/credits.md)
