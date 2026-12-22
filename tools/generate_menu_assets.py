from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
BG_DIR = ROOT / "assets" / "backgrounds"
UI_DIR = ROOT / "assets" / "ui"
S = 2
W, H = 1280 * S, 720 * S
RNG = random.Random(20261222)


def system_font(size: int, bold: bool = False, rounded: bool = False) -> ImageFont.FreeTypeFont:
    candidates = []
    if rounded and bold:
        candidates.extend([Path("C:/Windows/Fonts/Candarab.ttf"), Path("C:/Windows/Fonts/ARLRDBD.TTF")])
    if bold:
        candidates.extend([Path("C:/Windows/Fonts/arialbd.ttf"), Path("C:/Windows/Fonts/seguisb.ttf")])
    else:
        candidates.extend([Path("C:/Windows/Fonts/arial.ttf"), Path("C:/Windows/Fonts/segoeui.ttf")])
    for path in candidates:
        if path.exists():
            return ImageFont.truetype(str(path), size)
    return ImageFont.load_default(size=size)


def sp(v: float) -> int:
    return int(round(v * S))


def soft_shadow(image: Image.Image, box: tuple[int, int, int, int], radius: int = 18, alpha: int = 95) -> None:
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0, y0, x1, y1 = box
    d.ellipse((x0, y0, x1, y1), fill=(37, 20, 10, alpha))
    image.alpha_composite(layer.filter(ImageFilter.GaussianBlur(radius)))


def wood_background() -> Image.Image:
    image = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    px = image.load()
    plank_colors = [(131, 77, 43), (143, 87, 50), (122, 70, 40), (151, 94, 55)]
    seams = [0, sp(236), sp(477), sp(716)]
    for y in range(H):
        plank = min(3, max(0, sum(1 for seam in seams[1:] if y >= seam)))
        seam_distance = min(abs(y - seam) for seam in seams[1:])
        shade = 0.88 + 0.10 * (y / H) + 0.10 * math.exp(-((y - sp(110)) / sp(150)) ** 2)
        if seam_distance < sp(3):
            shade *= 0.70
        r, g, b = plank_colors[plank]
        color = (int(r * shade), int(g * shade), int(b * shade), 255)
        ImageDraw.Draw(image).line((0, y, W, y), fill=color)

    d = ImageDraw.Draw(image, "RGBA")
    # Long, irregular wood fibers; keep the grain quiet behind the UI.
    for i in range(120):
        y = RNG.randrange(sp(10), H - sp(10))
        x0 = RNG.randrange(-sp(80), W - sp(120))
        length = RNG.randrange(sp(90), sp(540))
        color = RNG.choice([(66, 34, 20, 18), (255, 207, 142, 20), (89, 46, 26, 22)])
        points = []
        phase = RNG.random() * math.tau
        amplitude = RNG.randrange(sp(1), sp(5))
        for step in range(9):
            x = x0 + length * step / 8
            yy = y + math.sin(phase + step * 0.55) * amplitude
            points.append((int(x), int(yy)))
        d.line(points, fill=color, width=RNG.choice([1, 2, 3]))
    # Occasional knots, subtle and out of the primary text area.
    for x, y, rx, ry in [(1040, 155, 38, 13), (1040, 594, 48, 16), (820, 650, 32, 11)]:
        x, y, rx, ry = map(sp, (x, y, rx, ry))
        for idx in range(3):
            d.ellipse((x - rx + idx * sp(4), y - ry + idx * sp(2), x + rx - idx * sp(4), y + ry - idx * sp(2)), outline=(62, 33, 19, 20), width=sp(1))

    # Soft daylight from the upper-right, then restrained edge falloff.
    light = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(light).ellipse((sp(480), -sp(280), sp(1480), sp(560)), fill=(255, 223, 170, 72))
    image = Image.alpha_composite(image, light.filter(ImageFilter.GaussianBlur(sp(105))))
    vignette = Image.new("L", (W, H), 0)
    vd = ImageDraw.Draw(vignette)
    vd.ellipse((-sp(80), -sp(100), sp(1360), sp(820)), fill=78)
    vignette = ImageOps.invert(vignette.filter(ImageFilter.GaussianBlur(sp(100))))
    shade = Image.new("RGBA", (W, H), (29, 17, 11, 0))
    shade.putalpha(vignette.point(lambda v: int(v * 0.30)))
    image = Image.alpha_composite(image, shade)
    return image


