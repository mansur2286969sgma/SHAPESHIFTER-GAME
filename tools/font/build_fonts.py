#!/usr/bin/env python3
"""Builds the two pixel fonts of the game (assets/fonts).

big.ttf    12 px, from the Terminus bitmap font, made proportional
small.ttf   8 px, Tiny5 (latin + cyrillic merged)
Both sources are under the SIL Open Font License, see assets/fonts/OFL.txt.

    python3 tools/font/build_fonts.py <ter-u12b_unicode.pcf.gz> <tiny5-latin.ttf> <tiny5-cyrillic.ttf>
"""
import gzip, io, os, sys
from PIL import Image, ImageDraw, ImageFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "fonts")
CHARS = [c for c in list(range(32, 127)) + list(range(0xA0, 0x100)) + list(range(0x400, 0x460)) + list(range(0x490, 0x4F0))
         + [0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x201E, 0x2022, 0x2026, 0x2190, 0x2191, 0x2192, 0x2193, 0x25B2, 0x25BC, 0x25CF, 0x2116, 0x00AB, 0x00BB]]

def build(name, em, ascent, descent, glyphs):
    """glyphs: {codepoint: (rows of '01' strings, top row above the baseline, advance)}; 1 pixel = 100 units"""
    P = 100
    order, cmap, gl, met = [".notdef"], {}, {}, {}
    pen = TTGlyphPen(None); gl[".notdef"] = pen.glyph(); met[".notdef"] = (4 * P, 0)
    for cp, (rows, top, adv) in glyphs.items():
        n = "u%04X" % cp
        order.append(n); cmap[cp] = n
        pen = TTGlyphPen(None); xs = []
        for j, row in enumerate(rows):
            i = 0
            while i < len(row):
                if row[i] == "1":
                    k = i
                    while k < len(row) and row[k] == "1": k += 1
                    x0, x1, y1 = i * P, k * P, (top - j) * P; y0 = y1 - P
                    pen.moveTo((x0, y0)); pen.lineTo((x0, y1)); pen.lineTo((x1, y1)); pen.lineTo((x1, y0)); pen.closePath()
                    xs.append(x0); i = k
                else: i += 1
        gl[n] = pen.glyph(); met[n] = (adv * P, min(xs) if xs else 0)
    fb = FontBuilder(em * P, isTTF=True)
    fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap); fb.setupGlyf(gl); fb.setupHorizontalMetrics(met)
    fb.setupHorizontalHeader(ascent=ascent * P, descent=-descent * P)
    fb.setupNameTable({"familyName": name, "styleName": "Regular", "licenseDescription": "SIL Open Font License 1.1"})
    fb.setupOS2(sTypoAscender=ascent * P, sTypoDescender=-descent * P, usWinAscent=ascent * P, usWinDescent=descent * P)
    fb.setupPost(); return fb.font

def grab(font_for, base, skip_blank=True):
    out = {}
    for cp in CHARS:
        f = font_for(cp)
        if f is None: continue
        m = Image.new("1", (40, 40)); ImageDraw.Draw(m).text((10, 10), chr(cp), font=f, fill=1)
        b = m.getbbox()
        if cp in (32, 0xA0): out[cp] = ([], 0, 4 if base > 8 else 3); continue
        if not b: continue
        g = m.crop(b); rows = ["".join("1" if g.getpixel((x, y)) else "0" for x in range(g.width)) for y in range(g.height)]
        out[cp] = (rows, 10 + base - b[1], g.width + 1)
    return out

if __name__ == "__main__":
    ter = ImageFont.truetype(io.BytesIO(gzip.open(sys.argv[1]).read()), 12)
    asc = ter.getmetrics()[0]
    known = None
    g = grab(lambda cp: ter, asc)
    box = g.get(0x4EF); # unknown characters come out as the same box
    # tabular digits so counters do not jump
    for cp in range(48, 58):
        r, t, a = g[cp]; g[cp] = (["0" * (5 - len(r[0])) + x for x in r] if len(r[0]) < 5 else r, t, max(a, 6))
    build("Shapeshifter Big", 12, 10, 3, g).save(os.path.join(OUT, "big.ttf"))
    lat, cyr = (TTFont(p).getBestCmap() for p in sys.argv[2:4]); fl, fc = (ImageFont.truetype(p, 8) for p in sys.argv[2:4])
    s = grab(lambda cp: fl if cp in lat else fc if cp in cyr else None, fl.getmetrics()[0])
    s.pop(0x2116, None)
    build("Shapeshifter Small", 8, 8, 2, s).save(os.path.join(OUT, "small.ttf")); print(len(g), len(s), asc, fl.getmetrics(), fc.getmetrics())
