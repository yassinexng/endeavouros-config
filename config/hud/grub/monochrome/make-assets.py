#!/usr/bin/env python3
"""Generate Oxocarbon GRUB theme assets (background + selected-item 9-slice).

Palette: base #161616, center glow toward surface step #252525,
selected highlight cyan #08bdba. Mirrors ~/.config/hud/tokens.json.
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent

def make_background():
    w, h = 1920, 1080
    img = Image.new("RGB", (w, h))
    px = img.load()
    cx, cy, radius = w // 2, int(h * 0.42), int(h * 0.82)
    base, glow_top = 22, 37  # #161616 -> #252525 (surface step 3)
    for y in range(h):
        dy = (y - cy) / radius
        for x in range(w):
            dx = (x - cx) / radius
            d = min(1.0, (dx * dx + dy * dy) ** 0.5)
            v = int(round(base + (glow_top - base) * (1.0 - d) ** 2))
            px[x, y] = (v, v, v)
    img.save(OUT / "background.png", optimize=True)

def make_select():
    # 128x128 reference, cropped into 9-slice pieces. Corner = 12 px.
    size, corner = 128, 12
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle(
        (0, 0, size - 1, size - 1),
        radius=corner,
        fill=(8, 189, 186, 28),
        outline=(8, 189, 186, 110),
        width=1,
    )
    mid = size // 2
    pieces = {
        "nw": (0, 0, corner, corner),
        "n": (mid, 0, mid + 1, corner),
        "ne": (size - corner, 0, size, corner),
        "w": (0, mid, corner, mid + 1),
        "c": (mid, mid, mid + 1, mid + 1),
        "e": (size - corner, mid, size, mid + 1),
        "sw": (0, size - corner, corner, size),
        "s": (mid, size - corner, mid + 1, size),
        "se": (size - corner, size - corner, size, size),
    }
    for name, box in pieces.items():
        img.crop(box).save(OUT / f"select_{name}.png", optimize=True)

if __name__ == "__main__":
    make_background()
    make_select()
    print("wrote background.png and select_*.png")
