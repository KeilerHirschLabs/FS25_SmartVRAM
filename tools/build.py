#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 KeilerHirsch
# SPDX-License-Identifier: EUPL-1.2
"""Build and verify the installable SmartVRAM beta for GitHub."""
import hashlib
import xml.etree.ElementTree as ET
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

root = Path(__file__).resolve().parents[1]
source = root / "mod"
output = root / "dist"
name = "FS25_SmartVRAM.zip"
core = "EUPL-1.2"
product = "LicenseRef-SmartVRAM-Mod-1.0"
notices = {
    "LICENSE": "f3d1601d7fcdf3f94fecc852f7fea89f5a3c814451eadb58ca82ea3a8acceb2c",
    f"LICENSES/{core}.txt": "57fb42fbcd0b037ce528ed8f72f1ec095d67bc6825ecf1448ff39be1fe68a4b4",
    f"LICENSES/{product}.txt": "cb7ebeaaa747c20e222b66ba047f8910a031c32ca95d1dd4b2cb86a81dbbbb64",
}
loader = "scripts/FarmlandLoader.lua"
scripts = ("scripts/Runtime.lua", "scripts/SSR.lua", "scripts/Policy.lua", "scripts/Entry.lua", loader)
modules = ("aggregate", "geometry", "native", "checksum", "profile", "terrain", "guard", "install")
tag_name = "SPDX-License-" + "Identifier"


def bundle():
    # Build only the reviewed modules. Never traverse research or the game profile.
    header = f"-- SPDX-FileCopyrightText: 2026 KeilerHirsch\n-- {tag_name}: {product}\n"
    parts = [header]
    for module in modules:
        path = source / "farmland" / (module + ".lua")
        text = path.read_text(encoding="utf-8")
        if not text.startswith(header) or text.count(tag_name) != 1:
            raise SystemExit(f"Unexpected licence declaration: {path.name}")
        body = text[len(header):].strip()
        parts.append(f"local {module} = (function()\n{body}\nend)()\n")
    parts.append('if not pcall(install, _G) then pcall(print, "[SmartVRAM] Farmland unavailable") end\n')
    return "\n".join(parts).encode("utf-8")


files = tuple(sorted(("modDesc.xml", *notices, "icon.dds", "icon.dds.license", *scripts)))
inputs = {item: ((root if item in notices else source) / item).read_bytes()
          for item in files if item != loader}
inputs[loader] = bundle()
for item, expected in notices.items():
    if hashlib.sha256(inputs[item]).hexdigest() != expected:
        raise SystemExit(f"Licence pin mismatch: {item}")
for item in ("modDesc.xml", "icon.dds.license", *scripts):
    expected = core if item == "scripts/Runtime.lua" else product
    header = inputs[item].decode("utf-8").splitlines()
    tags = [s for s in header if tag_name in s]
    marker = f"{tag_name}: {expected}"
    if item.endswith(".lua"):
        marker = f"-- {marker}"
    elif item.endswith(".xml"):
        marker = f"<!-- {marker} -->"
    if tags != [marker]:
        raise SystemExit(f"Unexpected licence declaration: {item}")
tree = ET.fromstring(inputs["modDesc.xml"])
if tree.tag != "modDesc" or tuple(x.attrib.get("filename") for x in tree.findall(
        "./extraSourceFiles/sourceFile")) != scripts:
    raise SystemExit("Unexpected mod descriptor source list or load order")
if tree.findtext("version") != "0.0.0.15" or not all(
        tree.findtext(f"title/{lang}") == "SmartVRAM (Beta)"
        and label in (tree.findtext(f"description/{lang}") or "")
        for lang, label in (("en", "Mod for Farming Simulator"), ("de", "Mod für Farming Simulator"))):
    raise SystemExit("Unexpected beta version or missing localization")
if tree.findtext("iconFilename") != "icon.dds" or tree.find("multiplayer").get("supported") != "true":
    raise SystemExit("Unexpected candidate descriptor")
if any(tree.findall(tag) for tag in ("actions", "inputBinding")):
    raise SystemExit("Unexpected input registration")
if inputs["icon.dds"][:4] != b"DDS ":
    raise SystemExit("Invalid icon signature")
output.mkdir(exist_ok=True)
target = output / name
with ZipFile(target, "w") as archive:
    for member in files:
        archive.writestr(ZipInfo(member, (1980, 1, 1, 0, 0, 0)),
                         inputs[member], ZIP_DEFLATED, 9)
with ZipFile(target) as archive:
    if tuple(archive.namelist()) != files or archive.testzip() is not None:
        raise SystemExit("ZIP layout or CRC mismatch")
    for member in files:
        if archive.read(member) != inputs[member]:
            raise SystemExit(f"Archive readback mismatch: {member}")
receipt = f"{hashlib.sha256(target.read_bytes()).hexdigest()}  {name}\n"
(output / "SHA256SUMS").write_bytes(receipt.encode("ascii"))
print(receipt, end="")
