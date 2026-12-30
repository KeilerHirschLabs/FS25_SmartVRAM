<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

> [!IMPORTANT]
> **Kürzere Ladezeiten auf der 4×-Karte Ausseerland.** Die PC-Vorabversion 0.0.0.14 unterstützt dafür die unten genannte Kombination aus Karte, Spielstand und Mods. Die automatische Anpassung der Spiegelungen funktioniert unabhängig von der Karte.

![SmartVRAM – ein Kartenraster geht in Felder über. Rechts arbeitet ein Traktor.](docs/assets/smartvram-hero.webp)

**Deutsch** · [English](README.en.md)　|　[Download 0.0.0.14](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.14-beta) · [Messdaten](docs/benchmark.md) · [Fehler melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues)

# SmartVRAM für den Landwirtschafts-Simulator 25

**Ausseerland 4× laden. 60 Prozent. Kaffee holen. Immer noch 60 Prozent.**

Im Multiplayer-Host-Test waren wir mit SmartVRAM 0.0.0.13 **knapp zwei Minuten früher im Spiel**. Die Grundstücksberechnung dauerte 4 statt 118 Sekunden.

LS25 geht auf Ausseerland rund 67 Millionen Rasterpunkte einzeln durch, um Fläche und Mittelpunkt der Grundstücke zu berechnen. SmartVRAM fasst zusammenhängende Bereiche desselben Grundstücks zu Rechtecken zusammen. Die Karte und ihre Auflösung bleiben unverändert.

## Was geht schon?

Die **0.0.0.14** übernimmt diese Arbeit auf **Ausseerland 4× im Einzelspieler und als Multiplayer-Host**, wenn die Voraussetzungen passen. Du brauchst dafür aktuell einen bestehenden Spielstand auf **Platz 1**, **Precision Farming** und **Better Contracts**. Die Mod läuft automatisch. Andere Karten lädt LS25 wie gewohnt.

<details>
<summary>Passt die .14 zu meinem Spielstand? Voraussetzungen und Grenzen anzeigen</summary>

Diese Versionen müssen aktiv sein.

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

## Roadmap

- Als Nächstes soll Ausseerland mit deinem bestehenden Spielstand auf jedem Speicherplatz schneller laden.
- Danach wollen wir neue Spielstände und weitere Modkombinationen unterstützen, auch ohne Precision Farming oder Better Contracts.
- Unser Ziel ist eine automatische Ladeoptimierung für 4×- und 16×-Karten. Auch beitretende Spieler und dedizierte Server stehen auf der Liste.

Bei gefühlt 4.320.890 Mods wird uns die Arbeit an der Kompatibilität so schnell nicht ausgehen. 😉

## Das Nebenprodukt funktioniert auch auf anderen Karten

Eigentlich wollte ich nur die Ladezeiten großer Karten in den Griff bekommen. Dabei ist mir die automatische Anpassung der Spiegelungen (SSR) dazwischengekommen.

Stehen die Spiegelungen auf **Ultra**, misst SmartVRAM die Zeit zwischen den Spielupdates. Bei Bedarf testet die Mod kurz **Hoch**. Bringt das wiederholt gleichmäßigere Spielupdates, nutzt sie Hoch für bis zu 60 Sekunden. Danach stellt sie Ultra wieder ein. Andere Ausgangsstufen und das VRAM-Budget bleiben unverändert.

In einem [frühen Test auf Riverbend Springs](docs/benchmark.md) sank die Bilddauer am Wasser auf Hoch um rund 16 % (95. Perzentil). Die Spiegelungen sahen dabei sichtbar anders aus. War ursprünglich gar nicht geplant. Bleibt drin.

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
