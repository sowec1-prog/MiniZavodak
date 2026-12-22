from __future__ import annotations

from pathlib import Path
from math import exp
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "vehicles"
OUT.mkdir(parents=True, exist_ok=True)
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
    "wedge": [(181,54),(172,41),(156,33),(132,30),(103,32),(74,37),(48,43),(28,49),(21,54),(28,59),(48,65),(74,71),(103,76),(132,78),(156,75),(172,67)],
    "pickup": [(178,54),(171,42),(158,37),(132,37),(119,41),(65,41),(38,43),(24,48),(20,54),(24,60),(38,65),(65,67),(119,67),(132,71),(158,71),(171,66)],
    "sedan": [(180,54),(174,42),(162,35),(143,31),(115,31),(83,34),(56,39),(36,45),(26,50),(25,58),(36,63),(56,69),(83,74),(115,77),(143,77),(162,73),(174,66)],
    "offroad": [(175,54),(169,40),(157,34),(132,32),(89,32),(55,37),(33,44),(23,49),(21,59),(33,65),(55,71),(89,76),(132,76),(157,74),(169,68)],
    "sports": [(184,54),(176,45),(160,38),(137,34),(110,34),(79,37),(53,42),(34,48),(25,54),(34,60),(53,66),(79,71),(110,74),(137,74),(160,70),(176,63)],
    "van": [(174,54),(170,41),(161,36),(143,34),(88,34),(53,37),(34,42),(24,48),(22,60),(34,66),(53,71),(88,74),(143,74),(161,72),(170,67)],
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
    width = 25 if offroad else 21
    height = 16 if offroad else 13
    rounded(d, (x - width / 2, y - height / 2, x + width / 2, y + height / 2), 5, "#12171b", "#080b0e", 1.5)
    for k in range(3):
        yy = y - 4 + k * 4
        line(d, [(x - width / 2 + 3, yy), (x + width / 2 - 3, yy)], "#323a40", 0.7)
    circle(d, (x - 5, y - 5, x + 5, y + 5), "#b5c1c6", "#465159", 1)
    circle(d, (x - 2, y - 2, x + 2, y + 2), "#53616a")
    for dx, dy in [(0,-3),(3,0),(0,3),(-3,0)]:
        line(d, [(x, y), (x + dx, y + dy)], "#e4ecee", 0.6)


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
        draw_wheel(layer, x, 34, is_offroad)
        draw_wheel(layer, x, 74, is_offroad)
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
        d.text((40*S, 49*S), "7", fill="#1f2428", stroke_width=0)
    elif kind == "pickup":
        rounded(d, (34,45,68,63), 2, "#285373", "#182a36", 1)
        line(d, [(38,48),(64,48)], "#b9d1da", 1.1)
        line(d, [(38,60),(64,60)], "#b9d1da", 1.1)
        for yy in (51,57):
            line(d, [(40,yy),(62,yy)], "#92a7a5", 0.6)
    elif kind == "sedan":
        rounded(d, (104,47,124,61), 3, "#fff3c8", "#8f762e", 0.8)
        d.text((107*S, 47*S), "TAXI", fill="#564219", stroke_width=0)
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
    out = layer.resize((384, 216), Image.Resampling.LANCZOS)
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
    out=layer.resize((384,216),Image.Resampling.LANCZOS)
    out.save(OUT/"boat.png", optimize=True)


for vehicle_id, (paint, kind, accent) in SPECS.items():
    make_sprite(vehicle_id, paint, kind, accent)
make_boat()
print(f"Generated {len(SPECS) + 1} vehicle PNG sprites in {OUT}")
