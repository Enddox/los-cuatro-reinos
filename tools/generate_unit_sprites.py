"""Generate original 24x24 pixel-art unit sprites for Los Cuatro Reinos.

Blue units face right, red units are mirrored to face left.
Run from the project root:
    python tools/generate_unit_sprites.py
"""

from pathlib import Path
from PIL import Image, ImageDraw

ART = 24
OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "units"
PREVIEW_PATH = Path(r"C:\Users\Aleja\AppData\Local\Temp\opencode\reinos_units_preview.png")

OUTLINE = (10, 16, 22, 255)
STEEL_LIGHT = (210, 220, 224, 255)
STEEL = (150, 166, 176, 255)
STEEL_DARK = (88, 104, 116, 255)
LEATHER = (124, 86, 56, 255)
LEATHER_DARK = (78, 52, 34, 255)
SKIN = (226, 174, 126, 255)
SKIN_SHADE = (180, 126, 86, 255)
GOLD = (224, 178, 80, 255)
GOLD_DARK = (154, 114, 46, 255)
WOOD = (158, 110, 64, 255)
BONE = (226, 218, 196, 255)
WHITE = (246, 244, 234, 255)

TEAMS = {
    "blue": {"main": (64, 139, 196, 255), "light": (116, 194, 236, 255), "dark": (35, 84, 128, 255), "trim": (160, 218, 244, 255)},
    "red": {"main": (198, 82, 68, 255), "light": (242, 134, 108, 255), "dark": (122, 44, 42, 255), "trim": (252, 178, 150, 255)},
}


def rect(draw: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, color) -> None:
    draw.rectangle((x0, y0, x1, y1), fill=color)


def poly(draw: ImageDraw.ImageDraw, points, color) -> None:
    draw.polygon(points, fill=color)


def build_warrior(team: dict) -> Image.Image:
    image = Image.new("RGBA", (ART, ART), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)

    # Legs and boots.
    rect(d, 7, 17, 10, 21, LEATHER)
    rect(d, 13, 17, 16, 21, LEATHER)
    rect(d, 7, 20, 10, 21, LEATHER_DARK)
    rect(d, 13, 20, 16, 21, LEATHER_DARK)
    rect(d, 6, 21, 11, 22, LEATHER_DARK)
    rect(d, 13, 21, 18, 22, LEATHER_DARK)
    rect(d, 6, 22, 10, 22, OUTLINE)
    rect(d, 14, 22, 17, 22, OUTLINE)

    # Tunic skirt and tabard.
    poly(d, [(6, 16), (17, 16), (18, 19), (13, 20), (11, 20), (5, 19)], team["dark"])
    rect(d, 10, 16, 13, 19, team["main"])
    rect(d, 11, 17, 12, 19, team["light"])

    # Torso, chest plate, arms.
    rect(d, 7, 9, 16, 16, team["main"])
    rect(d, 7, 10, 8, 15, team["light"])
    rect(d, 15, 10, 16, 16, team["dark"])
    rect(d, 9, 10, 14, 14, STEEL)
    rect(d, 9, 10, 14, 11, STEEL_LIGHT)
    rect(d, 13, 12, 14, 14, STEEL_DARK)
    rect(d, 11, 10, 12, 16, team["main"])
    rect(d, 11, 10, 11, 14, team["light"])
    rect(d, 8, 15, 15, 16, LEATHER)
    rect(d, 11, 15, 12, 16, GOLD)
    rect(d, 16, 11, 18, 13, team["main"])
    rect(d, 17, 12, 18, 13, LEATHER)

    # Shoulders/pauldrons.
    rect(d, 4, 8, 7, 11, STEEL)
    rect(d, 4, 8, 6, 9, STEEL_LIGHT)
    rect(d, 4, 11, 7, 11, STEEL_DARK)
    rect(d, 5, 7, 7, 8, team["light"])
    rect(d, 16, 8, 19, 10, STEEL)
    rect(d, 16, 8, 18, 9, STEEL_LIGHT)
    rect(d, 16, 10, 19, 10, STEEL_DARK)
    rect(d, 16, 7, 18, 8, team["light"])

    # Shield on the left side.
    d.ellipse((1, 9, 9, 19), fill=STEEL_DARK)
    d.ellipse((2, 10, 8, 18), fill=team["main"])
    d.ellipse((3, 11, 7, 17), fill=team["dark"])
    rect(d, 4, 13, 6, 15, GOLD)
    rect(d, 3, 11, 4, 12, team["light"])
    rect(d, 2, 12, 2, 16, STEEL)

    # Sword arm and blade.
    rect(d, 18, 11, 19, 13, STEEL)
    poly(d, [(18, 11), (22, 4), (23, 5), (19, 13)], STEEL_LIGHT)
    rect(d, 19, 11, 20, 12, WHITE)
    rect(d, 17, 13, 20, 14, GOLD)
    rect(d, 19, 12, 20, 14, GOLD_DARK)
    rect(d, 17, 15, 18, 16, LEATHER_DARK)

    # Head, face, helmet and plume.
    rect(d, 9, 5, 14, 9, SKIN)
    rect(d, 9, 8, 11, 9, SKIN_SHADE)
    rect(d, 12, 6, 13, 7, OUTLINE)
    rect(d, 11, 8, 12, 8, SKIN_SHADE)
    rect(d, 8, 6, 9, 9, STEEL_DARK)
    rect(d, 14, 6, 15, 8, STEEL_DARK)
    rect(d, 7, 3, 15, 6, STEEL)
    rect(d, 8, 3, 12, 4, STEEL_LIGHT)
    rect(d, 13, 4, 15, 5, STEEL_DARK)
    rect(d, 7, 6, 8, 7, STEEL)
    rect(d, 13, 4, 14, 8, STEEL)
    rect(d, 8, 5, 14, 5, STEEL_DARK)
    rect(d, 8, 2, 13, 3, team["light"])
    rect(d, 7, 1, 10, 2, team["light"])
    rect(d, 8, 1, 11, 1, team["trim"])
    rect(d, 7, 3, 8, 4, team["main"])

    return image


