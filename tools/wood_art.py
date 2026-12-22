#!/usr/bin/env python3
"""Genera art/button_*.png con la veta y la filigrana dorada de art/academy.png."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parent.parent / "art"
S = 4
W, H, CUT = 300, 72, 46
source = Image.open(ART / "academy.png").convert("RGB")


def gold_only(box):
    """Recorta un adorno dorado y vuelve transparente la madera de detrás."""
    piece = source.crop(box)
    r, g, _ = piece.split()
    alpha = ImageChops.multiply(r.point(lambda v: max(0, min(255, (v - 105) * 5))),
                                g.point(lambda v: max(0, min(255, (v - 58) * 6))))
    out = piece.convert("RGBA")
    out.putalpha(alpha)
    return out.crop(alpha.point(lambda v: 255 if v > 90 else 0).getbbox())


def shape(inset):
    """Placa con esquinas cóncavas, como las de la academia."""
    w, h, i = W * S, H * S, inset * S
    notch = 11 * S
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle((i, i, w - i - 1, h - i - 1), radius=6 * S, fill=255)
    for x in (i, w - i):
        for y in (i, h - i):
            r = notch - i // 3
            d.ellipse((x - r, y - r, x + r, y + r), fill=0)
    return mask


def gradient(top, bottom):
    column = Image.new("RGB", (1, H * S))
    for y in range(H * S):
        t = y / (H * S - 1)
        column.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    return column.resize((W * S, H * S))


def layer(img, fill, mask):
    top = fill.convert("RGBA")
    top.putalpha(mask)
    img.alpha_composite(top)


def walnut():
    # Franja de madera lisa bajo la casilla de escritura.
    plank = source.crop((452, 838, 752, 856)).resize((W * S, H * S), Image.BICUBIC)
    return Image.blend(plank, gradient((112, 62, 34), (45, 22, 12)), .42)


def enamel(colour):
    light = tuple(min(255, int(v * 1.35) + 18) for v in colour)
    dark = tuple(int(v * .55) for v in colour)
    return gradient(light, dark)


def make(name, fill):
    img = Image.new("RGBA", (W * S, H * S))
    shadow = Image.new("RGBA", img.size)
    shadow.paste((20, 8, 2, 150), (0, 2 * S), shape(1))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(2 * S)))
    layer(img, Image.new("RGB", img.size, (52, 26, 10)), shape(1))
    layer(img, gradient((255, 226, 140), (150, 92, 32)), shape(2))
    layer(img, Image.new("RGB", img.size, (58, 28, 12)), shape(5))
    layer(img, walnut(), shape(6))
    layer(img, gradient((226, 176, 88), (128, 78, 30)), shape(9))
    layer(img, fill, shape(11))
    img = img.resize((W, H), Image.LANCZOS)
    spray = gold_only((1352, 722, 1421, 850))
    spray = spray.resize((round(spray.width * 46 / spray.height), 46), Image.LANCZOS)
    for side, piece in ((8, spray.transpose(Image.FLIP_LEFT_RIGHT)), (W - 8 - spray.width, spray)):
        img.alpha_composite(piece, (side, (H - piece.height) // 2))
    assert 8 + spray.width <= CUT, "la filigrana no cabe en el extremo fijo"
    img.save(ART / name)


if __name__ == "__main__":
    make("button_wood.png", walnut())
    make("button_teal.png", enamel((14, 104, 100)))
    make("button_ruby.png", enamel((122, 40, 30)))
    make("button_sapphire.png", enamel((42, 66, 122)))
    make("button_amethyst.png", enamel((82, 48, 110)))
