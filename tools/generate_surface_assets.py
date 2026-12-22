from __future__ import annotations

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "backgrounds"
OUT.mkdir(parents=True, exist_ok=True)
W, H = 1600, 1120
FONT = Path("C:/Windows/Fonts/arialbd.ttf")


def font(size: int):
    return ImageFont.truetype(str(FONT), size) if FONT.exists() else ImageFont.load_default()


def lit_noise(size, base, seed, amount=14):
    rng = random.Random(seed)
    image = Image.new("RGB", size, base)
    pixels = image.load()
    cx, cy = size[0] * 0.44, size[1] * 0.28
    maxd = math.hypot(size[0], size[1])
    for y in range(size[1]):
        for x in range(size[0]):
            glow = max(0.0, 1.0 - math.hypot(x - cx, y - cy) / maxd)
            n = rng.randint(-amount, amount)
            pixels[x, y] = tuple(max(0, min(255, int(c + glow * 19 + n))) for c in base)
    return image


def wood(seed=7, size=(W, H), palette=((113, 62, 37), (183, 119, 68), (224, 170, 105))):
    rng = random.Random(seed)
    image = lit_noise(size, palette[1], seed, 7)
    draw = ImageDraw.Draw(image, "RGBA")
    board_h = 152
    for y in range(0, size[1], board_h):
        shade = rng.randint(-18, 18)
        top = tuple(max(0, min(255, c + shade)) for c in palette[1])
        draw.rectangle((0, y, size[0], y + board_h), fill=(*top, 65))
        draw.line((0, y, size[0], y), fill=(*palette[0], 95), width=4)
        draw.line((0, y + 5, size[0], y + 5), fill=(*palette[2], 70), width=2)
        for _ in range(42):
            x0 = rng.randint(-100, size[0])
            yy = y + rng.randint(8, board_h - 8)
            length = rng.randint(25, 300)
            color = (*palette[0], rng.randint(13, 35))
            draw.arc((x0, yy - rng.randint(2, 14), x0 + length, yy + rng.randint(2, 14)), 185, 345, fill=color, width=rng.choice([1, 2, 3]))
        seam_x = rng.randint(0, size[0])
        draw.line((seam_x, y, seam_x, y + board_h), fill=(*palette[0], 50), width=3)
    glint = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(glint).ellipse((size[0] * .18, -size[1] * .45, size[0] * .92, size[1] * .62), fill=(255, 231, 184, 44))
    image = Image.alpha_composite(image.convert("RGBA"), glint.filter(ImageFilter.GaussianBlur(80)))
    return image.convert("RGB")


def composite_prop(base, filename, center, size, angle, scale):
    path = ROOT / "assets" / "props" / filename
    if not path.exists():
        return
    target = (int(size[0] * scale), int(size[1] * scale))
    item = Image.open(path).convert("RGBA").resize(target, Image.Resampling.LANCZOS)
    item = item.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    alpha = item.getchannel("A").filter(ImageFilter.GaussianBlur(max(2, int(8 * scale)))).point(lambda value: int(value * 0.50))
    shadow = Image.new("RGBA", item.size, (22, 14, 8, 0))
    shadow.putalpha(alpha)
    x = int(center[0] * scale - item.width / 2)
    y = int(center[1] * scale - item.height / 2)
    base.alpha_composite(shadow, (x + int(7 * scale), y + int(10 * scale)))
    base.alpha_composite(item, (x, y))


def workshop():
    image = lit_noise((W, H), (112, 111, 101), 23, 12)
    d = ImageDraw.Draw(image, "RGBA")
    for y in range(55, H, 176):
        d.rounded_rectangle((36, y, W - 36, y + 158), radius=9, fill=(136, 132, 116, 95), outline=(56, 49, 42, 105), width=4)
        d.line((55, y + 12, W - 60, y + 12), fill=(236, 212, 169, 55), width=3)
        for x in range(70, W - 60, 92):
            if (x + y) % 4:
                d.line((x, y + 38, x + 24, y + 36), fill=(44, 44, 40, 40), width=2)
    for i in range(260):
        x, y = (i * 197 + 31) % W, (i * 113 + 59) % H
        d.ellipse((x, y, x + 3, y + 2), fill=(43, 41, 38, 70))
    return image