def build_archer(team: dict) -> Image.Image:
    image = Image.new("RGBA", (ART, ART), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)

    # Legs and boots.
    rect(d, 8, 17, 10, 21, LEATHER_DARK)
    rect(d, 13, 17, 15, 21, LEATHER_DARK)
    rect(d, 7, 21, 11, 22, LEATHER_DARK)
    rect(d, 13, 21, 17, 22, LEATHER_DARK)
    rect(d, 7, 22, 10, 22, OUTLINE)
    rect(d, 14, 22, 16, 22, OUTLINE)

    # Cloak and quiver behind the body.
    poly(d, [(5, 9), (8, 8), (8, 18), (4, 18), (3, 14)], team["dark"])
    rect(d, 4, 9, 5, 16, team["main"])
    rect(d, 5, 7, 8, 12, LEATHER)
    rect(d, 5, 7, 6, 11, LEATHER_DARK)
    rect(d, 4, 5, 5, 8, BONE)
    rect(d, 7, 4, 8, 8, BONE)
    rect(d, 4, 4, 5, 5, team["trim"])
    rect(d, 7, 3, 8, 4, team["trim"])

    # Tunic/vest, belt and jerkin.
    rect(d, 8, 9, 15, 16, team["main"])
    rect(d, 8, 10, 9, 15, team["light"])
    rect(d, 14, 10, 15, 16, team["dark"])
    rect(d, 9, 10, 13, 15, LEATHER)
    rect(d, 10, 10, 11, 14, LEATHER_DARK)
    poly(d, [(10, 10), (12, 10), (15, 15), (13, 16)], LEATHER_DARK)
    rect(d, 8, 15, 15, 16, LEATHER_DARK)
    rect(d, 11, 15, 12, 16, GOLD)
    poly(d, [(7, 16), (16, 16), (16, 19), (13, 19), (11, 18), (8, 19)], team["dark"])

    # Hood and face.
    poly(d, [(6, 5), (8, 2), (14, 2), (17, 5), (16, 8), (14, 9), (8, 9)], team["main"])
    poly(d, [(6, 5), (8, 2), (12, 2), (10, 4), (8, 6)], team["light"])
    rect(d, 12, 2, 15, 3, team["trim"])
    rect(d, 9, 4, 10, 8, team["light"])
    rect(d, 14, 4, 16, 7, team["dark"])
    rect(d, 10, 5, 15, 9, SKIN)
    rect(d, 10, 8, 12, 9, SKIN_SHADE)
    rect(d, 13, 6, 14, 7, OUTLINE)
    rect(d, 12, 8, 13, 8, SKIN_SHADE)
    rect(d, 15, 6, 16, 8, team["dark"])
    rect(d, 8, 5, 9, 8, team["dark"])
    rect(d, 7, 4, 8, 6, team["main"])

    # Drawing arm.
    rect(d, 15, 10, 17, 12, LEATHER)
    rect(d, 17, 10, 18, 11, SKIN)
    rect(d, 14, 9, 16, 10, team["main"])

    # Bow, string and arrow.
    wood = WOOD
    bow_points = [(19, 3), (21, 5), (22, 8), (23, 11), (22, 15), (20, 18), (18, 20)]
    d.line(bow_points, fill=wood, width=2)
    d.line([(19, 3), (21, 5), (22, 8)], fill=(198, 150, 94, 255), width=1)
    d.line([(19, 3), (17, 11), (18, 20)], fill=BONE, width=1)
    rect(d, 12, 9, 21, 9, WOOD)
    rect(d, 13, 9, 19, 9, (198, 150, 94, 255))
    rect(d, 22, 8, 22, 10, STEEL_LIGHT)
    rect(d, 21, 9, 21, 9, WHITE)
    rect(d, 12, 8, 12, 10, team["trim"])
    rect(d, 13, 8, 13, 8, team["light"])
    rect(d, 13, 10, 13, 10, team["light"])
    rect(d, 11, 9, 11, 9, BONE)

    return image


