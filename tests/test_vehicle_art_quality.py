from __future__ import annotations

from itertools import combinations
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
VEHICLES = ["racecar", "pickup", "taxi", "offroader"]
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


def assert_body_only_mask(vehicle_id: str, image: Image.Image, mask: Image.Image) -> None:
    alpha = image.getchannel("A")
    hsv = image.convert("RGB").convert("HSV")
    dark_count = 0
    neutral_count = 0
    painted_count = 0
    for rgba, hsv_pixel, mask_value in zip(image.get_flattened_data(), hsv.get_flattened_data(), mask.get_flattened_data()):
        if mask_value <= 40:
            continue
        painted_count += 1
        if hsv_pixel[1] < 55 and hsv_pixel[2] < 150:
            dark_count += 1
        if hsv_pixel[1] < 45 and hsv_pixel[2] > 170:
            neutral_count += 1
    assert painted_count > 1000, f"{vehicle_id} should have a substantial paintable body"
    if vehicle_id == "boat":
        assert dark_count / painted_count < 0.06, "boat hull mask should not tint the dark motor"
        x1, y0, x2, y1 = 0, int(0.34 * image.height), int(0.20 * image.width), int(0.66 * image.height)
        motor_pixels = 0
        masked_motor = 0
        for y in range(y0, y1):
            for x in range(x1, x2):
                rgba = image.getpixel((x, y))
                if rgba[3] > 170 and max(rgba[:3]) < 125:
                    motor_pixels += 1
                    masked_motor += mask.getpixel((x, y)) > 40
        assert motor_pixels > 500 and masked_motor / motor_pixels < 0.01, "boat recolor mask must leave the outboard motor unchanged"
    else:
        assert dark_count / painted_count < 0.025, f"{vehicle_id} mask must preserve low-saturation windows and wheels"
        assert neutral_count / painted_count < 0.10, f"{vehicle_id} mask must preserve bright lights and labels"
    for y in range(image.height):
        for x in range(image.width):
            if alpha.getpixel((x, y)) == 0:
                assert mask.getpixel((x, y)) == 0, f"{vehicle_id} mask must not extend outside the vehicle"


def main() -> None:
    for removed_id in ("sports_car", "van"):
        for removed_path in [
            ROOT / "assets" / "vehicles" / f"{removed_id}.png",
            ROOT / "assets" / "vehicles" / "paint_masks" / f"{removed_id}.png",
        ]:
            assert not removed_path.exists(), f"removed vehicle asset must not remain: {removed_path.name}"
    images: dict[str, Image.Image] = {}
    shapes: dict[str, list[int]] = {}
    for vehicle_id in ALL_IDS:
        path = ROOT / "assets" / "vehicles" / f"{vehicle_id}.png"
        image = Image.open(path).convert("RGBA")
        assert image.size == EXPECTED_SIZE, f"{vehicle_id} must retain 768x432 sprite size"
        assert image.getchannel("A").getbbox() is not None, f"{vehicle_id} art must not be empty"
        assert image.getpixel((0, 0))[3] == 0, f"{vehicle_id} background must be transparent"
        mask_path = ROOT / "assets" / "vehicles" / "paint_masks" / f"{vehicle_id}.png"
        assert mask_path.is_file(), f"{vehicle_id} needs a body-only recolor mask"
        mask = Image.open(mask_path).convert("L")
        assert mask.size == EXPECTED_SIZE, f"{vehicle_id} paint mask must match its sprite"
        mask_pixels = mask.get_flattened_data()
        assert 0.025 < sum(value > 40 for value in mask_pixels) / len(mask_pixels) < 0.62, f"{vehicle_id} paint mask must isolate body paint"
        assert all(mask.getpixel(point) == 0 for point in [(0, 0), (767, 0), (0, 431), (767, 431)]), f"{vehicle_id} mask must exclude transparent corners"
        if vehicle_id in {"racecar", "pickup", "taxi", "offroader", "boat"}:
            paint_box = mask.getbbox()
            assert paint_box is not None, f"{vehicle_id} needs visible paintable body pixels"
            left, top, right, bottom = paint_box
            assert min(left, top, EXPECTED_SIZE[0] - right, EXPECTED_SIZE[1] - bottom) >= 48, f"{vehicle_id} body needs safe transparent margins so it cannot look clipped"
        assert_body_only_mask(vehicle_id, image, mask)
        images[vehicle_id] = image
        shapes[vehicle_id] = silhouette(image)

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
    assert sum(a != b for a, b in zip(shapes["boat"], shapes["racecar"])) / len(shapes["boat"]) > 0.045, "boat silhouette must read as a hull, not a car; motor and wake are checked separately"
    print("PASS: five same-size transparent sprites, body-only paint masks, distinct car silhouettes, boat motor and surrounding wake")


if __name__ == "__main__":
    main()
