"""Generate committed 256x256 PNG illustrations for seeded Uzbek dishes and ingredients."""

from __future__ import annotations

import hashlib
import math
from pathlib import Path
import struct
import sys
import zlib

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.core.media import ingredient_image_slug
from app.core.uzbek import normalize_uzbek_latin
from app.db.seed_data import SEED_DISHES, SEED_INGREDIENTS


CATEGORY_PALETTES: dict[str, tuple[tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]]] = {
    "palov": ((248, 224, 178), (229, 152, 56), (173, 88, 36)),
    "shorva": ((246, 222, 206), (217, 108, 67), (120, 154, 72)),
    "kasha": ((246, 236, 204), (218, 178, 92), (168, 114, 52)),
    "nonushta": ((245, 236, 212), (232, 168, 72), (128, 168, 86)),
    "pishiriq": ((248, 228, 198), (212, 134, 62), (146, 82, 34)),
    "kabob": ((244, 216, 198), (192, 82, 52), (112, 148, 74)),
    "salat": ((222, 244, 224), (86, 172, 98), (218, 92, 74)),
    "ichimlik": ((222, 240, 246), (78, 164, 198), (232, 178, 66)),
    "sutli": ((230, 242, 248), (120, 176, 212), (242, 202, 104)),
    "non": ((248, 232, 204), (214, 154, 74), (164, 104, 46)),
    "asosiy": ((244, 226, 206), (206, 114, 62), (104, 156, 82)),
    "gazak": ((234, 244, 218), (132, 178, 78), (214, 136, 62)),
}


def _png_chunk(tag: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(tag + data) & 0xFFFFFFFF
    return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", crc)


def _clamp_u8(val: float) -> int:
    return max(0, min(255, int(round(val))))


def _blend(base: tuple[float, float, float], fg: tuple[float, float, float], alpha: float) -> tuple[float, float, float]:
    inv = 1.0 - alpha
    return (
        base[0] * inv + fg[0] * alpha,
        base[1] * inv + fg[1] * alpha,
        base[2] * inv + fg[2] * alpha,
    )


def _render_food_png(
    key: str,
    palette: tuple[tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]],
    *,
    is_dish: bool,
    size: int = 256,
) -> bytes:
    bg_rgb, primary_rgb, accent_rgb = palette
    digest = hashlib.sha256(key.encode("utf-8")).digest()
    tint_shift = ((digest[0] % 21) - 10) * 1.4
    p_rgb = (
        max(20, min(245, primary_rgb[0] + tint_shift)),
        max(20, min(245, primary_rgb[1] - tint_shift * 0.4)),
        max(20, min(245, primary_rgb[2] + ((digest[1] % 19) - 9))),
    )
    a_rgb = (
        max(20, min(245, accent_rgb[0] + ((digest[2] % 17) - 8))),
        max(20, min(245, accent_rgb[1] + ((digest[3] % 17) - 8))),
        max(20, min(245, accent_rgb[2])),
    )
    cx = cy = size / 2.0
    outer_r = size * (0.41 if is_dish else 0.36)
    inner_r = outer_r * (0.77 if is_dish else 0.80)

    # Deterministic garnish dots
    garnishes: list[tuple[float, float, float, tuple[float, float, float]]] = []
    for idx in range(5):
        angle = (digest[4 + idx] / 255.0) * math.tau
        dist = inner_r * (0.18 + (digest[9 + idx] / 255.0) * 0.56)
        gx = cx + math.cos(angle) * dist
        gy = cy + math.sin(angle) * dist
        gr = size * (0.042 + (digest[14 + idx] % 4) * 0.012)
        col = a_rgb if idx % 2 == 0 else (250.0, 244.0, 224.0)
        garnishes.append((gx, gy, gr, col))

    rows = bytearray()
    for y in range(size):
        rows.append(0)  # PNG filter type None
        dy = y - cy
        grad_t = y / (size - 1)
        bg_row = (
            bg_rgb[0] * (1.0 - grad_t * 0.14),
            bg_rgb[1] * (1.0 - grad_t * 0.14),
            bg_rgb[2] * (1.0 - grad_t * 0.10),
        )
        for x in range(size):
            dx = x - cx
            dist = math.hypot(dx, dy)
            col = bg_row

            # Soft drop shadow under plate/badge
            shadow_d = math.hypot(dx, dy - size * 0.025)
            if shadow_d < outer_r * 1.07:
                s_alpha = max(0.0, min(0.16, (outer_r * 1.07 - shadow_d) / (size * 0.08)))
                col = _blend(col, (60.0, 42.0, 28.0), s_alpha)

            # Plate / circle base
            if dist <= outer_r + 1.2:
                edge_a = max(0.0, min(1.0, outer_r + 1.0 - dist))
                rim_col = (252.0, 250.0, 246.0) if is_dish else (248.0, 252.0, 248.0)
                col = _blend(col, rim_col, edge_a)

            # Rim ring
            if inner_r < dist <= outer_r * 0.91:
                ring_d = abs(dist - (inner_r + outer_r * 0.91) * 0.5)
                ring_a = max(0.0, 0.22 - ring_d / (size * 0.06))
                col = _blend(col, p_rgb, ring_a)

            # Food / ingredient center fill with gentle highlight
            if dist <= inner_r + 1.0:
                fill_a = max(0.0, min(1.0, inner_r + 1.0 - dist))
                hl = max(0.0, 1.0 - math.hypot(dx + inner_r * 0.28, dy + inner_r * 0.28) / (inner_r * 1.25))
                center_col = (
                    min(255.0, p_rgb[0] + hl * 28.0),
                    min(255.0, p_rgb[1] + hl * 28.0),
                    min(255.0, p_rgb[2] + hl * 22.0),
                )
                col = _blend(col, center_col, fill_a)

                # Inner swirl / texture for dishes or botanical leaf arc for ingredients
                if is_dish:
                    swirl = math.sin((dx * 0.09) + (dy * 0.07) + (digest[0] * 0.1))
                    if swirl > 0.45:
                        col = _blend(col, a_rgb, min(0.32, (swirl - 0.45) * 0.6))
                else:
                    leaf_d = abs((dx * 0.7 - dy * 0.7))
                    if leaf_d < size * 0.012 and dist < inner_r * 0.68:
                        col = _blend(col, (255.0, 255.0, 255.0), 0.35)

                for gx, gy, gr, gcol in garnishes:
                    gd = math.hypot(x - gx, y - gy)
                    if gd <= gr + 1.0:
                        ga = max(0.0, min(0.9, gr + 0.8 - gd))
                        col = _blend(col, gcol, ga)

            rows.extend((_clamp_u8(col[0]), _clamp_u8(col[1]), _clamp_u8(col[2])))

    raw = zlib.compress(bytes(rows), level=9)
    ihdr = struct.pack("!IIBBBBB", size, size, 8, 2, 0, 0, 0)  # 8-bit RGB
    return b"\x89PNG\r\n\x1a\n" + _png_chunk(b"IHDR", ihdr) + _png_chunk(b"IDAT", raw) + _png_chunk(b"IEND", b"")