def car_sprite(body: tuple[int, int, int], accent: tuple[int, int, int]) -> Image.Image:
    # Compact 2:1 die-cast silhouette, rendered at 2x before rotating into the scene.
    cw, ch = sp(174), sp(96)
    car = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(car, "RGBA")
    # Rubber tires and bright alloy hubs.
    wheel_y = [sp(12), sp(59)]
    wheel_x = [sp(18), sp(132)]
    for x in wheel_x:
        for y in wheel_y:
            d.rounded_rectangle((x, y, x + sp(27), y + sp(25)), radius=sp(8), fill=(24, 25, 27, 255), outline=(8, 9, 10, 255), width=sp(2))
            d.rounded_rectangle((x + sp(5), y + sp(4), x + sp(22), y + sp(21)), radius=sp(6), fill=(143, 153, 157, 255), outline=(225, 228, 219, 255), width=sp(2))
            d.ellipse((x + sp(10), y + sp(9), x + sp(17), y + sp(16)), fill=(70, 78, 81, 255))
            for bx, by in [(x + sp(8), y + sp(6)), (x + sp(17), y + sp(6)), (x + sp(8), y + sp(17)), (x + sp(17), y + sp(17))]:
                d.ellipse((bx, by, bx + sp(2), by + sp(2)), fill=(230, 230, 220, 230))

    x0, y0, x1, y1 = sp(10), sp(7), sp(164), sp(88)
    body_mask = Image.new("L", car.size, 0)
    ImageDraw.Draw(body_mask).rounded_rectangle((x0, y0, x1, y1), radius=sp(28), fill=255)
    gradient = Image.new("RGBA", car.size, (0, 0, 0, 0))
    gp = gradient.load()
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, y1 - y0)
        highlight = 1.25 - 0.48 * t
        for x in range(x0, x1 + 1):
            glint = 1.0 + 0.13 * math.exp(-((x - sp(62)) / sp(48)) ** 2)
            gp[x, y] = (min(255, int(body[0] * highlight * glint)), min(255, int(body[1] * highlight * glint)), min(255, int(body[2] * highlight * glint)), 255)
    car.alpha_composite(Image.composite(gradient, Image.new("RGBA", car.size, (0, 0, 0, 0)), body_mask))
    d = ImageDraw.Draw(car, "RGBA")
    d.rounded_rectangle((x0, y0, x1, y1), radius=sp(28), outline=(255, 250, 221, 220), width=sp(2))
    # Bumpers, side trim and door seams.
    d.rounded_rectangle((sp(6), sp(28), sp(17), sp(66)), radius=sp(4), fill=(193, 198, 195, 255), outline=(63, 66, 66, 255), width=sp(1))
    d.rounded_rectangle((sp(157), sp(27), sp(168), sp(67)), radius=sp(4), fill=(196, 198, 190, 255), outline=(76, 72, 64, 255), width=sp(1))
    d.line((sp(40), sp(13), sp(40), sp(82)), fill=(65, 50, 37, 170), width=sp(1))
    d.line((sp(126), sp(13), sp(126), sp(82)), fill=(65, 50, 37, 170), width=sp(1))
    d.line((sp(31), sp(47), sp(142), sp(47)), fill=(255, 250, 228, 55), width=sp(1))
    # Glazed windshield, cabin and rear glass.
    glass = (29, 48, 59, 255)
    d.rounded_rectangle((sp(47), sp(16), sp(69), sp(79)), radius=sp(8), fill=glass, outline=(209, 218, 210, 235), width=sp(2))
    d.rounded_rectangle((sp(72), sp(16), sp(112), sp(79)), radius=sp(7), fill=(38, 71, 84, 255), outline=(206, 218, 212, 245), width=sp(2))
    d.rounded_rectangle((sp(115), sp(16), sp(143), sp(79)), radius=sp(8), fill=glass, outline=(209, 218, 210, 235), width=sp(2))
    d.line((sp(53), sp(24), sp(62), sp(24)), fill=(195, 224, 232, 220), width=sp(3))
    d.line((sp(79), sp(24), sp(104), sp(24)), fill=(195, 224, 232, 220), width=sp(3))
    d.line((sp(121), sp(24), sp(135), sp(24)), fill=(195, 224, 232, 220), width=sp(3))
    d.line((sp(79), sp(72), sp(104), sp(72)), fill=(126, 167, 174, 180), width=sp(2))
    # Mirrors, bright headlamps and red rear lamps.
    for y in (sp(15), sp(73)):
        d.ellipse((sp(34), y, sp(43), y + sp(8)), fill=accent + (255,), outline=(255, 244, 211, 255), width=sp(1))
        d.ellipse((sp(144), y, sp(153), y + sp(8)), fill=(255, 224, 137, 255), outline=(255, 248, 222, 255), width=sp(1))
    d.line((sp(24), sp(23), sp(24), sp(31)), fill=(223, 67, 55, 255), width=sp(3))
    d.line((sp(24), sp(64), sp(24), sp(72)), fill=(223, 67, 55, 255), width=sp(3))
    # A thin specular streak gives the lacquer volume without flattening the silhouette.
    highlight = Image.new("RGBA", car.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(highlight)
    hd.arc((sp(19), sp(8), sp(158), sp(82)), 190, 330, fill=(255, 255, 240, 150), width=sp(3))
    car.alpha_composite(highlight.filter(ImageFilter.GaussianBlur(sp(1))))
    return car


def composite_car(image: Image.Image, center: tuple[int, int], angle: float, body: tuple[int, int, int], accent: tuple[int, int, int]) -> None:
    car = car_sprite(body, accent).rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    mask = car.getchannel("A").filter(ImageFilter.GaussianBlur(sp(8))).point(lambda value: int(value * 0.50))
    shadow = Image.new("RGBA", car.size, (24, 13, 7, 0))
    shadow.putalpha(mask)
    x = sp(center[0]) - car.width // 2
    y = sp(center[1]) - car.height // 2
    image.alpha_composite(shadow, (x + sp(7), y + sp(9)))
    image.alpha_composite(car, (x, y))


def composite_existing(image: Image.Image, name: str, position: tuple[int, int], size: tuple[int, int], angle: float) -> None:
    path = ROOT / "assets" / "ads" / name
    if not path.exists():
        return
    prop = Image.open(path).convert("RGBA").resize((sp(size[0]), sp(size[1])), Image.Resampling.LANCZOS).rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    alpha = prop.getchannel("A").filter(ImageFilter.GaussianBlur(sp(8))).point(lambda value: int(value * 0.40))
    shadow = Image.new("RGBA", prop.size, (35, 20, 11, 0))
    shadow.putalpha(alpha)
    x, y = sp(position[0]), sp(position[1])
    image.alpha_composite(shadow, (x + sp(5), y + sp(8)))
    image.alpha_composite(prop, (x, y))


def coffee_mug(image: Image.Image) -> None:
    x, y = sp(904), sp(118)
    d = ImageDraw.Draw(image, "RGBA")
    soft_shadow(image, (x - sp(78), y - sp(50), x + sp(83), y + sp(58)), sp(13), 90)
    d = ImageDraw.Draw(image, "RGBA")
    d.ellipse((x - sp(57), y - sp(42), x + sp(57), y + sp(43)), fill=(228, 219, 200, 255), outline=(255, 246, 224, 255), width=sp(3))
    d.ellipse((x - sp(45), y - sp(32), x + sp(45), y + sp(33)), fill=(98, 57, 34, 255), outline=(186, 168, 140, 255), width=sp(3))
    d.ellipse((x - sp(37), y - sp(26), x + sp(31), y + sp(24)), fill=(75, 43, 29, 255))
    d.arc((x + sp(43), y - sp(25), x + sp(94), y + sp(30)), 270, 90, fill=(231, 220, 201, 255), width=sp(11))
    d.arc((x - sp(27), y - sp(19), x + sp(8), y + sp(4)), 190, 325, fill=(211, 160, 104, 170), width=sp(3))


def coffee_pack(image: Image.Image) -> None:
    x, y = sp(960), sp(292)
    width, height = sp(148), sp(89)
    shadow = Image.new("RGBA", image.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((x + sp(7), y + sp(10), x + width + sp(8), y + height + sp(10)), radius=sp(11), fill=(31, 18, 10, 110))
    image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(sp(8))))
    d = ImageDraw.Draw(image, "RGBA")
    bag = [(x + sp(9), y + sp(2)), (x + width - sp(9), y + sp(2)), (x + width, y + sp(14)), (x + width - sp(3), y + height - sp(3)), (x + sp(3), y + height - sp(3)), (x, y + sp(14))]
    d.polygon(bag, fill=(177, 123, 73, 255), outline=(81, 49, 29, 255))
    d.line((x + sp(11), y + sp(9), x + width - sp(11), y + sp(9)), fill=(235, 197, 145, 255), width=sp(2))
    d.rounded_rectangle((x + sp(12), y + sp(18), x + width - sp(12), y + height - sp(12)), radius=sp(5), fill=(239, 218, 180, 246), outline=(117, 77, 43, 230), width=sp(1))
    bean_x, bean_y = x + sp(29), y + sp(44)
    d.ellipse((bean_x - sp(7), bean_y - sp(10), bean_x + sp(7), bean_y + sp(10)), fill=(91, 48, 30, 255))
    d.arc((bean_x - sp(4), bean_y - sp(8), bean_x + sp(4), bean_y + sp(8)), 270, 90, fill=(207, 159, 105, 255), width=sp(2))
    title_font = system_font(sp(10), bold=True)
    d.text((x + sp(88), y + sp(39)), "DOKONALÁ", font=title_font, fill=(74, 42, 27, 255), anchor="mm")
    d.text((x + sp(88), y + sp(55)), "KÁVA", font=title_font, fill=(74, 42, 27, 255), anchor="mm")
    d.line((x + sp(17), y + sp(69), x + width - sp(17), y + sp(69)), fill=(110, 75, 47, 150), width=sp(1))


