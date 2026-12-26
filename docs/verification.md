<!-- SPDX-FileCopyrightText: 2026 KeilerHirsch -->
<!-- SPDX-License-Identifier: EUPL-1.2 -->

# SmartVRAM · Original-Download prüfen

[English](#english)

KeilerHirsch Labs signiert die Prüfsummenliste mit Ed25519. Sie verbindet die ZIP mit dem Quellstand der Version. Der Git-Tag selbst ist unsigniert.

1. Lade aus demselben [Release](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) vier Dateien in einen leeren Ordner. Du brauchst `FS25_SmartVRAM.zip`, `RELEASE-PROVENANCE.json`, `SHA256SUMS` und `SHA256SUMS.sig`.
2. Speichere den [öffentlichen Prüfschlüssel](https://raw.githubusercontent.com/KeilerHirschLabs/FS25_SmartVRAM/main/docs/allowed_signers) aus dem offiziellen Repo als `allowed_signers` im selben Ordner. Verwende keinen Schlüssel aus einem fremden Downloadpaket.
3. Öffne dort die Windows-Eingabeaufforderung (`cmd.exe`) mit OpenSSH. Prüfe zuerst die Signatur mit dem [ersten Befehl](#openssh). Nur bei `Good` und passendem Fingerabdruck weitergehen.
4. Vergleiche beide SHA-256-Werte mit den jeweiligen Zeilen in `SHA256SUMS`. Prüfe außerdem, ob Repo, Version, Tag und vollständige Commit-ID in `RELEASE-PROVENANCE.json` zum gewünschten GitHub-Release passen. Bei einer Abweichung die ZIP nicht installieren.

## English

KeilerHirsch Labs signs the checksum list with Ed25519. It binds the ZIP to the source revision. The Git tag itself is unsigned.

1. Download `FS25_SmartVRAM.zip`, `RELEASE-PROVENANCE.json`, `SHA256SUMS` and `SHA256SUMS.sig` from the same [release](https://github.com/KeilerHirschLabs/FS25_SmartVRAM/releases) into an empty folder.
2. Save the [public verification key](https://raw.githubusercontent.com/KeilerHirschLabs/FS25_SmartVRAM/main/docs/allowed_signers) from the official repository as `allowed_signers` in that folder. Avoid keys bundled with third-party downloads.
3. Open Windows Command Prompt (`cmd.exe`) with OpenSSH in that folder. Run the [signature check](#openssh) first. Continue only if it reports `Good` with the expected fingerprint.
4. Match both SHA-256 values to the corresponding entries in `SHA256SUMS`. Check the repository, version, tag and full commit ID in `RELEASE-PROVENANCE.json` against the intended GitHub release. Stop if anything differs.

## OpenSSH

Ed25519 · `SHA256:8eGSMgzn7VF9W1s4+2Mkc6rcS/PF7v/FrKE8LLHWj/A`

```sh
ssh-keygen -Y verify -f allowed_signers -I keilerhirschlabs-release -n gsoc-kips-release-v1 -s SHA256SUMS.sig < SHA256SUMS
```

### Windows · cmd.exe

```bat
type SHA256SUMS
certutil -hashfile FS25_SmartVRAM.zip SHA256
certutil -hashfile RELEASE-PROVENANCE.json SHA256
type RELEASE-PROVENANCE.json
```

### Linux

```sh
sha256sum --check SHA256SUMS
cat RELEASE-PROVENANCE.json
```
