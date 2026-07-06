#!/usr/bin/env python3

from __future__ import annotations

from pathlib import Path

from PIL import Image


SOURCE_FILES = [
    ("water_base", "art/environments/guiran_town_pixel_v2/tiles/sprites/env_guiran_tile_v2_06.png"),
    ("water_bank_straight", "art/environments/guiran_town_pixel_v2/tiles/sprites/env_guiran_tile_v2_07.png"),
    ("water_bank_cove", "art/environments/guiran_town_pixel_v2/tiles/sprites/env_guiran_tile_v2_08.png"),
    ("river_rock", "art/environments/guiran_town_pixel_v2/tiles/sprites/env_guiran_tile_v2_17.png"),
    ("river_rock_cluster", "art/environments/guiran_town_pixel_v2/tiles/sprites/env_guiran_tile_v2_18.png"),
    ("lily_pad", "art/environments/guiran_town_pixel_v2/tiles/sprites/env_guiran_tile_v2_19.png"),
]

OUTPUT_DIR = Path("art/environments/guiran_town_pixel_v2/tilesets/water")
OUTPUT_SHEET = OUTPUT_DIR / "env_guiran_tileset_water_river_v1.png"
OUTPUT_MANIFEST = OUTPUT_DIR / "env_guiran_tileset_water_river_v1_manifest.txt"
TILE_SIZE = 160
BG_THRESHOLD = 18


def color_distance(a: tuple[int, int, int], b: tuple[int, int, int]) -> int:
    return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])


def strip_background(image: Image.Image) -> Image.Image:
    rgba = image.convert("RGBA")
    pixels = rgba.load()
    background = pixels[0, 0][:3]
    min_x = rgba.width
    min_y = rgba.height
    max_x = -1
    max_y = -1

    for y in range(rgba.height):
        for x in range(rgba.width):
            r, g, b, a = pixels[x, y]
            if a <= 8:
                pixels[x, y] = (r, g, b, 0)
                continue
            if color_distance((r, g, b), background) <= BG_THRESHOLD:
                pixels[x, y] = (r, g, b, 0)
                continue

            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)

    if max_x < min_x or max_y < min_y:
        raise RuntimeError("Failed to isolate foreground tile.")

    return rgba.crop((min_x, min_y, max_x + 1, max_y + 1))


def fit_tile(image: Image.Image) -> Image.Image:
    return image.resize((TILE_SIZE, TILE_SIZE), Image.Resampling.LANCZOS)


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    variants_dir = OUTPUT_DIR / "variants"
    variants_dir.mkdir(parents=True, exist_ok=True)

    sheet = Image.new("RGBA", (TILE_SIZE * len(SOURCE_FILES), TILE_SIZE), (0, 0, 0, 0))
    manifest_lines: list[str] = []

    for index, (name, rel_path) in enumerate(SOURCE_FILES):
        source = Image.open(rel_path)
        cropped = strip_background(source)
        fitted = fit_tile(cropped)
        output_variant = variants_dir / f"env_guiran_tile_water_{name}_v1.png"
        fitted.save(output_variant)
        sheet.paste(fitted, (index * TILE_SIZE, 0), fitted)
        manifest_lines.append(f"{index}: {name} -> {output_variant.as_posix()}")

    sheet.save(OUTPUT_SHEET)
    OUTPUT_MANIFEST.write_text("\n".join(manifest_lines) + "\n", encoding="utf-8")

    print(f"Wrote {OUTPUT_SHEET}")
    print(f"Wrote {OUTPUT_MANIFEST}")


if __name__ == "__main__":
    main()