def _ingredient_palette(row: dict[str, object]) -> tuple[tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]]:
    allergen = row.get("allergen")
    kcal = float(row.get("kcal", 0))
    if allergen == "sut":
        return CATEGORY_PALETTES["sutli"]
    if allergen == "yong'oq":
        return ((246, 232, 212), (176, 114, 64), (218, 174, 108))
    if allergen == "baliq":
        return ((224, 240, 248), (82, 152, 198), (118, 186, 116))
    if kcal <= 55:
        return CATEGORY_PALETTES["salat"]
    if kcal >= 320:
        return CATEGORY_PALETTES["kasha"]
    return CATEGORY_PALETTES["asosiy"]


def main() -> None:
    dishes_dir = BACKEND_ROOT / "static" / "images" / "dishes"
    ingredients_dir = BACKEND_ROOT / "static" / "images" / "ingredients"
    dishes_dir.mkdir(parents=True, exist_ok=True)
    ingredients_dir.mkdir(parents=True, exist_ok=True)

    for dish in SEED_DISHES:
        slug = str(dish["slug"])
        category = str(dish.get("category", "asosiy"))
        palette = CATEGORY_PALETTES.get(category, CATEGORY_PALETTES["asosiy"])
        png_bytes = _render_food_png(slug, palette, is_dish=True)
        (dishes_dir / f"{slug}.png").write_bytes(png_bytes)

    for ing in SEED_INGREDIENTS:
        norm = normalize_uzbek_latin(str(ing["name_uz"]))
        slug = ingredient_image_slug(norm)
        palette = _ingredient_palette(ing)
        png_bytes = _render_food_png(slug, palette, is_dish=False)
        (ingredients_dir / f"{slug}.png").write_bytes(png_bytes)

    print(f"Generated {len(SEED_DISHES)} dish PNGs and {len(SEED_INGREDIENTS)} ingredient PNGs.")


if __name__ == "__main__":
    main()
