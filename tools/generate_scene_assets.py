from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import math

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "ads"
OUT.mkdir(parents=True, exist_ok=True)
FONT_PATHS = [Path("C:/Windows/Fonts/arialbd.ttf"), Path("C:/Windows/Fonts/arial.ttf")]

def font(size: int):
    for path in FONT_PATHS:
        if path.exists():
            return ImageFont.truetype(str(path), size=size)
    return ImageFont.load_default()

def gradient(size, top, bottom):
    image = Image.new("RGBA", size, (0, 0, 0, 255))
    pixels = image.load()
    for y in range(size[1]):
        t = y / max(1, size[1] - 1)
        color = tuple(round(top[i] * (1.0 - t) + bottom[i] * t) for i in range(3))
        for x in range(size[0]):
            pixels[x, y] = (*color, 255)
    return image

def centered(draw, xy, text, fnt, fill, stroke=0, stroke_fill="#101820"):
    draw.text(xy, text, font=fnt, fill=fill, anchor="mm", align="center", stroke_width=stroke, stroke_fill=stroke_fill)

def make_book(filename, title_lines, author, palette, motif):
    image = gradient((256, 320), palette[0], palette[1])
    draw = ImageDraw.Draw(image, "RGBA")
    draw.rounded_rectangle((11, 11, 245, 309), radius=13, outline=(238, 230, 202, 220), width=3)
    # Original abstract cover motifs; these are placeholders, not reproductions of published covers.
    if motif == "city":
        draw.ellipse((154, 48, 214, 108), fill=(240, 221, 165, 235))
        for x, h in [(25,82),(52,120),(80,93),(111,148),(143,110),(177,134),(205,96)]:
            draw.polygon([(x,205),(x,205-h),(x+18,205-h-12),(x+36,205-h),(x+36,205)], fill=(12,28,47,210))
        for x in range(34, 220, 22):
            draw.line((x, 97, 256-x, 204), fill=(172,205,225,65), width=1)
    else:
        draw.ellipse((72, 46, 184, 158), outline=(169, 236, 228, 230), width=5)
        draw.ellipse((94, 68, 162, 136), fill=(25, 117, 139, 210), outline=(225, 247, 235, 230), width=3)
        draw.arc((45, 28, 211, 194), 190, 520, fill=(247, 190, 89, 220), width=4)
        for angle in range(0, 360, 45):
            r = 76
            x = 128 + math.cos(math.radians(angle)) * r
            y = 102 + math.sin(math.radians(angle)) * r
            draw.ellipse((x-4,y-4,x+4,y+4), fill=(246, 232, 183, 230))
    draw.rectangle((17, 211, 239, 303), fill=(8, 15, 25, 205))
    centered(draw, (128, 233), title_lines[0], font(31), "#fff1c4", 1)
    if len(title_lines) > 1:
        centered(draw, (128, 266), title_lines[1], font(16), "#f5f2e7", 1)
    centered(draw, (128, 290), author, font(12), "#d8e6e5")
    image.save(OUT / filename, optimize=True)

def make_coffee_logo():
    image = gradient((256, 160), (246, 233, 203), (198, 139, 83))
    draw = ImageDraw.Draw(image, "RGBA")
    draw.rounded_rectangle((8, 8, 248, 152), radius=20, outline=(74, 42, 27, 230), width=4)
    draw.ellipse((29, 35, 91, 98), fill=(102, 57, 34, 255), outline=(249, 224, 172, 245), width=3)
    draw.arc((42, 43, 79, 87), 65, 295, fill=(236, 198, 126, 255), width=4)
    centered(draw, (166, 56), "DOKONALÁ", font(22), "#40251d", 1, "#fff2d6")
    centered(draw, (166, 85), "KÁVA", font(24), "#40251d", 1, "#fff2d6")
    draw.line((37, 120, 219, 120), fill=(106, 65, 42, 180), width=2)
    centered(draw, (128, 136), "ZÁSTUPNÝ OBRÁZEK", font(9), "#503126")
    image.save(OUT / "dokonalakava.png", optimize=True)

make_book("book_arila.png", ["ARILA", "STŘÍBRNÉ MĚSTO"], "RADEK STARÝ", ((28, 55, 96), (118, 101, 135)), "city")
make_book("book_odkaz.png", ["ODKAZ", "LIDSKÉ MYSLI"], "RADEK STARÝ", ((10, 52, 70), (23, 137, 147)), "orbit")
make_coffee_logo()
print(f"Generated three replaceable placeholder images in {OUT}")
