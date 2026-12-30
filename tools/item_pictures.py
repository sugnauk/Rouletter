#!/usr/bin/env python3
"""Draws the picture of every item (chips, felt upgrades, House Rules, perks, tricks) and bakes them into assets/items/<size>.png.

    python3 tools/item_pictures.py            # all sizes (needs numpy and Pillow)
    python3 tools/item_pictures.py piggy_bank clover   # just check that these draw

Each picture is a list of shapes on a 24x24 sheet, back to front. The baker lights every shape from
the top left in five flat tones, fits the lot to its chip or tile, and works out each pixel
at the size it will be shown, so nothing is ever scaled. scenes/ui/chip_art.gd picks the size.
16 to a row, in the order of ORDER (written with SIZES to scenes/ui/item_pictures.gd).
"""
import math, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZES = [12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 42, 44, 48, 52, 56, 60, 72, 84, 96, 112, 144]
Q = 16             # working pixels per sheet unit
N = 24 * Q
INK = (0x1a, 0x10, 0x1c)

C = dict(gold="#f0b93a", yellow="#ffd95a", cream="#f6ead0", white="#f4f8ff", red="#dc3c3f", dred="#9c2436", pink="#ff9cb8",
         dpink="#e0668c", orange="#f0813a", brown="#9a5e34", dbrown="#66402c", tan="#d3a066", green="#3fae54", dgreen="#26774a",
         lime="#8fdc5a", teal="#38c0b0", cyan="#7adcf0", blue="#3d7ee0", navy="#2f4684", sky="#a8dcff", purple="#9455dc",
         violet="#c08cff", grey="#98a2b4", dgrey="#5a6378", silver="#cfd9e6", black="#3a3450", copper="#d8814a", ink="#241828")

S = []             # the shapes of the picture being drawn: (colour, mask, flat, line)


def _add(c, draw, flat=False, line=True):
    im = Image.new("L", (N, N), 0)
    draw(ImageDraw.Draw(im))
    S.append((C.get(c, c), np.asarray(im) > 127, flat, line))


def _pts(p):
    return [(x * Q, y * Q) for x, y in p]


def _rot(p, a, o):
    a = math.radians(a)
    return [(o[0] + (x - o[0]) * math.cos(a) - (y - o[1]) * math.sin(a), o[1] + (x - o[0]) * math.sin(a) + (y - o[1]) * math.cos(a)) for x, y in p]


def P(c, *p, rot=0, o=(12, 12), **k):
    """polygon"""
    _add(c, lambda d: d.polygon(_pts(_rot(p, rot, o)), fill=255), **k)


def E(c, x, y, rx, ry=None, rot=0, **k):
    """ellipse"""
    ry = rx if ry is None else ry
    P(c, *_rot([(x + rx * math.cos(t * math.pi / 40), y + ry * math.sin(t * math.pi / 40)) for t in range(80)], rot, (x, y)), **k)


def R(c, x0, y0, x1, y1, r=0, rot=0, o=None, **k):
    """rectangle, corners rounded by r"""
    p = []
    for cx, cy, a in [(x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)]:
        p += [(cx + r * math.cos(math.radians(a + t * 15)), cy + r * math.sin(math.radians(a + t * 15))) for t in range(7)]
    P(c, *p, rot=rot, o=o or ((x0 + x1) / 2, (y0 + y1) / 2), **k)


def L(c, w, *p, **k):
    """line with round ends"""
    def f(d):
        d.line(_pts(p), fill=255, width=int(w * Q), joint="curve")
        for x, y in p:
            d.ellipse([(x - w / 2) * Q, (y - w / 2) * Q, (x + w / 2) * Q, (y + w / 2) * Q], fill=255)
    _add(c, f, **k)


def A(c, w, x, y, r, a0, a1, ry=None, **k):
    """arc, degrees clockwise from the right"""
    ry = ry or r
    L(c, w, *[(x + r * math.cos(math.radians(a0 + (a1 - a0) * t / 30)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * t / 30))) for t in range(31)], **k)


