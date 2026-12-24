"""Generate the Dark Gothic 9-patch UI skin for Los Cuatro Reinos.

Every texture is original, generated deterministically (fixed seeds) with Pillow,
and imported by Godot with nearest filtering. Run from the project root:
    python tools/generate_gothic_ui.py
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "ui"

# Dark Gothic palette: near-black ink, forged iron, old gold, blood crimson.
OUTLINE = (7, 5, 9, 255)
INK = (12, 9, 14, 255)
IRON_DARK = (26, 22, 28, 255)
IRON = (50, 43, 48, 255)
IRON_LIGHT = (88, 76, 70, 255)
STONE_DARKEST = (13, 10, 16, 255)
STONE_DARK = (23, 19, 27, 255)
STONE = (31, 26, 36, 255)
STONE_LIGHT = (45, 38, 50, 255)
BRONZE = (104, 82, 48, 255)
BRONZE_LIGHT = (150, 121, 68, 255)
GOLD_DARK = (74, 54, 27, 255)
GOLD = (143, 107, 52, 255)
GOLD_LIGHT = (201, 162, 74, 255)
GOLD_BRIGHT = (231, 194, 104, 255)
CRIMSON_DARK = (44, 11, 15, 255)
CRIMSON = (80, 20, 23, 255)
CRIMSON_LIGHT = (112, 32, 31, 255)
CRIMSON_BRIGHT = (150, 44, 38, 255)
CLEAR = (0, 0, 0, 0)


def chamfer(x0, y0, x1, y1, cut):
    cut = max(0.0, min(cut, (x1 - x0) / 2.0, (y1 - y0) / 2.0))
    return [
        (x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1 - cut),
        (x1 - cut, y1), (x0 + cut, y1), (x0, y1 - cut), (x0, y0 + cut),
    ]


def inset(w, h, d, cut):
    return chamfer(d, d, w - 1 - d, h - 1 - d, cut - d)


def poly(img, pts, fill):
    ImageDraw.Draw(img).polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=fill)


def outline_pts(img, pts, color, width=1):
    closed = list(pts) + [pts[0]]
    ImageDraw.Draw(img).line(
        [(int(round(x)), int(round(y))) for x, y in closed], fill=color, width=width
    )


def gradient_in_shape(img, pts, top, bottom):
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=255)
    grad = Image.new("RGBA", (w, h), CLEAR)
    gd = ImageDraw.Draw(grad)
    ys = [p[1] for p in pts]
    y0, y1 = min(ys), max(ys)
    for y in range(int(y0), int(y1) + 1):
        t = (y - y0) / max(1.0, y1 - y0)
        color = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        gd.line([(0, y), (w, y)], fill=color)
    img.paste(grad, (0, 0), mask)


def diamond(cx, cy, r):
    return [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]


def draw_boss(img, cx, cy, r, rim=GOLD_LIGHT, jewel=CRIMSON_BRIGHT, dark=OUTLINE):
    poly(img, diamond(cx, cy, r + 1), dark)
    poly(img, diamond(cx, cy, r), rim)
    d = ImageDraw.Draw(img)
    d.point((cx, cy), fill=jewel)
    if r >= 3:
        poly(img, diamond(cx, cy, r - 2), (rim[0] // 2, rim[1] // 2, rim[2] // 2, 255))
        poly(img, diamond(cx, cy, r - 3), jewel)
        d.point((cx, cy), fill=(255, 214, 150, 255))
    elif r == 2:
        d.point((cx, cy), fill=(255, 214, 150, 255))


def make_panel():
    size, cut = 56, 8
    img = Image.new("RGBA", (size, size), CLEAR)
    for d, color in [
        (0, OUTLINE), (1, GOLD), (2, GOLD), (3, GOLD_DARK), (4, OUTLINE),
        (5, IRON_LIGHT), (6, IRON), (7, IRON_DARK), (8, STONE_LIGHT),
    ]:
        poly(img, inset(size, size, d, cut), color)
    gradient_in_shape(img, inset(size, size, 9, cut), STONE_DARK, STONE)
    # Gold highlight on the upper-left bevel.
    dr = ImageDraw.Draw(img)
    dr.line([(cut + 1, 1), (size - cut - 1, 1)], fill=GOLD_BRIGHT)
    dr.line([(2, cut), (2, size - cut)], fill=GOLD_BRIGHT)
    dr.line([(cut, size - 2), (size - cut, size - 2)], fill=GOLD_DARK)
    dr.line([(size - 2, cut), (size - 2, size - cut)], fill=GOLD_DARK)
    # Inner engraved hairline.
    outline_pts(img, inset(size, size, 12, cut), (110, 86, 48, 150))
    outline_pts(img, inset(size, size, 13, cut), (6, 5, 9, 150))
    for cx, cy in [(12, 12), (size - 13, 12), (12, size - 13), (size - 13, size - 13)]:
        draw_boss(img, cx, cy, 3)
    img.save(OUT_DIR / "panel.png")


def make_panel_inset():
    size, cut = 32, 5
    img = Image.new("RGBA", (size, size), CLEAR)
    for d, color in [
        (0, OUTLINE), (1, IRON), (2, IRON_DARK), (3, OUTLINE),
    ]:
        poly(img, inset(size, size, d, cut), color)
    gradient_in_shape(img, inset(size, size, 4, cut), (10, 8, 12, 255), (25, 21, 29, 255))
    dr = ImageDraw.Draw(img)
    dr.line([(cut + 3, 4), (size - cut - 4, 4)], fill=(4, 3, 6, 200))
    dr.line([(4, cut + 3), (4, size - cut - 4)], fill=(4, 3, 6, 160))
    outline_pts(img, inset(size, size, 5, cut), (64, 53, 46, 90))
    img.save(OUT_DIR / "panel_inset.png")


def _button_base(size, cut):
    img = Image.new("RGBA", (size, size), CLEAR)
    poly(img, inset(size, size, 0, cut), OUTLINE)
    return img


def _finish_button(img, size, cut, name, top, bottom, rim_a, rim_b, highlight, jewel):
    poly(img, inset(size, size, 1, cut), rim_a)
    poly(img, inset(size, size, 2, cut), rim_b)
    poly(img, inset(size, size, 3, cut), OUTLINE)
    inner = inset(size, size, 4, cut)
    gradient_in_shape(img, inner, top, bottom)
    dr = ImageDraw.Draw(img)
    dr.line([(cut + 5, 5), (size - cut - 6, 5)], fill=highlight)
    dr.line([(5, cut + 5), (5, size - cut - 6)], fill=highlight)
    outline_pts(img, inset(size, size, 5, cut), (5, 4, 7, 170))
    for cx, cy in [(10, 10), (size - 11, 10), (10, size - 11), (size - 11, size - 11)]:
        draw_boss(img, cx, cy, 2, rim=rim_a, jewel=jewel)
    img.save(OUT_DIR / name)


def make_buttons():
    size, cut = 48, 8
    states = {
        "normal": dict(
            top=(50, 43, 54, 255), bottom=(29, 25, 34, 255),
            rim_a=BRONZE_LIGHT, rim_b=BRONZE, highlight=(124, 101, 60, 190),
            jewel=GOLD,
        ),
        "hover": dict(
            top=(64, 55, 68, 255), bottom=(38, 32, 44, 255),
            rim_a=GOLD_BRIGHT, rim_b=GOLD_LIGHT, highlight=(236, 200, 112, 220),
            jewel=GOLD_BRIGHT,
        ),
        "pressed": dict(
            top=(19, 15, 23, 255), bottom=(34, 28, 39, 255),
            rim_a=GOLD, rim_b=GOLD_DARK, highlight=(92, 74, 44, 150),
            jewel=GOLD_DARK,
        ),
        "disabled": dict(
            top=(27, 24, 30, 255), bottom=(23, 20, 26, 255),
            rim_a=(62, 55, 58, 255), rim_b=(48, 42, 46, 255), highlight=(52, 46, 50, 140),
            jewel=(66, 58, 55, 255),
        ),
    }
    primary_states = {
        "normal": dict(
            top=CRIMSON_LIGHT, bottom=CRIMSON_DARK,
            rim_a=GOLD_LIGHT, rim_b=GOLD_DARK, highlight=(176, 70, 58, 210),
            jewel=GOLD_BRIGHT,
        ),
        "hover": dict(
            top=CRIMSON_BRIGHT, bottom=CRIMSON,
            rim_a=GOLD_BRIGHT, rim_b=GOLD_LIGHT, highlight=(214, 96, 78, 230),
            jewel=(255, 226, 150, 255),
        ),
        "pressed": dict(
            top=(34, 8, 11, 255), bottom=(62, 16, 20, 255),
            rim_a=GOLD, rim_b=GOLD_DARK, highlight=(118, 40, 36, 170),
            jewel=GOLD_DARK,
        ),
        "disabled": dict(
            top=(38, 25, 29, 255), bottom=(31, 21, 25, 255),
            rim_a=(86, 72, 58, 255), rim_b=(62, 52, 46, 255), highlight=(66, 50, 48, 140),
            jewel=(86, 74, 60, 255),
        ),
    }
    for state, spec in states.items():
        img = _button_base(size, cut)
        _finish_button(img, size, cut, f"button_{state}.png", **spec)
    for state, spec in primary_states.items():
        img = _button_base(size, cut)
        _finish_button(img, size, cut, f"button_primary_{state}.png", **spec)
    # Focus ring: transparent centre, bright gold outline drawn over the button.
    img = Image.new("RGBA", (size, size), CLEAR)
    poly(img, inset(size, size, 0, cut), GOLD_BRIGHT)
    poly(img, inset(size, size, 1, cut), OUTLINE)
    poly(img, inset(size, size, 2, cut), GOLD_BRIGHT)
    poly(img, inset(size, size, 3, cut), CLEAR)
    img.save(OUT_DIR / "button_focus.png")


def make_ribbon():
    w, h = 160, 56
    img = Image.new("RGBA", (w, h), CLEAR)
    cx, cy = w / 2.0, h / 2.0
    body = [
        (14, 0), (146, 0), (160, 10), (147, 28), (160, 46), (146, 56),
        (14, 56), (0, 46), (13, 28), (0, 10),
    ]

    def scale(d):
        sx = 1.0 - d / cx
        sy = 1.0 - d / cy
        return [(cx + (x - cx) * sx, cy + (y - cy) * sy) for x, y in body]

    poly(img, scale(0), OUTLINE)
    poly(img, scale(1.5), GOLD)
    poly(img, scale(2.5), GOLD_DARK)
    poly(img, scale(3.5), OUTLINE)
    inner = scale(4.5)
    gradient_in_shape(img, inner, (42, 34, 42, 255), (18, 14, 20, 255))
    # Gold piping near the top and bottom edges and velvet speckle.
    dr = ImageDraw.Draw(img)
    dr.line([(20, 8), (140, 8)], fill=(150, 116, 58, 200))
    dr.line([(20, h - 9), (140, h - 9)], fill=(92, 68, 36, 220))
    dr.line([(20, 10), (140, 10)], fill=(6, 5, 8, 170))
    draw_boss(img, 22, 28, 3)
    draw_boss(img, w - 23, 28, 3)
    img.save(OUT_DIR / "ribbon.png")


def make_slider_assets():
    w, h = 24, 12
    track = Image.new("RGBA", (w, h), CLEAR)
    for d, color in [(0, OUTLINE), (1, IRON), (2, IRON_DARK), (3, OUTLINE)]:
        poly(track, inset(w, h, d, 4), color)
    gradient_in_shape(track, inset(w, h, 4, 4), (6, 5, 8, 255), (24, 20, 28, 255))
    track.save(OUT_DIR / "slider_track.png")

    fill = Image.new("RGBA", (w, h), CLEAR)
    poly(fill, inset(w, h, 0, 4), OUTLINE)
    poly(fill, inset(w, h, 1, 4), GOLD_DARK)
    gradient_in_shape(fill, inset(w, h, 2, 4), CRIMSON_LIGHT, CRIMSON_DARK)
    ImageDraw.Draw(fill).line([(4, 3), (w - 5, 3)], fill=(190, 78, 62, 220))
    fill.save(OUT_DIR / "slider_fill.png")

    for name, rim, shade, jewel in [
        ("grabber.png", GOLD_LIGHT, GOLD_DARK, CRIMSON_BRIGHT),
        ("grabber_hl.png", GOLD_BRIGHT, GOLD, (214, 74, 58, 255)),
    ]:
        gw, gh = 16, 24
        g = Image.new("RGBA", (gw, gh), CLEAR)
        gd = ImageDraw.Draw(g)
        poly(g, diamond(8, 12, 7), OUTLINE)
        poly(g, diamond(8, 12, 6), rim)
        poly(g, [(8, 12), (13, 12), (8, 17), (3, 12)], shade)
        gd.line([(8, 7), (12, 12)], fill=(255, 228, 168, 200))
        poly(g, diamond(8, 12, 3), OUTLINE)
        poly(g, diamond(8, 12, 2), jewel)
        gd.point((8, 12), fill=(255, 224, 176, 255))
        g.save(OUT_DIR / name)


def make_divider():
    w, h = 320, 9
    img = Image.new("RGBA", (w, h), CLEAR)
    dr = ImageDraw.Draw(img)
    # Quantized alpha keeps the fade inside a small, deliberate pixel palette.
    for x in range(8, 148):
        t = (x - 8) / 140.0
        a = int(round((30 + 180 * t) / 24.0)) * 24
        dr.point((x, 4), fill=(201, 162, 74, a))
        if x < 130:
            dr.point((x, 5), fill=(20, 15, 18, a // 2 // 12 * 12))
    for x in range(172, 312):
        t = (312 - x) / 140.0
        a = int(round((30 + 180 * t) / 24.0)) * 24
        dr.point((x, 4), fill=(201, 162, 74, a))
        if x > 190:
            dr.point((x, 5), fill=(20, 15, 18, a // 2 // 12 * 12))
    draw_boss(img, 160, 4, 4)
    for cx in (150, 170):
        poly(img, diamond(cx, 4, 1), GOLD_LIGHT)
    img.save(OUT_DIR / "divider.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    make_panel()
    make_panel_inset()
    make_buttons()
    make_ribbon()
    make_slider_assets()
    make_divider()
    for path in sorted(OUT_DIR.glob("*.png")):
        print(f"wrote {path.relative_to(OUT_DIR.parent.parent)} ({path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