def build_mage(team: dict) -> Image.Image:
    image = Image.new("RGBA", (ART, ART), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)

    # Boots.
    rect(d, 8, 21, 11, 22, LEATHER_DARK)
    rect(d, 13, 21, 16, 22, LEATHER_DARK)

    # Robe skirt with front trim.
    poly(d, [(7, 13), (15, 13), (18, 21), (12, 21), (11, 21), (5, 21)], team["dark"])
    rect(d, 8, 13, 15, 20, team["main"])
    rect(d, 8, 14, 9, 20, team["light"])
    rect(d, 14, 14, 15, 20, team["dark"])
    rect(d, 11, 12, 13, 20, team["trim"])
    rect(d, 11, 18, 13, 20, GOLD)
    rect(d, 11, 19, 12, 20, GOLD_DARK)

    # Belt.
    rect(d, 8, 14, 15, 15, LEATHER_DARK)
    rect(d, 11, 14, 12, 15, GOLD)

    # Left arm and hand.
    rect(d, 6, 11, 8, 14, team["main"])
    rect(d, 6, 11, 7, 12, team["light"])
    rect(d, 6, 15, 7, 15, SKIN)

    # Right arm holding the staff.
    rect(d, 14, 11, 18, 13, team["main"])
    rect(d, 14, 11, 16, 11, team["light"])
    rect(d, 18, 11, 19, 13, SKIN)

    # Face and long white beard.
    rect(d, 10, 5, 14, 9, SKIN)
    rect(d, 10, 8, 12, 9, SKIN_SHADE)
    rect(d, 13, 6, 14, 7, OUTLINE)
    rect(d, 11, 8, 12, 8, SKIN_SHADE)
    poly(d, [(9, 9), (15, 9), (15, 12), (13, 14), (11, 14), (9, 12)], WHITE)
    rect(d, 10, 11, 13, 13, BONE)
    rect(d, 9, 9, 15, 10, WHITE)
    rect(d, 11, 12, 12, 13, WHITE)

    # Pointed hood with rune and brim.
    poly(d, [(8, 8), (9, 4), (13, 1), (16, 4), (16, 8), (14, 8), (12, 5), (10, 8)], team["dark"])
    poly(d, [(9, 5), (13, 2), (14, 5), (11, 7)], team["main"])
    rect(d, 9, 4, 10, 5, team["light"])
    rect(d, 7, 7, 17, 8, team["main"])
    rect(d, 8, 7, 11, 7, team["light"])
    rect(d, 14, 7, 17, 8, team["dark"])
    rect(d, 12, 1, 13, 2, team["trim"])
    rect(d, 10, 5, 11, 6, GOLD)

    # Staff with glowing orb.
    rect(d, 20, 4, 21, 20, WOOD)
    rect(d, 20, 4, 20, 19, (198, 150, 94, 255))
    rect(d, 20, 21, 21, 22, WOOD)
    d.ellipse((18, 1, 23, 5), fill=team["dark"])
    d.ellipse((19, 1, 22, 4), fill=team["light"])
    rect(d, 20, 2, 20, 2, WHITE)
    rect(d, 21, 3, 21, 3, team["trim"])

    return image