def B(c, *p, **k):
    """blob: a smooth closed curve through the points"""
    out, n = [], len(p)
    for i in range(n):
        a, b, d, e = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        for s in range(10):
            t = s / 10
            out.append(tuple(0.5 * (2 * b[j] + (d[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * d[j] - e[j]) * t * t + (3 * b[j] - a[j] - 3 * d[j] + e[j]) * t ** 3) for j in (0, 1)))
    P(c, *out, **k)


def star(c, x, y, r, n=5, inner=0.45, rot=-90, **k):
    P(c, *[(x + (r if i % 2 == 0 else r * inner) * math.cos(math.radians(rot + 180 * i / n)), y + (r if i % 2 == 0 else r * inner) * math.sin(math.radians(rot + 180 * i / n))) for i in range(2 * n)], **k)


def heart(c, x, y, s, rot=0, **k):
    p = []
    for i in range(60):
        t = i * math.pi / 30
        p.append((x + s * 16 * math.sin(t) ** 3 / 16, y - s * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16))
    P(c, *p, rot=rot, o=(x, y), **k)


def coin(x, y, r, c="gold", rim=True):
    E(c, x, y, r)
    if rim:
        A("ink" if c == "ink" else {"gold": "#b87a22", "copper": "#8f4526", "silver": "#7e8aa0"}.get(c, "ink"), r * 0.13, x, y, r * 0.76, 0, 360, flat=True, line=False)


def chip(x, y, r, c):
    """a betting chip seen flat"""
    E(c, x, y, r)
    for i in range(6):
        a = math.radians(i * 60 + 15)
        L("cream", r * 0.32, (x + r * 0.82 * math.cos(a), y + r * 0.82 * math.sin(a)), (x + r * 0.84 * math.cos(a), y + r * 0.84 * math.sin(a)), flat=True, line=False)
    E("cream", x, y, r * 0.42, flat=True, line=False)


def glint(x, y, r=1.6, c="white"):
    star(c, x, y, r, 4, 0.28, flat=True, line=False)


def spade(c, x, y, s, **k):
    heart(c, x, y, s, 180, **k)
    P(c, (x, y + s * 0.2), (x + s * 0.55, y + s * 1.35), (x - s * 0.55, y + s * 1.35), **k)


# ------------------------------------------------------------------ the pictures

def perm():      # Keeper: a padlock
    A("silver", 2.6, 12, 9, 4.6, 180, 360, ry=5.4)
    L("silver", 2.6, (7.4, 9), (7.4, 12)); L("silver", 2.6, (16.6, 9), (16.6, 12))
    R("gold", 4.5, 10.8, 19.5, 21.5, 2)
    E("ink", 12, 15, 1.9, flat=True, line=False); P("ink", (11.1, 15), (12.9, 15), (13.6, 19), (10.4, 19), flat=True, line=False)

def magnet():
    A("red", 5.4, 12, 13, 6.2, 0, 180, ry=6)
    R("red", 3.1, 7, 8.5, 13.2); R("red", 15.5, 7, 20.9, 13.2)
    R("silver", 3.1, 3.4, 8.5, 7.6); R("silver", 15.5, 3.4, 20.9, 7.6)
    P("yellow", (13.2, 2), (10.3, 7.2), (12, 7.2), (10.8, 11.6), (14, 5.8), (12.3, 5.8), flat=True)

def compounding():      # stacks that grow, and an arrow
    for i, (x, h) in enumerate([(5, 1), (11.5, 2), (18, 3)]):
        for j in range(h):
            E("gold", x, 20 - j * 3, 3.3, 1.9)
            E("yellow", x, 19.2 - j * 3, 3.1, 1.5, line=False)
    L("lime", 2.4, (3, 13), (8, 8.5), (10.5, 10), (15, 5))
    P("lime", (18.5, 1.8), (17.4, 8), (12.4, 3.2))

def croupier():      # the rake, pulling in chips
    chip(6.5, 9, 4.2, "red"); chip(12.5, 5.6, 3.6, "blue")
    L("tan", 2, (21, 3), (11.5, 15.5))
    P("brown", (4.6, 14.2), (17, 20.8), (15.4, 23.2), (3.2, 16.8))

def wildcard_zero():      # a green card: zero, and a star
    R("cream", 5, 2.5, 19, 21.5, 2, rot=-8)
    R("green", 6.6, 4.1, 17.4, 19.9, 1.2, rot=-8, line=False)
    E("cream", 12, 12, 4.2, 5.6, rot=-8); E("dgreen", 12, 12, 1.7, 3, rot=-8, flat=True, line=False)
    star("yellow", 18, 5.6, 4.4)

def mint():      # a fresh dollar coin
    coin(12, 12.4, 9.4)
    A("dgreen", 1.9, 12, 9.9, 2.7, -20, -270, flat=True, line=False); A("dgreen", 1.9, 12, 15, 2.7, -90, 160, flat=True, line=False)
    L("dgreen", 1.5, (12, 5.6), (12, 19.4), flat=True, line=False)
    glint(18.6, 5, 3.4)

def respin():
    A("cyan", 3, 12, 12, 8, -30, 235)
    P("cyan", (3.2, 1.6), (11.2, 3.6), (5, 9.8))
    E("white", 12, 12, 4)

def ledger():
    R("dbrown", 3.6, 2.6, 18.6, 21.6, 1.5)
    R("cream", 6.4, 4, 18.6, 19.8, 0.6, line=False)
    R("brown", 3.6, 2.6, 6.8, 21.6, 1, line=False)
    for y, w in [(7.2, 16.4), (10.4, 15), (13.6, 16.4)]:
        L("dgrey", 1.1, (8.8, y), (w, y), flat=True, line=False)
    P("yellow", (20.2, 7.6), (22.8, 9.4), (14.6, 20.2), (12.2, 18.4)); P("tan", (12.2, 18.4), (14.6, 20.2), (11.4, 21.8), line=False)
    P("red", (21.6, 5.6), (24, 7.4), (22.8, 9.4), (20.2, 7.6), line=False)

def collector():      # a net, with a coin in it
    L("brown", 2.2, (12, 13), (4, 21.6))
    B("sky", (8.6, 6), (12.6, 3), (19, 6.4), (22, 13.4), (20.6, 19), (15.6, 17.6), (10, 12.8))
    for a in range(3):
        L("white", 0.6, (10.4 + a * 2.4, 5 + a * 1.4), (15 + a * 2.4, 15.4 + a * 0.8), flat=True, line=False)
        L("white", 0.6, (11 + a * 3, 12.4 + a * 1.4), (16.6 + a * 1.8, 5.8 + a * 3.6), flat=True, line=False)
    coin(17, 13.4, 3.2)
    L("red", 2, *_rot([(10.8 + 3 * math.cos(t / 5 * math.pi), 8.4 + 6.4 * math.sin(t / 5 * math.pi)) for t in range(11)], 42, (10.8, 8.4)))

def bridge():
    P("blue", (1.5, 18.6), (22.5, 18.6), (20, 22), (4, 22))
    L("silver", 1.1, (1.6, 12.6), (6.4, 4.8)); L("silver", 1.1, (22.4, 12.6), (17.6, 4.8))
    A("silver", 1.1, 12, 4.6, 5.6, 0, 180, ry=7)
    for x in (9, 12, 15):
        L("silver", 0.8, (x, 11), (x, 14), line=False)
    R("red", 4.8, 3, 8, 20); R("red", 16, 3, 19.2, 20)
    R("orange", 1, 13, 23, 16)

def mirror():      # a hand mirror
    R("gold", 10.4, 15, 13.6, 23.4, 1.5); E("yellow", 12, 16.8, 1.7)
    E("gold", 12, 8.8, 7.6, 8.4); E("sky", 12, 8.8, 5.6, 6.4)
    P("white", (8, 10.6), (13, 3.6), (15, 4.8), (9, 13), flat=True, line=False); L("white", 0.9, (11.6, 13.4), (16, 7.4), flat=True, line=False)
    E("red", 12, 1.6, 1.3)

def porch_light():
    A("dgrey", 1.8, 12, 4.4, 2.6, 180, 360)
    P("yellow", (7, 8), (17, 8), (15.4, 17.4), (8.6, 17.4))
    E("white", 12, 13, 2, 3, flat=True, line=False)
    P("dgrey", (12, 3.4), (18.8, 8.8), (5.2, 8.8)); R("dgrey", 7, 17, 17, 20, 0.8); R("dgrey", 10, 20, 14, 22, 0.6)
    L("dgrey", 1, (9.6, 9), (10, 17), flat=True); L("dgrey", 1, (14.4, 9), (14, 17), flat=True)
    for x, y, u, v in [(1.4, 9.6, 3.6, 10.6), (22.6, 9.6, 20.4, 10.6), (2, 16.4, 4.4, 15.4), (22, 16.4, 19.6, 15.4)]:
        L("yellow", 1.3, (x, y), (u, v), flat=True)

def black_cat():
    P("black", (3.2, 2), (10.4, 6.4), (4, 12)); P("black", (20.8, 2), (13.6, 6.4), (20, 12))
    P("dpink", (4.9, 5), (8.2, 7), (5.2, 9.6), flat=True, line=False); P("dpink", (19.1, 5), (15.8, 7), (18.8, 9.6), flat=True, line=False)
    B("black", (12, 5.4), (18.6, 7), (21.6, 13), (18.4, 19), (12, 21), (5.6, 19), (2.4, 13), (5.4, 7))
    for x in (7.6, 16.4):
        E("yellow", x, 12.4, 2.7, 2.5); E("ink", x, 12.4, 0.8, 2.1, flat=True, line=False)
    P("pink", (10.6, 15.4), (13.4, 15.4), (12, 17), flat=True, line=False)
    for s in (-1, 1):
        L("silver", 0.7, (12 + s * 5, 16), (12 + s * 10.4, 15), flat=True, line=False); L("silver", 0.7, (12 + s * 5, 17.4), (12 + s * 9.8, 18.6), flat=True, line=False)

def penny():      # a copper coin with a clover stamped on it
    coin(12, 12, 9.6, "copper")
    for i in range(4):
        a = math.radians(45 + 90 * i)
        heart("#8a3f22", 12 + 2.9 * math.cos(a), 11.6 + 2.9 * math.sin(a), 2.5, 135 + 90 * i, flat=True, line=False)
    L("#8a3f22", 1.1, (12, 12), (13.6, 18), flat=True, line=False)

def snowball():
    E("white", 13.4, 13, 8.4)
    B("sky", (20.4, 10), (21, 15), (17, 20.4), (11.4, 21), (8, 18.6), (13, 18.4), (18, 15.6), flat=True, line=False)
    for x, y, r in [(10.4, 9.4, 1.1), (15.4, 11.4, 0.9), (11.4, 14.6, 0.9)]:
        E("sky", x, y, r, flat=True, line=False)
    L("cyan", 1.5, (1.8, 5.8), (6.2, 7.6), flat=True); L("cyan", 1.5, (1, 11), (3.8, 11.8), flat=True); L("cyan", 1.5, (7, 1.8), (9.4, 4), flat=True)

def street_light():
    P("yellow", (12.6, 8.6), (19.6, 8.6), (22.4, 20.6), (9.4, 20.6), flat=True, line=False); P("cream", (14.6, 8.6), (17.6, 8.6), (19.4, 20.6), (12.6, 20.6), flat=True, line=False)
    L("dgrey", 2, (5.4, 21), (5.4, 6)); A("dgrey", 2, 10, 6.6, 4.6, 180, 290, ry=4)
    P("grey", (11, 4), (20, 4.6), (20.8, 8.8), (11.4, 8.8)); R("dgrey", 2.6, 19.8, 8.4, 22.4, 0.7)

def red_herring():
    P("dred", (15.4, 12), (22.8, 5.4), (21, 12), (22.8, 18.6))
    P("orange", (8, 8), (12, 3.6), (15, 8.6)); P("orange", (9.4, 16), (12, 20), (14, 15.4))
    B("red", (1.6, 12.6), (6, 7.8), (12, 7), (18.4, 12), (12, 17.2), (6, 17))
    B("pink", (2.6, 13.6), (8, 15), (15, 14), (11, 16.4), (6, 16.2), flat=True, line=False)
    for x in (10.6, 13.6):
        A("dred", 0.9, x - 1, 11.6, 2.4, -60, 60, flat=True, line=False)
    E("white", 5.6, 11, 1.8, line=False); E("ink", 5.3, 11, 0.9, flat=True, line=False)

def jar_glass(fill):
    R("sky", 4.6, 6.6, 19.4, 22, 3.4)
    fill()
    L("white", 1.3, (7, 10), (7, 17.4), flat=True, line=False)

def jar():      # Jackpot Jar: full of gold
    def f():
        B("gold", (6, 13), (9, 11), (12, 12.4), (15.4, 10.8), (18, 13), (18, 19.4), (16, 20.8), (8, 20.8), (6, 19.4))
        for x, y in [(9, 13.6), (14.6, 13.2), (11.6, 16), (16, 17), (8.4, 18), (13, 19)]:
            E("yellow", x, y, 1.9, 1.5)
    jar_glass(f)
    R("red", 5, 2.6, 19, 7, 1)
    L("dred", 0.9, (8, 3.6), (8, 6), flat=True, line=False); L("dred", 0.9, (12, 3.6), (12, 6), flat=True, line=False); L("dred", 0.9, (16, 3.6), (16, 6), flat=True, line=False)

def hedge():      # clipped into a ball, in a pot
    R("brown", 10.8, 13, 13.2, 18)
    E("green", 12, 8.8, 7.6)
    for x, y in [(8.4, 7), (12.6, 4.6), (15.8, 8.4), (10.8, 11), (14.6, 12.6), (7.4, 11.4)]:
        A("lime", 1.2, x, y, 1.4, 180, 330, flat=True, line=False)
    P("copper", (7, 17), (17, 17), (15.6, 22.6), (8.4, 22.6)); R("orange", 6, 15.8, 18, 18.4, 0.6)

def wheel_spoke():
    E("brown", 12, 12, 10.6); E("dbrown", 12, 12, 7.6)
    for i in range(12):
        a = math.radians(i * 30 + 15)
        L("red" if i % 2 else "black", 2, (12 + 9 * math.cos(a), 12 + 9 * math.sin(a)), (12 + 9.2 * math.cos(a), 12 + 9.2 * math.sin(a)), flat=True, line=False)
    for i in range(4):
        a = math.radians(i * 90 + 45)
        L("gold", 1.7, (12, 12), (12 + 6 * math.cos(a), 12 + 6 * math.sin(a))); E("yellow", 12 + 6 * math.cos(a), 12 + 6 * math.sin(a), 1.5)
    E("gold", 12, 12, 2.9); E("white", 15.6, 3.4, 1.7)

def echo():      # a ball, ringing
    E("yellow", 12, 12, 3.3)
    for r, c in [(6.6, "cyan"), (10.2, "blue")]:
        A(c, 2.1, 12, 12, r, -48, 48); A(c, 2.1, 12, 12, r, 132, 228)

def ace():
    R("white", 4.8, 2, 19.2, 22, 2)
    spade("black", 12, 11, 5)
    spade("black", 7.4, 5, 1.1, flat=True, line=False)

def tip_jar():      # Tip Jar: notes sticking out
    R("green", 6.4, 1.6, 12.4, 12, 0.6, rot=-14); R("lime", 11.8, 1.6, 17.6, 12, 0.6, rot=12)
    E("cream", 9, 4.8, 1.3, flat=True, line=False); E("cream", 15.4, 4.8, 1.3, flat=True, line=False)
    R("sky", 5, 8, 19, 22.4, 3); R("silver", 4.2, 7, 19.8, 9.6, 1.2)
    R("cream", 7, 12.4, 17, 17.8, 0.8); heart("red", 12, 15.1, 2, flat=True, line=False)

def green_thumb():      # thumbs up
    R("brown", 1.8, 10.6, 6.4, 21.6, 1)
    B("green", (11, 9.6), (11.2, 4.4), (13, 1.8), (15.8, 3), (15.4, 9.4), (13.6, 14), (9, 13))
    R("green", 6, 9.8, 17, 21.4, 2.6)
    for i, y in enumerate([9.4, 12.5, 15.6, 18.7]):
        R("green", 12, y, 21.6 - i * 0.7, y + 3.5, 1.7)
    B("lime", (15.6, 3.6), (18.4, 0.8), (22, 1.4), (20.8, 4.6), (17.4, 5.4))

def signpost():
    R("dbrown", 10.6, 2, 13.4, 22.6, 0.8)
    P("tan", (5, 4), (18.4, 4), (22, 7), (18.4, 10), (5, 10)); P("brown", (19, 11.6), (5.6, 11.6), (2, 14.6), (5.6, 17.6), (19, 17.6))
    L("dbrown", 1, (8, 7), (16, 7), flat=True, line=False); L("cream", 1, (8, 14.6), (16, 14.6), flat=True, line=False)

def sentinel():      # a knight's helmet
    B("green", (9, 5.6), (11, 1.4), (17, 0.8), (22, 5), (21.6, 11), (18.6, 7.6), (14, 5.4))
    B("silver", (12, 4), (17.4, 6.4), (19.4, 12), (18.4, 20.4), (12, 22.4), (5.6, 20.4), (4.6, 12), (6.6, 6.4))
    P("ink", (5.8, 11), (18.2, 11), (17.8, 13.8), (6.2, 13.8), flat=True, line=False)
    L("lime", 1.3, (8.6, 12.4), (9.6, 12.4), flat=True, line=False); L("lime", 1.3, (14.4, 12.4), (15.4, 12.4), flat=True, line=False)
    R("grey", 11, 4.4, 13, 21.8, 0.6)
    for x in (8.2, 15.8):
        for y in (16.4, 18.6):
            E("ink", x, y, 0.65, flat=True, line=False)

def crown_shape(y=0.0, s=1.0, c="gold"):
    f = lambda px, py: (12 + (px - 12) * s, y + py * s)
    P(c, f(3, 5), f(8, 9.4), f(12, 2.4), f(16, 9.4), f(21, 5), f(19, 16), f(5, 16))
    for px, py in [(3, 4.6), (12, 2.2), (21, 4.6)]:
        E("yellow", *f(px, py), 1.6 * s)

def crown():      # Column Crown: on its column
    crown_shape(1, 0.78)
    E("red", 12, 10.6, 1.4, flat=True); E("cyan", 8, 11, 0.9, flat=True); E("cyan", 16, 11, 0.9, flat=True)
    R("cream", 5.4, 13.8, 18.6, 16.4, 0.7); R("cream", 7.4, 16, 16.6, 23)
    for x in (9.7, 12, 14.3):
        L("tan", 0.9, (x, 17.6), (x, 22.6), flat=True, line=False)

def even_stevens():      # scales, level
    L("gold", 2, (12, 4), (12, 20)); R("gold", 7, 19.4, 17, 22.4, 1); L("gold", 1.9, (3.6, 6.4), (20.4, 6.4)); E("yellow", 12, 4, 2)
    for x, c in [(4.8, "red"), (19.2, "black")]:
        L("silver", 0.7, (x, 6.4), (x - 3.4, 14)); L("silver", 0.7, (x, 6.4), (x + 3.4, 14))
        E(c, x, 12.4, 2.5); P("gold", (x - 4.4, 13.6), (x + 4.4, 13.6), (x + 2.4, 17), (x - 2.4, 17))

def box_office():      # two tickets
    def ticket(c, a, dy):
        R(c, 2.6, 7 + dy, 21.4, 16.6 + dy, 1, rot=a)
    ticket("red", 18, 2.4)
    R("yellow", 2.4, 5.4, 21.6, 15.6, 1, rot=-14)
    for t in (-1, 1):
        x, y = _rot([(12 + t * 9.6, 10.5)], -14, (12, 10.5))[0]
        E("ink", x, y, 1.5, flat=True, line=False)
    star("red", 11.8, 10.6, 3.6, rot=-104, flat=True, line=False)
    for t in (-3, -1, 1, 3):
        x, y = _rot([(17.4, 10.5 + t * 1.1)], -14, (12, 10.5))[0]
        E("#a8701c", x, y, 0.6, flat=True, line=False)

def coin_purse():
    coin(12, 4.8, 3.6)
    B("brown", (12, 8), (18.4, 9.6), (21.6, 15.4), (19, 21), (12, 22.4), (5, 21), (2.4, 15.4), (5.6, 9.6))
    A("gold", 2, 12, 13.6, 7.6, 205, 335, ry=5.4); E("yellow", 10.9, 7.4, 1.5); E("yellow", 13.4, 7.4, 1.5)
    L("dbrown", 0.9, (8, 14), (7.2, 18), flat=True, line=False); L("dbrown", 0.9, (12, 13.4), (12, 18.6), flat=True, line=False); L("dbrown", 0.9, (16, 14), (16.8, 18), flat=True, line=False)

def streak_rider():      # a ball on fire
    B("red", (22.6, 1.4), (20, 8), (20.6, 14), (15, 21), (7, 21.6), (2.6, 16), (4.4, 9), (10, 7), (12, 3), (15, 5.4))
    B("orange", (19, 5.4), (17.6, 10), (17.6, 14.6), (13, 19.8), (7.4, 20), (4.4, 15.6), (6.4, 11), (12, 9.6), (15, 7.6), line=False)
    B("yellow", (15.4, 9.6), (15.2, 14), (12, 18.6), (7.4, 19), (5.6, 15.6), (8, 12.4), line=False)
    E("white", 9.4, 15.4, 3.6)

def odds_maker():      # a bookie's slate
    R("tan", 2.6, 3.4, 21.4, 18.8, 1.2); R("dgreen", 4.6, 5.4, 19.4, 16.8, line=False)
    L("cream", 1.6, (15.4, 7), (8.6, 15.2), flat=True, line=False)
    A("cream", 1.3, 8.4, 8.4, 1.5, 0, 360, flat=True, line=False); A("cream", 1.3, 15.6, 13.8, 1.5, 0, 360, flat=True, line=False)
    L("brown", 1.8, (6, 19), (4.6, 22.6)); L("brown", 1.8, (18, 19), (19.4, 22.6))

def keystone():      # an arch, held by its middle stone
    for i in range(5):
        if i == 2:
            continue
        a, b = math.radians(180 + i * 36 + 1), math.radians(180 + i * 36 + 35)
        c, m = (12, 14), (a + b) / 2
        P("grey" if i % 2 else "silver", *[(c[0] + r * math.cos(t), c[1] + r * math.sin(t)) for r, t in [(5, a), (10, a), (10.4, m), (10, b), (5, b)]])
    R("silver", 2, 14.2, 7, 21.8); R("silver", 17, 14.2, 22, 21.8)
    P("gold", (8, 2.2), (16, 2.2), (13.8, 10), (10.2, 10))

def tall_stack():      # Skyline
    E("yellow", 17.6, 5, 3, flat=True)
    R("purple", 2, 11, 7.6, 22); R("purple", 16.6, 9.6, 22, 22)
    R("navy", 6, 6, 12.4, 22); P("blue", (11.4, 10), (14.4, 5.6), (17.4, 10), (17.4, 22), (11.4, 22)); L("silver", 0.9, (9.2, 6), (9.2, 2))
    for x, y in [(4, 14), (4, 18), (8, 9), (10.6, 12), (8, 15), (8, 18.6), (13.4, 12), (15.6, 15), (13.4, 18), (19.4, 12.6), (19.4, 16.6)]:
        R("yellow", x - 0.75, y - 0.85, x + 0.75, y + 0.85, flat=True, line=False)

def wind_up():      # a clockwork key
    for s in (-1, 1):
        E("gold", 12 + s * 5.4, 7.2, 5.2, 4.8); E("ink", 12 + s * 5.6, 7.2, 2.2, 1.9, flat=True, line=False)
    R("yellow", 9.8, 5, 14.2, 11, 1.2); R("silver", 10.4, 10.6, 13.6, 19)
    star("grey", 12, 18.6, 4.6, 8, 0.72); E("ink", 12, 18.6, 1.4, flat=True, line=False)

def ivory_tower():      # a rook
    P("cream", (8, 9), (16, 9), (17.4, 19), (6.6, 19))
    P("cream", (5.6, 2.4), (8.6, 2.4), (8.6, 4.4), (10.6, 4.4), (10.6, 2.4), (13.4, 2.4), (13.4, 4.4), (15.4, 4.4), (15.4, 2.4), (18.4, 2.4), (18.4, 7.4), (16.4, 9.6), (7.6, 9.6), (5.6, 7.4))
    R("cream", 4.6, 18.6, 19.4, 22.2, 1)
    R("dbrown", 10.7, 11.4, 13.3, 16, 1.3, flat=True, line=False)

def odd_fellow():      # top hat, monocle, moustache
    B("#f2c39a", (6, 11), (18, 11), (18, 17), (15.6, 21), (12, 22.6), (8.4, 21), (6, 17))
    R("black", 6.6, 1.4, 17.4, 10); R("red", 6.6, 7, 17.4, 9.4, line=False); R("black", 2.8, 9.2, 21.2, 11.8, 1.1)
    E("ink", 8.8, 14.4, 0.9, flat=True, line=False)
    E("gold", 15, 14.6, 2.9); E("sky", 15, 14.6, 1.8, line=False); E("ink", 15, 14.6, 0.9, flat=True, line=False); L("gold", 0.8, (17.6, 15.6), (18.6, 20.4), flat=True)
    B("dbrown", (12, 17.4), (15, 17.4), (18, 19.4), (14.6, 20.2), (12, 18.9), (9.4, 20.2), (6, 19.4), (9, 17.4))

def even_keel():
    L("brown", 1.3, (11.6, 2), (11.6, 16))
    P("white", (12.8, 2.6), (20.6, 14), (12.8, 14)); P("red", (10.4, 4.6), (10.4, 14), (4, 14))
    P("brown", (2, 15), (22, 15), (18.6, 20), (5.4, 20))
    B("blue", (1.6, 19), (5, 18), (8.6, 19.4), (12, 18), (15.4, 19.4), (19, 18), (22.4, 19), (19.6, 22.2), (12, 23), (4.4, 22.2))

def die(x, y, r, pips, rot, c="white", d="ink"):
    R(c, x - r, y - r, x + r, y + r, r * 0.28, rot=rot)
    for a, b in pips:
        px, py = _rot([(x + a * r * 0.52, y + b * r * 0.52)], rot, (x, y))[0]
        E(d, px, py, r * 0.2, flat=True, line=False)

def low_roller():      # one and two
    die(15.6, 7.6, 5.6, [(-1, -1), (1, 1)], 16, "red", "white"); die(8, 15.4, 5.9, [(0, 0)], -14)

def penthouse():      # the top floor's lit
    R("dgrey", 6.4, 9, 17.6, 22.4)
    for y in (12.4, 15.6, 18.8):
        for x in (9, 12, 15):
            R("navy", x - 0.9, y - 0.9, x + 0.9, y + 1, flat=True, line=False)
    R("gold", 4.6, 5.6, 19.4, 10.2, 0.5)
    for x in (7.6, 12, 16.4):
        R("cream", x - 1.4, 6.8, x + 1.4, 9, flat=True, line=False)
    L("brown", 0.9, (15.4, 5.6), (15.6, 2.6)); B("green", (15.6, 2.8), (11.8, 2.6), (13.6, 0.8), (15.6, 1.4), (18, 0.6), (19.4, 2.8))
    L("silver", 0.9, (8, 5.6), (8, 1.4)); P("red", (8.2, 1), (11.8, 2.2), (8.2, 3.6), flat=True)

def dozen_watch():      # a pocket watch
    A("gold", 1.4, 12, 3, 2, 0, 360); R("gold", 10.6, 3.6, 13.4, 6.4, 0.5)
    E("gold", 12, 13.6, 8.8); E("cream", 12, 13.6, 6.6)
    for i in range(12):
        a = math.radians(i * 30)
        E("dbrown", 12 + 5.4 * math.cos(a), 13.6 + 5.4 * math.sin(a), 0.7 if i % 3 == 0 else 0.4, flat=True, line=False)
    L("ink", 1.2, (12, 13.6), (12, 9.6), flat=True, line=False); L("red", 1.2, (12, 13.6), (15, 15.2), flat=True, line=False)

def pillar():
    R("cream", 7, 6, 17, 19)
    for x in (9, 12, 15):
        L("tan", 1.1, (x, 7.6), (x, 18), flat=True, line=False)
    R("cream", 4, 2.4, 20, 5, 0.6); E("cream", 6, 6.4, 2.2); E("cream", 18, 6.4, 2.2); E("tan", 6, 6.4, 0.8, flat=True, line=False); E("tan", 18, 6.4, 0.8, flat=True, line=False)
    R("cream", 5.4, 17.8, 18.6, 20, 0.6); R("cream", 3.6, 19.8, 20.4, 22.4, 0.6)

def night_owl():      # The Regular: a pint
    A("sky", 2.3, 17, 14, 4, -90, 90, ry=4.4)
    P("orange", (4.4, 7), (17.2, 7), (16.4, 22), (5.2, 22)); P("yellow", (6.2, 9), (9, 9), (9.2, 20.4), (6.8, 20.4), flat=True, line=False)
    L("gold", 1.2, (11.4, 11), (11.4, 19.6), flat=True, line=False); L("gold", 1.2, (14.4, 11), (14.2, 19.6), flat=True, line=False)
    B("white", (3, 7), (4.4, 3.4), (8, 3.4), (10.4, 1.6), (13.6, 3), (17.4, 3.2), (18.6, 7), (16.6, 9.2), (14.4, 8.6), (13, 11.4), (11, 9), (5, 9.4))

def piggy_bank():
    coin(12.6, 3.6, 3)
    A("dpink", 1.3, 2.9, 11, 1.7, -30, 250)
    for x in (6, 15):
        R("dpink", x, 17, x + 3.4, 22, 0.8)
    E("pink", 11.6, 13, 8.6, 6.8)
    P("dpink", (13.6, 4.6), (18.6, 5), (17.6, 9.4))
    E("pink", 17.4, 12.4, 4.6, 4.4, line=False)
    E("dpink", 21, 13.4, 2.1, 2.7); E("dred", 20.5, 13.4, 0.5, 0.9, flat=True, line=False); E("dred", 21.9, 13.4, 0.5, 0.9, flat=True, line=False)
    E("ink", 17.4, 10.8, 1, flat=True, line=False)
    L("dred", 1.4, (9.4, 7.5), (13.4, 7.3), flat=True, line=False)

def clover():
    L("dgreen", 1.9, (12, 11), (13, 17), (16.4, 22.4))
    for i in range(4):
        a = math.radians(45 + 90 * i)
        heart("green", 12 + 5 * math.cos(a), 10.4 + 5 * math.sin(a), 4.9, 135 + 90 * i)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        L("lime", 1, (12 + 1.6 * math.cos(a), 10.4 + 1.6 * math.sin(a)), (12 + 5.8 * math.cos(a), 10.4 + 5.8 * math.sin(a)), flat=True, line=False)

def doorbell():      # Next Door
    R("cream", 4.6, 1.6, 19.4, 22.4, 0.6); R("red", 6.8, 3.6, 17.2, 22.4, line=True)
    R("dred", 8.4, 5.2, 11.2, 11.4, flat=True, line=False); R("dred", 12.8, 5.2, 15.6, 11.4, flat=True, line=False); R("dred", 8.4, 14, 15.6, 20.4, flat=True, line=False)
    E("yellow", 15.4, 12.8, 1.1, line=False); R("brown", 3, 21, 21, 23, 0.5)

def prime_time():      # a television
    L("silver", 1.2, (12, 7), (7, 1.6)); L("silver", 1.2, (12, 7), (17, 1.6)); E("red", 7, 1.8, 1.2); E("red", 17, 1.8, 1.2)
    L("dbrown", 1.8, (6.4, 19), (5, 22.4)); L("dbrown", 1.8, (17.6, 19), (19, 22.4))
    R("brown", 1.8, 6.4, 22.2, 20, 2); R("cyan", 3.8, 8.4, 16.4, 18, 2)
    P("white", (5.6, 14), (10, 9.6), (12, 9.6), (5.6, 16), flat=True, line=False)
    E("yellow", 19.3, 10.4, 1.3); E("yellow", 19.3, 14, 1.3)

def square_deal():      # signed, sealed, square
    R("cream", 2.8, 2.8, 21.2, 21.2, 1.4); R("blue", 5, 5, 19, 19, 0.6)
    L("white", 3, (7.8, 12.2), (10.9, 15.4), (16.6, 8.4))

def teen_idol():      # a microphone
    P("dgrey", (10.4, 11.4), (13.6, 14.4), (6, 23), (2.8, 20.2)); L("pink", 1.3, (9.4, 16.4), (8, 18), flat=True, line=False)
    P("gold", (10, 9.4), (15.4, 14.6), (13.4, 16.4), (8.2, 11.4))
    E("silver", 15.4, 8.4, 6.2)
    for t in (-2.6, 0, 2.6):
        L("dgrey", 0.6, (12 + t * 0.7 + 0.6, 6 + t * 0.7 + 1), (17 + t * 0.7, 11 + t * 0.7), flat=True, line=False); L("dgrey", 0.6, (18.6 + t * 0.7, 5.4 + t * 0.7), (12.8 + t * 0.7, 11.2 + t * 0.7), flat=True, line=False)
    star("yellow", 5.4, 6.6, 3.8)

def fibonacci():      # a nautilus shell
    p = []
    for i in range(80):
        a, r = i / 79 * 4.1 * math.pi, 0.7 * math.exp(i / 79 * 2.75)
        p.append((13.4 + r * math.cos(a + 2.4), 12.4 + r * math.sin(a + 2.4)))
    B("cream", *p[42:76:4], (12.8, 12))
    E("cream", 13, 12.2, 6)
    L("purple", 1.5, *p[8:72], flat=True, line=False)
    for i in range(44, 78, 5):
        x, y = p[i]; j = p[max(0, i - 39)]
        L("violet", 0.9, (x * 0.94 + j[0] * 0.06, y * 0.94 + j[1] * 0.06), (j[0], j[1]), flat=True, line=False)
    L("cream", 1.4, *p[40:80])

def digit5(c, x, y, s, w):
    L(c, w, (x + 2 * s, y - 3 * s), (x - 1.6 * s, y - 3 * s), (x - 1.9 * s, y - 0.3 * s), flat=True, line=False); A(c, w, x - 0.1 * s, y + 1.2 * s, 2.2 * s, -140, 130, flat=True, line=False)

def nickel():      # a nickel and a dime
    coin(17.2, 7, 5.2, "silver"); L("dgrey", 1, (15.6, 5), (15.6, 9), flat=True, line=False); A("dgrey", 0.9, 18.4, 7, 1.2, 0, 360, ry=2, flat=True, line=False)
    coin(9.2, 14, 7.8, "silver"); digit5("dgrey", 9.2, 14, 1.2, 1.7)

def seventh_heaven():      # a seven with wings and a halo
    for s in (-1, 1):
        f = lambda x, y: (12 + s * x, y)
        B("white", f(2, 12), f(5, 7), f(10.4, 5.4), f(11, 9), f(10, 12.4), f(8, 15), f(5, 16.4), f(2, 16))
        L("sky", 0.9, f(4.6, 12.4), f(9.8, 9.6), flat=True, line=False); L("sky", 0.9, f(4.4, 14.6), f(8.4, 13), flat=True, line=False)
    P("red", (6.6, 6.6), (17.4, 6.6), (17.4, 9.8), (12.8, 22), (8.6, 22), (12.8, 10.4), (6.6, 10.4))
    A("yellow", 1.5, 12, 3, 4.6, 0, 360, ry=1.5)

def last_digit():      # number one, up
    R("cream", 6, 19, 18, 22.8, 0.6)
    R("blue", 8.6, 1.4, 13.2, 14, 2.2); R("blue", 5.4, 10.4, 18.6, 20, 2.6)
    for i in range(3):
        R("blue", 12.4 + i * 2.4 - 0.4, 9.6 + i * 0.5, 15 + i * 2.4, 15.4, 1.3)
    B("blue", (3, 11), (5.4, 11.2), (10.4, 15), (11.6, 17.4), (8, 18), (4, 15))
    L("white", 1, (10, 4.6), (11, 3.8), (11, 8), flat=True, line=False)

def far_side():      # a ringed planet
    A("gold", 1.9, 12, 12, 10.6, 180, 360, ry=3.4)
    E("red", 12, 12, 7); B("orange", (5.6, 9), (12, 10.2), (18.2, 9), (18.8, 11), (12, 12.4), (5.2, 11), flat=True, line=False); B("dred", (6.4, 15.6), (12, 16.4), (17.8, 15.2), (16, 17.4), (12, 18), (8, 17.4), flat=True, line=False)
    A("yellow", 1.9, 12, 12, 10.6, 0, 180, ry=3.4)

def seedling():
    L("dgreen", 2, (12, 18.6), (12, 10))
    B("green", (12, 11.4), (9.6, 5.6), (4, 3.6), (1.8, 4.4), (3, 9), (7, 12)); B("lime", (12, 10), (14, 4.6), (19, 2), (22.2, 2.4), (21.4, 7.4), (17, 10.4))
    L("dgreen", 0.8, (11, 10.6), (5, 6), flat=True, line=False); L("green", 0.9, (13, 9), (19.4, 4.4), flat=True, line=False)
    B("brown", (3, 21), (6, 18), (12, 16.8), (18, 18), (21, 21), (12, 22.6))
    E("tan", 8, 20, 0.8, 0.6, flat=True, line=False); E("tan", 15, 19.4, 0.8, 0.6, flat=True, line=False)

def golden_goose():
    B("gold", (3, 14), (7.4, 12), (11, 13.6), (14.4, 12), (17.6, 14.4), (16, 20), (9, 21), (5, 18.6))
    L("gold", 3.6, (14.6, 15), (16.2, 10), (15.6, 6)); E("gold", 16.2, 5, 3.3)
    L("gold", 2.6, (14.8, 14.6), (16.2, 10), (15.8, 6), line=False)
    P("orange", (18.8, 3.6), (23, 5.8), (18.6, 7)); E("ink", 17, 4.4, 0.8, flat=True, line=False)
    B("yellow", (5, 14.6), (10, 14), (13.4, 16), (10, 19), (6.6, 18))
    L("orange", 1.5, (9.4, 20.6), (9.4, 22.8), (11.4, 22.8)); L("orange", 1.5, (13, 20.4), (13, 22.8), (15, 22.8))

def heart_of_gold():
    heart("gold", 12, 11.4, 10); heart("yellow", 11.4, 10.6, 6.6, line=False)
    B("white", (5.6, 7.4), (8, 5.4), (9, 6.6), (6.8, 9.6), flat=True, line=False)

def spare_key():      # Zero Stash: the key's bow is a zero
    A("teal", 3.1, 7.6, 7.8, 4.2, 0, 360, ry=5.2)
    L("gold", 2.8, (10.6, 12), (20.4, 20.6)); L("gold", 2.4, (16.4, 17), (19.4, 13.6)); L("gold", 2.4, (19.4, 19.8), (22, 16.8))

def note(c, x, y, s=1.0):
    L(c, 1.5 * s, (x + 1.7 * s, y), (x + 1.7 * s, y - 8 * s)); E(c, x, y, 2.4 * s, 1.8 * s, -20)

def conductor():      # the baton, and the music
    L("violet", 1.8, (7.6, 5.6), (15, 3.8)); L("violet", 1.4, (7.6, 13), (7.6, 5.4)); L("violet", 1.4, (15, 11), (15, 3.8))
    E("violet", 5.8, 13.2, 2.6, 2, -20); E("violet", 13.2, 11.2, 2.6, 2, -20)
    L("white", 1.5, (21.6, 6.4), (10, 19)); B("orange", (10.8, 16.6), (12.2, 18.2), (8.6, 22.4), (5, 22.8), (5.8, 19.4))

def relay():      # a mast, passing it on
    L("silver", 1.7, (12, 8), (6.6, 22)); L("silver", 1.7, (12, 8), (17.4, 22)); L("silver", 1.2, (9.6, 14.4), (15.6, 18.4)); L("silver", 1.2, (14.4, 14.4), (8.4, 18.4))
    for r, c in [(5, "cyan"), (8.8, "blue")]:
        A(c, 1.9, 12, 7, r, -42, 42); A(c, 1.9, 12, 7, r, 138, 222)
    E("red", 12, 7, 2.3)

def fuse():      # Cheerleader: a megaphone
    P("dgrey", (8.4, 14.6), (12, 15.6), (11.6, 21.6), (8.2, 20.8))
    P("pink", (5.6, 9), (17, 3), (17, 19.6), (5.6, 14.6)); P("white", (9, 7.2), (11.4, 6), (11.4, 17.2), (9, 16.2), flat=True, line=False)
    R("dpink", 2.4, 8.4, 6.4, 15.2, 1.2); E("dpink", 17, 11.3, 2.6, 8.6); E("dred", 17.2, 11.3, 1.3, 6, flat=True, line=False)
    for y, v in [(4.6, 2.6), (11.3, 11.3), (18, 20)]:
        L("yellow", 1.4, (20.8, y), (23, v), flat=True)

def spotlight():
    P("yellow", (9, 9.4), (15, 6.4), (23, 19), (10.4, 22.6), flat=True, line=False); P("cream", (11, 9), (13.4, 7.8), (19.4, 20), (14.2, 21.6), flat=True, line=False)
    L("dgrey", 1.6, (2, 3), (8, 7))
    P("dgrey", (3.6, 5.6), (9.6, 1.4), (15.6, 6.2), (8.8, 11.6)); E("white", 12.3, 9, 4.2, 1.7, -38)

def crescendo():      # it builds
    for i, (h, c) in enumerate([(4, "blue"), (8, "purple"), (12.6, "violet"), (17.6, "pink")]):
        R(c, 2.6 + i * 4.8, 21 - h, 6.8 + i * 4.8, 21.4, 0.8)
    L("yellow", 1.8, (2.8, 12.6), (12, 4)); P("yellow", (14, 1.8), (13.4, 7.2), (8.8, 2.4))

def block_party():      # a party popper
    P("purple", (8, 9), (15.4, 16.2), (2.2, 22.2)); P("yellow", (6.2, 13), (11.6, 18.2), (9, 19.4), (4.8, 15.8), flat=True, line=False); E("violet", 11.7, 12.6, 5.2, 2, 45)
    L("red", 1.5, (13, 10), (13.6, 6.4), (12, 3.6), (13, 1.4)); L("cyan", 1.5, (15, 12.6), (18.4, 12), (20, 14), (23, 13.4))
    for x, y, c in [(17.6, 3.8, "yellow"), (21.4, 8, "pink"), (17, 8, "lime"), (8, 4.4, "cyan"), (19.6, 18.4, "orange"), (22, 3.6, "red")]:
        R(c, x - 1.1, y - 1.1, x + 1.1, y + 1.1, 0.2, rot=x * 20)

def true_colours():      # a painter's palette
    B("tan", (3, 10), (7, 4.4), (14, 3), (20.6, 6.4), (22, 12), (18.6, 15), (15, 15), (14.6, 18.6), (11.4, 21.2), (5.6, 18.6))
    E("ink", 11.6, 17.2, 1.5, flat=True, line=False)
    for x, y, c in [(6.6, 13.6, "red"), (8, 8.6, "yellow"), (13, 6.6, "green"), (18, 9.4, "blue")]:
        E(c, x, y, 2.1)

def amplifier():
    A("dgrey", 1.5, 12, 4, 3.4, 180, 360, ry=2.4)
    R("dbrown", 2.8, 3.6, 21.2, 21.6, 1.6); R("gold", 4.6, 5.4, 19.4, 8.6, 0.4)
    for x, c in [(7, "red"), (10.4, "ink"), (13.8, "ink"), (17, "ink")]:
        E(c, x, 7, 0.95, flat=True, line=False)
    R("grey", 4.6, 10, 19.4, 20, 0.6, line=False); E("dgrey", 12, 15, 4.5); E("black", 12, 15, 3, line=False); E("silver", 12, 15, 1.2, line=False)

def compound():      # Nest Egg
    E("sky", 8, 11, 3.8, 5, -12); E("sky", 16.4, 11, 3.8, 5, 12); E("cream", 12, 10, 4.4, 6)
    for x, y in [(10.4, 7.6), (13.4, 9.6), (11, 11.4)]:
        E("tan", x, y, 0.7, flat=True, line=False)
    B("brown", (1.6, 13), (6, 14.6), (12, 15), (18, 14.6), (22.4, 13), (19.4, 20), (12, 22.4), (4.6, 20))
    for p in [((3.6, 15.4), (11, 18.4)), ((8, 16.4), (16.4, 20)), ((13, 16.4), (20.4, 15.4)), ((6, 19), (13, 21)), ((15, 18.4), (19.6, 18))]:
        L("tan", 0.95, *p, flat=True, line=False)

def landslide():      # rocks coming down
    P("dgrey", (1.6, 3), (7, 5.6), (11.6, 12), (17, 16), (22.4, 21.6), (1.6, 21.6)); P("white", (1.6, 3), (7, 5.6), (9, 8.4), (6, 8), (4.4, 10), (1.6, 8.6), line=False)
    B("grey", (12, 4), (16, 3), (18, 6.4), (15.6, 9.6), (11.6, 8.4)); B("silver", (18.4, 10), (21.4, 10), (22.6, 13), (20, 15.4), (17.2, 13.4)); B("silver", (9.4, 1), (11, 1.6), (10.4, 3.4), (8.4, 2.8))
    L("sky", 1, (12.6, 1.4), (14, 2.2), flat=True); L("sky", 1, (18.6, 6.6), (19.6, 8.2), flat=True)

def jackpot_bell():
    E("orange", 12, 20.4, 2.5)
    B("gold", (12, 3.4), (16.8, 6), (18, 12), (20.6, 18), (12, 19.4), (3.4, 18), (6, 12), (7.2, 6)); R("yellow", 2.6, 16.4, 21.4, 19.6, 1.5); E("yellow", 12, 3, 1.9)
    L("white", 1.3, (8.8, 8.4), (7.8, 13), flat=True, line=False)
    A("cream", 1.2, 12, 11, 10.6, -52, -22, flat=True); A("cream", 1.2, 12, 11, 10.6, 202, 232, flat=True)

def war_chest():
    B("brown", (3, 9), (4, 3.6), (12, 2), (20, 3.6), (21, 9))
    E("gold", 12, 10.4, 8.2, 3.8)
    for x, y in [(7, 9), (11, 7.8), (15, 8.4), (17.4, 10)]:
        E("yellow", x, y, 1.9, 1.5)
    E("red", 12.8, 9.4, 1.4, line=True)
    R("brown", 2.4, 11.4, 21.6, 21.6, 0.8); R("gold", 4.6, 11.4, 7, 21.6, line=False); R("gold", 17, 11.4, 19.4, 21.6, line=False)
    R("yellow", 9.8, 11.4, 14.2, 16.8, 0.8); E("ink", 12, 14, 0.9, flat=True, line=False)

def fractal():
    def t(x, y, s, c):
        P(c, (x, y), (x + s / 2, y + s * 0.866), (x - s / 2, y + s * 0.866))
    s = 7.1
    for i, (x, y) in enumerate([(12, 2), (12 - s / 2, 2 + s * 0.9), (12 + s / 2, 2 + s * 0.9), (12 - s, 2 + s * 1.8), (12, 2 + s * 1.8), (12 + s, 2 + s * 1.8)]):
        t(x, y, s, ["pink", "violet", "violet", "purple", "blue", "purple"][i])
        P("ink", (x - s / 4, y + s * 0.433), (x + s / 4, y + s * 0.433), (x, y + s * 0.866), flat=True, line=False)

def hinge():
    R("silver", 2, 3.6, 10, 20.4, 1); R("silver", 14, 3.6, 22, 20.4, 1)
    for x in (5.4, 18.6):
        for y in (6.8, 12, 17.2):
            E("dgrey", x, y, 1.25, flat=True, line=False)
    for i in range(4):
        R("gold", 9.4, 2.4 + i * 4.8, 14.6, 7 + i * 4.8, 1)

def street_sign():
    R("silver", 10.9, 2, 13.1, 23, 0.6)
    R("green", 2, 3.6, 21, 9.6, 0.9, rot=-5); R("blue", 3.4, 11, 22, 16.8, 0.9, rot=5)
    L("white", 1.3, (5.4, 7.2), (17.4, 6.2), flat=True, line=False); L("white", 1.3, (6.6, 13.4), (18.6, 14.4), flat=True, line=False)

def corner_post():      # a fence, turning the corner
    for y in (9, 15):
        P("tan", (11, y), (1.6, y - 3.4), (1.6, y - 0.6), (11, y + 2.8)); P("brown", (13, y), (22.4, y - 3.4), (22.4, y - 0.6), (13, y + 2.8))
    R("tan", 9, 5, 15, 22.4, 0.4); P("red", (8, 5.8), (12, 1.4), (16, 5.8))
    L("green", 1.5, (6, 22), (7.4, 19.6)); L("green", 1.5, (18, 22), (16.8, 19.6))

def six_shooter():      # the cylinder, loaded
    star("grey", 12, 12, 10.8, 6, 0.9, rot=0); E("silver", 12, 12, 9.4)
    for i in range(6):
        a = math.radians(i * 60 - 90)
        x, y = 12 + 6 * math.cos(a), 12 + 6 * math.sin(a)
        E("ink", x, y, 2.5, flat=True, line=False); E("gold", x, y, 1.9, line=False); E("orange", x, y, 0.75, flat=True, line=False)
    E("dgrey", 12, 12, 2.2)

def tower():      # Tall Stack
    for i, (c, dx) in enumerate([("blue", 0), ("red", 0.8), ("green", -0.6), ("purple", 0.4), ("red", -0.5), ("blue", 0.5)]):
        y = 20 - i * 3.1
        E(c, 12 + dx, y, 7, 2.9)
        for t in (-4.2, 0, 4.2):
            R("cream", 12 + dx + t - 0.9, y + 1.1 - abs(t) * 0.18, 12 + dx + t + 0.9, y + 2.7 - abs(t) * 0.18, flat=True, line=False)
    E("cream", 12.5, 4.1, 3.8, 1.2, flat=True, line=False)

def block_captain():      # a captain's cap
    B("white", (3, 10), (3.6, 5.4), (12, 2.6), (20.4, 5.4), (21, 10), (17, 13), (7, 13))
    B("navy", (4.6, 11), (12, 10), (19.4, 11), (19, 16), (12, 15.4), (5, 16)); L("gold", 1.5, (5.2, 15), (12, 14.2), (18.8, 15))
    B("black", (3.6, 16), (12, 14.8), (20.4, 16), (18.6, 20), (12, 21.4), (5.4, 20))
    star("yellow", 12, 9, 3.4)

def house(body, roof, door="dbrown"):
    R("dgrey", 15.6, 3.4, 18.4, 9)
    P(body, (4.4, 10.6), (19.6, 10.6), (19.6, 21.6), (4.4, 21.6)); P(roof, (12, 2), (22.8, 12), (1.2, 12))

def landlord():      # a house, and its key
    house("cream", "green")
    R("brown", 6.4, 14.4, 10.4, 21.6, 0.4); R("cyan", 12.4, 14, 16.4, 17.6)
    A("gold", 1.7, 16, 17.4, 2, 0, 360); L("gold", 1.7, (17.4, 19), (21.6, 22.4)); L("gold", 1.4, (20, 21), (21.4, 19.4))

def packed_house():      # a full house, fanned
    for i, a in enumerate([-44, -22, 0, 22, 44]):
        R("white", 8.2, 2.6, 15.8, 14.8, 1, rot=a, o=(12, 21))
        x, y = _rot([(10.4, 5.4)], a, (12, 21))[0]
        c = "red" if i < 3 else "black"
        heart(c, x, y, 1.7, a, flat=True, line=False) if i < 3 else spade(c, x, y, 1.6, flat=True, line=False)
    heart("red", 12.6, 10.6, 2.3, flat=True, line=False)
    P("dred", (7, 17), (17, 17), (15.4, 22), (8.6, 22))

def kingmaker():      # the king himself
    L("gold", 1.9, (12, 0.9), (12, 6)); L("gold", 1.9, (9.4, 3), (14.6, 3))
    B("gold", (12, 5.4), (15.6, 6), (18.6, 8), (16.4, 12.6), (12, 13.4), (7.6, 12.6), (5.4, 8), (8.4, 6))
    P("gold", (9, 12), (15, 12), (16.8, 19), (7.2, 19)); R("yellow", 7.4, 11.6, 16.6, 13.8, 1); R("yellow", 5, 18.4, 19, 22.4, 1.2)
    E("red", 12, 9, 1.6, flat=True)

def deep_pockets():      # a jeans pocket, stuffed
    R("green", 5.6, 1.8, 13, 12, 0.5, rot=-10); R("lime", 10.6, 1.4, 18, 12, 0.5, rot=9); E("cream", 9, 4.6, 1.3, flat=True, line=False); E("cream", 14.8, 4.4, 1.3, flat=True, line=False)
    P("blue", (3, 8), (21, 8), (20.4, 18.4), (12, 22.8), (3.6, 18.4)); P("navy", (3, 8), (21, 8), (20.9, 10.6), (3.1, 10.6), line=False)
    L("gold", 0.8, (5, 12.4), (5.4, 17.4), (12, 20.8), (18.6, 17.4), (19, 12.4), flat=True, line=False)
    E("copper", 4.8, 9.4, 1, flat=True, line=False); E("copper", 19.2, 9.4, 1, flat=True, line=False)

def chip_leader():      # a trophy
    A("gold", 1.7, 5.8, 7.4, 3.2, 60, 290); A("gold", 1.7, 18.2, 7.4, 3.2, -110, 120)
    B("gold", (5.8, 2.6), (12, 2.2), (18.2, 2.6), (17.6, 9.6), (12, 14.6), (6.4, 9.6)); R("gold", 10.6, 13, 13.4, 18.4); R("dbrown", 6.6, 17.8, 17.4, 22.4, 0.8)
    chip(12, 7.6, 3.6, "red")

def whale():
    A("cyan", 1.6, 5.4, 3.8, 2.3, 180, 360); A("cyan", 1.6, 10, 3.8, 2.3, 180, 360); L("cyan", 1.6, (7.7, 4), (7.7, 7))
    B("blue", (17, 11), (19, 7.6), (17, 4), (20, 4.6), (21.2, 6.4), (23, 4.2), (23.6, 7.6), (21.6, 10), (21, 15), (17, 17)) 
    B("blue", (1.6, 14), (3, 9.6), (8, 7.4), (13.6, 9), (17, 12.4), (21, 11), (20.6, 16.4), (16, 20.4), (8, 20.8), (3, 18.6))
    B("cream", (2, 16), (8, 17), (14, 16.4), (17.6, 17.6), (14, 20.4), (8, 20.8), (3.2, 18.6), line=False)
    for x in (6, 8.6, 11.2):
        L("tan", 0.6, (x, 17.6), (x + 0.4, 20), flat=True, line=False)
    E("white", 5.4, 13, 1.4, flat=True, line=False); E("ink", 5.2, 13.1, 0.8, flat=True, line=False); B("navy", (9.6, 15.4), (13, 15.6), (13.4, 19), (10.6, 18))

def full_felt():      # the layout, covered
    R("brown", 1.8, 3.6, 22.2, 20.4, 1.6); R("green", 3.6, 5.4, 20.4, 18.6, 0.6)
    for x in (9.2, 14.8):
        L("cream", 0.7, (x, 5.6), (x, 18.4), flat=True, line=False)
    L("cream", 0.7, (3.8, 12), (20.2, 12), flat=True, line=False)
    for i, c in enumerate(["red", "blue", "yellow", "purple", "yellow", "red"]):
        x, y = [6.4, 12, 17.6][i % 3], [8.7, 15.3][i // 3]
        E(c, x, y, 2.2); E("cream", x, y, 0.8, flat=True, line=False)

def gallery():      # a framed picture
    L("silver", 0.9, (5, 5), (12, 1), (19, 5)); R("gold", 1.8, 4.4, 22.2, 21, 0.8); R("sky", 4.4, 7, 19.6, 18.4)
    E("yellow", 15.8, 10, 1.9, flat=True, line=False); P("purple", (4.4, 15), (9, 9), (14.6, 18.4), (4.4, 18.4), line=False); P("green", (9, 18.4), (15, 13), (19.6, 16.4), (19.6, 18.4), line=False)

def shopaholic():      # bags
    A("cream", 1.3, 16, 8, 2.8, 180, 360, ry=3.6); P("cyan", (10.8, 8), (21.6, 8), (22.4, 20.4), (10.8, 20.4))
    A("cream", 1.4, 8.4, 9.8, 3.2, 180, 360, ry=4.4); P("pink", (2.4, 10), (14.4, 10), (15.2, 22.4), (1.6, 22.4)); heart("red", 8.4, 15.8, 3.1, flat=True, line=False)

def lightning_rod():
    P("yellow", (14.6, 0.8), (4.4, 13.4), (10.6, 13.4), (7.4, 23.2), (19.6, 9.4), (13.2, 9.4), (18, 0.8))
    P("white", (14.8, 2.4), (8, 11), (10, 11), (15.8, 2.4), flat=True, line=False)

def gravity_well():      # a black hole
    A("purple", 3, 12, 12, 9.4, 180, 360, ry=9); E("violet", 12, 12, 7.2); E("ink", 12, 12, 5.4, flat=True, line=False)
    L("orange", 3, *[(12 + 11 * math.cos(math.radians(t)), 12.4 + 3.4 * math.sin(math.radians(t))) for t in range(-10, 191, 8)]); L("yellow", 1.3, *[(12 + 10.4 * math.cos(math.radians(t)), 12.6 + 3.3 * math.sin(math.radians(t))) for t in range(10, 171, 8)], flat=True, line=False)

def philosophers_stone():      # a cut ruby
    P("red", (6.4, 3.4), (17.6, 3.4), (22.6, 9.6), (12, 22.4), (1.4, 9.6))
    P("pink", (6.4, 3.4), (8.4, 9.6), (1.4, 9.6), flat=True, line=False); P("dpink", (6.4, 3.4), (12, 3.4), (8.4, 9.6), flat=True, line=False); P("pink", (12, 3.4), (15.6, 9.6), (8.4, 9.6), flat=True, line=False)
    P("dred", (17.6, 3.4), (22.6, 9.6), (15.6, 9.6), flat=True, line=False); P("dred", (15.6, 9.6), (22.6, 9.6), (12, 22.4), flat=True, line=False); P("dpink", (1.4, 9.6), (8.4, 9.6), (12, 22.4), flat=True, line=False)
    glint(6.4, 5.2, 2.8)

def hall_of_mirrors():      # a mirror in a mirror in a mirror
    for i, (w, h) in enumerate([(8.6, 11), (5.4, 7.2), (2.6, 3.8)]):
        R("gold", 12 - w, 12 - h, 12 + w, 12 + h, 0.8); R(["blue", "cyan", "white"][i], 12 - w + 1.5, 12 - h + 1.5, 12 + w - 1.5, 12 + h - 1.5, line=False)
        if i < 2:
            for sx in (-1, 1):
                for sy in (-1, 1):
                    L("sky", 0.7, (12 + sx * (w - 1.7), 12 + sy * (h - 1.7)), (12 + sx * (w - 3), 12 + sy * (h - 3.4)), flat=True, line=False)

def doppelganger():      # you, and you
    for x, y, h, b, k in [(16.4, 0, "violet", "purple", 1), (8.4, 1, "#f2c39a", "blue", 0)]:
        B(b, (x - 6.4, 21.6 + y * 0.3), (x - 5.4, 16.4), (x, 14), (x + 5.4, 16.4), (x + 6.4, 21.6 + y * 0.3), (x, 22.6))
        E(h, x, 8.4 + y, 4.8, 5.4); B("purple" if k else "dbrown", (x - 5.2, 8 + y), (x - 4, 3.4 + y), (x + 1, 2 + y), (x + 5, 4.4 + y), (x + 5, 8 + y), (x + 2, 5.8 + y), line=False)
        E("ink" if not k else "yellow", x - 1.7, 9.2 + y, 0.75, flat=True, line=False); E("ink" if not k else "yellow", x + 1.9, 9.2 + y, 0.75, flat=True, line=False)

def open_house():      # the door's open
    house("orange", "red")
    P("yellow", (8.4, 13), (15.6, 13), (15.6, 21.6), (8.4, 21.6)); P("brown", (8.4, 13), (5, 14.4), (5, 23.4), (8.4, 21.6)); P("yellow", (8.4, 21.6), (15.6, 21.6), (18.6, 23.6), (9.6, 23.6), flat=True, line=False)
    E("cyan", 12, 8.4, 1.8)

def grand_collection():      # the cabinet
    R("brown", 2.6, 2, 21.4, 22, 1.2); R("dbrown", 4.4, 4, 19.6, 12, line=False); R("dbrown", 4.4, 13.6, 19.6, 20.2, line=False)
    P("cyan", (7.6, 5.4), (10, 8), (7.6, 11.4), (5.2, 8)); star("yellow", 14.8, 8.4, 3.6)
    E("red", 8, 17.2, 2.4); P("green", (16, 14.4), (18.8, 19.6), (13.2, 19.6)); L("tan", 1, (4, 12.8), (20, 12.8))


# ---- felt upgrades: most sit on a square of felt

def felt(x0=2, y0=2, x1=22, y1=22, trim="gold", cloth="green", w=1.7):
    R(trim, x0, y0, x1, y1, 1.4)
    R(cloth, x0 + w, y0 + w, x1 - w, y1 - w, 0.6, line=False)

def gilded():      # the number, in gold
    felt(trim="tan", cloth="dgreen")
    P("yellow", (8.2, 8), (12.4, 4.6), (14.6, 4.6), (14.6, 16.6), (17, 16.6), (17, 19.6), (8, 19.6), (8, 16.6), (10.8, 16.6), (10.8, 9.4), (8.8, 10.6))
    glint(18, 6.4, 2.8)

def link():
    def ring(c, x, y, a):
        L(c, 2.7, *_rot([(x + 5.4 * math.cos(t * math.pi / 20) , y + 3.3 * math.sin(t * math.pi / 20)) for t in range(41)], a, (x, y)))
    ring("cyan", 7.8, 16.2, -45); ring("silver", 16.2, 7.8, -45)

def double_felt():
    felt(1.6, 1.6, 15.4, 15.4, "tan", "dgreen"); felt(7.6, 7.6, 22.4, 22.4)
    L("cream", 1.8, (12, 12), (18, 18), flat=True, line=False); L("cream", 1.8, (18, 12), (12, 18), flat=True, line=False)

def diamond():      # a cut diamond
    P("cyan", (6, 3.4), (18, 3.4), (23, 9.6), (12, 22), (1, 9.6))
    P("white", (6, 3.4), (12, 3.4), (8.2, 9.6), flat=True, line=False); P("sky", (6, 3.4), (8.2, 9.6), (1, 9.6), flat=True, line=False); P("sky", (12, 3.4), (15.8, 9.6), (8.2, 9.6), flat=True, line=False)
    P("blue", (15.8, 9.6), (23, 9.6), (12, 22), flat=True, line=False); P("white", (8.2, 9.6), (15.8, 9.6), (12, 22), flat=True, line=False); P("sky", (12, 9.6), (15.8, 9.6), (12, 22), flat=True, line=False)

def magnetized():
    felt()
    A("red", 4, 12, 12.4, 4.4, 0, 180); R("red", 5.6, 8.6, 9.6, 12.6); R("red", 14.4, 8.6, 18.4, 12.6); R("silver", 5.6, 5.4, 9.6, 8.8); R("silver", 14.4, 5.4, 18.4, 8.8)

def twin_square():      # a square, and the one it mirrors
    felt(1.4, 4, 11, 13.6, w=1.4); felt(13, 10.4, 22.6, 20, w=1.4)
    A("cyan", 1.7, 14, 7, 4.4, -90, -10); P("cyan", (15.6, 6.4), (21.4, 6.4), (18.4, 10.2)); L("cyan", 1.7, (12.4, 2.6), (14, 2.6))
    A("cyan", 1.7, 10, 17, 4.4, 90, 170); P("cyan", (2.6, 17.6), (8.4, 17.6), (5.6, 13.8)); L("cyan", 1.7, (10, 21.4), (11.6, 21.4))
    E("cream", 6.2, 8.8, 1.7); E("cream", 17.8, 15.2, 1.7)

def spoke():
    felt()
    E("brown", 12, 12, 7.4); E("dbrown", 12, 12, 5, line=False)
    for i in range(8):
        a = math.radians(i * 45); L("gold", 1.2, (12, 12), (12 + 6.2 * math.cos(a), 12 + 6.2 * math.sin(a)))
    E("yellow", 12, 12, 2.2)

def gold_trim():
    R("gold", 1.4, 3.6, 22.6, 20.4, 1.6); R("yellow", 3.2, 5.4, 20.8, 18.6, 0.8, line=False); R("dgreen", 5.4, 7.6, 18.6, 16.4, 0.4)
    for x in (3.6, 20.4):
        for y in (5.8, 18.2):
            star("orange", x, y, 2.4, 4, 0.5)
    P("yellow", (12, 9), (15.4, 12), (12, 15), (8.6, 12))

def fat_box():      # a box that won't close
    for x, y, c in [(7.6, 7, "red"), (16.4, 6.6, "blue"), (12, 4.6, "purple")]:
        chip(x, y, 3.7, c)
    P("tan", (3.4, 9.6), (20.6, 9.6), (22, 21.6), (2, 21.6)); P("orange", (3.4, 9.6), (0.8, 6.4), (6, 8)); P("orange", (20.6, 9.6), (23.2, 6.4), (18, 8))
    P("cream", (10, 9.6), (14, 9.6), (14, 13.6), (12, 12.6), (10, 13.6), flat=True, line=False); L("brown", 1, (5.6, 18.6), (9, 18.6), flat=True, line=False)

def repeat_box():
    felt()
    A("cream", 2.1, 12, 12, 5.2, -60, 95); A("cream", 2.1, 12, 12, 5.2, 120, 275)
    P("yellow", (13.4, 14.2), (13.4, 20.2), (8.6, 17.2)); P("yellow", (10.6, 9.8), (10.6, 3.8), (15.4, 6.8))

def lucky_colour():      # red or black
    R("gold", 2, 2, 22, 22, 1.4); P("red", (3.8, 3.8), (20.2, 3.8), (3.8, 20.2), line=False); P("black", (20.2, 3.8), (20.2, 20.2), (3.8, 20.2), line=False)
    for i in range(4):
        a = math.radians(45 + 90 * i); heart("lime", 12 + 3 * math.cos(a), 12 + 3 * math.sin(a), 3, 135 + 90 * i)

def lamp():      # a genie's
    B("violet", (20, 10), (22.6, 6.4), (19.6, 5), (21, 1.6), (17, 3.6), (18, 7), (19.4, 7.6), flat=True)
    A("gold", 1.7, 5, 12.4, 3, 60, 300)
    B("gold", (4.6, 12), (9, 9.8), (14.6, 10), (18, 11.4), (22.4, 9), (20, 14), (15.4, 18), (9.4, 18), (5.4, 15.6)); P("gold", (9, 17.4), (15, 17.4), (17.4, 21.6), (6.6, 21.6))
    B("yellow", (8, 10.6), (11.8, 6.6), (15.6, 10.6)); E("red", 11.8, 6.2, 1.5)

def silk():      # a silk cushion
    B("pink", (3, 4), (12, 6), (21, 4), (19.4, 12), (21, 20), (12, 18.6), (3, 20), (4.6, 12))
    L("dpink", 0.9, (6, 7), (9.4, 10), flat=True, line=False); L("dpink", 0.9, (18, 17), (14.6, 14), flat=True, line=False); L("dpink", 0.9, (18, 7), (14.6, 10), flat=True, line=False); L("dpink", 0.9, (6, 17), (9.4, 14), flat=True, line=False)
    E("gold", 12, 12, 1.7)
    for x in (2.8, 21.2):
        for y in (3.8, 20.2):
            E("gold", x, y, 1.8)

def sweet_spot():      # bullseye
    for r, c in [(10.2, "red"), (7.6, "cream"), (5, "red"), (2.4, "yellow")]:
        E(c, 11.4, 12.6, r, line=False)
    L("dbrown", 1.4, (11.8, 12.2), (18.4, 5.6)); P("cyan", (17, 7), (17.4, 3.4), (21, 0.8), (21, 3), (23.2, 3), (20.6, 6.6))

def cornerstone():      # a block, its corner gilded
    P("silver", (12, 2), (22, 7), (12, 12), (2, 7)); P("grey", (2, 7), (12, 12), (12, 22.6), (2, 17.6)); P("dgrey", (12, 12), (22, 7), (22, 17.6), (12, 22.6))
    P("yellow", (12, 7.2), (16.8, 9.6), (12, 12), (7.2, 9.6)); P("gold", (7.2, 9.6), (12, 12), (12, 17), (7.2, 14.6)); P("orange", (12, 12), (16.8, 9.6), (16.8, 14.6), (12, 17), line=False)

def polish():      # a chip, and the cloth
    chip(11, 10.4, 8.8, "red")
    P("yellow", (12.6, 10.4), (18, 12), (23, 10.6), (22, 16), (23.4, 21.6), (17.4, 20.6), (11.4, 22.4), (12.4, 16.4))
    L("orange", 0.9, (15, 13.4), (16.4, 18.4), flat=True, line=False); L("orange", 0.9, (19, 13.6), (19.4, 18), flat=True, line=False)
    glint(6, 5.4, 3.4); glint(20, 5, 2.6)


# ---- house rules

def la_partage():      # split down the middle
    for s, c in [(-1, "red"), (1, "red")]:
        p = [(12 + s * 1.6 + s * 9.2 * math.cos(t), 12 + 9.8 * math.sin(t)) for t in [(-90 + i * 9) * math.pi / 180 for i in range(21)]]
        P(c, *p)
        for t in (-55, 0, 55):
            t = math.radians(t); L("cream", 2.4, (12 + s * 1.6 + s * 8 * math.cos(t), 12 + 8.6 * math.sin(t)), (12 + s * 1.6 + s * 8.1 * math.cos(t), 12 + 8.7 * math.sin(t)), flat=True, line=False)
        P("cream", *[(12 + s * 1.6 + s * 4.2 * math.cos(t), 12 + 4.6 * math.sin(t)) for t in [(-90 + i * 9) * math.pi / 180 for i in range(21)]], flat=True, line=False)

def red_streak():      # a stroke of red
    B("red", (1.6, 17), (6, 13.6), (11, 14), (13.6, 11), (16, 13.4), (12.6, 18), (8, 18), (4, 21.6), (6, 17.6))
    P("cream", (12, 10), (15.4, 6.6), (18.4, 9.6), (15, 13)); P("silver", (14.6, 7.4), (17, 5), (20, 8), (17.6, 10.4)); L("brown", 2.6, (19, 6), (22, 3))
    P("red", (12, 10), (15, 13), (13, 14.6), (10.4, 12.2), line=False)

def rent_control():      # the rent comes down
    P("cream", (4, 10.6), (16.6, 10.6), (16.6, 21.6), (4, 21.6)); P("copper", (10.3, 2.4), (20, 12), (0.8, 12)); R("dbrown", 8.4, 14.4, 12.4, 21.6, 0.4)
    L("lime", 3, (19, 8), (19, 16)); P("lime", (13.8, 15), (24, 15), (19, 22.4))

def digit13(c, w):
    L(c, w, (6.4, 8.4), (8.4, 6.8), (8.4, 17.2), flat=True, line=False)
    A(c, w, 14.6, 9.3, 2.6, -160, 90, flat=True, line=False); A(c, w, 14.6, 14.6, 2.8, -90, 160, flat=True, line=False)

def thirteen():
    R("gold", 2, 2, 22, 22, 2); R("black", 3.8, 3.8, 20.2, 20.2, 1, line=False); digit13("yellow", 2.4)

def en_prison():
    R("dgrey", 2, 2, 22, 22, 1.4); R("ink", 4, 4, 20, 20, flat=True, line=False); chip(12, 13, 5.4, "red")
    for x in (6.8, 12, 17.2):
        L("silver", 1.6, (x, 3.6), (x, 20.4))
    R("grey", 2, 2, 22, 4.8, 0.8); R("grey", 2, 19.2, 22, 22, 0.8)

def fingers(c, x, y, s=1.0):      # an open hand, palm out
    for dx, h in [(-4.2, 6.6), (-1.4, 8.4), (1.4, 8), (4.2, 6)]:
        L(c, 2.5 * s, (x + dx * s, y), (x + dx * 1.12 * s, y - h * s))
    L(c, 2.6 * s, (x + 4 * s, y + 4 * s), (x + 8 * s, y - 0.6 * s)); R(c, x - 5.6 * s, y - 2 * s, x + 5.4 * s, y + 7 * s, 2.6 * s)

SKIN = "#f2c39a"

def hot_hand():
    B("red", (2, 15), (3.4, 8), (6, 9.6), (7.4, 3), (11, 6.4), (14, 0.8), (17, 6.6), (20, 5), (22, 14), (19, 21), (12, 23), (5, 21))
    B("orange", (4.6, 15), (6, 10.6), (9.6, 6.4), (13.8, 5), (18.6, 9.4), (19.8, 15), (12, 21), line=False)
    fingers(SKIN, 11.4, 14.4, 0.86)

def dealer_signature():
    R("cream", 2.4, 3, 18.6, 21.6, 0.8)
    L("grey", 0.9, (5, 6.4), (15.6, 6.4), flat=True, line=False); L("grey", 0.9, (5, 9), (13, 9), flat=True, line=False)
    L("blue", 1.3, (4.8, 17.6), (6.8, 12.6), (8, 17.4), (10, 13.6), (11, 17), (13, 15), (15.6, 17), flat=True, line=False)
    P("black", (21, 3), (23.4, 5.4), (16.8, 14), (14.4, 11.6)); P("gold", (14.4, 11.6), (16.8, 14), (13, 15.8))

def split_decision():      # this way, or that
    L("silver", 3, (12, 22), (12, 14)); L("red", 3, (12, 14), (6, 8)); L("blue", 3, (12, 14), (18, 8))
    P("red", (1.8, 3.4), (9.6, 4.6), (3, 11.4)); P("blue", (22.2, 3.4), (14.4, 4.6), (21, 11.4)); E("yellow", 12, 14, 2.3)

def seven(c, x, y, s):
    P(c, (x - 3 * s, y - 5 * s), (x + 3 * s, y - 5 * s), (x + 3 * s, y - 3 * s), (x + 0.6 * s, y + 5 * s), (x - 2 * s, y + 5 * s), (x + 0.4 * s, y - 2.6 * s), (x - 3 * s, y - 2.6 * s))

def sevens():      # three on the reels
    R("gold", 1, 4, 23, 20, 1.8); R("cream", 2.8, 6, 21.2, 18, 0.6)
    for i in (0, 1):
        L("tan", 0.8, (8.9 + i * 6.2, 6.4), (8.9 + i * 6.2, 17.6), flat=True, line=False)
    for i in range(3):
        seven("red", 5.9 + i * 6.1, 12, 0.88)

def satin_gloves():
    fingers("white", 10.4, 12, 1.12)
    for x in (8.4, 10.8, 13.2):
        L("sky", 0.9, (x, 14), (x, 16.6), flat=True, line=False)
    R("pink", 4, 18.4, 16.8, 22.8, 1); E("gold", 10.4, 20.6, 1.1, flat=True, line=False)

def last_call():      # a martini
    P("sky", (2.4, 4), (21.6, 4), (12.8, 14), (11.2, 14)); P("lime", (5.4, 6.6), (18.6, 6.6), (12.6, 13), (11.4, 13), flat=True, line=False)
    L("tan", 0.9, (8.4, 9.4), (18.8, 1.4)); E("green", 11.4, 7.6, 2.1); E("red", 12.4, 6.9, 0.7, flat=True, line=False)
    L("silver", 1.5, (12, 13.6), (12, 20.4)); E("silver", 12, 21, 5.4, 1.5)

def comped():      # with an umbrella in it
    P("orange", (5, 9), (19, 9), (16.4, 22), (7.6, 22)); P("red", (6.3, 16), (17.7, 16), (16.4, 22), (7.6, 22), flat=True, line=False); P("yellow", (5, 9), (19, 9), (18.6, 11.4), (5.4, 11.4), flat=True, line=False)
    E("yellow", 5.6, 8, 3.8); E("orange", 5.6, 8, 2.2, flat=True, line=False)
    L("tan", 1, (13, 10), (16.4, 3)); B("pink", (9.8, 4), (13.6, 0.8), (18.6, 0.8), (22.6, 6), (16.2, 4.8)); L("dpink", 0.8, (16.8, 1.4), (15.4, 4.2), flat=True, line=False); L("white", 1.4, (9.8, 12.6), (10.4, 19), flat=True, line=False)

def insurance():      # a shield
    B("silver", (12, 1.4), (17, 3.6), (21.4, 4.2), (20.6, 13), (12, 22.8), (3.4, 13), (2.6, 4.2), (7, 3.6)); B("blue", (12, 3.8), (16.4, 5.6), (19.2, 6), (18.4, 12.6), (12, 20), (5.6, 12.6), (4.8, 6), (7.6, 5.6), line=False)
    L("white", 2.6, (8, 11.4), (11, 14.6), (16.2, 8.2))

def high_society():      # opera glasses
    L("gold", 1.7, (18.6, 12), (22, 22.4))
    for x in (7, 17):
        P("cream", (x - 2.6, 4), (x + 2.6, 4), (x + 4.4, 13.6), (x - 4.4, 13.6)); R("gold", x - 3.2, 2.4, x + 3.2, 5, 0.8); E("gold", x, 14.4, 5.2, 3.6); E("sky", x, 14.6, 3.5, 2.2, line=False)
    R("gold", 9.8, 7, 14.2, 9.8, 0.8); E("yellow", 12, 8.4, 1.5)

def black_tie():
    B("black", (11, 12), (3, 5), (1.4, 8), (1.4, 16), (3, 19)); B("black", (13, 12), (21, 5), (22.6, 8), (22.6, 16), (21, 19))
    P("black", (11, 10), (2.4, 5.4), (2.4, 18.6), (11, 14)); P("black", (13, 10), (21.6, 5.4), (21.6, 18.6), (13, 14)); R("dgrey", 9.4, 8.8, 14.6, 15.2, 1.3)
    L("violet", 0.9, (4.4, 9), (8.4, 11.2), flat=True, line=False); L("violet", 0.9, (19.6, 9), (15.6, 11.2), flat=True, line=False)

def zero_tolerance():
    E("green", 12, 12, 5.2, 7); E("ink", 12, 12, 2.1, 3.8, flat=True, line=False)
    A("red", 2.6, 12, 12, 9.4, 0, 360); L("red", 2.6, (5.4, 5.4), (18.6, 18.6))

def bankroll():      # a roll of notes
    P("green", (6, 6), (18, 6), (18, 18), (6, 18)); E("green", 18, 12, 4, 6); E("lime", 6, 12, 4.4, 6.2)
    for r in (3, 1.4):
        E("dgreen", 6, 12, r, r * 1.45, flat=True, line=False); E("lime", 6, 12, r - 0.8, (r - 0.8) * 1.45, flat=True, line=False) if r > 2 else None
    R("red", 12, 5.8, 15.4, 18.2)

def compound_interest():
    coin(9.6, 13.6, 8.2)
    L("dbrown", 1.5, (12.6, 9.8), (6.6, 17.4), flat=True, line=False); A("dbrown", 1.2, 6.8, 11, 1.3, 0, 360, flat=True, line=False); A("dbrown", 1.2, 12.4, 16.2, 1.3, 0, 360, flat=True, line=False)
    L("lime", 2.5, (19.4, 15), (19.4, 7)); P("lime", (19.4, 0.8), (24, 8), (14.8, 8))

def double_down():
    for y, c in [(2, "gold"), (11, "yellow")]:
        P(c, (2.6, y), (12, y + 5.6), (21.4, y), (21.4, y + 5), (12, y + 11), (2.6, y + 5))

def corner_office():      # a briefcase
    A("dbrown", 1.9, 12, 7, 3.8, 180, 360, ry=3.6); R("brown", 1.6, 6.6, 22.4, 20.8, 1.8); R("dbrown", 1.6, 11.8, 22.4, 13.6, line=False)
    for x in (6.6, 17.4):
        R("gold", x - 1.5, 10.6, x + 1.5, 15, 0.5)
    R("tan", 10, 11, 14, 14.4, 0.5)

def big_spender():      # a bag of it
    B("tan", (9, 7.4), (15, 7.4), (20.6, 13.6), (20, 20), (12, 22.6), (4, 20), (3.4, 13.6)); P("tan", (7, 1.8), (10, 3), (12, 1.8), (14, 3), (17, 1.8), (15, 7), (9, 7)); R("red", 8, 6.2, 16, 8.4, 1)
    A("dgreen", 1.7, 12, 13, 2.2, -20, -270, flat=True, line=False); A("dgreen", 1.7, 12, 17.2, 2.2, -90, 160, flat=True, line=False); L("dgreen", 1.3, (12, 9.8), (12, 20.4), flat=True, line=False)

def patron():      # a present
    R("purple", 3.4, 10, 20.6, 22, 0.8); R("violet", 2, 7, 22, 11.4, 0.8); R("yellow", 10.4, 7, 13.6, 22, line=False)
    for s in (-1, 1):
        L("yellow", 1.8, (12, 6.8), (12 + s * 3, 2.4), (12 + s * 6.4, 2.6), (12 + s * 6, 5.4), (12, 6.8))
    E("orange", 12, 6.6, 1.5)

def late_bloomer():      # it opens at night
    A("yellow", 2.2, 19, 4.6, 2.4, 60, 270)
    L("dgreen", 1.8, (10, 11), (10.4, 19)); B("green", (10.4, 17), (14, 12.6), (18.4, 13), (16, 17)); P("copper", (5.4, 17.6), (15.4, 17.6), (14, 23), (6.8, 23))
    for i in range(6):
        a = math.radians(i * 60 + 30); E("pink", 9.8 + 3.7 * math.cos(a), 7.4 + 3.7 * math.sin(a), 2.7)
    E("yellow", 9.8, 7.4, 2.3)

def veterans():
    P("red", (5, 1.4), (10.4, 1.4), (13.6, 10), (9.4, 11.4)); P("blue", (19, 1.4), (13.6, 1.4), (10.4, 10), (14.6, 11.4))
    E("gold", 12, 15.6, 7.2); star("yellow", 12, 15.8, 5.2)

def soft_touch():      # a feather
    B("white", (3.6, 20), (3.4, 13), (8.4, 6), (16, 2.6), (22, 1.6), (21.4, 8), (17, 14.6), (10.6, 19.4)); L("sky", 1.2, (19.4, 4.4), (11, 12.6), (2.4, 21.8), flat=True, line=False)
    for p in [((14.6, 9), (19.4, 9.4)), ((11, 12.6), (15.4, 14)), ((15.4, 8.2), (14.6, 4.4)), ((11.4, 12), (9.4, 7.8)), ((7.6, 15.8), (6, 12))]:
        L("sky", 0.8, *p, flat=True, line=False)

def thumb_on_the_rail():      # a thumb, leaning on it
    R("brown", 1, 15.6, 23, 21.6, 1.6); L("tan", 1, (3, 17.4), (21, 17.4), flat=True, line=False)
    B(SKIN, (16.6, 1), (23, 3), (22.4, 10.6), (15, 13), (11, 16.8), (7, 16.4), (6.6, 12.4), (10, 8), (12.4, 3.6)); B("white", (7.8, 12.8), (10, 10.6), (11.6, 12.4), (9.6, 15), (7.8, 15), line=False)
    P("purple", (16.4, 0.8), (23.4, 1), (23.4, 6), (18.6, 6.6))

def cool_head():      # an ice cube in sunglasses
    R("cyan", 2.4, 3, 21.6, 21, 3); P("white", (5, 7.4), (8.4, 4.8), (12, 4.8), (5, 11), flat=True, line=False)
    R("ink", 3.4, 8.8, 11, 13.6, 1.8, line=False); R("ink", 13, 8.8, 20.6, 13.6, 1.8, line=False); L("ink", 1.4, (1.8, 9.6), (22.2, 9.6), flat=True, line=False); L("violet", 1, (5.4, 11.8), (7, 10.2), flat=True, line=False); L("violet", 1, (15, 11.8), (16.6, 10.2), flat=True, line=False)
    A("navy", 1.3, 12.6, 14.8, 3.4, 20, 130, flat=True, line=False)

def momentum():      # a cradle
    for x, y, u in [(3.6, 13, 8.6), (11.4, 16.4, 11.4), (15.6, 16.4, 15.6), (19.8, 16.4, 19.8)]:
        L("silver", 0.9, (u, 4), (x, y))
    R("dbrown", 4, 2, 23, 5, 0.8)
    for x, y in [(11.4, 17.6), (15.6, 17.6), (19.8, 17.6)]:
        E("silver", x, y, 2.4)
    E("gold", 3.6, 14, 2.6); A("yellow", 1.1, 8, 7, 11.4, 105, 125, flat=True); A("yellow", 1.1, 8, 7, 14, 105, 122, flat=True)

def outside_connection():      # a phone
    A("dgrey", 1.3, 19.4, 19.4, 2.4, -80, 170)
    B("red", (4, 21), (5.6, 13), (9.4, 10), (14.6, 10), (18.4, 13), (20, 21)); E("cream", 12, 16, 3.8); E("dred", 12, 16, 1.5, flat=True, line=False)
    B("red", (1.6, 9.6), (2.4, 4.6), (12, 2.2), (21.6, 4.6), (22.4, 9.6), (17, 9.6), (16, 6.8), (8, 6.8), (7, 9.6))

def inside_track():      # the inside lane
    R("copper", 1.2, 4, 22.8, 20, 8); R("cream", 3.4, 6.2, 20.6, 17.8, 5.8, line=False); R("orange", 4.2, 7, 19.8, 17, 5, line=False); R("cream", 6.4, 9.2, 17.6, 14.8, 2.8, line=False); R("green", 7.2, 10, 16.8, 14, 2, line=False)
    L("white", 1.2, (12, 14.8), (12, 20), flat=True, line=False); E("white", 16, 15.9, 1.8)

def colour_coded():
    E("red", 8, 9, 6.6); E("black", 16, 9, 6.6); E("gold", 12, 15.6, 6.6)
    E("cream", 12, 11.4, 2.5)

def sals_whistle():
    A("red", 1.3, 5, 6, 4, 100, 330)
    P("silver", (9, 6), (22.6, 6), (22.6, 10.4), (16, 11.6), (9, 12)); E("silver", 10, 14, 7.2); E("dgrey", 10, 14, 3.6); E("orange", 10.8, 14.8, 1.9); R("ink", 14.4, 6, 17, 8.6, flat=True, line=False)
    L("yellow", 1.2, (19.6, 3.6), (21, 1.2), flat=True); L("yellow", 1.2, (15.6, 3.2), (15.6, 0.8), flat=True)

def oros_coin():      # zero, in green, on gold
    coin(12, 12, 10.4); E("green", 12, 12, 4.4, 6); E("yellow", 12, 12, 1.8, 3.3, flat=True, line=False); glint(18.6, 4.6, 3)

def accountants_book():      # an adding machine
    R("cream", 6.4, 1.2, 17.6, 9, 0.4); L("red", 1, (8.6, 3.4), (13.6, 3.4), flat=True, line=False); L("dgrey", 1, (8.6, 5.6), (15.4, 5.6), flat=True, line=False)
    R("teal", 3, 7.6, 21, 22.4, 1.6); R("ink", 5, 9.4, 19, 12.4, 0.4, flat=True, line=False); L("lime", 1, (14, 10.9), (17.4, 10.9), flat=True, line=False)
    for y in (15.2, 19):
        for x in (6.8, 10.3, 13.8, 17.3):
            R("orange" if x > 17 else "cream", x - 1.2, y - 1.2, x + 1.2, y + 1.2, 0.3, flat=True, line=False)

def velvet_rope():
    for x in (4, 20):
        L("gold", 2, (x, 5), (x, 20)); E("gold", x, 21, 3.4, 1.6); E("yellow", x, 4, 2.4)
    A("red", 3, 12, 7.4, 7, 5, 175, ry=7.6)

def klines_watch():      # a wrist watch
    P("dbrown", (8, 1), (16, 1), (17, 8), (7, 8)); P("dbrown", (7, 16), (17, 16), (16, 23), (8, 23)); R("gold", 19, 10.6, 21.8, 13.4, 0.6)
    E("silver", 12, 12, 7.8); E("navy", 12, 12, 5.8)
    for i in range(4):
        a = math.radians(i * 90); E("yellow", 12 + 4.5 * math.cos(a), 12 + 4.5 * math.sin(a), 0.7, flat=True, line=False)
    L("white", 1.2, (12, 12), (12, 8.8), flat=True, line=False); L("white", 1.2, (12, 12), (14.4, 13.2), flat=True, line=False)

def crowd_pleaser():      # hands up
    star("yellow", 12, 4.6, 4.2)
    for x, y, c, h in [(4.8, 15, "blue", SKIN), (19.2, 15, "purple", "#a86c44"), (12, 16.4, "red", "#d99a66")]:
        for s in (-1, 1):
            L(h, 1.7, (x + s * 2.8, y + 5), (x + s * 3.9, y - 4))
        E(c, x, y + 7, 4.2, 4); E(h, x, y, 2.8)
        B("dbrown", (x - 2.9, y - 0.4), (x - 1.6, y - 2.9), (x + 1.6, y - 2.9), (x + 2.9, y - 0.4), (x, y - 1.6), line=False)

def purist():      # a pearl
    B("violet", (12, 13), (3, 12.6), (1.6, 8), (5, 3.6), (12, 1.6), (19, 3.6), (22.4, 8), (21, 12.6))
    for x in (6, 9.4, 14.6, 18):
        L("purple", 0.9, (12 + (x - 12) * 0.5, 11), (x + (x - 12) * 0.25, 4.6), flat=True, line=False)
    B("violet", (2, 14), (12, 12.4), (22, 14), (19, 20), (12, 22.4), (5, 20)); B("dpink", (4.6, 14.4), (12, 13), (19.4, 14.4), (12, 18), flat=True, line=False); E("white", 12, 12.6, 4.4)

def high_rise():      # all the way up
    L("silver", 1, (12, 4), (12, 0.8)); P("silver", (12, 2.4), (14.4, 6.6), (9.6, 6.6)); R("sky", 8.4, 6, 15.6, 12); R("blue", 6, 11, 18, 22.6)
    for x in (10.2, 13.8):
        for y in (8, 10.2):
            R("navy", x - 0.8, y - 0.6, x + 0.8, y + 0.6, flat=True, line=False)
    for x in (8.4, 12, 15.6):
        for y in (13.8, 16.6, 19.4):
            R("yellow" if (x + y) % 2 < 1 else "navy", x - 0.9, y - 0.8, x + 0.9, y + 0.8, flat=True, line=False)
    B("white", (0.8, 19), (4, 16.6), (7.6, 18.4), (10, 20.6), (6, 22.8), (1.6, 22)); B("white", (15, 9.4), (18, 7), (22, 8.4), (23, 10.8), (19, 12), (15.6, 11.6))

def encore():      # one more, with the curtain up
    R("dbrown", 1.6, 18.6, 22.4, 22.4, 0.5); R("ink", 3, 4, 21, 18.8, flat=True); P("yellow", (12, 3), (17, 18.6), (7, 18.6), flat=True, line=False); E("white", 12, 15, 3.2)
    B("red", (1.6, 3), (9.6, 3), (8.4, 9), (4.8, 13), (6, 19.4), (1.6, 19.4)); B("red", (22.4, 3), (14.4, 3), (15.6, 9), (19.2, 13), (18, 19.4), (22.4, 19.4))
    R("dred", 1, 1.4, 23, 5, 0.8); L("gold", 1.1, (4.4, 13), (2, 13.6)); L("gold", 1.1, (19.6, 13), (22, 13.6))

def second_wind():
    L("cyan", 2.5, (1.8, 9), (13, 9)); A("cyan", 2.5, 13, 5.6, 3.4, 90, -160)
    L("white", 2.5, (3.6, 13.2), (18.6, 13.2)); A("white", 2.5, 18.6, 9.8, 3.4, 90, -150); L("sky", 2.5, (1.8, 17.4), (13.4, 17.4)); A("sky", 2.3, 13.4, 19.6, 2.2, -90, 140)

def standing_ovation():      # applause
    for x, y, c, s in [(15.4, 14, "#d99a66", 1), (9.4, 14.6, SKIN, 1)]:
        a = -24 if c == SKIN else 24
        for dx, h in [(-3.6, 7), (-1.2, 8.6), (1.2, 8.4), (3.6, 7)]:
            L(c, 2.4, *_rot([(x + dx, y), (x + dx, y - h)], a, (x, y)))
        R(c, x - 4.8, y - 2.4, x + 4.8, y + 6, 2.2, rot=a, o=(x, y)); R("red" if c == SKIN else "blue", x - 4, y + 5, x + 4, y + 8.6, 0.6, rot=a, o=(x, y))
    L("yellow", 1.3, (12, 0.8), (12, 3.2), flat=True); L("yellow", 1.3, (18.6, 0.8), (17.2, 2.8), flat=True); L("yellow", 1.3, (5.4, 0.8), (6.8, 2.8), flat=True)

def house_odds():      # the house, and its dice
    R("white", 4, 9.4, 20, 22.4, 1.6); P("red", (12, 1), (23, 11), (1, 11))
    for x, y in [(8, 13.6), (16, 13.6), (12, 16.7), (8, 19.8), (16, 19.8)]:
        E("ink", x, y, 1.25, flat=True, line=False)
    E("yellow", 12, 7.2, 1.6)

def high_stakes():      # a steak
    B("dred", (3, 8), (9, 3), (17, 4), (22, 10), (20.6, 17), (15, 17), (12, 21), (6, 20.4), (2, 15)); B("cream", (3.6, 9), (9, 4.4), (16.6, 5.4), (20.6, 10.4), (19.4, 15.6), (14.4, 15.4), (11.4, 19.4), (6.6, 18.8), (3.4, 14.4), flat=True, line=False)
    B("red", (5.4, 9.6), (9.4, 6.2), (16, 7), (18.8, 10.8), (18, 13.8), (13.8, 13.6), (10.6, 17.4), (7.4, 16.8), (5.2, 13.6), line=False)
    L("cream", 1.7, (9, 9), (12.6, 10.6), (12, 14), flat=True, line=False); L("cream", 1.5, (12.6, 10.6), (15.6, 9), flat=True, line=False)

def rainy_day():      # it's raining money
    B("grey", (2, 10), (3, 6.4), (7.4, 5.4), (11, 1.6), (16, 3), (18, 6), (22, 8), (21.4, 11.6), (12, 12.4), (4, 12.2)); B("silver", (4, 8.6), (7.6, 7), (11.4, 3.4), (15, 5), (12, 8.4), line=False)
    for x, y in [(5.4, 16), (12, 19.6), (18.4, 16.4)]:
        coin(x, y, 2.6, rim=False)
    for x, y in [(9, 14.6), (15, 14.4), (5.8, 20.6), (18, 21)]:
        L("cyan", 1.2, (x + 0.4, y), (x - 0.4, y + 1.8), flat=True)


# ---- perks, and the loose ones

def perk_comp_card():
    R("green", 1.4, 5, 22.6, 19, 1.6, rot=-8); R("dgreen", 1.6, 8, 22.4, 10.6, rot=-8, o=(12, 12), line=False, flat=True); star("yellow", 7.4, 15.4, 2.9); L("cream", 1.2, (12.6, 15.8), (19, 14.8), flat=True, line=False)

def perk_house_credit():      # an IOU, sealed
    R("cream", 4, 1.6, 20, 22.4, 0.8)
    for y, w in [(5.4, 13), (8.6, 17), (11.8, 15.4)]:
        L("dgrey", 1.1, (7, y), (w, y), flat=True, line=False)
    P("red", (13, 17), (12, 23), (14.6, 21.6), (17, 23), (16.4, 17)); star("red", 14.8, 16.6, 4, 9, 0.8); E("yellow", 14.8, 16.6, 1.5, flat=True, line=False)

def perk_wild_card():
    R("cream", 4.4, 1.6, 19.6, 22.4, 1.8); R("purple", 6, 3.2, 18, 20.8, 0.8, line=False); star("yellow", 12, 12, 5.6)
    E("cyan", 8, 5.4, 0.9, flat=True, line=False); E("pink", 16, 18.6, 0.9, flat=True, line=False)

def perk_vip_rack():      # a tray of chips
    for i, c in enumerate(["red", "blue", "gold", "purple"]):
        x = 4.8 + i * 4.8
        for j in range(4):
            E(c, x, 16 - j * 3.2, 2.5, 1.9)
        E("cream", x, 6.4, 1.1, 0.7, flat=True, line=False)
    P("brown", (1, 14), (23, 14), (21.6, 21.6), (2.4, 21.6)); R("gold", 8, 16, 16, 19.6, 0.6)

def perk_patience():      # an hourglass
    P("sky", (6, 4), (18, 4), (17, 9), (13, 12), (17, 15), (18, 20), (6, 20), (7, 15), (11, 12), (7, 9)); P("yellow", (8, 7.4), (16, 7.4), (12, 11.4), flat=True, line=False); P("yellow", (12, 14.6), (16.6, 19.6), (7.4, 19.6), flat=True, line=False); L("yellow", 0.8, (12, 11), (12, 16), flat=True, line=False)
    R("brown", 4, 1.6, 20, 4.8, 0.8); R("brown", 4, 19.2, 20, 22.4, 0.8)

def perk_loyalty_card():      # stamped
    R("pink", 1.4, 4.6, 22.6, 19.4, 1.6); R("cream", 3, 9, 21, 17.8, 0.6, line=False); L("white", 1.2, (4.4, 6.9), (13, 6.9), flat=True, line=False)
    for i in range(4):
        heart("red" if i < 3 else "silver", 5.7 + i * 4.2, 13.4, 1.8, flat=True, line=False)

def perk_high_roller_pass():      # on a lanyard
    L("purple", 1.9, (5, 1), (12, 8)); L("purple", 1.9, (19, 1), (12, 8)); R("gold", 4.6, 8, 19.4, 22.6, 1.6); R("cream", 6.4, 11, 17.6, 20.8, 0.6, line=False); R("silver", 10, 7, 14, 9.6, 0.5)
    die(12, 15.9, 3, [(-1, -1), (1, 1), (0, 0)], 12, "red", "white")

def perk_night_cap():      # an actual night cap
    B("blue", (3, 17), (5, 9), (10, 3.4), (16, 3), (20.4, 8), (21, 14), (17.6, 10.4), (17, 17)); 
    for x, y in [(8.6, 11), (13, 7), (13.4, 13)]:
        star("yellow", x, y, 1.7, flat=True, line=False)
    R("white", 1.6, 15.6, 18.6, 21, 2.6); E("white", 20.8, 16, 2.7)

def perk_back_room():      # ajar
    R("dbrown", 3, 1.4, 21, 22.6, 0.6); R("yellow", 5, 3.4, 19, 22.6, flat=True, line=False); P("brown", (5, 3.4), (13.6, 5.4), (13.6, 23.4), (5, 22.6)); P("dbrown", (6.6, 6), (11.8, 7.2), (11.8, 12), (6.6, 11.4), flat=True, line=False); E("gold", 11.8, 14.6, 1.1)

def cash():
    coin(12, 12, 10.4)
    A("dbrown", 2, 12, 9.4, 2.8, -20, -270, flat=True, line=False); A("dbrown", 2, 12, 14.7, 2.8, -90, 160, flat=True, line=False); L("dbrown", 1.5, (12, 4.8), (12, 19.2), flat=True, line=False)

def reroll():
    A("cream", 3.2, 12, 12, 7.8, -160, -20); A("cream", 3.2, 12, 12, 7.8, 20, 160)
    P("yellow", (23.4, 5.4), (21.6, 13.6), (14.6, 9)); P("yellow", (0.6, 18.6), (2.4, 10.4), (9.4, 15))

def stack():
    for i in range(5):
        y = 19 - i * 3.4
        E("red" if i % 2 == 0 else "cream", 12, y, 9, 3.6)
        for t in (-5.6, 0, 5.6):
            R("cream" if i % 2 == 0 else "red", 11 + t, y + 1.6 - abs(t) * 0.16, 13 + t, y + 3.4 - abs(t) * 0.16, flat=True, line=False)
    E("cream", 12, 5.2, 5, 1.6, flat=True, line=False)

def spin():      # a ball
    E("white", 12, 12, 7.4); E("#ffffff", 9.4, 9.2, 1.9, flat=True, line=False)

def hot():
    B("red", (12, 1), (15, 6), (19.4, 9), (20.6, 15.6), (17, 21.4), (12, 23), (7, 21.4), (3.4, 15.6), (5, 9.6), (8, 10.6), (9, 5)); B("orange", (12.4, 7), (16.4, 12), (17, 17), (12, 21.6), (7, 17), (8.4, 13), (10.6, 13), line=False); B("yellow", (12, 13), (14.6, 17), (12, 21), (9.4, 17.6), line=False)

def pinned():
    L("silver", 1.6, (10, 14), (3, 21)); P("dpink", (8, 9), (15, 16), (13, 18), (6, 11)); P("purple", (10, 9.6), (15.6, 4), (20, 8.4), (14.4, 14)); P("violet", (14, 2), (22, 10), (20, 12), (12, 4))


# ---- tricks: cards, with what they do on the face

def trick(c="purple"):
    R(c, 4, 1, 20, 23, 2); R("cream", 5.8, 2.8, 18.2, 21.2, 0.8, line=False)
    E("red", 7.6, 4.9, 1, flat=True, line=False); E("red", 16.4, 19.1, 1, flat=True, line=False)

def trick_tell():      # an eye
    trick(); B("white", (6.2, 12), (9, 8.8), (12, 7.8), (15, 8.8), (17.8, 12), (15, 15.2), (12, 16.2), (9, 15.2)); E("purple", 12, 12, 3.1); E("ink", 12, 12, 1.5, flat=True, line=False); E("white", 11, 11, 0.8, flat=True, line=False)

def trick_sleeve():      # two wild chips
    trick(); chip(10, 14.4, 3.7, "purple"); chip(14, 9.4, 3.7, "red")

def trick_hot():
    trick(); B("red", (12, 5), (14, 8.6), (16.6, 11), (16.6, 15.6), (12, 19), (7.4, 15.6), (7.8, 11), (9.6, 11.4)); B("yellow", (12.2, 11), (14.4, 14.6), (12, 18), (9.6, 15), line=False)

def trick_double():
    trick(); L("red", 2, (7.8, 10), (11.2, 14.6)); L("red", 2, (11.2, 10), (7.8, 14.6)); L("purple", 1.9, (13.2, 9.6), (14.2, 8.4), (15.8, 8.6), (16.4, 10.2), (13.4, 14.8), (16.8, 14.8))

def trick_second():      # thrown again
    trick(); A("teal", 1.9, 12, 12, 4.8, -40, 230); P("teal", (6, 5.6), (11.4, 6.6), (7.4, 10.6)); E("white", 12, 12, 2.4)


CHIPS = """perm magnet compounding croupier wildcard_zero mint respin ledger collector bridge mirror porch_light black_cat penny
snowball street_light red_herring jar hedge wheel_spoke echo ace tip_jar green_thumb signpost sentinel crown even_stevens box_office
coin_purse streak_rider odds_maker keystone tall_stack wind_up ivory_tower odd_fellow even_keel low_roller penthouse dozen_watch pillar
night_owl piggy_bank clover doorbell prime_time square_deal teen_idol fibonacci nickel seventh_heaven last_digit far_side seedling
golden_goose heart_of_gold spare_key conductor relay fuse spotlight crescendo block_party true_colours amplifier compound landslide
jackpot_bell war_chest fractal hinge street_sign corner_post six_shooter tower block_captain landlord packed_house kingmaker deep_pockets
chip_leader whale full_felt gallery shopaholic lightning_rod gravity_well philosophers_stone hall_of_mirrors doppelganger open_house
grand_collection""".split()


OTHERS = """gilded link double_felt diamond magnetized twin_square spoke gold_trim fat_box repeat_box lucky_colour lamp silk
sweet_spot cornerstone polish la_partage red_streak rent_control thirteen en_prison hot_hand dealer_signature
split_decision sevens satin_gloves last_call comped insurance high_society black_tie zero_tolerance bankroll
compound_interest double_down corner_office big_spender patron late_bloomer veterans soft_touch thumb_on_the_rail
cool_head momentum outside_connection inside_track colour_coded sals_whistle oros_coin accountants_book velvet_rope
klines_watch crowd_pleaser purist high_rise encore second_wind standing_ovation house_odds high_stakes rainy_day
perk_comp_card perk_house_credit perk_wild_card perk_vip_rack perk_patience perk_loyalty_card perk_high_roller_pass
perk_night_cap perk_back_room cash reroll stack spin hot pinned trick_tell trick_sleeve trick_hot trick_double
trick_second""".split()

ORDER = CHIPS + OTHERS


# ------------------------------------------------------------------ the baker

def blur(a, s):
    """near enough a gaussian: three box blurs each way"""
    r = max(1, int(s * 1.0))
    for ax in (0, 1):
        for _ in range(3):
            b = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in (0, 1)]).cumsum(ax)
            n = a.shape[ax]
            a = (np.take(b, range(2 * r + 1, n + 2 * r + 1), ax) - np.take(b, range(n), ax)) / (2 * r + 1)
    return a


