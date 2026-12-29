#!/usr/bin/env python3
"""Draw AquaLab's original artwork with Pillow (no third-party images):

- App icon (1024x1024):  AquaLab/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png
- Backdrop art (600x600): AquaLab/Resources/Assets.xcassets/BackdropArt.imageset/BackdropArt.png
  (a sample "photo" used as the demo tank's backdrop)

Usage: python3 Tools/make_artwork.py
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "AquaLab" / "Resources" / "Assets.xcassets"
ICON_OUT = ASSETS / "AppIcon.appiconset" / "AppIcon.png"
BACKDROP_OUT = ASSETS / "BackdropArt.imageset" / "BackdropArt.png"


def vgrad(size: tuple[int, int], stops: list[tuple[float, tuple[int, int, int]]]) -> Image.Image:
    w, h = size
    col = Image.new("RGB", (1, h))
    px = col.load()
    for y in range(h):
        t = y / max(h - 1, 1)
        for i in range(len(stops) - 1):
            p0, c0 = stops[i]
            p1, c1 = stops[i + 1]
            if p0 <= t <= p1:
                k = 0 if p1 == p0 else (t - p0) / (p1 - p0)
                px[0, y] = tuple(round(c0[j] + (c1[j] - c0[j]) * k) for j in range(3))
                break
        else:
            px[0, y] = stops[-1][1]
    return col.resize(size, Image.BILINEAR)


def dgrad(size: tuple[int, int], c1: tuple[int, int, int], c2: tuple[int, int, int]) -> Image.Image:
    a = vgrad(size, [(0.0, c1), (1.0, c2)])
    b = vgrad(size, [(0.0, c1), (1.0, c2)]).rotate(90)
    return Image.blend(a, b, 0.35)


def star(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: tuple[int, int, int, int], pinch: float = 0.3) -> None:
    pts = []
    for i in range(8):
        ang = i * math.pi / 4 - math.pi / 2
        rad = r if i % 2 == 0 else r * pinch
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    draw.polygon(pts, fill=color)


def rounded_mask(size: tuple[int, int], box: tuple[float, float, float, float], radius: float) -> Image.Image:
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(box, radius=radius, fill=255)
    return mask


def leaf(draw: ImageDraw.ImageDraw, x: float, y: float, length: float, width: float, angle_deg: float, color: tuple[int, int, int, int], bend: float = 0.0) -> None:
    """A smooth leaf from base (x, y) pointing at angle (0 = up, positive = clockwise)."""
    ang = math.radians(angle_deg)
    ux, uy = math.sin(ang), -math.cos(ang)       # direction along the leaf
    nx, ny = -uy, ux                             # perpendicular
    tip = (x + ux * length + nx * bend, y + uy * length + ny * bend)
    c1 = (x + ux * length * 0.45 + nx * (width / 2 + bend * 0.3), y + uy * length * 0.45 + ny * (width / 2 + bend * 0.3))
    c2 = (x + ux * length * 0.45 - nx * (width / 2 - bend * 0.3), y + uy * length * 0.45 - ny * (width / 2 - bend * 0.3))
    pts = []
    for i in range(0, 21):
        t = i / 20
        # quadratic bezier from base to tip via c1
        px = (1 - t) ** 2 * x + 2 * (1 - t) * t * c1[0] + t ** 2 * tip[0]
        py = (1 - t) ** 2 * y + 2 * (1 - t) * t * c1[1] + t ** 2 * tip[1]
        pts.append((px, py))
    for i in range(20, -1, -1):
        t = i / 20
        px = (1 - t) ** 2 * x + 2 * (1 - t) * t * c2[0] + t ** 2 * tip[0]
        py = (1 - t) ** 2 * y + 2 * (1 - t) * t * c2[1] + t ** 2 * tip[1]
        pts.append((px, py))
    draw.polygon(pts, fill=color)


def fish(draw: ImageDraw.ImageDraw, cx: float, cy: float, size: float, facing: int, body, shade, tail, accent=None, kind: str = "fin") -> None:
    """Simple stylised fish. facing = 1 (right) or -1 (left). size = half body length."""
    s = size
    d = facing
    if kind == "shrimp":
        # curved body
        pts = []
        for i in range(0, 26):
            t = i / 25
            a = math.pi * (0.15 + 0.7 * t)
            pts.append((cx + d * (math.cos(a) * s * 1.1 - s * 0.15), cy + math.sin(a) * s * 0.9 - s * 0.1))
        draw.line(pts, fill=body, width=int(s * 0.75), joint="curve")
        # tail fan
        tx, ty = pts[0]
        for k in (-0.5, 0, 0.5):
            draw.line([(tx, ty), (tx - d * s * 0.6, ty + k * s * 0.8)], fill=tail, width=int(s * 0.26))
        # head + eye + antennae
        hx, hy = pts[-1]
        draw.ellipse([hx - s * 0.52, hy - s * 0.52, hx + s * 0.52, hy + s * 0.52], fill=body)
        draw.ellipse([hx + d * s * 0.1 - s * 0.13, hy - s * 0.24, hx + d * s * 0.1 + s * 0.13, hy - s * 0.02], fill=(20, 24, 34, 255))
        draw.line([(hx + d * s * 0.4, hy - s * 0.3), (hx + d * s * 1.5, hy - s * 1.0)], fill=accent or body, width=max(3, int(s * 0.08)))
        draw.line([(hx + d * s * 0.4, hy - s * 0.1), (hx + d * s * 1.6, hy - s * 0.2)], fill=accent or body, width=max(3, int(s * 0.08)))
        return

    round_body = kind == "goldfish"
    rx = s
    ry = s * (0.86 if round_body else 0.62)

    # tail (behind body)
    bx = cx - d * rx * 0.72
    tail_pts = [
        (bx, cy),
        (bx - d * s * 0.95, cy - s * 0.72),
        (bx - d * s * 0.70, cy - s * 0.10),
        (bx - d * s * 0.98, cy + s * 0.70),
    ]
    draw.polygon(tail_pts, fill=tail)

    # top fin
    draw.polygon([(cx - d * rx * 0.15, cy - ry * 0.85), (cx + d * rx * 0.18, cy - ry * 1.45), (cx + d * rx * 0.42, cy - ry * 0.72)], fill=tail)

    # body
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=body)
    # belly / shade
    draw.ellipse([cx - rx * 0.62, cy + ry * 0.05, cx + rx * 0.62, cy + ry * 0.92], fill=shade)
    draw.ellipse([cx - rx * 0.55, cy - ry * 0.52, cx + rx * 0.5, cy - ry * 0.05], fill=shade if round_body else body)

    if kind == "goldfish":
        pass
    elif kind == "neon":
        draw.rounded_rectangle([cx - rx * 0.72, cy - ry * 0.22, cx + rx * 0.62, cy + ry * 0.10], radius=ry * 0.16, fill=accent or tail)
    elif kind == "clownfish":
        for ox in (-0.42, 0.28):
            x0 = cx + d * ox * rx
            draw.rounded_rectangle([x0 - rx * 0.13, cy - ry * 0.98, x0 + rx * 0.13, cy + ry * 0.98], radius=rx * 0.08, fill=(255, 248, 240, 255))
    elif kind == "guppy":
        for (ox, oy, r) in [(-0.35, 0.1, 0.13), (0.05, -0.15, 0.10), (0.3, 0.2, 0.08)]:
            draw.ellipse([cx + d * ox * rx - rx * r, cy + oy * ry - rx * r, cx + d * ox * rx + rx * r, cy + oy * ry + rx * r], fill=accent or shade)

    # eye
    ex, ey = cx + d * rx * 0.55, cy - ry * 0.22
    er = max(5.0, s * 0.17)
    draw.ellipse([ex - er, ey - er, ex + er, ey + er], fill=(250, 252, 255, 255))
    draw.ellipse([ex - er * 0.5 + d * er * 0.18, ey - er * 0.5, ex + er * 0.5 + d * er * 0.18, ey + er * 0.5], fill=(18, 22, 34, 255))


# ---------------------------------------------------------------------------
# App icon
# ---------------------------------------------------------------------------

def draw_icon() -> Image.Image:
    S = 2
    N = 1024 * S

    def s(v: float) -> float:
        return v * S

    bg = dgrad((N, N), (6, 36, 50), (9, 66, 78)).convert("RGBA")
    glow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([s(60), s(260), s(760), s(960)], fill=(61, 220, 200, 120))
    gd.ellipse([s(420), s(420), s(1040), s(1010)], fill=(60, 110, 220, 100))
    glow = glow.filter(ImageFilter.GaussianBlur(s(110)))
    canvas = Image.alpha_composite(bg, glow)

    deco = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    dd = ImageDraw.Draw(deco)
    dd.ellipse([s(-130), s(-150), s(300), s(270)], fill=(255, 255, 255, 16))
    dd.ellipse([s(820), s(800), s(1240), s(1220)], fill=(61, 220, 200, 26))
    dd.ellipse([s(880), s(80), s(1010), s(210)], fill=(255, 138, 101, 46))
    canvas = Image.alpha_composite(canvas, deco)

    # ---- tank geometry ----
    tx0, ty0, tx1, ty1 = 158, 250, 866, 892
    radius = 84
    tank_mask = rounded_mask((N, N), (s(tx0), s(ty0), s(tx1), s(ty1)), s(radius))

    tank = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    water = vgrad((N, N), [(0.0, (38, 168, 176)), (0.35, (22, 118, 140)), (0.75, (12, 70, 100)), (1.0, (7, 44, 70))]).convert("RGBA")
    tank.paste(water, (0, 0))

    # light rays
    rays = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    for (x0, w, slant) in [(300, 90, -60), (470, 70, -40), (610, 110, 30)]:
        rd.polygon([(s(x0), s(ty0)), (s(x0 + w), s(ty0)), (s(x0 + w + slant + 90), s(ty1)), (s(x0 + slant), s(ty1))], fill=(190, 250, 245, 34))
    rays = rays.filter(ImageFilter.GaussianBlur(s(8)))
    tank = Image.alpha_composite(tank, rays)

    td = ImageDraw.Draw(tank)
    # sand
    sand_pts = [(0, s(ty1))]
    for i in range(0, 41):
        x = tx0 - 40 + (tx1 - tx0 + 80) * i / 40
        y = 790 + 18 * math.sin(i * 0.45) + 10 * math.sin(i * 0.9 + 1)
        sand_pts.append((s(x), s(y)))
    sand_pts.append((s(tx1 + 60), s(ty1 + 40)))
    td.polygon(sand_pts, fill=(232, 207, 160, 255))
    for (x, y, r) in [(320, 830, 9), (400, 856, 6), (520, 838, 7), (660, 860, 8), (740, 828, 6), (600, 872, 5), (270, 862, 6)]:
        td.ellipse([s(x - r), s(y - r), s(x + r), s(y + r)], fill=(208, 178, 128, 255))

    # rocks
    td.ellipse([s(232), s(690), s(420), s(830)], fill=(74, 96, 96, 255))
    td.ellipse([s(258), s(676), s(392), s(780)], fill=(92, 118, 114, 255))
    td.ellipse([s(692), s(730), s(820), s(836)], fill=(64, 84, 88, 255))
    td.ellipse([s(712), s(716), s(800), s(800)], fill=(84, 108, 108, 255))

    # plants
    g1, g2 = (79, 207, 134, 255), (47, 163, 107, 255)
    for (bx, by, length, width, ang, col, bend) in [
        (300, 800, 250, 58, -16, g2, 22), (322, 806, 320, 64, 4, g1, 26), (350, 808, 250, 56, 20, g2, 18),
        (752, 800, 290, 62, -20, g1, -22), (728, 806, 220, 54, -4, g2, -18), (780, 808, 200, 50, 18, g1, -16),
        (640, 800, 170, 38, 8, g2, 12), (470, 804, 150, 36, -6, g2, -10),
    ]:
        leaf(td, s(bx), s(by), s(length), s(width), ang, col, s(bend))

    # fish
    fish(td, s(508), s(500), s(112), 1, (255, 143, 101, 255), (240, 100, 62, 255), (64, 220, 204, 255), (18, 107, 128, 255), "guppy")
    fish(td, s(336), s(600), s(78), -1, (255, 173, 72, 255), (240, 108, 36, 255), (255, 204, 132, 255), None, "goldfish")
    fish(td, s(664), s(622), s(70), 1, (72, 178, 242, 255), (30, 102, 204, 255), (140, 244, 255, 255), None, "neon")
    # bubbles
    for (bx, by, r) in [(612, 380, 15), (646, 330, 9), (590, 320, 7), (430, 420, 10), (770, 470, 8)]:
        td.ellipse([s(bx - r), s(by - r), s(bx + r), s(by + r)], outline=(225, 252, 250, 210), width=int(s(6)))
        td.ellipse([s(bx - r * 0.35), s(by - r * 0.45), s(bx - r * 0.05), s(by - r * 0.15)], fill=(255, 255, 255, 180))

    # glass highlight streak
    hl = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.polygon([(s(tx0 + 36), s(ty0 + 120)), (s(tx0 + 110), s(ty0 + 40)), (s(tx0 + 150), s(ty0 + 70)), (s(tx0 + 76), s(ty0 + 150))], fill=(255, 255, 255, 60))
    hd.polygon([(s(tx0 + 46), s(ty0 + 300)), (s(tx0 + 80), s(ty0 + 190)), (s(tx0 + 104), s(ty0 + 204)), (s(tx0 + 70), s(ty0 + 314))], fill=(255, 255, 255, 36))
    hl = hl.filter(ImageFilter.GaussianBlur(s(4)))
    tank = Image.alpha_composite(tank, hl)

    # clip tank content and paste onto canvas
    clipped = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    clipped.paste(tank, (0, 0), tank_mask)
    canvas = Image.alpha_composite(canvas, clipped)

    # tank glass rim
    rim = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    rd2 = ImageDraw.Draw(rim)
    rd2.rounded_rectangle([s(tx0), s(ty0), s(tx1), s(ty1)], radius=s(radius), outline=(190, 245, 240, 225), width=int(s(20)))
    rd2.rounded_rectangle([s(tx0 + 12), s(ty0 + 12), s(tx1 - 12), s(ty1 - 12)], radius=s(radius - 12), outline=(10, 44, 58, 150), width=int(s(6)))
    canvas = Image.alpha_composite(canvas, rim)

    # LED hood on top
    hood = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    hdd = ImageDraw.Draw(hood)
    hdd.ellipse([s(140), s(150), s(884), s(320)], fill=(61, 220, 200, 0))
    hdd.rounded_rectangle([s(140), s(196), s(884), s(282)], radius=s(40), fill=(12, 44, 58, 255))
    hdd.rounded_rectangle([s(140), s(196), s(884), s(282)], radius=s(40), outline=(140, 228, 222, 200), width=int(s(8)))
    hdd.rounded_rectangle([s(250), s(262), s(774), s(280)], radius=s(9), fill=(120, 245, 232, 255))
    hood_glow = hood.filter(ImageFilter.GaussianBlur(s(10)))
    canvas = Image.alpha_composite(canvas, hood_glow)
    canvas = Image.alpha_composite(canvas, hood)

    # ---- sparkles & bubbles outside ----
    spark = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    spd = ImageDraw.Draw(spark)
    star(spd, s(176), s(180), s(52), (255, 224, 150, 250))
    star(spd, s(868), s(360), s(36), (210, 250, 246, 235))
    star(spd, s(128), s(470), s(26), (61, 220, 200, 240))
    star(spd, s(900), s(760), s(24), (255, 138, 101, 235))
    for (x, y, r) in [(842, 640, 16), (868, 706, 10), (112, 330, 12), (905, 560, 9)]:
        spd.ellipse([s(x - r), s(y - r), s(x + r), s(y + r)], outline=(225, 252, 250, 210), width=int(s(6)))
    canvas = Image.alpha_composite(canvas, spark)

    return canvas.convert("RGB").resize((1024, 1024), Image.LANCZOS)


# ---------------------------------------------------------------------------
# Backdrop art (sample photo behind the glass)
# ---------------------------------------------------------------------------

def draw_backdrop() -> Image.Image:
    S = 2
    N = 600 * S

    def s(v: float) -> float:
        return v * S

    scene = vgrad((N, N), [(0.0, (18, 22, 66)), (0.34, (58, 40, 128)), (0.58, (206, 86, 132)), (0.76, (255, 150, 104)), (0.86, (255, 205, 128)), (1.0, (30, 44, 92))]).convert("RGBA")

    d = ImageDraw.Draw(scene)
    # stars
    for (x, y, r) in [(70, 60, 2.4), (150, 110, 1.6), (210, 50, 2.0), (330, 80, 1.8), (420, 40, 2.4), (520, 110, 1.6), (560, 60, 2.0), (470, 150, 1.4), (100, 170, 1.4), (280, 140, 1.4)]:
        d.ellipse([s(x - r), s(y - r), s(x + r), s(y + r)], fill=(255, 250, 235, 220))
    # crescent moon
    d.ellipse([s(448), s(52), s(512), s(116)], fill=(255, 244, 214, 255))
    moon_cut = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    ImageDraw.Draw(moon_cut).ellipse([s(468), s(44), s(530), s(106)], fill=(30, 36, 100, 255))
    scene = Image.alpha_composite(scene, moon_cut)
    d = ImageDraw.Draw(scene)

    # sun glow + sun
    glow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([s(120), s(300), s(480), s(660)], fill=(255, 214, 140, 150))
    glow = glow.filter(ImageFilter.GaussianBlur(s(46)))
    scene = Image.alpha_composite(scene, glow)
    d = ImageDraw.Draw(scene)
    d.ellipse([s(205), s(388), s(395), s(578)], fill=(255, 236, 180, 255))

    # sea horizon
    sea_top = 500
    sea = vgrad((N, N - s(sea_top)), [(0.0, (255, 190, 120)), (0.18, (180, 96, 136)), (0.5, (52, 58, 136)), (1.0, (14, 26, 74))]).convert("RGBA")
    sea_mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(sea_mask).rectangle([0, s(sea_top), N, N], fill=255)
    # wavy horizon
    wave = Image.new("L", (N, N), 0)
    wd = ImageDraw.Draw(wave)
    pts = [(0, s(sea_top))]
    for i in range(0, 31):
        x = N * i / 30
        y = sea_top + 8 * math.sin(i * 0.8)
        pts.append((x, s(y)))
    pts.append((N, N))
    pts.append((0, N))
    wd.polygon(pts, fill=255)
    sea_layer = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    sea_layer.paste(sea, (0, s(sea_top)))
    scene.paste(sea_layer, (0, 0), wave)
    d = ImageDraw.Draw(scene)

    # sun reflection on water
    for i, (w, y, a) in enumerate([(150, 512, 150), (110, 536, 120), (80, 562, 96), (56, 590, 70)]):
        band = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        ImageDraw.Draw(band).rounded_rectangle([s(300 - w / 2), s(y), s(300 + w / 2), s(y + 12)], radius=s(6), fill=(255, 214, 150, a))
        scene = Image.alpha_composite(scene, band)
    d = ImageDraw.Draw(scene)
    # wave sparkles
    for (x, y, w) in [(120, 560, 40), (470, 580, 46), (90, 610, 30), (430, 630, 34), (180, 660, 28), (360, 672, 30)]:
        d.rounded_rectangle([s(x - w / 2), s(y), s(x + w / 2), s(y + 5)], radius=s(2.5), fill=(255, 245, 225, 110))
    # island silhouettes on horizon
    d.ellipse([s(-80), s(455), s(180), s(560)], fill=(26, 30, 84, 255))
    d.ellipse([s(430), s(470), s(700), s(570)], fill=(22, 26, 76, 255))

    return scene.convert("RGB").resize((600, 600), Image.LANCZOS)


def main() -> None:
    ICON_OUT.parent.mkdir(parents=True, exist_ok=True)
    BACKDROP_OUT.parent.mkdir(parents=True, exist_ok=True)
    icon = draw_icon()
    icon.save(ICON_OUT, "PNG", optimize=True)
    backdrop = draw_backdrop()
    backdrop.save(BACKDROP_OUT, "PNG", optimize=True)
    print(f"wrote {ICON_OUT} ({icon.size[0]}x{icon.size[1]})")
    print(f"wrote {BACKDROP_OUT} ({backdrop.size[0]}x{backdrop.size[1]})")


if __name__ == "__main__":
    main()
