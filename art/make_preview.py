"""Renders art/preview.png, the Steam Workshop preview image (1024x1024, original artwork).

Three nested glowing frames, like the mod's inventory frames: curse (purple) outside, Mecha (cyan),
mutated (green) inside, around three overlapping rings.
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 1024
HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")

CURSE = (183, 92, 255)
MECA = (63, 202, 252)
MUTANT = (120, 230, 90)
WHITE = (245, 240, 255)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def background():
    img = Image.new("RGB", (SIZE, SIZE), (10, 6, 18))
    glow = Image.new("RGB", (SIZE, SIZE), (0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse((112, 172, 912, 972), fill=(58, 24, 92))
    glow = glow.filter(ImageFilter.GaussianBlur(170))
    return Image.blend(img, glow, 0.9)


def glow_layer(draw_fn, blur, strength=1):
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer))
    blurred = layer.filter(ImageFilter.GaussianBlur(blur))
    for _ in range(strength - 1):
        blurred = Image.alpha_composite(blurred, layer.filter(ImageFilter.GaussianBlur(blur)))
    return blurred, layer


def add_glowing(img, draw_fn, blur=18, strength=2):
    blurred, sharp = glow_layer(draw_fn, blur, strength)
    img = Image.alpha_composite(img, blurred)
    return Image.alpha_composite(img, sharp)


def centered_text(draw, y, text, fnt, fill):
    box = draw.textbbox((0, 0), text, font=fnt)
    draw.text(((SIZE - (box[2] - box[0])) / 2 - box[0], y), text, font=fnt, fill=fill)


def main():
    img = background().convert("RGBA")
    cx, cy = SIZE // 2, 606

    # Nested frames.
    frames = [(330, 70, CURSE, 18), (262, 58, MECA, 15), (198, 46, MUTANT, 12)]
    for half, radius, color, width in frames:
        box = (cx - half, cy - half, cx + half, cy + half)
        img = add_glowing(
            img, lambda d, b=box, r=radius, c=color, w=width: d.rounded_rectangle(b, r, outline=c + (255,), width=w)
        )

    # Three overlapping rings in the middle.
    ring_r, spread, ring_w = 88, 56, 14
    centers = [(cx, cy - spread, CURSE), (cx - 50, cy + spread * 0.6, MECA), (cx + 50, cy + spread * 0.6, MUTANT)]
    for x, y, color in centers:
        img = add_glowing(
            img,
            lambda d, x=x, y=y, c=color: d.ellipse((x - ring_r, y - ring_r, x + ring_r, y + ring_r), outline=c + (255,), width=ring_w),
            blur=10,
        )
    img = add_glowing(img, lambda d: d.ellipse((cx - 15, cy - 3, cx + 15, cy + 27), fill=WHITE + (255,)), blur=12, strength=3)

    # Title.
    title_font = font("ariblk.ttf", 100)
    img = add_glowing(img, lambda d: centered_text(d, 60, "CURSE COMBOS", title_font, CURSE + (255,)), blur=22, strength=3)
    d = ImageDraw.Draw(img)
    centered_text(d, 60, "CURSE COMBOS", title_font, WHITE)

    # Subtitle in the three colours.
    sub_font = font("seguibl.ttf", 50)
    parts = [("CURSED", CURSE), ("  +  ", WHITE), ("MECHA", MECA), ("  +  ", WHITE), ("MUTATED", MUTANT)]
    widths = [d.textlength(text, font=sub_font) for text, _ in parts]
    x = (SIZE - sum(widths)) / 2
    for (text, color), width in zip(parts, widths):
        d.text((x, 200), text, font=sub_font, fill=color)
        x += width

    img.convert("RGB").save(os.path.join(HERE, "preview.png"), optimize=True)


if __name__ == "__main__":
    main()