def build_rogue(team: dict) -> Image.Image:
    image = Image.new("RGBA", (ART, ART), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)

    # Slim legs and soft boots.
    rect(d, 8, 17, 10, 21, LEATHER_DARK)
    rect(d, 13, 17, 15, 21, LEATHER_DARK)
    rect(d, 7, 21, 11, 22, LEATHER_DARK)
    rect(d, 13, 21, 17, 22, LEATHER_DARK)
    rect(d, 7, 22, 10, 22, OUTLINE)
    rect(d, 14, 22, 16, 22, OUTLINE)

    # Short hooded cloak behind the body.
    poly(d, [(4, 9), (8, 8), (8, 18), (4, 18), (2, 14)], team["dark"])
    rect(d, 4, 9, 5, 16, team["main"])
    rect(d, 3, 12, 4, 14, team["light"])

    # Light leather jerkin, belt and split skirt.
    rect(d, 8, 9, 15, 16, team["main"])
    rect(d, 8, 10, 9, 15, team["light"])
    rect(d, 14, 10, 15, 16, team["dark"])
    rect(d, 9, 10, 13, 15, LEATHER)
    rect(d, 10, 10, 11, 14, LEATHER_DARK)
    poly(d, [(10, 10), (12, 10), (15, 15), (13, 16)], LEATHER_DARK)
    rect(d, 8, 15, 15, 16, LEATHER_DARK)
    rect(d, 11, 15, 12, 16, GOLD)
    poly(d, [(7, 16), (16, 16), (16, 19), (13, 18), (11, 19), (8, 19)], team["dark"])

    # Hood and half mask.
    poly(d, [(6, 5), (8, 2), (14, 2), (17, 5), (16, 9), (14, 10), (8, 10)], team["main"])
    poly(d, [(6, 5), (8, 2), (12, 2), (10, 4), (8, 6)], team["light"])
    rect(d, 12, 2, 15, 3, team["trim"])
    rect(d, 9, 4, 10, 8, team["light"])
    rect(d, 14, 4, 16, 8, team["dark"])
    rect(d, 10, 5, 15, 8, SKIN)
    rect(d, 10, 8, 14, 9, LEATHER_DARK)
    rect(d, 12, 6, 13, 7, OUTLINE)
    rect(d, 15, 5, 16, 8, team["dark"])
    rect(d, 8, 5, 9, 8, team["dark"])

    # Dagger arm on the right, small blade ready.
    rect(d, 15, 10, 17, 12, LEATHER)
    rect(d, 17, 10, 18, 11, SKIN)
    rect(d, 14, 9, 16, 10, team["main"])
    rect(d, 18, 10, 19, 11, GOLD)
    poly(d, [(18, 9), (22, 5), (23, 6), (19, 11)], STEEL_LIGHT)
    rect(d, 21, 5, 22, 6, WHITE)

    # Off-hand dagger low on the left.
    rect(d, 5, 12, 7, 14, LEATHER)
    rect(d, 3, 15, 4, 16, SKIN)
    poly(d, [(2, 17), (0, 21), (1, 22), (4, 18)], STEEL)
    rect(d, 2, 16, 4, 17, GOLD_DARK)

    return image


