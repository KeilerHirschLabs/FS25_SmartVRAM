# SPDX-FileCopyrightText: 2026 KeilerHirsch
# SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0
"""Generate the original 256x256 SmartVRAM chip icon, BC1 with mipmaps."""
import struct
from pathlib import Path

def rgb565(r,g,b):
    return ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)

def color(x,y):
    # All geometry is original; block-aligned glyph, no fonts or external assets.
    bg=(16,25,36); board=(29,53,68); teal=(61,214,178); pale=(196,245,223)
    if x<12 or x>=244 or y<12 or y>=244: return bg
    if 64<=x<192 and 64<=y<192:
        if x<76 or x>=180 or y<76 or y>=180:return teal
        if 96<=x<160 and 96<=y<160:
            if x<104 or x>=152 or y<104 or y>=152:return pale
            if 116<=x<140 and 112<=y<144:return teal
        return board
    for v in (80,112,144,176):
        if (v<=x<v+8 and (40<=y<64 or 192<=y<216)) or (v<=y<v+8 and (40<=x<64 or 192<=x<216)):return teal
    return bg

def build():
    # DDS_HEADER + DDS_PIXELFORMAT: DXT1, no alpha, full mip chain.
    header=struct.pack("<7I",124,0xA1007,256,256,32768,0,9)+bytes(44)
    header+=struct.pack("<8I",32,4,int.from_bytes(b"DXT1","little"),0,0,0,0,0)
    header+=struct.pack("<5I",0x401008,0,0,0,0)
    data=bytearray(b"DDS "+header)
    for level in range(9):
        size=max(1,256>>level)
        for y in range(0,size,4):
            for x in range(0,size,4):
                px=min(255,(x+2)*(1<<level));py=min(255,(y+2)*(1<<level))
                c=rgb565(*color(px,py))
                data.extend(struct.pack("<HHI",c,c,0))
    return bytes(data)

if __name__=="__main__":
    (Path(__file__).resolve().parents[1]/"mod"/"icon.dds").write_bytes(build())
