"""Builds the itch.io cover (630x500) from the game's own art. Run: python3 tools/make_cover.py"""
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 630, 500
S = 2  # draw at 2x, downscale at the end
bg = Image.open("assets/courtyard.png").convert("RGBA")
scale = H * S / bg.height * 1.18
bg = bg.resize((int(bg.width * scale), int(bg.height * scale)), Image.LANCZOS)
x0 = (bg.width - W * S) // 2
canvas = bg.crop((x0, int(bg.height * 0.08), x0 + W * S, int(bg.height * 0.08) + H * S))

# Night grade: darken and cool the painting so the characters and title glow.
from PIL import ImageEnhance
canvas = ImageEnhance.Brightness(canvas).enhance(0.62)
canvas = Image.alpha_composite(canvas, Image.new("RGBA", canvas.size, (30, 24, 70, 50)))

# Dusk vignette and a dark band for the title.
shade = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
d = ImageDraw.Draw(shade)
for y in range(canvas.height):
    t = y / canvas.height
    a = int(190 * max(0, 1 - t / 0.45) ** 1.4 + 170 * max(0, (t - 0.70) / 0.30) ** 1.3)
    d.line([(0, y), (canvas.width, y)], fill=(18, 16, 30, a))
canvas = Image.alpha_composite(canvas, shade)

def figure(img, height, feet, glow=False):
    global canvas
    f = img.resize((int(img.width * height / img.height), height), Image.LANCZOS)
    pos = (feet[0] - f.width // 2, feet[1] - f.height)
    sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([feet[0] - f.width * 0.32, feet[1] - 14, feet[0] + f.width * 0.32, feet[1] + 10], fill=(10, 8, 18, 120))
    canvas = Image.alpha_composite(canvas, sh.filter(ImageFilter.GaussianBlur(8)))
    canvas.alpha_composite(f, pos)

cast = Image.open("assets/cast.png").convert("RGBA")
cw, ch = cast.width // 4, cast.height // 2
def trim(im):
    a = im.split()[-1].point(lambda v: 255 if v > 40 else 0)
    return im.crop(a.getbbox())
pip = trim(cast.crop((3 * cw, 0, 4 * cw, ch)))
nia = trim(cast.crop((3 * cw, ch, 4 * cw, 2 * ch)))
milo = trim(Image.open("assets/milo.png").convert("RGBA").crop((0, 0, 256, 256)))

ground = int(H * S * 0.87)
# Warm lantern light pooling around the three friends.
glow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
ImageDraw.Draw(glow).ellipse([W * S * 0.10, ground - 470, W * S * 0.90, ground + 40], fill=(255, 196, 110, 70))
canvas = Image.alpha_composite(canvas, glow.filter(ImageFilter.GaussianBlur(90)))
figure(nia, 430, (int(W * S * 0.72), ground - 24))
figure(milo, 400, (int(W * S * 0.47), ground))
figure(pip, 290, (int(W * S * 0.23), ground + 6))


d = ImageDraw.Draw(canvas)
title = ImageFont.truetype("assets/storybook.ttf", 108)
title.set_variation_by_axes([108, 700, 0, 0]) if hasattr(title, "set_variation_by_axes") else None
sub = ImageFont.truetype("assets/storybook.ttf", 40)
cream, gold = (255, 240, 209), (234, 199, 131)
def centred(text, font, y, fill):
    w = d.textlength(text, font=font)
    d.text(((W * S - w) / 2 + 3, y + 4), text, font=font, fill=(10, 8, 18, 170))
    d.text(((W * S - w) / 2, y), text, font=font, fill=fill)
centred("Pocketlight", title, 46, cream)
centred("The Lantern Garden", sub, 176, gold)
tag = ImageFont.truetype("assets/nunito.ttf", 30)
centred("A cosy story adventure  ·  play in your browser", tag, H * S - 58, cream)

canvas.convert("RGB").resize((W, H), Image.LANCZOS).save("itch/cover.png", optimize=True)
print("itch/cover.png")