def build_lancer(team: dict) -> Image.Image:
    image = Image.new("RGBA", (ART, ART), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)

    # Legs and boots.
    rect(d, 8, 17, 10, 21, LEATHER_DARK)
    rect(d, 13, 17, 15, 21, LEATHER_DARK)
    rect(d, 7, 21, 11, 22, LEATHER_DARK)
    rect(d, 13, 21, 17, 22, LEATHER_DARK)
    rect(d, 7, 22, 10, 22, OUTLINE)
    rect(d, 14, 22, 16, 22, OUTLINE)

    # Tunic skirt and scale torso.
    poly(d, [(6, 16), (17, 16), (18, 19), (13, 20), (11, 20), (5, 19)], team["dark"])
    rect(d, 10, 16, 13, 19, team["main"])
    rect(d, 7, 9, 16, 16, team["main"])
    rect(d, 7, 10, 8, 15, team["light"])
    rect(d, 16, 10, 16, 16, team["dark"])
    rect(d, 9, 10, 14, 15, STEEL)
    rect(d, 9, 10, 14, 11, STEEL_LIGHT)
    rect(d, 13, 12, 14, 14, STEEL_DARK)
    rect(d, 10, 12, 12, 12, STEEL_DARK)
    rect(d, 11, 14, 12, 14, STEEL_DARK)
    rect(d, 8, 15, 15, 16, LEATHER)
    rect(d, 11, 15, 12, 16, GOLD)

    # Round pauldrons.
    rect(d, 4, 8, 7, 11, STEEL)
    rect(d, 4, 8, 6, 9, STEEL_LIGHT)
    rect(d, 4, 11, 7, 11, STEEL_DARK)
    rect(d, 5, 7, 7, 8, team["light"])
    rect(d, 16, 8, 19, 10, STEEL)
    rect(d, 16, 8, 18, 9, STEEL_LIGHT)
    rect(d, 16, 10, 19, 10, STEEL_DARK)
    rect(d, 16, 7, 18, 8, team["light"])

    # Small round shield on the left.
    d.ellipse((1, 10, 8, 17), fill=STEEL_DARK)
    d.ellipse((2, 11, 7, 16), fill=team["main"])
    d.ellipse((3, 12, 6, 15), fill=team["dark"])
    rect(d, 4, 13, 5, 14, GOLD)

    # Helmet, face and crest.
    rect(d, 9, 5, 14, 9, SKIN)
    rect(d, 9, 8, 11, 9, SKIN_SHADE)
    rect(d, 12, 6, 13, 7, OUTLINE)
    rect(d, 11, 8, 12, 8, SKIN_SHADE)
    rect(d, 8, 5, 9, 9, STEEL_DARK)
    rect(d, 14, 5, 15, 9, STEEL_DARK)
    rect(d, 8, 3, 15, 6, STEEL)
    rect(d, 9, 3, 12, 4, STEEL_LIGHT)
    rect(d, 13, 4, 15, 5, STEEL_DARK)
    rect(d, 12, 3, 13, 8, STEEL_DARK)
    rect(d, 9, 2, 13, 3, team["light"])
    rect(d, 8, 1, 10, 2, team["light"])
    rect(d, 9, 0, 11, 1, team["trim"])

    # Right arm grips the long spear.
    rect(d, 16, 11, 18, 13, team["main"])
    rect(d, 18, 11, 19, 13, SKIN)
    rect(d, 15, 10, 17, 11, team["light"])

    # Long spear with steel tip and banner tassel.
    rect(d, 21, 4, 22, 22, WOOD)
    rect(d, 21, 4, 21, 21, (198, 150, 94, 255))
    poly(d, [(21, 0), (19, 4), (21, 5), (23, 4)], STEEL_LIGHT)
    rect(d, 21, 2, 21, 4, WHITE)
    rect(d, 20, 5, 22, 6, team["trim"])
    rect(d, 20, 6, 20, 9, team["main"])
    rect(d, 22, 6, 22, 8, team["dark"])

    return image


