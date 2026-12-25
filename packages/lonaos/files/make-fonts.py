#!/usr/bin/env python3
# Makes the letters for Windows apps: Liberation Sans, Serif and Mono under our own name (their licence, the SIL Open Font License, asks for
# another name when something is changed). What is changed: the originals switch smooth edges off for small text, and Wine
# listens to that. And a few signs are added.
import sys, glob, os
from fontTools.ttLib import TTFont
src, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
files = sorted(glob.glob(f"{src}/Liberation[SM]*.ttf"))
assert len(files) == 12, files
for path in files:
    font = TTFont(path)
    font["gasp"].gaspRange = {65535: 15}
    # wide letters and signs from East Asian keyboards, that some programs use as little pictures: show the ordinary ones
    for table in font["cmap"].tables:
        if table.isUnicode() and table.format in (4, 12):
            for code in range(0xFF01, 0xFF5F):
                if code - 0xFEE0 in table.cmap: table.cmap.setdefault(code, table.cmap[code - 0xFEE0])
    for record in font["name"].names:
        text = record.toUnicode()
        if record.nameID in (1, 3, 4, 6, 16, 18): record.string = text.replace("Liberation", "Lona")
        elif record.nameID == 10: record.string = "Liberation fonts with smooth edges at every size, for LonaOS"
        elif record.nameID == 7: record.string = ""
    font.save(f"{out}/{os.path.basename(path).replace('Liberation', 'Lona')}")
