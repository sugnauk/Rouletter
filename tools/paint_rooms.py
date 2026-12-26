#!/usr/bin/env python3
"""Paints the casino's rooms (assets/rooms/*.png), one per Content.NIGHT_ROOMS entry.

Every room is drawn from scratch here: flat pixel shapes, then light (glows added, corners
shaded), then an ordered dither down to a small palette, at the game's own 640x360 canvas.
    python3 tools/paint_rooms.py [room ...]
The middle third carries what makes each room itself: an upright phone sees only that.
"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 640, 360
FLOOR = 232
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "rooms")
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, k):
    a, b = rgb(a) if isinstance(a, str) else a, rgb(b) if isinstance(b, str) else b
    return tuple(int(round(x + (y - x) * k)) for x, y in zip(a, b))


class Room:
    def __init__(self, seed):
        self.im = Image.new("RGB", (W, H))
        self.d = ImageDraw.Draw(self.im)
        self.r = random.Random(seed)
        self.lights = []   # (x, y, rx, ry, colour, strength), added at the end

    def rect(self, x, y, w, h, c):
        if w > 0 and h > 0:
            self.d.rectangle([int(x), int(y), int(x + w) - 1, int(y + h) - 1], fill=rgb(c) if isinstance(c, str) else c)

    def poly(self, pts, c):
        self.d.polygon([(int(a), int(b)) for a, b in pts], fill=rgb(c) if isinstance(c, str) else c)

    def oval(self, x, y, rx, ry, c, outline=None):
        self.d.ellipse([int(x - rx), int(y - ry), int(x + rx), int(y + ry)], fill=(rgb(c) if isinstance(c, str) else c) if c else None,
                       outline=rgb(outline) if outline else None)

    def line(self, x0, y0, x1, y1, c, w=1):
        self.d.line([int(x0), int(y0), int(x1), int(y1)], fill=rgb(c) if isinstance(c, str) else c, width=w)

    def glow(self, x, y, rx, ry, c, k):
        self.lights.append((x, y, rx, ry, rgb(c), k))

    def grad(self, x, y, w, h, a, b, n=16):
        for i in range(n):
            y0, y1 = y + h * i // n, y + h * (i + 1) // n
            self.rect(x, y0, w, y1 - y0, mix(a, b, i / (n - 1)))

    # --- the pieces rooms share ---
    def wall(self, top, low, panel, trim):
        """Papered wall over a panelled dado with a gilt rail."""
        self.grad(0, 0, W, FLOOR, top, low)
        self.rect(0, 0, W, 12, mix(top, "#000000", 0.4))
        self.rect(0, 12, W, 2, trim)
        self.rect(0, 14, W, 2, mix(trim, "#000000", 0.5))
        y = FLOOR - 58
        self.rect(0, y, W, 58, panel)
        self.rect(0, y, W, 3, trim)
        self.rect(0, y + 3, W, 2, mix(panel, "#000000", 0.5))
        for x in range(4, W, 48):
            self.rect(x, y + 10, 40, 38, mix(panel, "#000000", 0.35))
            self.rect(x + 1, y + 11, 39, 37, mix(panel, "#ffffff", 0.07))
            self.rect(x + 4, y + 14, 33, 31, panel)
        self.rect(0, FLOOR - 5, W, 5, mix(panel, "#000000", 0.55))

    def damask(self, c, y0=18, y1=FLOOR - 60, step=20):
        for j, y in enumerate(range(y0, y1, step)):
            for x in range((step // 2) * (j % 2), W, step):
                for k in range(4):
                    self.rect(x - k, y + k, 2 * k + 1, 1, c)
                    self.rect(x - k, y + 7 - k, 2 * k + 1, 1, c)
                self.rect(x, y + 9, 1, 3, c)

    def carpet(self, a, b, motif, border=None):
        """The floor in one-point perspective: rows of diamonds that grow as they come forward."""
        self.grad(0, FLOOR, W, H - FLOOR, mix(a, "#000000", 0.45), b, 12)
        rows, y, h = [], float(FLOOR), 3.0
        while y < H:
            rows.append((y, h))
            y += h
            h *= 1.38
        for j, (y, h) in enumerate(rows):
            step = h * 4.2
            cx = W / 2 + (step / 2 if j % 2 else 0)
            n = int(W / step) + 2
            for i in range(-n, n + 1):
                x = cx + i * step
                if -step < x < W + step:
                    k = (y - FLOOR) / (H - FLOOR)
                    c = mix(mix(motif, a, 0.65), motif, k)
                    self.poly([(x, y), (x + step * .42, y + h / 2), (x, y + h), (x - step * .42, y + h / 2)], c)
                    if h > 8:
                        self.poly([(x, y + h * .28), (x + step * .2, y + h / 2), (x, y + h * .72), (x - step * .2, y + h / 2)], mix(a, b, k))

    def column(self, x, w, c, trim, y0=14, y1=FLOOR):
        for i in range(w):
            k = abs(i / (w - 1) - 0.35) * 1.4
            self.rect(x + i, y0, 1, y1 - y0, mix(mix(c, "#ffffff", 0.16), "#000000", min(0.72, k)))
        for i in range(4, w - 3, 5):
            self.rect(x + i, y0 + 16, 1, y1 - y0 - 34, mix(c, "#000000", 0.55))
        for (yy, h, g) in [(y0, 5, 5), (y0 + 5, 4, 3), (y0 + 11, 2, 1), (y1 - 14, 3, 2), (y1 - 9, 9, 5)]:
            self.rect(x - g, yy, w + 2 * g, h, trim)
            self.rect(x - g, yy + h - 1, w + 2 * g, 1, mix(trim, "#000000", 0.5))
            self.rect(x - g, yy, (w + 2 * g) // 3, 1, mix(trim, "#ffffff", 0.5))

    def curtain(self, x, w, c, y0=14, y1=FLOOR, gather=0):
        """Heavy folds; gather > 0 pulls the lower half to that side (a tied curtain)."""
        for yy in range(y0, y1):
            k = max(0.0, (yy - y0) / (y1 - y0))
            pull = math.sin(min(1.0, k * 1.5) * math.pi / 2) if gather else 0
            ww = w * (1 - 0.55 * pull * (1 - max(0, k - .66) * 1.1))
            xx = x if gather <= 0 else x + w - ww
            for i in range(int(ww)):
                f = 0.5 + 0.5 * math.sin(i / ww * w * 0.42)
                self.im.putpixel((int(min(W - 1, max(0, xx + i))), yy), mix(mix(c, "#000000", 0.72), mix(c, "#ffffff", 0.12), f))

    def frame(self, x, y, w, h, trim, fill):
        self.rect(x - 1, y + 2, w + 6, h + 5, "#050406")
        self.rect(x - 4, y - 4, w + 8, h + 8, mix(trim, "#000000", 0.45))
        self.rect(x - 3, y - 3, w + 6, h + 6, trim)
        self.rect(x - 3, y - 3, w + 6, 1, mix(trim, "#ffffff", 0.5))
        self.rect(x - 1, y - 1, w + 2, h + 2, mix(trim, "#000000", 0.6))
        self.rect(x, y, w, h, fill)

    def sconce(self, x, y, c, trim="#c79a3e"):
        self.rect(x - 1, y, 3, 14, trim)
        self.rect(x - 4, y + 10, 9, 2, trim)
        self.poly([(x - 6, y + 2), (x + 6, y + 2), (x + 4, y - 9), (x - 4, y - 9)], mix(c, "#ffffff", 0.45))
        self.glow(x, y - 4, 46, 60, c, 0.42)
        self.glow(x, y - 4, 14, 18, c, 0.5)

    def chandelier(self, x, y, s, c, trim="#d9a93f"):
        self.rect(x, 0, 1, y, mix(trim, "#000000", 0.4))
        for (ry, rx) in [(0, 1.0), (-9, 0.62), (-16, 0.3)]:
            yy = y + ry * s
            self.d.arc([int(x - 34 * rx * s), int(yy - 6 * s), int(x + 34 * rx * s), int(yy + 8 * s)], 0, 180, fill=rgb(trim), width=2)
            n = max(3, int(9 * rx))
            for i in range(n):
                a = -1 + 2 * i / (n - 1)
                px, py = x + 34 * rx * s * a, yy + (1 + 7 * math.sqrt(max(0, 1 - a * a))) * s
                self.rect(px, py - 7 * s, 2, 4 * s, mix(c, "#ffffff", 0.7))
                self.rect(px, py + 1, 1, 6 * s, mix(c, trim, 0.4))
        self.glow(x, y, 130 * s, 90 * s, c, 0.34)
        self.glow(x, y, 46 * s, 26 * s, c, 0.55)

    def pendant(self, x, y, c, shade):
        self.rect(x, 0, 1, y - 8, "#0a0808")
        self.poly([(x - 4, y - 8), (x + 5, y - 8), (x + 17, y + 3), (x - 16, y + 3)], shade)
        self.rect(x - 16, y + 3, 34, 1, mix(shade, "#ffffff", 0.4))
        self.rect(x - 8, y + 4, 17, 2, mix(c, "#ffffff", 0.6))
        self.glow(x, y + 6, 30, 18, c, 0.6)
        self.glow(x, y + 66, 74, 96, c, 0.22)

    def person(self, x, y, h, coat, hair, hat=False, skin="#a87350", gown=False):
        """A patron with their back half to us: small, dim, a lit edge."""
        u = h / 24.0
        c2 = mix(coat, "#000000", 0.4)
        if gown:
            self.poly([(x - 2 * u, y - 14 * u), (x + 2 * u, y - 14 * u), (x + 5 * u, y), (x - 5 * u, y)], coat)
        else:
            self.rect(x - 3 * u, y - 9 * u, 2.6 * u, 9 * u, c2)
            self.rect(x + .4 * u, y - 9 * u, 2.6 * u, 9 * u, c2)
        self.poly([(x - 3 * u, y - 18 * u), (x + 3 * u, y - 18 * u), (x + 4 * u, y - 16 * u), (x + 3 * u, y - 8 * u), (x - 3 * u, y - 8 * u), (x - 4 * u, y - 16 * u)], coat)
        self.rect(x - 4 * u, y - 16.5 * u, max(1, u * .7), 7 * u, mix(coat, "#ffdca0", 0.4))
        self.rect(x - u, y - 19 * u, 2 * u, 1.6 * u, mix(skin, "#000000", 0.25))   # the nape
        self.oval(x, y - 21 * u, 2.3 * u, 2.7 * u, hair)                          # the back of the head
        self.rect(x - 2.6 * u, y - 21 * u, max(1, .7 * u), 1.4 * u, skin)         # an ear, and the light on it
        if gown:
            self.oval(x, y - 24 * u, 1.3 * u, 1.2 * u, hair)
        if hat:
            self.rect(x - 4 * u, y - 23 * u, 8.4 * u, max(1, u), "#121016")
            self.rect(x - 2.4 * u, y - 26 * u, 5 * u, 3.2 * u, "#121016")

    def table(self, x, y, s, felt, wood="#4a2614"):
        """A gaming table in the middle distance."""
        self.oval(x, y + 15 * s, 40 * s, 6 * s, "#070506")
        self.rect(x - 6 * s, y, 12 * s, 15 * s, mix(wood, "#000000", 0.4))
        self.oval(x, y + 3 * s, 40 * s, 11 * s, mix(wood, "#000000", 0.35))
        self.oval(x, y, 40 * s, 11 * s, wood)
        self.oval(x, y - 1, 36 * s, 9 * s, felt)
        for i in range(5):
            self.rect(x - 22 * s + i * 11 * s, y - 2 + (i % 2) * 3, 3, 2, ["#d63b3b", "#f0e6cc", "#3f74d1", "#e2b04a"][i % 4])

    def crowd(self, spots, coats):
        hairs = ["#1a120e", "#4a2a16", "#8a8078", "#6a1f16", "#0e0c10"]
        skins = ["#a87350", "#7a4c32", "#c79468", "#5a3626"]
        for i, (x, y, h) in enumerate(sorted(spots, key=lambda s: s[1])):
            self.person(x, y, h, coats[i % len(coats)], self.r.choice(hairs), self.r.random() < .3, self.r.choice(skins), self.r.random() < .3)

    def finish(self, name, shade=0.62, colours=160):
        a = np.asarray(self.im, dtype=np.float32) / 255.0
        a = a * 0.72
        for (x, y, rx, ry, c, k) in self.lights:
            f = np.clip(1.0 - ((XX - x) / rx) ** 2 - ((YY - y) / ry) ** 2, 0, 1) ** 1.6 * k
            col = np.array(c, dtype=np.float32) / 255.0
            a = a + f[..., None] * col * (0.35 + 1.25 * a)   # light picks out what's there, and hazes the air
        v = ((XX - W / 2) / (W / 2)) ** 2 * 0.55 + ((YY - H * .5) / (H * .5)) ** 2 * 0.55
        a = a * (1.0 - shade * np.clip(v, 0, 1))[..., None]
        a = np.clip(a, 0, 1)
        bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32) / 16.0 - 0.47
        d = np.tile(bayer, (H // 4, W // 4))[..., None] * 0.028
        im = Image.fromarray((np.clip(a + d, 0, 1) * 255).astype(np.uint8))
        im = im.quantize(colours, method=Image.Quantize.MAXCOVERAGE, kmeans=3, dither=Image.Dither.NONE)
        os.makedirs(OUT, exist_ok=True)
        im.save(os.path.join(OUT, name + ".png"), optimize=True)


# --- the rooms -----------------------------------------------------------------------------------
def ground_floor():
    r = Room(1)
    r.wall("#12382a", "#1c4a34", "#3a2214", "#c79a3e")
    r.damask("#1a4532")
    # The way in: double doors under a fanlight, the street's light behind the glass.
    r.rect(258, 74, 124, FLOOR - 74, "#2a160c")
    r.oval(320, 80, 62, 44, "#c79a3e"); r.oval(320, 80, 58, 40, "#e8c878")
    for i in range(9):
        a = math.pi * i / 8
        r.line(320, 80, 320 + 58 * math.cos(a), 80 - 40 * math.sin(a), "#6a4418", 2)
    r.oval(320, 80, 12, 9, "#8a2a24")
    r.rect(258, 80, 124, 5, "#c79a3e")
    r.rect(262, 85, 116, FLOOR - 85, "#4a2816")
    for x in (266, 323):
        r.rect(x, 90, 51, 88, "#c79a3e"); r.rect(x + 2, 92, 47, 84, "#7fae9a")
        r.grad(x + 2, 92, 47, 84, "#c9b27a", "#3c6a5a", 9)
        for k in (17, 33): r.rect(x + k, 92, 2, 84, "#4a2816")
        for k in (28, 56): r.rect(x + 2, 92 + k, 47, 2, "#4a2816")
        r.rect(x, 186, 51, 38, "#36190c"); r.rect(x + 3, 189, 45, 32, "#4a2816")
    r.rect(314, 160, 3, 20, "#f0cc6a"); r.rect(323, 160, 3, 20, "#f0cc6a")
    r.glow(320, 110, 120, 110, "#ffdf9a", .4)
    # Slot machines in two banks.
    for x0 in (18, 62, 106, 150, 452, 496, 540, 584):
        y = 122
        c = ["#a8282c", "#1f6a4a", "#b8862b", "#2c4c94"][(x0 // 44) % 4]
        r.oval(x0 + 18, y + 6, 17, 14, c)
        r.rect(x0, y + 6, 36, FLOOR + 8 - y - 6, c); r.rect(x0 + 32, y + 6, 4, FLOOR + 2 - y, mix(c, "#000000", .45))
        r.rect(x0 + 4, y, 28, 9, "#ffe39a"); r.rect(x0 + 6, y + 2, 24, 5, "#8a2a24")
        r.rect(x0 + 4, y + 20, 28, 26, "#d9a93f"); r.rect(x0 + 6, y + 22, 24, 22, "#0c0a10")
        for k in range(3):
            r.rect(x0 + 7 + k * 8, y + 24, 6, 18, "#f4ead5")
            r.rect(x0 + 8 + k * 8, y + 30, 4, 5, ["#d63b3b", "#2f8a4f", "#e2b04a"][(k + x0) % 3])
        r.rect(x0 + 4, y + 54, 28, 6, mix(c, "#ffffff", .3)); r.rect(x0 + 8, y + 76, 20, 9, "#0c0a10"); r.rect(x0 + 8, y + 83, 20, 3, "#d9a93f")
        r.rect(x0 + 37, y + 28, 2, 24, "#c9c9c9"); r.oval(x0 + 38, y + 26, 3, 3, "#ff4a3a")
        r.glow(x0 + 18, y + 10, 34, 44, "#ffcf6a", .34)
    for x in (212, 412): r.column(x, 18, "#2f6a4c", "#c79a3e")
    r.carpet("#0f3a2a", "#174c36", "#b8862b")
    for x in (120, 520): r.pendant(x, 58, "#ffd27a", "#1f7a4c")
    r.chandelier(320, 30, .8, "#ffd27a")
    r.crowd([(96, 252, 74), (182, 248, 70), (476, 250, 72), (556, 256, 78), (236, 244, 62), (404, 244, 62)], ["#2a2433", "#5a1f28", "#1d2f3a", "#6a4a1f"])
    r.finish("ground_floor")


def velvet_lounge():
    r = Room(2)
    r.wall("#3a0c1c", "#5a1226", "#2a0c14", "#c78a4a")
    r.damask("#4c1022")
    # The stage: a proscenium of curtain, a singer's spot, a piano.
    r.rect(178, 30, 284, FLOOR - 30, "#14060c")
    r.curtain(186, 268, "#6a0f22", 40, FLOOR - 16)
    r.curtain(178, 96, "#b01c34", 34, FLOOR - 14, -1); r.curtain(366, 96, "#b01c34", 34, FLOOR - 14, 1)
    for i in range(7):   # the swagged pelmet
        r.oval(198 + i * 40.6, 34, 23, 21, "#7a1226"); r.oval(198 + i * 40.6, 31, 21, 17, "#c0243c")
        r.oval(198 + i * 40.6, 53, 3, 4, "#e2b04a")
    r.rect(172, 14, 296, 20, "#c78a4a"); r.rect(175, 17, 290, 14, "#3a0c1c")
    for i in range(24): r.oval(181 + i * 12.1, 24, 2, 2, "#ffe6b0")
    r.glow(320, 24, 190, 36, "#ffb070", .4)
    r.rect(160, FLOOR - 16, 320, 20, "#5a2c18"); r.rect(160, FLOOR - 16, 320, 2, "#c78a4a")
    for i in range(12): r.oval(176 + i * 26, FLOOR - 9, 3, 3, "#ffdca0"); 
    # the piano, and the singer at the mic
    r.poly([(348, 170), (412, 164), (418, 178), (404, 192), (348, 192)], "#0c0a0e"); r.poly([(352, 168), (414, 136), (416, 140), (404, 168)], "#17131a")
    r.rect(344, 186, 34, 5, "#f4ead5"); r.rect(344, 191, 70, 6, "#0c0a0e")
    for x in (352, 400): r.rect(x, 196, 4, 20, "#0c0a0e")
    r.person(338, 216, 62, "#1c1a24", "#1a120e")
    r.person(286, 216, 72, "#e2b04a", "#1a0e0c", gown=True)
    r.rect(300, 158, 1, 58, "#c9c9c9"); r.oval(300, 157, 3, 3, "#d9d9d9"); r.rect(294, 215, 13, 2, "#8a8a8a")
    r.glow(288, 150, 44, 130, "#ffd9c0", .5); r.glow(288, 214, 60, 14, "#ffd9c0", .6)
    # Booths either side.
    for x0 in (0, 500):
        for i in range(5):
            r.oval(x0 + 14 + i * 28, 188, 15, 24, "#8a1830"); r.oval(x0 + 13 + i * 28, 186, 11, 19, "#a8203c"); r.oval(x0 + 13 + i * 28, 188, 1, 1, "#e2b04a")
        r.rect(x0, 204, 140, 34, "#6a1226"); r.rect(x0, 204, 140, 4, "#b02a44")
    for x in (56, 584):
        r.frame(x - 24, 74, 48, 62, "#c78a4a", "#2a0c18"); r.rect(x - 15, 82, 31, 46, "#f0dcc0"); r.oval(x - 5, 102, 6, 6, "#c0243c"); r.oval(x + 5, 102, 6, 6, "#c0243c"); r.poly([(x - 11, 104), (x + 11, 104), (x, 119)], "#c0243c")
    for x in (118, 522): r.sconce(x, 112, "#ff9a7a")
    r.carpet("#3a0c1c", "#5a1428", "#a83448")
    for (x, y, s) in ((96, 270, 1.0), (548, 270, 1.0)): 
        r.table(x, y, s, "#2a0f18", "#6a2c1c"); r.rect(x - 3, y - 14, 7, 10, "#ffcf8a"); r.glow(x, y - 10, 50, 34, "#ffa070", .6)
    r.crowd([(40, 282, 78), (150, 280, 74), (494, 280, 76), (604, 284, 80)], ["#241a2c", "#6a1a34", "#1d2a3a", "#3a1a1a"])
    r.finish("velvet_lounge")


def sapphire_room():
    r = Room(3)
    r.wall("#0e2450", "#143468", "#101c38", "#8fb4d9")
    r.damask("#13305f")
    # The aquarium: a wall of water behind three arches.
    for (x, w) in ((60, 140), (230, 180), (440, 140)):
        r.oval(x + w / 2, 80, w / 2 + 6, 54, "#8fb4d9"); r.rect(x - 6, 80, w + 12, 114, "#8fb4d9")
        r.oval(x + w / 2, 80, w / 2, 48, "#0b4a7a"); r.rect(x, 80, w, 108, "#0b4a7a")
        for k in range(12):
            yy = 80 + k * 9
            r.rect(x, yy, w, 9, mix("#1484b4", "#062a50", k / 11))
        for k in range(16):
            f = k / 16
            hw = (w / 2) * math.sqrt(max(0, 1 - (1 - f) ** 2))
            r.rect(x + w / 2 - hw, 32 + k * 3, 2 * hw, 3, mix("#5ad0e8", "#1484b4", f))
        for k in range(w // 13):   # weed and coral on the sand
            xx = x + 5 + k * 13 + r.r.randint(-3, 3); hh = r.r.randint(12, 54)
            c = r.r.choice(["#1f9a7a", "#167a5a", "#d9607a", "#e8904a"])
            if c[1] in "de":
                for b in (-1, 0, 1): r.line(xx, 188, xx + b * hh * .3, 188 - hh * .5, c, 3)
            else:
                for q in range(hh): r.rect(xx + 3 * math.sin(q * .22 + k), 188 - q, 3, 1, c)
        r.rect(x, 184, w, 5, "#d9c08a")
        for k in range(w // 16):   # fish
            fx, fy = x + r.r.randint(12, w - 14), r.r.randint(66, 160); d = r.r.choice((-1, 1)); s = r.r.randint(4, 8)
            c = r.r.choice(["#ffb04a", "#ff6a5a", "#f4ead5", "#ffe05a", "#a0f0ff"])
            r.oval(fx, fy, s, s * .55, c); r.poly([(fx - d * s, fy), (fx - d * s * 1.8, fy - s * .6), (fx - d * s * 1.8, fy + s * .6)], c); r.rect(fx + d * s * .5, fy - 1, 1, 1, "#0a0a10")
        r.rect(x - 6, 188, w + 12, 6, "#c9dcf0")
        r.glow(x + w / 2, 110, w * .85, 120, "#4ac8ff", .5)
        r.glow(x + w / 2, 250, w * .7, 46, "#4ac8ff", .4)
    for x in (22, 206, 416, 600): r.column(x, 18, "#3a5a94", "#b8cce4")
    r.carpet("#0c2048", "#163468", "#6a9ad0")
    r.table(122, 262, 1.1, "#143a7a", "#2a2a44"); r.table(520, 262, 1.1, "#143a7a", "#2a2a44")
    for x in (122, 520): r.pendant(x, 40, "#bfe0ff", "#2c4c94")
    r.crowd([(70, 262, 74), (170, 276, 80), (470, 276, 80), (574, 264, 74), (250, 240, 56), (384, 240, 56)], ["#1a1a30", "#8a93b0", "#2a4a7a", "#40204a"])
    r.finish("sapphire_room")


def gold_room():
    r = Room(4)
    r.wall("#4a3410", "#6a4a16", "#3a2408", "#ffd25a")
    r.damask("#5a4012")
    # The vault, standing open on a wall of bars.
    r.oval(320, 146, 92, 92, "#1a1208"); r.oval(320, 146, 88, 88, "#b8862b"); r.oval(320, 146, 80, 80, "#6a4a16"); r.oval(320, 146, 74, 74, "#120a04")
    for j in range(9):   # gold bars, stacked
        n = 7 - abs(4 - j) if j < 2 else 7
        for i in range(n):
            x = 320 - n * 9.5 + i * 19 + (0 if j % 2 else 3); y = 196 - j * 10
            r.rect(x, y, 17, 8, "#e2a82c"); r.rect(x, y, 17, 2, "#fff0a0"); r.rect(x + 14, y + 2, 3, 6, "#9a6a18")
    for k in range(20):
        a = 2 * math.pi * k / 20; r.oval(320 + 84 * math.cos(a), 146 + 84 * math.sin(a), 3, 3, "#ffe08a")
    # its door, swung to the right
    r.oval(446, 146, 40, 90, "#8a6420"); r.oval(440, 146, 38, 86, "#d9a93f"); r.oval(438, 146, 30, 72, "#a87a28"); r.oval(438, 146, 24, 58, "#c79a3e")
    for k in range(5):
        a = math.pi * k / 5; r.line(438 - 16 * math.cos(a), 146 - 38 * math.sin(a), 438 + 16 * math.cos(a), 146 + 38 * math.sin(a), "#fff0b0", 2)
    r.oval(438, 146, 5, 9, "#fff0b0")
    r.glow(320, 150, 110, 110, "#ffd24a", .7)
    for x in (30, 160, 500, 590): r.column(x, 22, "#d9a93f", "#ffe08a")
    # Alcoves with the house's trophies: an ace, a crown.
    for (x, kind) in ((104, 0), (556, 1)):
        r.oval(x, 92, 25, 24, "#2a1806"); r.rect(x - 25, 92, 51, 78, "#2a1806"); r.rect(x - 12, 148, 25, 26, "#f0e0b8"); r.rect(x - 15, 146, 31, 4, "#fff4d0")
        if kind == 0:
            r.poly([(x, 100), (x + 15, 124), (x + 9, 132), (x + 2, 128), (x + 5, 144), (x - 5, 144), (x - 2, 128), (x - 9, 132), (x - 15, 124)], "#ffd24a")
        else:
            r.poly([(x - 15, 144), (x - 17, 118), (x - 8, 130), (x, 112), (x + 8, 130), (x + 17, 118), (x + 15, 144)], "#ffd24a"); r.oval(x, 137, 2, 2, "#d63b3b")
        r.glow(x, 124, 44, 60, "#ffdf8a", .55)
    r.carpet("#3a2408", "#5a3a10", "#ffca4a")
    # a runner of red to the vault
    r.poly([(292, FLOOR), (348, FLOOR), (430, H), (210, H)], "#8a1c22"); r.poly([(294, FLOOR), (297, FLOOR), (232, H), (218, H)], "#ffd24a"); r.poly([(343, FLOOR), (346, FLOOR), (422, H), (408, H)], "#ffd24a")
    for x in (236, 404):
        for (xx, yy) in ((x, 252), (x + (-34 if x < 320 else 34), 290)):
            r.rect(xx, yy - 32, 3, 32, "#e2b04a"); r.oval(xx + 1, yy - 33, 4, 4, "#fff0a0"); r.oval(xx + 1, yy, 7, 2, "#a87a28")
        xx = x - 34 if x < 320 else x + 34
        r.d.arc([min(x, xx), 222, max(x, xx) + 3, 280], 20, 160, fill=rgb("#c0243c"), width=3)
    r.chandelier(320, 32, 1.0, "#ffe08a"); r.chandelier(104, 38, .55, "#ffe08a"); r.chandelier(540, 38, .55, "#ffe08a")
    r.crowd([(66, 262, 78), (134, 268, 80), (524, 268, 80), (586, 262, 78)], ["#1a1614", "#f0e0b8", "#6a1a1a", "#2a2010"])
    r.finish("gold_room")


def mezzanine():
    r = Room(5)
    # Looking out over the balcony: the great hall below, its far wall and windows.
    r.grad(0, 0, W, H, "#1a1838", "#3a1c4a")
    for x in range(20, W, 100):
        r.oval(x + 30, 66, 30, 40, "#7a6ab0"); r.rect(x, 66, 61, 96, "#7a6ab0")
        r.oval(x + 30, 66, 26, 36, "#2a2c6a"); r.rect(x + 4, 66, 53, 92, "#2a2c6a")
        r.grad(x + 4, 66, 53, 92, "#3a3c88", "#8a5a9a", 8)
        r.rect(x + 29, 30, 2, 130, "#7a6ab0"); r.rect(x + 4, 96, 53, 2, "#7a6ab0"); r.rect(x + 4, 128, 53, 2, "#7a6ab0")
        r.glow(x + 30, 100, 44, 70, "#c0a0ff", .22)
    r.rect(0, 0, W, 16, "#221a40"); r.rect(0, 16, W, 3, "#d0a860")
    r.rect(0, 162, W, 6, "#d0a860"); r.grad(0, 168, W, 80, "#2a1838", "#4a2450", 8)
    r.r.seed(5)
    for k in range(9):   # tables far below, each in its own pool of light
        x, y = 40 + k * 70, 190 + (k % 2) * 20
        r.glow(x, y, 40, 24, "#ffd9a0", .55); r.oval(x, y, 20, 6, "#4a2614"); r.oval(x, y - 1, 17, 4, "#1f7a4c")
        for i in range(6): 
            px = x - 22 + i * 9; r.rect(px, y - 10 + (i % 2) * 11, 4, 8, ["#1a1626", "#6a2040", "#2a3a5a"][i % 3]); r.rect(px + 1, y - 13 + (i % 2) * 11, 2, 3, "#b07a58")
    r.chandelier(320, 74, 1.45, "#ffe0ff", "#e0b870"); r.chandelier(116, 52, .8, "#ffe0ff", "#e0b870"); r.chandelier(524, 52, .8, "#ffe0ff", "#e0b870")
    # The balcony itself, up close.
    r.grad(0, 292, W, 68, "#2a1636", "#40204e", 6)
    for x in range(-20, W, 40): r.poly([(x, H), (x + 20, 292), (x + 22, 292), (x + 6, H)], "#38194a")
    for x in range(8, W, 24):
        r.rect(x + 3, 246, 5, 46, "#b8903f"); r.oval(x + 5, 268, 6, 11, "#d9ae58"); r.oval(x + 3, 265, 2, 5, "#ffe6a8"); r.rect(x, 286, 11, 4, "#b8903f"); r.rect(x, 248, 11, 3, "#b8903f")
    r.rect(0, 236, W, 12, "#5a2a1e"); r.rect(0, 236, W, 3, "#b06a44"); r.rect(0, 247, W, 2, "#2a120c"); r.rect(0, 290, W, 5, "#d9ae58")
    for x in (0, 602): r.column(x + 4, 30, "#6a4a8a", "#d9ae58", 14, 330)
    r.crowd([(92, 326, 92), (150, 330, 94), (508, 328, 92), (560, 330, 92)], ["#201830", "#a02a5a", "#1a2040", "#4a3a6a"])
    r.finish("mezzanine")


def penthouse_bar():
    r = Room(6)
    # The city through a wall of glass.
    r.grad(0, 0, W, FLOOR, "#050a1e", "#1c4a5a", 18)
    for _ in range(90): r.rect(r.r.randint(0, W), r.r.randint(16, 110), 1, 1, r.r.choice(["#ffffff", "#9ac8d9", "#5a7a9a"]))
    r.oval(420, 58, 21, 21, "#f4f0d8"); r.oval(413, 53, 5, 4, "#d9d4b8"); r.oval(427, 64, 4, 3, "#d9d4b8"); r.glow(420, 58, 90, 80, "#d9f0ff", .4)
    for layer, (c, lo, hi, win) in enumerate((("#123040", 84, 140, "#5a9a9a"), ("#0a1e2a", 108, 176, "#ffd98a"))):
        x = -6
        while x < W:
            w, y = r.r.randint(18, 42), r.r.randint(lo, hi)
            r.rect(x, y, w, FLOOR - y, c); r.rect(x, y, 1, FLOOR - y, mix(c, "#5fe0d0", .3))
            if r.r.random() < .35: r.rect(x + w // 2, y - 14, 1, 14, c); r.rect(x + w // 2, y - 15, 1, 1, "#ff4a3a")
            for wy in range(y + 5, FLOOR - 4, 6):
                for wx in range(x + 4, x + w - 3, 5):
                    if r.r.random() < .42: r.rect(wx, wy, 2, 3, r.r.choice([win, mix(win, c, .5), "#ffb86a"]))
            x += w + r.r.randint(0, 3)
    for x in range(0, W, 106): r.rect(x, 14, 5, FLOOR - 14, "#0c1416"); r.rect(x + 1, 14, 1, FLOOR - 14, "#3a7a78")
    r.rect(0, 0, W, 16, "#0a1214"); r.rect(0, 16, W, 2, "#5fe0d0"); r.glow(320, 16, 420, 26, "#5fe0d0", .5)
    r.carpet("#0c2224", "#14383a", "#2f8a84")
    # The bar, bottles lit from beneath, and whoever's shaking drinks.
    r.person(320, 214, 74, "#f4ead5", "#1a120e"); r.rect(311, 166, 18, 30, "#1a2a2c")
    r.rect(176, 186, 288, 6, "#c9f4ea"); r.rect(172, 192, 296, 58, "#123236"); r.rect(172, 192, 296, 3, "#0a1a1c"); r.rect(168, 248, 304, 5, "#5fe0d0")
    for x in range(180, 464, 24): r.rect(x, 200, 19, 42, "#0c2428"); r.rect(x, 200, 19, 1, "#2f8a84")
    r.glow(320, 188, 200, 20, "#8affe8", .8); r.glow(320, 256, 200, 30, "#5fe0d0", .5)
    for x0 in (184, 376):
        for i in range(9):
            c = r.r.choice(["#3fae7a", "#d98a3a", "#c03a4a", "#e8d08a", "#5ab0e0"]); hh = r.r.randint(14, 24)
            r.rect(x0 + i * 9, 186 - hh, 6, hh, c); r.rect(x0 + i * 9 + 2, 180 - hh, 2, 6, c); r.rect(x0 + i * 9 + 1, 188 - hh, 1, hh - 4, mix(c, "#ffffff", .6))
    for x in (206, 262, 378, 434): r.oval(x, 252, 13, 4, "#1f5a58"); r.rect(x - 1, 256, 3, 28, "#8ab0b0"); r.oval(x, 285, 10, 3, "#5a8a8a")
    for x in (240, 320, 400): r.pendant(x, 66, "#a8fff0", "#0f3a3a")
    # low sofas by the glass
    for x in (18, 508): r.rect(x, 222, 114, 18, "#1f5a58"); r.rect(x - 6, 236, 126, 22, "#2a7472"); r.rect(x - 6, 236, 126, 2, "#5fe0d0"); r.rect(x, 258, 5, 7, "#0a0a0a"); r.rect(x + 108, 258, 5, 7, "#0a0a0a")
    r.crowd([(50, 266, 76), (108, 270, 78), (534, 270, 78), (596, 266, 76)], ["#1a1a24", "#d9d4c8", "#5a1f3a", "#14383a"])
    r.finish("penthouse_bar")


def smoke_room():
    r = Room(7)
    r.wall("#2a1a12", "#3a2416", "#24140c", "#a87a3e")
    # Books, floor to ceiling, round a hearth.
    for x0 in (0, 108, 440, 548):
        r.rect(x0, 18, 94, FLOOR - 18, "#4a2a16"); r.rect(x0 + 4, 24, 86, FLOOR - 34, "#120a06")
        for y in range(24, FLOOR - 24, 30):
            x = x0 + 5
            while x < x0 + 86:
                w = r.r.randint(3, 7); hh = r.r.randint(17, 25)
                c = r.r.choice(["#7a2a1e", "#2f4a34", "#5a3a1a", "#28344e", "#8a6a3a", "#3a1a24"])
                r.rect(x, y + 26 - hh, w, hh, c); r.rect(x, y + 26 - hh, 1, hh, mix(c, "#ffffff", .2))
                if w > 4: r.rect(x + 1, y + 30 - hh, w - 2, 2, "#c79a3e")
                x += w
            r.rect(x0 + 4, y + 26, 86, 4, "#6a3e20"); r.rect(x0 + 4, y + 26, 86, 1, "#a8703e")
    r.rect(222, 120, 196, FLOOR - 120, "#5a4a42"); r.rect(212, 112, 216, 10, "#8a7466"); r.rect(212, 112, 216, 2, "#c9b09a")
    for y in range(124, FLOOR, 12):
        for x in range(222 + (y // 12 % 2) * 9, 418, 18): r.rect(x, y, 1, 12, "#40342e")
        r.rect(222, y, 196, 1, "#40342e")
    r.oval(320, 172, 56, 34, "#0c0604"); r.rect(264, 172, 113, FLOOR - 172, "#0c0604")
    for i in range(26):   # the fire
        x = 276 + i * 3.4; hh = 14 + 30 * math.sin(math.pi * i / 25) * (0.6 + .4 * r.r.random())
        r.poly([(x - 6, 226), (x + 6, 226), (x + r.r.randint(-3, 3), 226 - hh)], "#e8541a")
        r.poly([(x - 4, 226), (x + 4, 226), (x, 226 - hh * .66)], "#ffa52a"); r.poly([(x - 2, 226), (x + 2, 226), (x, 226 - hh * .36)], "#fff0a0")
    for (a, b) in ((280, 356), (290, 348)): r.rect(a, 222 if a == 280 else 216, b - a, 7, "#3a1c0e"); r.oval(b, 225 if a == 280 else 219, 3, 3, "#c0502a")
    r.glow(320, 206, 170, 110, "#ff8a3a", .75); r.glow(320, 268, 220, 54, "#ff8a3a", .55)
    r.frame(272, 30, 96, 66, "#c79a3e", "#1a2a2a")   # a ship in a storm
    r.grad(272, 30, 96, 40, "#5a6a5a", "#a89a6a", 6); r.grad(272, 70, 96, 26, "#2a4a4a", "#12282a", 5)
    r.poly([(300, 70), (340, 70), (334, 78), (306, 78)], "#1a0e08"); r.poly([(318, 40), (318, 68), (300, 66)], "#f0e4c8"); r.poly([(322, 44), (322, 68), (338, 66)], "#e0d0ac")
    r.rect(252, 98, 7, 14, "#c79a3e"); r.rect(380, 96, 12, 16, "#c79a3e"); r.oval(386, 98, 7, 7, "#f0e4c8")
    for x in (207, 432): r.sconce(x, 84, "#ffb070")
    r.carpet("#2a140c", "#40200f", "#a8622e")
    for (x, d) in ((150, 1), (490, -1)):   # wing chairs, turned to the fire
        r.poly([(x - 34, 214), (x + 34, 214), (x + 40, 290), (x - 40, 290)], "#5a2416"); r.oval(x, 214, 35, 22, "#6a2c1a"); r.rect(x - 42, 252, 16, 40, "#7a3420"); r.rect(x + 27, 252, 16, 40, "#7a3420")
        for j in range(3):
            for i in range(-1 - j % 2, 2 + j % 2): r.oval(x + i * 15, 212 + j * 13, 1, 1, "#c79a3e")
        r.rect(x + (27 if d > 0 else -42), 252, 16, 2, "#d9743a"); r.rect(x + d * 38 - 1, 214, 2, 40, "#d9743a"); r.rect(x - 38, 290, 5, 8, "#1a0a06"); r.rect(x + 34, 290, 5, 8, "#1a0a06")
    for k in range(9): r.glow(60 + k * 66, 60 + (k * 37) % 70, 110, 24, "#c9b8a8", .10)
    r.crowd([(60, 280, 84), (580, 280, 84)], ["#2a2220", "#40202a"])
    r.finish("smoke_room")


def owners_office():
    r = Room(8)
    r.wall("#2c0c0c", "#3e1010", "#240a08", "#c78a3a")
    for x in range(0, W, 40): r.rect(x, 16, 38, FLOOR - 76, "#34100e"); r.rect(x, 16, 1, FLOOR - 76, "#5a1f18"); r.rect(x + 38, 16, 2, FLOOR - 76, "#140404")
    # Mr. Vance, larger than life, over the desk.
    r.frame(254, 26, 132, 132, "#d9a93f", "#1a0a10")
    r.grad(254, 26, 132, 132, "#4a1420", "#14060a", 10)
    r.poly([(268, 158), (276, 126), (304, 114), (336, 114), (364, 126), (372, 158)], "#14141c")
    r.poly([(304, 114), (336, 114), (320, 150)], "#f4ead5"); r.poly([(304, 114), (320, 152), (296, 128)], "#262632"); r.poly([(336, 114), (320, 152), (344, 128)], "#262632")
    r.poly([(311, 118), (320, 122), (311, 127)], "#a8202c"); r.poly([(329, 118), (320, 122), (329, 127)], "#a8202c")
    r.rect(312, 104, 16, 12, "#b08464"); r.oval(320, 84, 21, 27, "#cfa07c"); r.oval(327, 86, 14, 23, "#b88866")
    r.oval(320, 64, 22, 13, "#9aa0a6"); r.rect(298, 64, 5, 20, "#9aa0a6"); r.rect(337, 64, 5, 20, "#80868c"); r.oval(320, 78, 16, 8, "#cfa07c")
    r.rect(308, 80, 9, 2, "#5a5a60"); r.rect(323, 80, 9, 2, "#5a5a60"); r.rect(310, 84, 5, 2, "#120a0a"); r.rect(325, 84, 5, 2, "#120a0a"); r.rect(319, 86, 3, 8, "#a87856")
    r.rect(312, 100, 14, 2, "#6a2a22"); r.rect(326, 99, 14, 2, "#8a5a34"); r.rect(339, 99, 2, 2, "#ff7a3a")
    r.glow(320, 30, 90, 26, "#ffdca0", .6); r.glow(320, 86, 90, 84, "#ffb080", .3)
    # Blinds, with red neon coming through; the safe.
    for x0 in (32, 516):
        r.frame(x0, 50, 92, 104, "#6a3a1c", "#3a0c10")
        for y in range(50, 154, 6): r.rect(x0, y, 92, 3, "#a82a22"); r.rect(x0, y + 3, 92, 3, "#1a0606")
        r.rect(x0 + 45, 50, 1, 104, "#1a0606"); r.glow(x0 + 46, 100, 84, 90, "#ff4a2a", .5)
        for k in range(5): r.glow(x0 + 46 + (70 if x0 < 300 else -70), 256 + k * 14, 90, 5, "#ff4a2a", .3)
    r.rect(166, 156, 58, 78, "#0c0a0e"); r.rect(168, 158, 54, 72, "#3a3e46"); r.rect(172, 162, 46, 64, "#4c525c"); r.oval(195, 192, 13, 13, "#23262c"); r.oval(195, 192, 9, 9, "#c79a3e"); r.rect(194, 182, 2, 8, "#fff0b0"); r.rect(178, 206, 12, 3, "#c79a3e")
    r.rect(424, 160, 50, 74, "#3a1a0e")
    for k in range(3): r.rect(427, 163 + k * 23, 44, 20, "#5a2a16"); r.rect(445, 171 + k * 23, 8, 3, "#e2b04a")
    r.rect(432, 146, 10, 14, "#3a6a4a"); r.rect(446, 140, 7, 20, "#c98a3a"); r.oval(462, 156, 5, 4, "#c9d9d9")
    r.carpet("#2c0a0c", "#480f12", "#c0452a")
    # The desk.
    r.rect(210, 206, 220, 10, "#8a4a24"); r.rect(210, 206, 220, 2, "#d9864a"); r.rect(216, 216, 208, 58, "#4a2010"); r.rect(212, 272, 216, 6, "#2a1008")
    for x in (222, 356): r.rect(x, 222, 62, 44, "#5a2a16"); r.rect(x + 3, 225, 56, 38, "#4a2010"); r.rect(x + 28, 242, 7, 3, "#e2b04a")
    r.rect(292, 222, 56, 44, "#3a180a"); r.oval(320, 244, 14, 14, "#d9a93f"); r.poly([(320, 233), (330, 246), (323, 247), (326, 254), (314, 254), (317, 247), (310, 246)], "#3a180a")
    r.rect(232, 200, 34, 6, "#1f5a3a"); r.rect(248, 182, 3, 18, "#c79a3e"); r.poly([(232, 184), (268, 184), (262, 172), (238, 172)], "#1f8a4f"); r.glow(250, 194, 56, 30, "#d9ffb0", .7)
    for i in range(5): r.rect(372 + i * 9, 206 - (4 + i * 3), 8, 4 + i * 3, ["#d63b3b", "#e2b04a", "#1a1a22", "#3f74d1", "#f0e6cc"][i]); 
    r.sconce(238, 92, "#ff8a5a"); r.sconce(402, 92, "#ff8a5a")
    r.crowd([(98, 276, 96), (546, 276, 96)], ["#0e0c12", "#121018"])
    r.finish("owners_office")


ROOMS = {f.__name__: f for f in (ground_floor, velvet_lounge, sapphire_room, gold_room, mezzanine, penthouse_bar, smoke_room, owners_office)}

if __name__ == "__main__":
    for n in (sys.argv[1:] or ROOMS):
        ROOMS[n]()
        print(n)
