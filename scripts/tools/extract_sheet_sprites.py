#!/usr/bin/env python3

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image


def color_distance(a: tuple[int, int, int], b: tuple[int, int, int]) -> int:
    return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])


def build_mask(image: Image.Image, threshold: int) -> list[list[bool]]:
    rgba = image.convert("RGBA")
    width, height = rgba.size
    pixels = rgba.load()
    background = pixels[0, 0][:3]
    mask = [[False] * width for _ in range(height)]

    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a <= 8:
                continue
            if color_distance((r, g, b), background) > threshold:
                mask[y][x] = True

    return mask


def connected_components(mask: list[list[bool]], min_area: int) -> list[tuple[int, int, int, int]]:
    height = len(mask)
    width = len(mask[0]) if height else 0
    visited = [[False] * width for _ in range(height)]
    components: list[tuple[int, int, int, int]] = []

    for y in range(height):
        for x in range(width):
            if not mask[y][x] or visited[y][x]:
                continue

            queue = deque([(x, y)])
            visited[y][x] = True
            min_x = max_x = x
            min_y = max_y = y
            area = 0

            while queue:
                cx, cy = queue.popleft()
                area += 1
                min_x = min(min_x, cx)
                max_x = max(max_x, cx)
                min_y = min(min_y, cy)
                max_y = max(max_y, cy)

                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < width and 0 <= ny < height and mask[ny][nx] and not visited[ny][nx]:
                        visited[ny][nx] = True
                        queue.append((nx, ny))

            if area >= min_area:
                components.append((min_x, min_y, max_x + 1, max_y + 1))

    components.sort(key=lambda item: (item[1], item[0]))
    return components


def main() -> None:
    parser = argparse.ArgumentParser(description="Extract sprites from a sheet with flat background or alpha.")
    parser.add_argument("input", type=Path)
    parser.add_argument("output_dir", type=Path)
    parser.add_argument("--prefix", required=True)
    parser.add_argument("--threshold", type=int, default=30)
    parser.add_argument("--min-area", type=int, default=128)
    parser.add_argument("--padding", type=int, default=4)
    parser.add_argument("--remove-background", action="store_true")
    args = parser.parse_args()

    image = Image.open(args.input).convert("RGBA")
    width, height = image.size
    pixels = image.load()
    background = pixels[0, 0][:3]
    mask = build_mask(image, args.threshold)
    components = connected_components(mask, args.min_area)

    args.output_dir.mkdir(parents=True, exist_ok=True)

    manifest_lines = []
    for index, (min_x, min_y, max_x, max_y) in enumerate(components, start=1):
        left = max(0, min_x - args.padding)
        top = max(0, min_y - args.padding)
        right = min(width, max_x + args.padding)
        bottom = min(height, max_y + args.padding)
        cropped = image.crop((left, top, right, bottom))
        if args.remove_background:
            cropped_pixels = cropped.load()
            for cy in range(cropped.height):
                for cx in range(cropped.width):
                    r, g, b, a = cropped_pixels[cx, cy]
                    if a > 8 and color_distance((r, g, b), background) <= args.threshold:
                        cropped_pixels[cx, cy] = (r, g, b, 0)
        filename = f"{args.prefix}_{index:02d}.png"
        cropped.save(args.output_dir / filename)
        manifest_lines.append(f"{filename}: {left},{top},{right-left},{bottom-top}")

    manifest_path = args.output_dir / f"{args.prefix}_manifest.txt"
    manifest_path.write_text("\n".join(manifest_lines) + ("\n" if manifest_lines else ""), encoding="utf-8")

    print(f"Extracted {len(components)} sprites to {args.output_dir}")
    print(f"Manifest: {manifest_path}")


if __name__ == "__main__":
    main()
