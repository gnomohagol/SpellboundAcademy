#!/usr/bin/env python3
"""Genera art/scroll.png (placas), art/tag.png (rótulos) y art/sheet.png (carteles): pergamino envejecido."""
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parent.parent / "art"
S = 4  # sobremuestreo para suavizar bordes
INK = (74, 44, 22, 255)


def noise(size, cell, seed):
    rnd = random.Random(seed)
    w, h = max(2, size[0] // cell), max(2, size[1] // cell)
    img = Image.new("L", (w, h))
    img.putdata([rnd.randrange(256) for _ in range(w * h)])
    return img.resize(size, Image.BICUBIC)


def paper(mask, seed):
    """Papel manchado, con bordes tostados, recortado por la máscara."""
    size = mask.size
    base = Image.new("RGB", size, (232, 206, 152))
    for cell, colour, strength, offset in (
            (22 * S, (186, 140, 82), .55, 0),
            (7 * S, (247, 228, 184), .45, 1),
            (2 * S, (170, 128, 76), .22, 2)):
        blot = noise(size, cell, seed + offset).point(lambda v: int(v * strength))
        base.paste(Image.new("RGB", size, colour), (0, 0), blot)
    inner = mask.filter(ImageFilter.MinFilter(4 * S + 1)).filter(ImageFilter.GaussianBlur(4 * S))
    burn = ImageChops.invert(inner).point(lambda v: int(v * .85))
    base.paste(Image.new("RGB", size, (122, 70, 30)), (0, 0), burn)
    out = base.convert("RGBA")
    out.putalpha(mask)
    return out


def sheet(name, margin=24, period=512, seed=21):
    """Hoja rasgada para carteles; el centro se repite sin costuras."""
    n = (period + 2 * margin) * S
    p = period * S

    def tile(cell, offset):
        """Ruido periódico, para que el mosaico no deje costuras."""
        rnd = random.Random(seed + offset)
        k = period // cell
        small = Image.new("L", (k, k))
        small.putdata([rnd.randrange(256) for _ in range(k * k)])
        rep = Image.new("L", (k * 3, k * 3))
        for i in range(3):
            for j in range(3):
                rep.paste(small, (i * k, j * k))
        big = rep.resize((p * 3, p * 3), Image.BICUBIC).crop((p, p, p * 2, p * 2))
        out = Image.new("L", (n, n))
        for i in range(-1, 2):
            for j in range(-1, 2):
                out.paste(big, (margin * S + i * p, margin * S + j * p))
        return out

    def jagged(offset):
        rnd = random.Random(seed + offset)
        step = 8
        values = [rnd.uniform(1, 6) for _ in range(period // step)]
        first = -((margin + step - 1) // step)
        return [((margin + i * step) * S, values[i % len(values)] * S)
                for i in range(first, (period + margin) // step + 2)]

    top, right, bottom, left = (jagged(i) for i in range(4))
    outline = ([(x, j) for x, j in top if 6 * S < x < n - 6 * S]
               + [(n - j, y) for y, j in right if 6 * S < y < n - 6 * S]
               + [(x, n - j) for x, j in reversed(bottom) if 6 * S < x < n - 6 * S]
               + [(j, y) for y, j in reversed(left) if 6 * S < y < n - 6 * S])
    mask = Image.new("L", (n, n), 0)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    base = Image.new("RGB", (n, n), (233, 209, 158))
    for cell, colour, strength, offset in (
            (64, (190, 146, 90), .34, 10),
            (16, (249, 232, 190), .34, 11),
            (4, (172, 132, 82), .16, 12)):
        base.paste(Image.new("RGB", (n, n), colour), (0, 0),
                   tile(cell, offset).point(lambda v: int(v * strength)))
    inner = mask.filter(ImageFilter.MinFilter(4 * S + 1)).filter(ImageFilter.GaussianBlur(5 * S))
    base.paste(Image.new("RGB", (n, n), (126, 74, 32)), (0, 0),
               ImageChops.invert(inner).point(lambda v: int(v * .85)))
    img = base.convert("RGBA")
    img.putalpha(mask)
    d = ImageDraw.Draw(img)
    d.line(outline + [outline[0]], fill=(96, 56, 26, 255), width=S + S // 2)
    for inset, width, alpha in ((13, S + S // 2, 170), (18, S // 2 + 1, 120)):
        d.rectangle((inset * S, inset * S, n - inset * S, n - inset * S),
                    outline=(112, 70, 34, alpha), width=width)
    img.resize((n // S, n // S), Image.LANCZOS).save(ART / name)


def torn(x0, x1, y0, y1, jag, seed):
    """Contorno rasgado arriba y abajo."""
    rnd = random.Random(seed)
    top, bottom = [], []
    x = x0
    while x < x1:
        top.append((x, y0 + rnd.uniform(0, jag)))
        bottom.append((x, y1 - rnd.uniform(0, jag)))
        x += rnd.randint(4, 9) * S
    top.append((x1, y0 + jag / 2))
    bottom.append((x1, y1 - jag / 2))
    return top + bottom[::-1]


def roll(img, x, width, height, seed):
    """Extremo enrollado del pergamino."""
    w, h = width * S, height * S
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius=w // 2, fill=255)
    tube = paper(mask, seed)
    shade = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(shade)
    for i in range(w):
        t = i / (w - 1)
        d.line((i, 0, i, h), fill=(84, 44, 16, int(170 * abs(t - .38) ** 1.3 * 1.8)))
    tube = Image.alpha_composite(tube, shade)
    tube.putalpha(mask)
    d = ImageDraw.Draw(tube)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=w // 2, outline=INK, width=S + S // 2)
    d.arc((w * .2, S * 2, w * .8, w * .65), 0, 300, fill=INK, width=S)
    img.alpha_composite(tube, (x * S, (img.height - h) // 2))


def make(name, width, height, roll_w, inset, seed):
    size = (width * S, height * S)
    mask = Image.new("L", size, 0)
    outline = torn(roll_w * S // 2, size[0] - roll_w * S // 2, inset * S, size[1] - inset * S, 3 * S, seed)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    sheet = paper(mask, seed)
    d = ImageDraw.Draw(sheet)
    d.line(outline + [outline[0]], fill=(96, 56, 26, 255), width=S + S // 2)
    # Doble filete de tinta, como en un mapa dibujado a mano.
    for y in (inset + 5, height - inset - 5):
        d.line((roll_w * S + 3 * S, y * S, size[0] - roll_w * S - 3 * S, y * S),
               fill=(112, 70, 34, 150), width=S)
    canvas = Image.new("RGBA", size)
    shadow = Image.new("RGBA", size)
    shadow.paste((20, 10, 4, 120), (0, 2 * S), sheet.getchannel("A"))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(2 * S)))
    canvas.alpha_composite(sheet)
    roll(canvas, 1, roll_w, height - 2, seed + 7)
    roll(canvas, width - roll_w - 1, roll_w, height - 2, seed + 11)
    canvas.resize((width, height), Image.LANCZOS).save(ART / name)


def seal(name, colour, seed):
    """Sello de lacre con estrella."""
    n = 40 * S
    rnd = random.Random(seed)
    img = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(img)
    c = n / 2
    dark = tuple(int(v * .6) for v in colour) + (255,)
    for i in range(14):
        from math import cos, pi, sin
        r = rnd.uniform(3, 5) * S
        x, y = c + cos(i * pi / 7) * 14 * S, c + sin(i * pi / 7) * 14 * S
        d.ellipse((x - r, y - r, x + r, y + r), fill=dark)
    d.ellipse((c - 16 * S, c - 16 * S, c + 16 * S, c + 16 * S), fill=colour + (255,), outline=dark, width=S)
    d.ellipse((c - 11 * S, c - 11 * S, c + 11 * S, c + 11 * S), outline=dark, width=2 * S)
    from math import cos, pi, sin
    star = [(c + cos(i * pi / 5 - pi / 2) * (8 if i % 2 == 0 else 3.5) * S,
             c + sin(i * pi / 5 - pi / 2) * (8 if i % 2 == 0 else 3.5) * S) for i in range(10)]
    d.polygon(star, fill=(255, 226, 170, 235))
    img.resize((40, 40), Image.LANCZOS).save(ART / name)


if __name__ == "__main__":
    make("scroll.png", 320, 72, 24, 5, 3)
    make("tag.png", 220, 36, 14, 2, 9)
    sheet("sheet.png")
    seal("seal_red.png", (158, 36, 30), 4)
    seal("seal_green.png", (44, 112, 62), 5)