def build_healer(team: dict) -> Image.Image:
    image = Image.new("RGBA", (ART, ART), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)

    # Boots.
    rect(d, 8, 21, 11, 22, LEATHER_DARK)
    rect(d, 13, 21, 16, 22, LEATHER_DARK)

    # Long robe with pale apron and gold trim.
    poly(d, [(7, 13), (15, 13), (18, 21), (12, 21), (11, 21), (5, 21)], team["dark"])
    rect(d, 8, 13, 15, 20, team["main"])
    rect(d, 8, 14, 9, 20, team["light"])
    rect(d, 14, 14, 15, 20, team["dark"])
    rect(d, 10, 12, 13, 20, BONE)
    rect(d, 11, 13, 12, 19, WHITE)
    rect(d, 11, 16, 12, 17, GOLD_DARK)
    rect(d, 10, 19, 13, 20, team["trim"])
    rect(d, 8, 14, 15, 15, LEATHER_DARK)
    rect(d, 11, 14, 12, 15, GOLD)

    # Left arm with satchel.
    rect(d, 6, 11, 8, 14, team["main"])
    rect(d, 6, 11, 7, 12, team["light"])
    rect(d, 6, 15, 7, 15, SKIN)
    rect(d, 4, 16, 6, 19, LEATHER)
    rect(d, 4, 16, 6, 16, LEATHER_DARK)
    rect(d, 5, 17, 5, 18, GOLD_DARK)

    # Right arm holding the staff.
    rect(d, 14, 11, 18, 13, team["main"])
    rect(d, 14, 11, 16, 11, team["light"])
    rect(d, 18, 11, 19, 13, SKIN)

    # Hood, face and pale veil.
    rect(d, 10, 5, 14, 9, SKIN)
    rect(d, 10, 8, 12, 9, SKIN_SHADE)
    rect(d, 13, 6, 14, 7, OUTLINE)
    rect(d, 11, 8, 12, 8, SKIN_SHADE)
    poly(d, [(7, 8), (9, 3), (13, 1), (17, 4), (17, 8), (15, 9), (12, 6), (9, 9)], team["dark"])
    poly(d, [(9, 5), (13, 2), (14, 5), (11, 7)], team["main"])
    rect(d, 9, 4, 10, 5, team["light"])
    rect(d, 9, 9, 15, 11, BONE)
    rect(d, 10, 10, 14, 11, WHITE)
    rect(d, 7, 8, 17, 9, team["main"])
    rect(d, 8, 8, 11, 8, team["light"])
    rect(d, 14, 8, 17, 9, team["dark"])
    rect(d, 12, 1, 13, 2, team["trim"])
    rect(d, 12, 10, 13, 13, GOLD)

    # Staff with a warm lantern-like orb.
    rect(d, 20, 4, 21, 21, WOOD)
    rect(d, 20, 4, 20, 20, (198, 150, 94, 255))
    rect(d, 20, 21, 21, 22, WOOD)
    d.ellipse((18, 1, 23, 5), fill=GOLD_DARK)
    d.ellipse((19, 1, 22, 4), fill=GOLD)
    rect(d, 20, 2, 20, 2, WHITE)
    rect(d, 21, 3, 21, 3, WHITE)
    rect(d, 21, 4, 21, 7, team["trim"])

    return image


def add_outline(image: Image.Image) -> Image.Image:
    pixels = image.load()
    result = image.copy()
    out = result.load()
    for y in range(ART):
        for x in range(ART):
            if pixels[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < ART and 0 <= ny < ART and pixels[nx, ny][3] != 0:
                    out[x, y] = OUTLINE
                    break
    return result


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (ART * 6, ART * 2), (48, 78, 69, 255))
    names = ["warrior", "archer", "mage", "rogue", "lancer", "healer"]
    builders = {
        "warrior": build_warrior, "archer": build_archer, "mage": build_mage,
        "rogue": build_rogue, "lancer": build_lancer, "healer": build_healer,
    }
    x_pos = 0
    for team_name, team in TEAMS.items():
        for cls_name in names:
            image = builders[cls_name](team)
            image = add_outline(image)
            if team_name == "red":
                image = image.transpose(Image.FLIP_LEFT_RIGHT)
            path = OUTPUT_DIR / f"{team_name}_{cls_name}.png"
            image.save(path)
            sheet.alpha_composite(image, (x_pos * ART, 0 if team_name == "blue" else ART))
            x_pos += 1
            print(f"wrote {path}")
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    preview = sheet.resize((sheet.width * 8, sheet.height * 8), Image.NEAREST)
    preview.save(PREVIEW_PATH)
    print(f"preview {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