def garden():
    image = lit_noise((W, H), (65, 110, 53), 31, 16)
    d = ImageDraw.Draw(image, "RGBA")
    rng = random.Random(31)
    for _ in range(5000):
        x, y = rng.randrange(W), rng.randrange(H)
        length = rng.randrange(5, 23)
        color = rng.choice([(166, 199, 101, 105), (32, 75, 38, 105), (101, 154, 72, 110)])
        d.line((x, y, x + rng.randrange(-8, 9), y - length), fill=color, width=rng.choice([1, 2, 3]))
    for x in range(0, W, 256):
        for y in range(0, H, 224):
            if (x // 256 + y // 224) % 3 == 0:
                d.ellipse((x + 28, y + 25, x + 52, y + 49), fill=(255, 229, 155, 20))
    return image


def bath():
    image = lit_noise((W, H), (68, 153, 183), 41, 12)
    d = ImageDraw.Draw(image, "RGBA")
    for x in range(0, W + 1, 160): d.line((x, 0, x, H), fill=(210, 244, 246, 30), width=2)
    for y in range(0, H + 1, 160): d.line((0, y, W, y), fill=(210, 244, 246, 30), width=2)
    rng = random.Random(41)
    for _ in range(100):
        x, y = rng.randrange(W), rng.randrange(H)
        r = rng.randrange(10, 52)
        d.arc((x-r, y-r//2, x+r, y+r//2), 190, 345, fill=(231, 252, 255, rng.randrange(35, 100)), width=2)
        d.arc((x-r//2, y-r//3, x+r//2, y+r//3), 15, 135, fill=(19, 96, 129, 35), width=2)
    return image


def billiards():
    image = lit_noise((W, H), (31, 94, 70), 53, 8)
    d = ImageDraw.Draw(image, "RGBA")
    rng = random.Random(53)
    for _ in range(4400):
        x, y = rng.randrange(W), rng.randrange(H)
        d.line((x, y, x + rng.randrange(2, 8), y + 1), fill=(172, 206, 145, rng.randrange(10, 45)), width=1)
    d.ellipse((W*.14, H*.10, W*.88, H*.86), outline=(226, 190, 123, 32), width=5)
    return image


def create_menu():
    scale = 2
    size = (1280 * scale, 720 * scale)
    base = wood(79, size, ((105, 57, 34), (175, 111, 63), (230, 177, 115))).convert("RGBA")
    d = ImageDraw.Draw(base, "RGBA")
    p = lambda v: int(v * scale)
    lane = [(390,40),(520,80),(710,72),(810,150),(755,245),(610,278),(540,360),(625,450),(820,460),(900,535),(840,640),(640,690)]
    pts = [(p(x),p(y)) for x,y in lane]
    d.line([(x+p(7),y+p(10)) for x,y in pts], fill=(35,20,12,105), width=p(110), joint="curve")
    d.line(pts, fill=(60,48,39,210), width=p(104), joint="curve")
    d.line(pts, fill=(220,210,187,255), width=p(92), joint="curve")
    d.line(pts, fill=(240,233,215,255), width=p(77), joint="curve")
    for idx,(x,y) in enumerate(pts[::2]):
        d.ellipse((x-p(48),y-p(43),x+p(48),y+p(43)), outline=(210,75,54,220) if idx%2==0 else (242,231,209,230), width=p(6))
    # Glazed plate, food, cup, and saucer.
    d.ellipse((p(890),p(34),p(1142),p(280)), fill=(48,25,14,105))
    d.ellipse((p(875),p(20),p(1125),p(270)), fill=(231,224,209,255), outline=(255,250,239,255), width=p(5))
    d.ellipse((p(898),p(43),p(1102),p(247)), fill=(247,241,225,255), outline=(186,168,143,180), width=p(4))
    d.ellipse((p(935),p(83),p(1069),p(205)), fill=(197,138,82,255))
    d.ellipse((p(950),p(98),p(1053),p(190)), fill=(220,159,92,255))
    for x,y in [(1000,111),(1022,142),(978,154)]: d.ellipse((p(x-9),p(y-5),p(x+11),p(y+5)), fill=(88,124,70,245))
    d.ellipse((p(1030),p(404),p(1225),p(598)), fill=(40,24,17,100))
    d.ellipse((p(1014),p(388),p(1208),p(582)), fill=(229,221,202,255), outline=(254,248,234,255), width=p(5))
    d.ellipse((p(1033),p(407),p(1189),p(563)), fill=(247,239,222,255))
    d.ellipse((p(1052),p(426),p(1170),p(544)), fill=(87,48,31,255), outline=(223,193,142,255), width=p(5))
    d.ellipse((p(1070),p(442),p(1120),p(464)), fill=(205,145,78,130))
    d.arc((p(1174),p(437),p(1238),p(528)), 275, 85, fill=(242,235,220,255), width=p(15))
    composite_prop(base, "plate.png", (1000, 145), (220, 220), -8, scale)
    composite_prop(base, "mug.png", (1110, 485), (185, 185), 5, scale)
    # The game's own replaceable book art is used as prop artwork, not as UI copy.
    ads = ROOT / "assets" / "ads"
    for name, pos, angle in [("book_arila.png",(1040,68),-8),("book_odkaz.png",(1060,225),7)]:
        path = ads / name
        if path.exists():
            cover = Image.open(path).convert("RGBA").resize((p(150),p(188)), Image.Resampling.LANCZOS).rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
            mask = cover.getchannel("A").filter(ImageFilter.GaussianBlur(p(9))).point(lambda a: int(a * 0.45))
            shadow = Image.new("RGBA", cover.size, (25,16,11,0))
            shadow.putalpha(mask)
            base.alpha_composite(shadow, (p(pos[0])+p(8),p(pos[1])+p(11)))
            base.alpha_composite(cover, (p(pos[0]),p(pos[1])))
    d = ImageDraw.Draw(base, "RGBA")
    d.line((p(350),p(525),p(475),p(640)), fill=(39,25,17,95), width=p(15))
    d.line((p(345),p(518),p(470),p(633)), fill=(195,202,195,255), width=p(8))
    for dx in [-9,-3,3,9]: d.line((p(335+dx),p(505),p(351+dx),p(521)), fill=(216,222,214,255), width=p(2))
    d.line((p(840),p(600),p(1010),p(686)), fill=(71,39,19,255), width=p(10))
    d.line((p(847),p(595),p(1003),p(674)), fill=(231,161,70,255), width=p(5))
    composite_prop(base, "cutlery.png", (525, 565), (176, 176), -6, scale)
    composite_prop(base, "coffee_bag.png", (920, 615), (150, 150), 11, scale)
    # Embed the actual top-down in-game vehicle sprites with soft cast shadows.
    for filename, center, angle in [("racecar.png",(648,342),-17),("sports_car.png",(852,387),9),("pickup.png",(622,536),-8)]:
        path = ROOT / "assets" / "vehicles" / filename
        if not path.exists(): continue
        car = Image.open(path).convert("RGBA").resize((p(220),p(124)), Image.Resampling.LANCZOS).rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
        mask = car.getchannel("A").filter(ImageFilter.GaussianBlur(p(12))).point(lambda a: int(a * 0.62))
        shadow = Image.new("RGBA", car.size, (13,11,9,0))
        shadow.putalpha(mask)
        x,y = p(center[0])-car.width//2, p(center[1])-car.height//2
        base.alpha_composite(shadow, (x+p(8),y+p(13)))
        base.alpha_composite(car, (x,y))
    light = Image.new("RGBA", size, (0,0,0,0))
    ImageDraw.Draw(light).ellipse((p(510),-p(240),p(1400),p(530)), fill=(255,225,172,46))
    base = Image.alpha_composite(base, light.filter(ImageFilter.GaussianBlur(p(95))))
    ImageOps.fit(base.convert("RGB"), (1280,720), method=Image.Resampling.LANCZOS).save(OUT / "menu_table.png", optimize=True)


def create_flags():
    width, height = 192, 128
    flag_box = (18, 18, 174, 110)
    for code in ("cz", "sk", "en", "de", "uk"):
        image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        d = ImageDraw.Draw(image)
        x0, y0, x1, y1 = flag_box
        fw, fh = x1 - x0, y1 - y0
        d.rectangle(flag_box, fill=(255, 255, 255, 255))
        if code in ("cz", "sk"):
            d.rectangle((x0, y0 + fh // 2, x1, y1), fill=(204, 39, 54, 255))
            if code == "cz":
                d.polygon([(x0, y0), (x0 + fw * .46, y0 + fh * .5), (x0, y1)], fill=(37, 78, 145, 255))
            else:
                d.rectangle((x0, y0 + fh // 2, x1, y0 + fh * .67), fill=(42, 91, 156, 255))
                d.polygon([(x0 + 34, y0 + 42), (x0 + 70, y0 + 42), (x0 + 82, y0 + 68), (x0 + 52, y0 + 82), (x0 + 35, y0 + 66)], fill=(199, 31, 51, 255))
                d.polygon([(x0 + 41, y0 + 47), (x0 + 65, y0 + 47), (x0 + 73, y0 + 66), (x0 + 53, y0 + 75), (x0 + 42, y0 + 63)], fill=(255, 255, 255, 255))
        elif code == "de":
            d.rectangle((x0, y0, x1, y0 + fh // 3), fill=(25, 28, 31, 255))
            d.rectangle((x0, y0 + fh // 3, x1, y0 + 2 * fh // 3), fill=(201, 39, 50, 255))
            d.rectangle((x0, y0 + 2 * fh // 3, x1, y1), fill=(244, 194, 62, 255))
        elif code == "uk":
            d.rectangle(flag_box, fill=(35, 91, 164, 255))
            d.rectangle((x0, y0 + fh // 2 - 9, x1, y0 + fh // 2 + 9), fill=(250, 207, 70, 255))
        else:
            d.rectangle(flag_box, fill=(31, 57, 134, 255))
            d.polygon([(x0, y0), (x0 + 20, y0), (x1, y1 - 20), (x1, y1), (x1 - 20, y1)], fill=(255, 255, 255, 255))
            d.polygon([(x1, y0), (x1, y0 + 20), (x0 + 20, y1), (x0, y1), (x0, y1 - 20)], fill=(255, 255, 255, 255))
            d.polygon([(x0, y0), (x0 + 11, y0), (x1, y1 - 11), (x1, y1), (x1 - 11, y1)], fill=(205, 43, 58, 255))
            d.polygon([(x1, y0), (x1, y0 + 11), (x0 + 11, y1), (x0, y1), (x0, y1 - 11)], fill=(205, 43, 58, 255))
            d.rectangle((x0, y0 + fh // 2 - 15, x1, y0 + fh // 2 + 15), fill=(255, 255, 255, 255))
            d.rectangle((x0 + fw // 2 - 15, y0, x0 + fw // 2 + 15, y1), fill=(255, 255, 255, 255))
            d.rectangle((x0, y0 + fh // 2 - 7, x1, y0 + fh // 2 + 7), fill=(205, 43, 58, 255))
            d.rectangle((x0 + fw // 2 - 7, y0, x0 + fw // 2 + 7, y1), fill=(205, 43, 58, 255))
        mask = Image.new("L", (width, height), 0)
        ImageDraw.Draw(mask).rounded_rectangle(flag_box, radius=18, fill=255)
        image.putalpha(mask)
        image.resize((48, 32), Image.Resampling.LANCZOS).save(OUT / f"flag_{code}.png", optimize=True)


for name, maker in [("kitchen",lambda:wood(7)),("workshop",workshop),("garden",garden),("bath",bath),("billiards",billiards)]:
    maker().convert("RGB").save(OUT / f"surface_{name}.png", optimize=True)
create_menu()
create_flags()
print("Generated five 1600x1120 surface textures, a 1280x720 menu background, and five language flag icons.")