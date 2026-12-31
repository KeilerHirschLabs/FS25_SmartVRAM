<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

![SmartVRAM – ein Kartenraster geht in Felder über. Rechts arbeitet ein Traktor.](docs/assets/smartvram-hero.webp)

**Deutsch** · [English](README.en.md) · [Download 0.0.0.15](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/tag/v0.0.0.15)

# SmartVRAM für LS25

**SmartVRAM verkürzt die Ladezeit auf der 4×-Karte Ausseerland.** Mit Version 0.0.0.15 kannst du deinen bestehenden Spielstand auf jedem normalen Speicherplatz laden.

Bei 60 Prozent konnte ich früher in Ruhe Kaffee holen. Im [Host-Test mit 0.0.0.13](docs/benchmark.md) war ich knapp zwei Minuten früher im Spiel. Die Grundstücksberechnung dauerte 4 statt 118 Sekunden.

Statt rund 67 Millionen Punkte einzeln abzufragen, fasst SmartVRAM Bereiche desselben Grundstücks zu Rechtecken zusammen. Die Karte und ihre Auflösung bleiben unverändert.

## Was brauche ich?

- Ausseerland 4× **1.4.0.9**, Precision Farming **1.5.3.0** und Better Contracts **1.3.0.7**.
- Einen bestehenden Spielstand im Einzelspieler oder als Multiplayer-Host. Am Host müssen die Rabatte in Better Contracts aus sein.

LS25 schließen, Spielstand sichern und die alte Mod ersetzen. [FS25_SmartVRAM.zip](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases/download/v0.0.0.15/FS25_SmartVRAM.zip) ungeöffnet in `Dokumente\My Games\FarmingSimulator2025\mods` legen. Beim Laden **SmartVRAM (Beta)** aktivieren. Fertig.

<details>
<summary>Woran erkenne ich, dass es funktioniert?</summary>

In der `log.txt` steht `[SmartVRAM] Farmland applied (local)` oder `[SmartVRAM] Farmland applied (host)`.

SmartVRAM prüft die aktiven Dateien und am Host die gespeicherten Grundstücks- und PF-Daten. Andere Mods können dazwischenfunken. Neue Spielstände, andere Karten, beitretende Spieler und dedizierte Server nutzen den normalen Grundstückslader.

Bei einem unerwarteten Fehler kann das Laden abbrechen. SmartVRAM startet dann keinen zweiten Durchlauf. Die freie Slotwahl habe ich offline geprüft.

</details>

## Und die Spiegelungen?

Die wollte ich gar nicht anfassen. Jetzt passt SmartVRAM sie auch auf anderen Karten an. Stehen die Spiegelungen auf **Ultra**, probiert SmartVRAM bei Bedarf **Hoch** aus. Läuft das Spiel damit gleichmäßiger, bleibt die Einstellung bis zu 60 Sekunden aktiv. Danach stellt die Mod Ultra wieder ein. Der Wechsel kann sichtbar sein. Bitte keine zweite Mod parallel die Spiegelungen regeln lassen.

## Roadmap

Weitere 4×- und 16×-Karten, neue Spielstände, Multiplayer-Clients und dedizierte Server. Auch ohne Precision Farming und Better Contracts.

Und dann wären da noch die gefühlt 4.320.890 anderen Mods. 😉

## Kostenlos. Aber nicht herrenlos.

SmartVRAM ist der Nachfolger meiner Mods **16x MapFix** und **Auto VRAM Optimizer**. Wer beim 16x MapFix nach dem Entwickler sucht, findet mich auch in den [Kommentaren auf Modhoster](https://www.modhoster.de/mods/16x-map-fix-tool).

Bitte verlinkt den [Originaldownload](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases). Öffentliche Reuploads und Modpacks brauchen vorher meine Erlaubnis in Textform. Für den offenen Laufzeitkern gilt die EUPL-1.2.

[Lizenz und Ausnahmen](LICENSES/LicenseRef-SmartVRAM-Mod-1.0.txt) · [Lizenzübersicht](LICENSE) · [Signatur prüfen](docs/verification.md) · [Fehler melden](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/issues) · [Bildnachweis](docs/credits.md)

**KeilerHirsch Labs · Bayern**
