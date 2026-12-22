from pathlib import Path
import math

from PIL import Image, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
SIZE = 512


def make_table() -> Image.Image:
    image = Image.new("RGBA", (SIZE, SIZE), (102, 57, 34, 255))
    pixels = image.load()
    for y in range(SIZE):
        for x in range(SIZE):
            shade = int(10 * math.sin(y / 54.0) + 5 * math.sin(x / 47.0 + y / 81.0))
            pixels[x, y] = (max(0, 133 + shade), max(0, 78 + shade), max(0, 48 + shade), 255)
    draw = ImageDraw.Draw(image, "RGBA")
    for y in (126, 258, 390):
        draw.line((0, y, SIZE, y), fill=(53, 28, 19, 170), width=5)
        draw.line((0, y + 4, SIZE, y + 4), fill=(221, 160, 102, 70), width=2)
    for plank in range(4):
        left = (plank * 137 + 43) % 512
        seam_y = (plank * 149 + 74) % 480 + 16
        draw.line((left, seam_y, left + 92, seam_y), fill=(50, 29, 20, 130), width=4)
        draw.line((left + 3, seam_y + 5, left + 87, seam_y + 5), fill=(234, 178, 116, 50), width=2)
    for i in range(42):
        x = (i * 83 + 17) % SIZE
        y = (i * 47 + 23) % SIZE
        length = 20 + (i * 19) % 72
        color = (54, 29, 20, 42) if i % 2 else (244, 191, 131, 35)
        draw.arc((x, y, x + length, y + 16), 185, 345, fill=color, width=2)
    return image


def add_table_items(image: Image.Image) -> Image.Image:
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer, "RGBA")
    # Small ceramic plate, partly tucked under the car's rear corner.
    draw.ellipse((35, 40, 174, 166), fill=(25, 16, 12, 95))
    draw.ellipse((28, 29, 168, 160), fill=(231, 224, 206, 255), outline=(250, 245, 228, 255), width=7)
    draw.ellipse((42, 42, 154, 147), fill=(194, 183, 162, 255), outline=(246, 239, 218, 255), width=5)
    draw.ellipse((52, 51, 144, 138), fill=(228, 220, 199, 255))
    # A coffee mug at the upper-right, with coffee surface and clear handle.
    draw.ellipse((381, 35, 503, 153), fill=(30, 18, 12, 100))
    draw.ellipse((378, 26, 492, 140), fill=(243, 234, 212, 255), outline=(255, 249, 235, 255), width=6)
    draw.ellipse((395, 43, 475, 123), fill=(89, 49, 29, 255), outline=(203, 178, 142, 255), width=5)
    draw.arc((469, 54, 523, 112), -100, 100, fill=(246, 238, 219, 255), width=11)
    draw.arc((408, 52, 460, 103), 205, 325, fill=(228, 185, 128, 220), width=4)
    # A few toasted crumbs add tabletop context without cluttering small icon sizes.
    for x, y, r in [(75, 414, 6), (97, 429, 4), (121, 411, 5), (405, 393, 5), (425, 412, 4), (390, 427, 3)]:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=(67, 35, 22, 220), outline=(191, 130, 75, 190), width=2)
    return Image.alpha_composite(image, layer)


def main() -> None:
    icon = add_table_items(make_table())
    car = Image.open(ASSETS / "vehicles" / "racecar.png").convert("RGBA")
    car = ImageOps.contain(car, (385, 218), method=Image.Resampling.LANCZOS)
    car = car.rotate(-24, resample=Image.Resampling.BICUBIC, expand=True)
    alpha = car.getchannel("A")
    shadow = Image.new("RGBA", car.size, (18, 10, 7, 0))
    shadow.putalpha(alpha.point(lambda value: int(value * 0.62)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(10))
    x = (SIZE - car.width) // 2 + 3
    y = (SIZE - car.height) // 2 + 22
    icon.alpha_composite(shadow, (x + 12, y + 16))
    icon.alpha_composite(car, (x, y))
    border = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    ImageDraw.Draw(border).rounded_rectangle((7, 7, SIZE - 8, SIZE - 8), radius=52, outline=(255, 238, 201, 140), width=5)
    icon = Image.alpha_composite(icon, border)

    icon_path = ASSETS / "icon.png"
    ico_path = ASSETS / "icon.ico"
    icon.save(icon_path, optimize=True)
    icon.save(ico_path, format="ICO", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print(f"Generated {icon_path} and {ico_path}; sizes: 512x512 PNG, ICO 16–256 px")


if __name__ == "__main__":
    main()
