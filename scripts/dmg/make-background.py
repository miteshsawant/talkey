#!/usr/bin/env python3
"""Draws the DMG window background (640x400 pt) at 1x and 2x.

Run once after changing the design; the PNGs are committed so building the DMG
doesn't need Pillow. Needs Pillow and the Inter font (any sans works as fallback).
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

W, H = 640, 400
APP_X, APPS_X, ICON_Y = 170, 470, 190   # must match settings.py
OUT = Path(__file__).resolve().parent

FONT_PATHS = [
    "/usr/share/fonts/opentype/inter/Inter-Medium.otf",
    "/System/Library/Fonts/SFNS.ttf",
    "/Library/Fonts/Inter-Medium.otf",
]


def font(size):
    for p in FONT_PATHS:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default(size)


def draw(scale):
    w, h = W * scale, H * scale
    img = Image.new("RGB", (w, h))
    # Soft vertical gradient, near-white to light graphite.
    top, bottom = (250, 250, 252), (232, 233, 237)
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        c = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        for x in range(w):
            px[x, y] = c
    d = ImageDraw.Draw(img)

    # Arrow between the two icons: a rounded line with an open chevron head.
    s = scale
    y = ICON_Y * s
    x0, x1 = (APP_X + 88) * s, (APPS_X - 88) * s
    color = (150, 152, 160)
    width = round(3.5 * s)
    d.line([(x0, y), (x1, y)], fill=color, width=width)
    head = 12 * s
    d.line([(x1 - head, y - head), (x1, y), (x1 - head, y + head)], fill=color, width=width, joint="curve")
    for cx, cy in [(x0, y), (x1, y), (x1 - head, y - head), (x1 - head, y + head)]:
        r = width / 2
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)

    text = "Drag Talkey to Applications to install"
    f = font(13 * s)
    tw = d.textlength(text, font=f)
    d.text(((w - tw) / 2, 330 * s), text, font=f, fill=(120, 122, 130))
    return img


draw(1).save(OUT / "background.png")
draw(2).save(OUT / "background@2x.png")
print("wrote", OUT / "background.png", OUT / "background@2x.png", file=sys.stderr)
