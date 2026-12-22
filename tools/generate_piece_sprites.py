"""Generate original 24x24 pixel-art chess piece sprites as PNG files.

Run from the project root:
    python tools/generate_piece_sprites.py
"""

from pathlib import Path
import math
from PIL import Image

ART_SIZE = 24
SCALE = 24.0
CENTER = 12.0
OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "pieces"
PREVIEW_PATH = Path(r"C:\Users\Aleja\AppData\Local\Temp\opencode\chess_sprites_preview.png")

# Reuse the normalized silhouette language of the original vector pieces.
PAWN_BODY = [(-0.16, 0.34), (-0.10, 0.23), (-0.07, 0.12), (-0.12, 0.07), (0.12, 0.07),
             (0.07, 0.12), (0.10, 0.23), (0.16, 0.34), (0.21, 0.39), (0.17, 0.43),
             (-0.17, 0.43), (-0.21, 0.39)]
ROOK_SHAPE = [(-0.22, 0.34), (-0.17, 0.16), (-0.17, -0.13), (-0.23, -0.13), (-0.23, -0.33),
              (-0.12, -0.33), (-0.12, -0.24), (-0.04, -0.24), (-0.04, -0.33), (0.04, -0.33),
              (0.04, -0.24), (0.12, -0.24), (0.12, -0.33), (0.23, -0.33), (0.23, -0.13),
              (0.17, -0.13), (0.17, 0.16), (0.22, 0.34), (0.27, 0.39), (0.23, 0.43),
              (-0.23, 0.43), (-0.27, 0.39)]
KNIGHT_SHAPE = [(-0.17, 0.34), (-0.23, 0.24), (-0.25, 0.10), (-0.20, -0.03), (-0.25, -0.13),
                (-0.14, -0.10), (-0.19, -0.23), (-0.07, -0.17), (-0.05, -0.30), (0.06, -0.22),
                (0.15, -0.33), (0.19, -0.18), (0.31, -0.07), (0.35, 0.04), (0.26, 0.09),
                (0.14, 0.05), (0.08, 0.16), (0.10, 0.27), (0.22, 0.34), (0.27, 0.39),
                (0.23, 0.43), (-0.23, 0.43), (-0.27, 0.39)]
BISHOP_SHAPE = [(-0.19, 0.34), (-0.13, 0.22), (-0.10, 0.08), (-0.17, 0.03), (-0.13, -0.08),
                (-0.09, -0.22), (0.0, -0.34), (0.09, -0.22), (0.13, -0.08), (0.17, 0.03),
                (0.10, 0.08), (0.13, 0.22), (0.19, 0.34), (0.24, 0.39), (0.20, 0.43),
                (-0.20, 0.43), (-0.24, 0.39)]
QUEEN_SHAPE = [(-0.24, 0.34), (-0.17, 0.22), (-0.12, 0.08), (-0.20, 0.03), (-0.26, -0.12),
               (-0.15, -0.03), (-0.14, -0.25), (-0.05, -0.10), (0.0, -0.31), (0.05, -0.10),
               (0.14, -0.25), (0.15, -0.03), (0.26, -0.12), (0.20, 0.03), (0.12, 0.08),
               (0.17, 0.22), (0.24, 0.34), (0.28, 0.39), (0.24, 0.43), (-0.24, 0.43),
               (-0.28, 0.39)]
KING_SHAPE = [(-0.24, 0.34), (-0.17, 0.22), (-0.12, 0.08), (-0.19, 0.03), (-0.24, -0.10),
              (-0.15, -0.06), (-0.10, -0.20), (-0.06, -0.10), (-0.06, -0.23), (-0.16, -0.23),
              (-0.16, -0.31), (-0.06, -0.31), (-0.06, -0.41), (0.06, -0.41), (0.06, -0.31),
              (0.16, -0.31), (0.16, -0.23), (0.06, -0.23), (0.06, -0.10), (0.10, -0.20),
              (0.15, -0.06), (0.24, -0.10), (0.19, 0.03), (0.12, 0.08), (0.17, 0.22),
              (0.24, 0.34), (0.28, 0.39), (0.24, 0.43), (-0.24, 0.43), (-0.28, 0.39)]

PIECES = {
    "pawn": [("poly", PAWN_BODY), ("circle", (0.0, -0.085, 0.16))],
    "rook": [("poly", ROOK_SHAPE)],
    "knight": [("poly", KNIGHT_SHAPE)],
    "bishop": [("poly", BISHOP_SHAPE), ("circle", (0.0, -0.355, 0.052))],
    "queen": [("poly", QUEEN_SHAPE)] + [
        ("circle", (cx, cy, 0.066)) for cx, cy in
        [(-0.25, -0.125), (-0.135, -0.245), (0.0, -0.30), (0.135, -0.245), (0.25, -0.125)]
    ],
    "king": [("poly", KING_SHAPE)],
}

PALETTES = {
    "white": {
        "outline": (42, 28, 18, 255),
        "shade": (196, 174, 133, 255),
        "main": (243, 230, 200, 255),
        "highlight": (255, 250, 234, 255),
        "accent": (228, 166, 78, 255),
    },
    "black": {
        "outline": (5, 10, 15, 255),
        "shade": (17, 27, 37, 255),
        "main": (42, 57, 71, 255),
        "highlight": (111, 145, 166, 255),
        "accent": (224, 120, 90, 255),
    },
}