def ramp(c):
    c = np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float)
    dark, lite = np.array([38, 16, 66.0]), np.array([255, 250, 222.0])
    return [c * 0.5 + dark * 0.36, c * 0.77 + dark * 0.14, c, c + (lite - c) * 0.3, c + (lite - c) * 0.62]


def draw(name):
    """The picture as palette numbers on the working sheet (0 = clear), and its palette."""
    S.clear()
    globals()[name]()
    pal, out = [INK], np.zeros((N, N), int)
    whole = np.zeros((N, N), bool)
    for c, m, flat, line in S:
        base = len(pal)
        pal += ramp(c)
        if line:      # a dark edge where it sits on something else
            fat = np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(Q * 0.42))) > 28
            rim = fat & ~m & whole
            out[rim] = (out[rim] - 1) // 5 * 5 + 1
        if flat:
            tone = np.full((N, N), 2)
        else:
            l = np.zeros((N, N))
            for s, w in [(0.75, 1.5), (2.6, 3.4)]:
                b = blur(m.astype(float), Q * s)
                gy, gx = np.gradient(b, 1 / Q)
                l += (gx + gy) * w * s
            tone = np.digitize(l, [-1.75, -0.62, 0.62, 1.75])
        out[m] = base + tone[m]
        whole |= m
    return out, np.array(pal)


