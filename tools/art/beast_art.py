#!/usr/bin/env python3
"""The beast inside: the same bear, 2.4 times bigger, drawn anew at that size (no stretched pixels)."""
import math
from PIL import Image, ImageDraw
import chapter2_art as ch2
from people import C, outline, tint
from prologue_art import save, sheet

Q = 2.4


class Big:
    """ImageDraw that draws everything Q times bigger"""
    def __init__(self, im): self.d = ImageDraw.Draw(im)
    def _p(self, xy):
        return [(x * Q, y * Q) for x, y in xy] if isinstance(xy[0], (tuple, list)) else [v * Q for v in xy]
    def line(self, xy, fill=None, width=1): self.d.line(self._p(xy), fill=fill, width=max(1, round(width * Q)))
    def ellipse(self, xy, fill=None): self.d.ellipse(self._p(xy), fill=fill)
    def rectangle(self, xy, fill=None): a = self._p(xy); self.d.rectangle([a[0], a[1], a[2] + Q - 1, a[3] + Q - 1], fill=fill)
    def polygon(self, xy, fill=None): self.d.polygon(self._p(xy), fill=fill)
    def rounded_rectangle(self, xy, r, fill=None): self.d.rounded_rectangle(self._p(xy), r * Q, fill=fill)


def big_bear(anim, i, n, **k):
    """runs chapter2_art.bear on a big canvas"""
    W, H = round(ch2.BW * Q), round(ch2.BH * Q)
    made = []
    class I:                      # stands in for Image inside bear()
        @staticmethod
        def new(mode, size, col): im = Image.new(mode, (W, H), col); made.append(im); return im
    class D:
        @staticmethod
        def Draw(im): return Big(im)
    keep = ch2.Image, ch2.ImageDraw; ch2.Image, ch2.ImageDraw = I, D
    try: return ch2.bear(anim, i, n, **k)
    finally: ch2.Image, ch2.ImageDraw = keep


def smoke(im, i, n):
    """dark flames along the back"""
    px = im.load(); W, H = im.size; out = im.copy(); q = out.load(); a = i / n * math.tau
    for x in range(W):
        y = next((y for y in range(H) if px[x, y][3]), None)
        if y is None: continue
        v = math.sin(x * .33 + a) + math.sin(x * .17 - a * 2) + .6 * math.sin(x * .71 + a * 3); h = int(max(0, v) * 6)
        for t in range(1, h + 1):
            if y - t >= 0 and (t < h * .7 or (x + t) % 2): q[x, y - t] = (*((0x4a, 0x24, 0x68) if t > h * .5 else (0x2c, 0x15, 0x44)), 255)
    return out


DARK = dict(fur=C("2e1846"), eye=C("ff5a3a"), mark=C("ff7a4a"))
CALM = dict(fur=C("6a4630"), eye=C("ffd23e"), mark=C("7df0ff"))
if __name__ == "__main__":
    for a, n in (("idle", 4), ("run", 8), ("windup", 3), ("smash", 5), ("roar", 4), ("hurt", 2), ("jump", 1), ("fall", 1), ("lie", 4)):
        save(sheet([smoke(big_bear(a, i, n, **DARK), i, n) for i in range(n)]), "enemies/beast/%s.png" % a)
    for a, n in (("idle", 4), ("roar", 4), ("lie", 4)): save(sheet([big_bear(a, i, n, **CALM) for i in range(n)]), "enemies/beast_calm/%s.png" % a)
