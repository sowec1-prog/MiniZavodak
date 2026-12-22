from __future__ import annotations

from pathlib import Path
from math import exp
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "vehicles"
OUT.mkdir(parents=True, exist_ok=True)
FONT_PATH = Path("C:/Windows/Fonts/arialbd.ttf")
S = 4
BASE_W, BASE_H = 192, 108
W, H = BASE_W * S, BASE_H * S

SPECS = {
    "racecar": ("#e34843", "wedge", "#f6d84e"),
    "pickup": ("#367ab8", "pickup", "#d8c28e"),
    "taxi": ("#e9bd32", "sedan", "#f8f0d7"),
    "offroader": ("#568c4c", "offroad", "#d9d4b8"),
    "sports_car": ("#8856c9", "sports", "#eee1ff"),
    "van": ("#e77f38", "van", "#f3d9b5"),
}

SHAPES = {
    "wedge": [(181,54),(172,37),(156,29),(132,24),(103,26),(74,31),(48,37),(28,45),(21,54),(28,63),(48,71),(74,77),(103,82),(132,84),(156,79),(172,71)],
    "pickup": [(178,54),(171,39),(158,32),(132,32),(119,38),(65,38),(38,40),(24,47),(20,54),(24,61),(38,68),(65,70),(119,70),(132,76),(158,76),(171,69)],
    "sedan": [(180,54),(174,39),(162,31),(143,27),(115,27),(83,30),(56,35),(36,42),(26,49),(25,59),(36,66),(56,73),(83,78),(115,81),(143,81),(162,77),(174,69)],
    "offroad": [(175,54),(169,37),(157,29),(132,26),(89,26),(55,32),(33,39),(23,46),(21,62),(33,69),(55,76),(89,82),(132,82),(157,79),(169,71)],
    "sports": [(184,54),(176,41),(160,33),(137,29),(110,29),(79,33),(53,39),(34,46),(25,54),(34,62),(53,69),(79,75),(110,79),(137,79),(160,75),(176,67)],
    "van": [(174,54),(170,38),(161,31),(143,29),(88,29),(53,33),(34,39),(24,46),(22,62),(34,69),(53,75),(88,79),(143,79),(161,76),(170,70)],
}


def scaled(points):
    return [(int(x * S), int(y * S)) for x, y in points]


def rgb(hex_color):
    value = hex_color.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(round(a[i] * (1.0 - t) + b[i] * t) for i in range(3))


def rounded(draw, box, radius, fill, outline=None, width=1):
    box = tuple(int(v * S) for v in box)
    draw.rounded_rectangle(box, radius=int(radius * S), fill=fill, outline=outline, width=max(1, int(width * S)))


def circle(draw, box, fill, outline=None, width=1):
    box = tuple(int(v * S) for v in box)
    draw.ellipse(box, fill=fill, outline=outline, width=max(1, int(width * S)))


def line(draw, points, fill, width=1):
    draw.line(scaled(points), fill=fill, width=max(1, int(width * S)), joint="curve")


