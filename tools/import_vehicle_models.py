#!/usr/bin/env python3
"""Import the five supplied top-down vehicle renders and produce body masks."""
from __future__ import annotations

from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
VEHICLE_DIR = ROOT / "assets" / "vehicles"
SOURCE_DIR = VEHICLE_DIR / "source"
MASK_DIR = VEHICLE_DIR / "paint_masks"
SIZE = (768, 432)

USER_MODELS = {
    "racecar": ("racecar.webp", "red"),
    "pickup": ("pickup.webp", "blue"),
    "offroader": ("offroader.webp", "green"),
    "taxi": ("taxi.webp", "yellow"),
    "boat": ("boat.webp", "boat"),
}


def border_background_mask(rgb: Image.Image, threshold: int = 244) -> np.ndarray:
    """Find near-white background connected to the canvas edge, not white body panels."""
    pixels = np.asarray(rgb.convert("RGB"), dtype=np.uint8)
    low = pixels.min(axis=2).astype(np.int16)
    high = pixels.max(axis=2).astype(np.int16)
    candidate = (low >= threshold) & ((high - low) <= 18)
    height, width = candidate.shape
    seen = np.zeros((height, width), dtype=bool)
    queue: deque[tuple[int, int]] = deque()
    for x in range(width):
        if candidate[0, x]:
            seen[0, x] = True
            queue.append((0, x))
        if candidate[height - 1, x] and not seen[height - 1, x]:
            seen[height - 1, x] = True
            queue.append((height - 1, x))
    for y in range(height):
        if candidate[y, 0] and not seen[y, 0]:
            seen[y, 0] = True
            queue.append((y, 0))
        if candidate[y, width - 1] and not seen[y, width - 1]:
            seen[y, width - 1] = True
            queue.append((y, width - 1))
    while queue:
        y, x = queue.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < height and 0 <= nx < width and candidate[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                queue.append((ny, nx))
    return seen


def components(mask: np.ndarray) -> list[np.ndarray]:
    height, width = mask.shape
    seen = np.zeros((height, width), dtype=bool)
    result: list[np.ndarray] = []
    for y, x in np.argwhere(mask):
        y, x = int(y), int(x)
        if seen[y, x]:
            continue
        stack = [(y, x)]
        seen[y, x] = True
        points: list[tuple[int, int]] = []
        while stack:
            cy, cx = stack.pop()
            points.append((cy, cx))
            for ny in range(max(0, cy - 1), min(height, cy + 2)):
                for nx in range(max(0, cx - 1), min(width, cx + 2)):
                    if mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
        result.append(np.asarray(points, dtype=np.int32))
    return result


def paint_mask_for_color(rgb: Image.Image, alpha: np.ndarray, kind: str) -> np.ndarray:
    hsv = np.asarray(rgb.convert("HSV"), dtype=np.uint8)
    hue = hsv[:, :, 0].astype(np.int16)
    sat = hsv[:, :, 1].astype(np.int16)
    val = hsv[:, :, 2].astype(np.int16)
    if kind == "red":
        raw = ((hue <= 12) | (hue >= 245)) & (sat >= 70) & (val >= 50)
    elif kind == "blue":
        raw = (hue >= 132) & (hue <= 190) & (sat >= 60) & (val >= 35)
    elif kind == "green":
        raw = (hue >= 48) & (hue <= 112) & (sat >= 55) & (val >= 30)
    else:
        raw = (hue >= 18) & (hue <= 48) & (sat >= 65) & (val >= 65)
    raw &= alpha > 0
    parts = components(raw)
    if not parts:
        raise RuntimeError(f"no paint-colored regions found for {kind}")
    largest = max(len(part) for part in parts)
    keep = np.zeros(raw.shape, dtype=bool)
    minimum = max(80, int(largest * 0.008))
    for part in parts:
        if len(part) >= minimum:
            keep[part[:, 0], part[:, 1]] = True
    return keep


def boat_hull_mask(rgb: Image.Image, alpha: np.ndarray) -> np.ndarray:
    """Keep the light outer hull/deck, excluding cockpit, seats, dashboard and motor."""
    outer = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(outer)
    draw.polygon(
        [(384, 1), (414, 52), (447, 112), (465, 170), (470, 294), (461, 337), (445, 374),
         (322, 374), (307, 338), (299, 294), (303, 170), (320, 112), (352, 52)],
        fill=255,
    )
    cockpit = Image.new("L", SIZE, 0)
    ImageDraw.Draw(cockpit).polygon(
        [(323, 130), (443, 130), (444, 330), (324, 330)], fill=255
    )
    outer_mask = np.asarray(outer, dtype=np.uint8) > 0
    outer_mask &= np.asarray(cockpit, dtype=np.uint8) == 0
    hsv = np.asarray(rgb.convert("HSV"), dtype=np.uint8)
    sat = hsv[:, :, 1].astype(np.int16)
    val = hsv[:, :, 2].astype(np.int16)
    light_hull = (sat <= 145) & (val >= 145)
    return outer_mask & light_hull & (alpha > 0)


def make_output(source: Path, vehicle_id: str, kind: str) -> None:
    original = ImageOps.exif_transpose(Image.open(source)).convert("RGB")
    if original.size != SIZE:
        raise ValueError(f"{source.name} expected {SIZE}, got {original.size}")
    bg = border_background_mask(original, 247 if kind == "boat" else 242)
    rgba = original.convert("RGBA")
    rgba.putalpha(Image.fromarray(np.where(bg, 0, 255).astype(np.uint8), "L"))
    alpha = np.asarray(rgba.getchannel("A"), dtype=np.uint8)
    if kind == "boat":
        paint = boat_hull_mask(original, alpha)
    else:
        paint = paint_mask_for_color(original, alpha, kind)

    rotated = rgba.transpose(Image.Transpose.ROTATE_270)
    rotated_paint = Image.fromarray(paint.astype(np.uint8) * 255, "L").transpose(Image.Transpose.ROTATE_270)
    bbox = rotated.getchannel("A").getbbox()
    if bbox is None:
        raise RuntimeError(f"{vehicle_id} became empty after background removal")
    pad = 20
    left = max(0, bbox[0] - pad)
    top = max(0, bbox[1] - pad)
    right = min(rotated.width, bbox[2] + pad)
    bottom = min(rotated.height, bbox[3] + pad)
    assert left <= bbox[0] and top <= bbox[1] and right >= bbox[2] and bottom >= bbox[3], f"{vehicle_id} alpha bounds would be cropped"
    body = rotated.crop((left, top, right, bottom))
    mask = rotated_paint.crop((left, top, right, bottom))
    scale = min(640.0 / body.width, 270.0 / body.height)
    target = (max(1, round(body.width * scale)), max(1, round(body.height * scale)))
    body = body.resize(target, Image.Resampling.LANCZOS)
    mask = mask.resize(target, Image.Resampling.LANCZOS)

    output = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    output_mask = Image.new("L", SIZE, 0)
    x = (SIZE[0] - target[0]) // 2
    y = (SIZE[1] - target[1]) // 2
    output.alpha_composite(body, (x, y))
    output_mask.paste(mask, (x, y))
    wake = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    if vehicle_id == "boat":
        wake_draw = ImageDraw.Draw(wake)
        for index in range(9):
            x0 = 34 + index * 79
            x1 = min(744, x0 + 92 + (index % 3) * 21)
            offset = (index % 4) * 5
            for base_y in (78, 342):
                y = base_y + offset if base_y < 200 else base_y - offset
                points = [(x0, y), (x0 + 18, y - 3), (x0 + 37, y + 2), (x0 + 58, y - 2), (x1, y + 1)]
                wake_draw.line(points, fill=(116, 207, 231, 82), width=3)
    shadow = output.getchannel("A").filter(ImageFilter.GaussianBlur(8)).point(lambda a: round(a * 0.28))
    shadow_layer = Image.new("RGBA", SIZE, (8, 12, 16, 0))
    shadow_layer.putalpha(shadow)
    shifted = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    shifted.alpha_composite(wake)
    shifted.alpha_composite(shadow_layer, (0, 7))
    shifted.alpha_composite(output)
    output = shifted
    output_mask = output_mask.filter(ImageFilter.GaussianBlur(0.35))
    output_mask.putalpha if False else None
    output_mask = Image.composite(output_mask, Image.new("L", SIZE, 0), output.getchannel("A"))

    output.save(VEHICLE_DIR / f"{vehicle_id}.png", optimize=True)
    output_mask.save(MASK_DIR / f"{vehicle_id}.png", optimize=True)
    coverage = sum(value > 40 for value in output_mask.get_flattened_data())
    print(f"{vehicle_id}: sprite={output.getbbox()} paint={coverage} px source={source.name}")


def main() -> None:
    MASK_DIR.mkdir(parents=True, exist_ok=True)
    for vehicle_id, (filename, kind) in USER_MODELS.items():
        source = SOURCE_DIR / filename
        if not source.is_file():
            raise FileNotFoundError(source)
        make_output(source, vehicle_id, kind)


if __name__ == "__main__":
    main()
