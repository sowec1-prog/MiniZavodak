from __future__ import annotations

from itertools import combinations
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
VEHICLES = ["racecar", "pickup", "taxi", "offroader", "sports_car", "van"]
ALL_IDS = VEHICLES + ["boat"]
EXPECTED_SIZE = (768, 432)


def blue_glass(pixel: tuple[int, int, int, int]) -> bool:
    red, green, blue, alpha = pixel
    return alpha > 220 and blue > green * 1.03 and green > red * 1.18 and green / max(blue, 1) > 0.70 and max(red, green, blue) < 90


def glass_fraction(image: Image.Image, box: tuple[float, float, float, float]) -> float:
    x0, y0, x1, y1 = box
    crop = image.crop((int(x0 * image.width), int(y0 * image.height), int(x1 * image.width), int(y1 * image.height)))
    return sum(blue_glass(pixel) for pixel in crop.get_flattened_data()) / max(1, crop.width * crop.height)


def silhouette(image: Image.Image) -> list[int]:
    alpha = image.getchannel("A").resize((96, 54), Image.Resampling.NEAREST)
    return [int(value > 100) for value in alpha.get_flattened_data()]


def main() -> None:
    images: dict[str, Image.Image] = {}
    shapes: dict[str, list[int]] = {}
    for vehicle_id in ALL_IDS:
        path = ROOT / "assets" / "vehicles" / f"{vehicle_id}.png"
        image = Image.open(path).convert("RGBA")
        assert image.size == EXPECTED_SIZE, f"{vehicle_id} must retain 768x432 sprite size"
        assert image.getchannel("A").getbbox() is not None, f"{vehicle_id} art must not be empty"
        images[vehicle_id] = image
        shapes[vehicle_id] = silhouette(image)

    for vehicle_id in VEHICLES:
        image = images[vehicle_id]
        center_roof = glass_fraction(image, (0.43, 0.33, 0.69, 0.67))
        front_windshield = glass_fraction(image, (0.70, 0.32, 0.89, 0.68))
        assert center_roof < 0.025, f"{vehicle_id} roof should be painted, not a row of dark windows ({center_roof:.1%})"
        assert front_windshield > 0.06, f"{vehicle_id} needs one visible front windshield ({front_windshield:.1%})"

    for first, second in combinations(VEHICLES, 2):
        different = sum(a != b for a, b in zip(shapes[first], shapes[second])) / len(shapes[first])
        assert different > 0.012, f"{first} and {second} silhouettes should be recognizably distinct ({different:.1%})"

    boat = images["boat"]
    # The stern needs a dark motor mass, and translucent cyan pixels need to extend beyond the hull as waves.
    motor = boat.crop((0, int(0.34 * boat.height), int(0.20 * boat.width), int(0.66 * boat.height)))
    motor_pixels = [p for p in motor.get_flattened_data() if p[3] > 170 and max(p[:3]) < 125]
    assert len(motor_pixels) > 500, "boat should have a visible stern motor, not a car nose"
    waves = 0
    for y in list(range(0, int(0.27 * boat.height))) + list(range(int(0.73 * boat.height), boat.height)):
        for p in (boat.getpixel((x, y)) for x in range(boat.width)):
            if p[3] > 65 and p[1] > p[0] * 1.3 and p[2] > p[1] * 1.05:
                waves += 1
    assert waves > 100, "boat sprite should include light-blue waves around its hull"
    assert sum(a != b for a, b in zip(shapes["boat"], shapes["racecar"])) / len(shapes["boat"]) > 0.06, "boat silhouette must read as a hull, not a car"
    print("PASS: seven same-size sprites, painted roofs with one windshield, distinct car silhouettes, boat motor and surrounding waves")


if __name__ == "__main__":
    main()