def point_in_polygon(x: float, y: float, points: list[tuple[float, float]]) -> bool:
    inside = False
    j = len(points) - 1
    for i, (xi, yi) in enumerate(points):
        xj, yj = points[j]
        if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi):
            inside = not inside
        j = i
    return inside


def in_any_shape(nx: float, ny: float, shapes: list) -> bool:
    for kind, data in shapes:
        if kind == "poly" and point_in_polygon(nx, ny, data):
            return True
        if kind == "circle":
            cx, cy, radius = data
            if (nx - cx) ** 2 + (ny - cy) ** 2 <= radius ** 2:
                return True
    return False


def line_distance(nx: float, ny: float, ax: float, ay: float, bx: float, by: float) -> float:
    dx, dy = bx - ax, by - ay
    length_sq = dx * dx + dy * dy
    t = max(0.0, min(1.0, ((nx - ax) * dx + (ny - ay) * dy) / length_sq))
    return math.hypot(nx - (ax + t * dx), ny - (ay + t * dy))


def is_detail(piece: str, nx: float, ny: float) -> bool:
    if piece == "pawn":
        return abs(nx) <= 0.115 and 0.045 <= ny <= 0.085
    if piece == "rook":
        return abs(nx) <= 0.165 and (0.145 <= ny <= 0.185 or -0.155 <= ny <= -0.115)
    if piece == "bishop":
        return (abs(nx) <= 0.125 and 0.02 <= ny <= 0.06) or line_distance(
            nx, ny, 0.07, -0.16, -0.035, -0.01) < 0.026
    if piece == "knight":
        eye = (nx - 0.105) ** 2 + (ny + 0.095) ** 2 <= 0.036 ** 2
        nostril = (nx - 0.27) ** 2 + (ny - 0.015) ** 2 <= 0.03 ** 2
        return eye or nostril
    if piece == "queen":
        if abs(nx) <= 0.185 and -0.03 <= ny <= 0.025:
            return True
        for cx, cy in [(-0.25, -0.125), (-0.135, -0.245), (0.0, -0.30), (0.135, -0.245), (0.25, -0.125)]:
            if (nx - cx) ** 2 + (ny - cy) ** 2 <= 0.06 ** 2:
                return True
        return False
    if piece == "king":
        if abs(nx) <= 0.06 and -0.41 <= ny <= -0.10:
            return True
        if abs(nx) <= 0.16 and -0.31 <= ny <= -0.23:
            return True
        return abs(nx) <= 0.17 and 0.02 <= ny <= 0.065
    return False


def generate_sprite(piece: str, color: str) -> Image.Image:
    mask = [[False] * ART_SIZE for _ in range(ART_SIZE)]
    shapes = PIECES[piece]
    for y in range(ART_SIZE):
        for x in range(ART_SIZE):
            nx = (x + 0.5 - CENTER) / SCALE
            ny = (y + 0.5 - CENTER) / SCALE
            mask[y][x] = in_any_shape(nx, ny, shapes)

    def filled(x: int, y: int) -> bool:
        return 0 <= x < ART_SIZE and 0 <= y < ART_SIZE and mask[y][x]

    palette = PALETTES[color]
    image = Image.new("RGBA", (ART_SIZE, ART_SIZE), (0, 0, 0, 0))
    pixels = image.load()
    for y in range(ART_SIZE):
        for x in range(ART_SIZE):
            if not mask[y][x]:
                continue
            If_outline = any(not filled(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if If_outline:
                pixels[x, y] = palette["outline"]
                continue
            nx = (x + 0.5 - CENTER) / SCALE
            ny = (y + 0.5 - CENTER) / SCALE
            if is_detail(piece, nx, ny):
                pixels[x, y] = palette["accent"]
                continue
            highlight = any(not filled(x + dx, y + dy) for dx, dy in ((-2, 0), (-1, -1), (0, -2), (-1, -2), (-2, -1)))
            shade = any(not filled(x + dx, y + dy) for dx, dy in ((2, 0), (1, 1), (0, 2), (1, 2), (2, 1)))
            near_edge = any(not filled(x + dx, y + dy) for dx, dy in ((-3, 0), (0, -3), (3, 0), (0, 3), (2, 2), (-2, -2)))
            if highlight:
                pixels[x, y] = palette["highlight"]
            elif shade or (near_edge and (x + y) % 2 == 0):
                pixels[x, y] = palette["shade"]
            else:
                pixels[x, y] = palette["main"]
    return image


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (ART_SIZE * 6 * 2, ART_SIZE * 4), (30, 52, 52, 255))
    for color_index, color in enumerate(("white", "black")):
        for piece_index, piece in enumerate(("pawn", "rook", "knight", "bishop", "queen", "king")):
            sprite = generate_sprite(piece, color)
            path = OUTPUT_DIR / f"{color}_{piece}.png"
            sprite.save(path)
            preview = sprite.resize((ART_SIZE * 2, ART_SIZE * 2), Image.NEAREST)
            sheet.alpha_composite(preview, (piece_index * ART_SIZE * 2, color_index * ART_SIZE * 2))
            print(f"wrote {path}")
    preview_path = PREVIEW_PATH
    preview_path.parent.mkdir(parents=True, exist_ok=True)
    big = sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST)
    big.save(preview_path)
    print(f"preview {preview_path}")


if __name__ == "__main__":
    main()