def menu_scene() -> Image.Image:
    image = wood_background()
    coffee_mug(image)
    coffee_pack(image)
    composite_car(image, (628, 230), -17, (190, 65, 43), (238, 182, 91))
    composite_car(image, (854, 347), 13, (50, 116, 135), (230, 194, 100))
    composite_car(image, (676, 520), -8, (209, 158, 53), (231, 210, 143))
    # Small, readable background books and a coffee pack sit below the language control.
    composite_existing(image, "book_arila.png", (1048, 392), (120, 157), -10)
    composite_existing(image, "book_odkaz.png", (1133, 464), (118, 158), 8)
    final = ImageOps.fit(image.convert("RGB"), (1280, 720), method=Image.Resampling.LANCZOS)
    return final


def logo_asset() -> Image.Image:
    logo = Image.new("RGBA", (sp(1040), sp(180)), (0, 0, 0, 0))
    font_size = sp(116)
    font = system_font(font_size, bold=True, rounded=True)
    text = "Mini závoďák"
    draw = ImageDraw.Draw(logo)
    bbox = draw.textbbox((0, 0), text, font=font, stroke_width=sp(5))
    while bbox[2] > sp(860) and font_size > sp(78):
        font_size -= sp(2)
        font = system_font(font_size, bold=True, rounded=True)
        bbox = draw.textbbox((0, 0), text, font=font, stroke_width=sp(5))
    x, y = sp(16), sp(16)
    shadow = Image.new("RGBA", logo.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).text((x + sp(3), y + sp(8)), text, font=font, fill=(30, 17, 12, 150), stroke_width=sp(7), stroke_fill=(30, 17, 12, 115))
    logo.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(sp(5))))
    ImageDraw.Draw(logo).text((x, y), text, font=font, fill=(255, 244, 218, 255), stroke_width=sp(5), stroke_fill=(77, 43, 26, 255))

    # Small checkered flag integrated into the wordmark silhouette.
    flag_x, flag_y = sp(904), sp(45)
    fd = ImageDraw.Draw(logo, "RGBA")
    fd.line((flag_x, flag_y - sp(17), flag_x, flag_y + sp(56)), fill=(65, 40, 26, 255), width=sp(4))
    cell = sp(15)
    for row in range(3):
        for col in range(4):
            color = (255, 244, 218, 255) if (row + col) % 2 == 0 else (66, 40, 27, 255)
            x0 = flag_x + col * cell
            y0 = flag_y + row * cell + int(col * sp(1.2))
            fd.rectangle((x0, y0, x0 + cell, y0 + cell), fill=color)
    return logo.resize((1040, 180), Image.Resampling.LANCZOS)