def bake(name):
    ids, pal = draw(name)
    ys, xs = np.nonzero(ids)
    mid = np.array([(xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2])
    if name in CHIPS:      # chips' pictures fill a circle, the rest a square
        reach = np.sqrt((xs - mid[0]) ** 2 + (ys - mid[1]) ** 2).max()
    else:
        reach = max(xs.max() - mid[0], ys.max() - mid[1]) + 1
    res = []
    for n in SIZES:
        out_w = 1 if n < 60 else 2
        half = n / 2 - out_w                      # the picture's circle, less its outline
        step = reach / half
        k = max(4, int(math.ceil(step)))          # samples per pixel each way
        k = min(k, 9)
        t = (np.arange(n * k) + 0.5) / k - n / 2
        sx = np.round(mid[0] + t * step).astype(int); sy = np.round(mid[1] + t * step).astype(int)
        ok = lambda s: (s >= 0) & (s < N)
        g = np.where(ok(sy)[:, None] & ok(sx)[None, :], ids[np.clip(sy, 0, N - 1)][:, np.clip(sx, 0, N - 1)], 0)
        g = g.reshape(n, k, n, k).transpose(0, 2, 1, 3).reshape(n * n, k * k)
        cnt = np.bincount(np.repeat(np.arange(n * n), k * k) * len(pal) + g.ravel(), minlength=n * n * len(pal)).reshape(n * n, len(pal))
        solid = cnt[:, 0] < k * k * 0.55
        cnt[:, 0] = -1
        best = cnt.argmax(1)
        a = solid.reshape(n, n)
        rgba = np.zeros((n, n, 4), "uint8")
        rgba[a] = np.c_[np.clip(pal[best], 0, 255), np.full(n * n, 255)][solid].astype("uint8")
        pad = np.pad(a, out_w)
        near = np.zeros((n, n), bool)
        for dy in range(-out_w, out_w + 1):
            for dx in range(-out_w, out_w + 1):
                if dx * dx + dy * dy <= out_w * out_w + (1 if out_w > 1 else 0):
                    near |= pad[out_w + dy:out_w + dy + n, out_w + dx:out_w + dx + n]
        rgba[near & ~a] = (*INK, 255)
        res.append(rgba)
    return res


def main():
    names = sys.argv[1:] or ORDER
    with Pool(4) as p:
        got = p.map(bake, names)
    if sys.argv[1:]:
        return print("drew", len(got))
    d = os.path.join(os.path.dirname(__file__), "..", "assets", "items")
    os.makedirs(d, exist_ok=True)
    for i, n in enumerate(SIZES):
        sheet = np.zeros(((len(names) + 15) // 16 * n, 16 * n, 4), "uint8")
        for j, g in enumerate(got):
            sheet[j // 16 * n:j // 16 * n + n, j % 16 * n:j % 16 * n + n] = g[i]
        Image.fromarray(sheet).save(os.path.join(d, "%d.png" % n), optimize=True)
    with open(os.path.join(d, "..", "..", "scenes", "ui", "item_pictures.gd"), "w") as f:
        f.write("extends RefCounted\n## Written by tools/item_pictures.py: what is where in assets/items/<size>.png (16 to a row).\n\n")
        f.write("const SIZES := %s\nconst ORDER := [\n" % SIZES)
        for i in range(0, len(names), 8):
            f.write("\t" + ", ".join('"%s"' % x for x in names[i:i + 8]) + ",\n")
        f.write("]\n")
    print("baked", len(names), "pictures at", len(SIZES), "sizes")


if __name__ == "__main__":
    main()