def label(draw, point, value, fill, size=6):
    font = ImageFont.truetype(str(FONT_PATH), size * S) if FONT_PATH.exists() else ImageFont.load_default()
    draw.text((point[0] * S, point[1] * S), value, fill=fill, font=font, anchor="mm", stroke_width=max(1, S // 2), stroke_fill="#20282d")


def make_body_gradient(color):
    base = rgb(color)
    light = mix(base, (255, 255, 255), 0.55)
    dark = mix(base, (16, 23, 28), 0.48)
    data = []
    for y in range(H):
        yn = y / H
        shine = exp(-((yn - 0.25) / 0.095) ** 2) * 0.37
        edge = abs(yn - 0.5) * 0.36
        shade = max(0.30, min(1.0, 0.86 - edge + shine))
        row_color = mix(dark, light, shade)
        data.extend((*row_color, 255) for _ in range(W))
    image = Image.new("RGBA", (W, H))
    image.putdata(data)
    return image


def draw_wheel(layer, x, y, offroad=False):
    d = ImageDraw.Draw(layer)
    width = 30 if offroad else 27
    height = 23 if offroad else 21
    rounded(d, (x - width / 2, y - height / 2, x + width / 2, y + height / 2), 7, "#0c1114", "#05080a", 1.5)
    for k in range(5):
        xx = x - width * 0.34 + k * width * 0.17
        line(d, [(xx, y - height * 0.35), (xx + 1.0, y + height * 0.35)], "#343d42", 0.9)
    circle(d, (x - 8.5, y - 8.5, x + 8.5, y + 8.5), "#536068", "#d8e0de", 1.1)
    circle(d, (x - 6.4, y - 6.4, x + 6.4, y + 6.4), "#aebcc0", "#52616a", 0.9)
    for spoke in range(6):
        angle = math.tau * spoke / 6
        line(d, [(x, y), (x + math.cos(angle) * 5.2, y + math.sin(angle) * 5.2)], "#edf2ef", 1.0)
    circle(d, (x - 2.2, y - 2.2, x + 2.2, y + 2.2), "#56646b", "#e9efec", 0.5)
    line(d, [(x - 9, y - height * 0.30), (x + 5, y - height * 0.38)], (255,255,255,115), 0.9)


def make_sprite(vehicle_id, color, kind, accent):
    # Render at 4x and downsample for clean, smoothly shaded game sprites.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    shape = SHAPES[kind]
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(scaled(shape), fill=255)

    shadow = Image.new("RGBA", (W, H), (9, 14, 18, 0))
    shifted = Image.new("L", (W, H), 0)
    shifted.paste(mask, (0, 5 * S))
    shifted = shifted.filter(ImageFilter.GaussianBlur(5 * S))
    shadow.putalpha(shifted.point(lambda a: int(a * 0.55)))
    layer.alpha_composite(shadow)

    d = ImageDraw.Draw(layer)
    is_offroad = kind == "offroad"
    wheel_xs = (49, 151) if kind != "van" else (52, 147)
    for x in wheel_xs:
        draw_wheel(layer, x, 32, is_offroad)
        draw_wheel(layer, x, 76, is_offroad)
    d = ImageDraw.Draw(layer)

    body = make_body_gradient(color)
    layer.alpha_composite(Image.composite(body, Image.new("RGBA", (W, H), (0, 0, 0, 0)), mask))
    d = ImageDraw.Draw(layer)
    d.polygon(scaled(shape), outline="#20282d", width=2 * S)

    # Chrome bumpers, rocker edges, door seams and crisp casting lines.
    line(d, [(169,42),(179,49),(181,54),(179,59),(169,66)], "#d9e3e3", 1.2)
    line(d, [(29,48),(23,51),(23,57),(29,60)], "#bac4c6", 1.5)
    line(d, [(73,39),(75,69)], "#303940", 0.9)
    line(d, [(133,34),(133,74)], "#303940", 0.9)
    line(d, [(79,37),(116,34),(129,35)], mix(rgb(color), (255,255,255), 0.72), 1.0)
    line(d, [(80,71),(118,74),(129,73)], mix(rgb(color), (15,20,24), 0.28), 1.0)

    # Cabin glazing: separated panes, dark seals, and two bright reflections.
    glass = Image.new("RGBA", (W, H), (0,0,0,0))
    gd = ImageDraw.Draw(glass)
    gd.polygon(scaled([(78,40),(101,36),(129,37),(129,71),(102,72),(78,68)]), fill=(51,87,104,255), outline=(24,39,48,255), width=2*S)
    gd.polygon(scaled([(83,41),(102,38),(124,39),(124,68),(102,69),(83,66)]), fill=(129,184,199,255))
    gd.polygon(scaled([(138,39),(151,40),(161,47),(163,54),(160,61),(151,67),(138,68),(133,64),(133,43)]), fill=(69,111,128,255), outline=(24,39,48,255), width=2*S)
    gd.polygon(scaled([(140,41),(150,42),(158,48),(159,53),(142,50)]), fill=(157,211,222,255))
    gd.polygon(scaled([(58,43),(70,41),(75,44),(75,64),(70,67),(58,65),(51,59),(51,50)]), fill=(63,101,117,255), outline=(24,39,48,255), width=2*S)
    gd.polygon(scaled([(57,45),(68,43),(71,46),(71,52),(55,50)]), fill=(142,195,207,255))
    layer.alpha_composite(glass)
    d = ImageDraw.Draw(layer)
    line(d, [(88,42),(108,40),(119,41)], "#e8fbff", 1.1)
    line(d, [(142,43),(151,46),(155,49)], "#e8fbff", 1.1)
    line(d, [(55,47),(65,46)], "#d9f6fc", 0.9)
    line(d, [(132,39),(132,69)], "#26343c", 1.2)

    # Headlamps, tail lamps, mirrors and door handles.
    rounded(d, (173,43,181,49), 2, "#fff3c2", "#ad8746", 0.6)
    rounded(d, (173,59,181,65), 2, "#fff3c2", "#ad8746", 0.6)
    rounded(d, (26,43,32,49), 1.5, "#df4745", "#772f31", 0.5)
    rounded(d, (26,59,32,65), 1.5, "#df4745", "#772f31", 0.5)
    rounded(d, (141,30,149,35), 2, color, "#263238", 0.7)
    rounded(d, (141,73,149,78), 2, color, "#263238", 0.7)
    circle(d, (96,51,100,55), "#e9f4f3", "#243039", 0.5)
    circle(d, (121,51,125,55), "#e9f4f3", "#243039", 0.5)

    # Model-specific visual signatures.
    if kind == "wedge":
        line(d, [(158,44),(171,48)], accent, 2.0)
        line(d, [(158,64),(171,60)], accent, 2.0)
        rounded(d, (35,51,53,57), 2, "#f0d34f", "#503e1e", 0.6)
        label(d, (46, 54), "7", "#1f2428", 7)
    elif kind == "pickup":
        rounded(d, (34,45,68,63), 2, "#285373", "#182a36", 1)
        line(d, [(38,48),(64,48)], "#b9d1da", 1.1)
        line(d, [(38,60),(64,60)], "#b9d1da", 1.1)
        for yy in (51,57):
            line(d, [(40,yy),(62,yy)], "#92a7a5", 0.6)
    elif kind == "sedan":
        rounded(d, (104,47,124,61), 3, "#fff3c8", "#8f762e", 0.8)
        label(d, (114, 54), "TAXI", "#564219", 4)
        line(d, [(44,54),(65,54)], "#f8e6a3", 1.0)
    elif kind == "offroad":
        circle(d, (32,44,55,67), "#20272b", "#090d0f", 1)
        circle(d, (37,49,50,62), "#5c6a69", "#c4c8b7", 1)
        circle(d, (41,53,46,58), "#9ba493")
        for x in (41,157):
            line(d, [(x,27),(x,31)], "#ddd7be", 1.0)
            line(d, [(x,77),(x,81)], "#ddd7be", 1.0)
    elif kind == "sports":
        line(d, [(30,47),(30,61)], "#272c31", 2.0)
        line(d, [(30,49),(38,49)], accent, 1.2)
        line(d, [(30,59),(38,59)], accent, 1.2)
        line(d, [(156,44),(171,49)], "#eee3ff", 1.4)
        line(d, [(156,64),(171,59)], "#eee3ff", 1.4)
    elif kind == "van":
        rounded(d, (40,44,71,64), 3, "#d46e30", "#9b4b28", 1)
        line(d, [(45,47),(45,61)], "#ffd29a", 1.0)
        line(d, [(51,47),(51,61)], "#ffd29a", 1.0)
        line(d, [(57,47),(57,61)], "#ffd29a", 1.0)
        line(d, [(64,46),(64,62)], "#f2b66f", 1.0)

    # Gloss highlight follows the upper shoulder; subtle reflected streak across the bonnet.
    line(d, [(41,46),(61,40),(83,36),(105,34)], (255,255,255,180), 0.9)
    line(d, [(151,39),(166,43),(173,48)], (255,255,255,145), 0.8)
    out = layer.resize((768, 432), Image.Resampling.LANCZOS)
    out.save(OUT / f"{vehicle_id}.png", optimize=True)


def make_boat():
    layer = Image.new("RGBA", (W, H), (0,0,0,0))
    hull_points = [(184,54),(173,43),(155,36),(128,32),(87,34),(55,40),(31,47),(20,54),(31,61),(55,68),(87,74),(128,76),(155,72),(173,65)]
    mask = Image.new("L", (W,H), 0)
    ImageDraw.Draw(mask).polygon(scaled(hull_points), fill=255)
    shadow = Image.new("RGBA", (W,H), (4,20,29,0))
    sm = Image.new("L", (W,H),0); sm.paste(mask,(0,5*S)); sm=sm.filter(ImageFilter.GaussianBlur(5*S))
    shadow.putalpha(sm.point(lambda a:int(a*0.52))); layer.alpha_composite(shadow)
    hull = make_body_gradient("#42a8c9")
    layer.alpha_composite(Image.composite(hull, Image.new("RGBA",(W,H),(0,0,0,0)), mask))
    d=ImageDraw.Draw(layer)
    d.polygon(scaled(hull_points), outline="#173f53", width=2*S)
    d.polygon(scaled([(163,54),(151,43),(126,39),(84,42),(57,47),(42,54),(57,61),(84,66),(126,69),(151,65)]), fill="#f0d5a5", outline="#784d34", width=2*S)
    d.polygon(scaled([(141,54),(132,45),(110,43),(89,46),(83,54),(89,62),(110,65),(132,63)]), fill="#47758a", outline="#203c4a", width=2*S)
    d.polygon(scaled([(135,48),(124,45),(106,47),(99,51),(126,50)]), fill="#a7dce5")
    line(d, [(37,46),(52,41),(78,38)], "#e9fbff", 1.4)
    line(d, [(38,62),(61,68),(91,72)], "#2c7792", 1.2)
    for yy in (46,62):
        circle(d,(168,yy-3,174,yy+3),"#fff2b0","#756543",0.6)
    rounded(d,(25,50,34,58),3,"#e9f0e9","#39606d",0.8)
    line(d,[(38,39),(29,34),(20,32)],(221,246,252,160),1.2)
    line(d,[(38,69),(29,74),(20,76)],(221,246,252,160),1.2)
    out=layer.resize((768,432),Image.Resampling.LANCZOS)
    out.save(OUT/"boat.png", optimize=True)


for vehicle_id, (paint, kind, accent) in SPECS.items():
    make_sprite(vehicle_id, paint, kind, accent)
make_boat()
print(f"Generated {len(SPECS) + 1} vehicle PNG sprites in {OUT}")