def save_menu_icons() -> None:
    UI_DIR.mkdir(parents=True, exist_ok=True)
    color = (255, 241, 212, 255)
    size = 96
    # Play icon.
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.ellipse((11, 11, 85, 85), outline=color, width=6)
    d.polygon([(39, 29), (68, 48), (39, 67)], fill=color)
    image.resize((40, 40), Image.Resampling.LANCZOS).save(UI_DIR / "menu_play.png", optimize=True)
    # Two-person multiplayer icon.
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.ellipse((36, 16, 59, 39), fill=color)
    d.ellipse((12, 27, 31, 46), fill=color)
    d.ellipse((65, 27, 84, 46), fill=color)
    d.rounded_rectangle((28, 44, 68, 81), radius=18, fill=color)
    d.rounded_rectangle((5, 50, 32, 78), radius=14, fill=color)
    d.rounded_rectangle((64, 50, 91, 78), radius=14, fill=color)
    image.resize((40, 40), Image.Resampling.LANCZOS).save(UI_DIR / "menu_people.png", optimize=True)
    # Lobby/group chat icon.
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.rounded_rectangle((10, 13, 86, 66), radius=17, outline=color, width=6)
    d.polygon([(29, 61), (24, 79), (45, 64)], fill=color)
    for cx in (31, 48, 65):
        d.ellipse((cx - 4, 36, cx + 4, 44), fill=color)
    image.resize((40, 40), Image.Resampling.LANCZOS).save(UI_DIR / "menu_lobby.png", optimize=True)
    # Mechanical gear, drawn as one cut-out icon.
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(mask)
    cx = cy = 48
    points = []
    for i in range(32):
        angle = -math.pi / 2 + i * math.tau / 32
        radius = 39 if i % 4 in (0, 1) else 30
        points.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
    md.polygon(points, fill=255)
    md.ellipse((31, 31, 65, 65), fill=0)
    pixels = Image.new("RGBA", (size, size), color)
    image.alpha_composite(Image.composite(pixels, Image.new("RGBA", (size, size), (0, 0, 0, 0)), mask))
    image.resize((40, 40), Image.Resampling.LANCZOS).save(UI_DIR / "menu_settings.png", optimize=True)


def main() -> None:
    BG_DIR.mkdir(parents=True, exist_ok=True)
    UI_DIR.mkdir(parents=True, exist_ok=True)
    menu_scene().save(BG_DIR / "menu_table.png", optimize=True)
    logo_asset().save(UI_DIR / "menu_logo.png", optimize=True)
    save_menu_icons()
    print("Generated full-bleed warm tabletop menu, single-piece wordmark, and four menu icons.")


if __name__ == "__main__":
    main()
