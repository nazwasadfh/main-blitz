#!/usr/bin/env python3
"""Revolt GRUB backgrounds (needs Pillow). Not run by build-iso - the PNGs are committed in src/data.

  tools/make-grub-art.py          -> src/data/grub-theme/background.png            (live ISO: "live / rescue")
                                     src/data/grub-theme-installed/background.png  (installed system: GRUB)
A lightning bolt shot through and shattered by a bullet. Fixed random seed: the output is reproducible.
"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

MAG = (217, 70, 239); CYAN = (34, 211, 238); BG1 = (10, 10, 16); BG2 = (28, 14, 40); HOT = (255, 190, 255)
FONT = next((f for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                         "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf") if os.path.exists(f)), None)
W, H = 1920, 1080


def bolt(cx, cy, s):
    pts = [(0.15, -1.0), (-0.55, 0.12), (-0.05, 0.12), (-0.25, 1.0), (0.55, -0.18), (0.05, -0.18), (0.35, -1.0)]
    return [(cx + x * s, cy + y * s) for x, y in pts]


def render(subtitle, out, subtitle_size=26):
    random.seed(7)
    bg = Image.new("RGB", (W, H)); px = bg.load()
    for y in range(H):
        for x in range(W):
            t = x / W * 0.6 + y / H * 0.4
            px[x, y] = tuple(int(BG1[i] + (BG2[i] - BG1[i]) * t) for i in range(3))
    bg = bg.convert("RGBA")
    ang = math.radians(-7); dx, dy = math.cos(ang), math.sin(ang); nx, ny = -dy, dx
    x0, y0, L = 1020, 630, 860
    hx, hy = x0 + dx * L, y0 + dy * L
    ix, iy = x0 + dx * 480, y0 + dy * 480

    frac = []
    for i in range(81):
        a = -700 + 1400 * i / 80
        j = random.uniform(-11, 11) if abs(a) < 230 else 0
        frac.append((ix + dx * a + nx * j, iy + dy * a + ny * j))

    shape = bolt(1500, 560, 300)
    B = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    g = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(g).polygon(bolt(1500, 560, 330), fill=MAG + (70,))
    B = Image.alpha_composite(B, g.filter(ImageFilter.GaussianBlur(40)))
    ImageDraw.Draw(B).polygon(shape, outline=MAG + (220,), width=4)
    inside = Image.new("L", (W, H), 0); ImageDraw.Draw(inside).polygon(shape, fill=255)
    edge = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(edge).line(frac, fill=HOT + (255,), width=7, joint="curve")
    eglow = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(eglow).line(frac, fill=MAG + (200,), width=26)
    for lay in (eglow.filter(ImageFilter.GaussianBlur(10)), edge):
        m = Image.new("RGBA", (W, H), (0, 0, 0, 0)); m.paste(lay, (0, 0), inside); B = Image.alpha_composite(B, m)

    def half(upper):
        m = Image.new("L", (W, H), 0); far = 3000; s = -1 if upper else 1
        poly = frac + [(frac[-1][0] + s * nx * far, frac[-1][1] + s * ny * far), (frac[0][0] + s * nx * far, frac[0][1] + s * ny * far)]
        ImageDraw.Draw(m).polygon(poly, fill=255); return m
    up = Image.new("RGBA", (W, H), (0, 0, 0, 0)); up.paste(B, (0, 0), half(True))
    lo = Image.new("RGBA", (W, H), (0, 0, 0, 0)); lo.paste(B, (0, 0), half(False))
    bg = Image.alpha_composite(bg, up.rotate(-4, center=(ix, iy), resample=Image.BICUBIC, translate=(-18, -30)))
    bg = Image.alpha_composite(bg, lo.rotate(5, center=(ix, iy), resample=Image.BICUBIC, translate=(26, 30)))

    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0)); f = ImageDraw.Draw(fx)
    for _ in range(34):
        dist = random.uniform(25, 380); a = ang + random.uniform(-0.38, 0.38)
        cx = ix + math.cos(a) * dist; cy = iy + math.sin(a) * dist + random.uniform(-30, 30)
        s = random.uniform(5, 17) * (1 - dist / 460); r = random.uniform(0, math.pi)
        f.polygon([(cx + math.cos(r) * s, cy + math.sin(r) * s), (cx + math.cos(r + 2.3) * s * 0.7, cy + math.sin(r + 2.3) * s * 0.7),
                   (cx + math.cos(r + 4.0) * s * 0.5, cy + math.sin(r + 4.0) * s * 0.5)], fill=MAG + (int(240 * (1 - dist / 430)),))
    for _ in range(46):
        a = ang + random.uniform(-1.0, 1.0); l = random.uniform(18, 110); st = random.uniform(4, 24)
        f.line((ix + math.cos(a) * st, iy + math.sin(a) * st, ix + math.cos(a) * (st + l), iy + math.sin(a) * (st + l)),
               fill=(255, 225, 255, int(random.uniform(90, 230))), width=2)
    bg = Image.alpha_composite(bg, fx.filter(ImageFilter.GaussianBlur(1.1)))
    fl = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(fl).ellipse((ix - 70, iy - 70, ix + 70, iy + 70), fill=(255, 210, 255, 130))
    bg = Image.alpha_composite(bg, fl.filter(ImageFilter.GaussianBlur(28)))

    tr = Image.new("RGBA", (W, H), (0, 0, 0, 0)); t = ImageDraw.Draw(tr); N = 220
    for i in range(N):
        a = i / N; b = (i + 1) / N; w = 0.6 + a ** 1.6 * 5.5; al = int(10 + 245 * a ** 2.2)
        p = [(x0 + dx * L * a + nx * w, y0 + dy * L * a + ny * w), (x0 + dx * L * b + nx * w, y0 + dy * L * b + ny * w),
             (x0 + dx * L * b - nx * w, y0 + dy * L * b - ny * w), (x0 + dx * L * a - nx * w, y0 + dy * L * a - ny * w)]
        t.polygon(p, fill=tuple(int(CYAN[k] + (255 - CYAN[k]) * a ** 3) for k in range(3)) + (al,))
    g2 = tr.filter(ImageFilter.GaussianBlur(9))
    bg = Image.alpha_composite(Image.alpha_composite(Image.alpha_composite(bg, g2), g2), tr)
    hd = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(hd).ellipse((hx - 26, hy - 26, hx + 26, hy + 26), fill=CYAN + (110,))
    bg = Image.alpha_composite(bg, hd.filter(ImageFilter.GaussianBlur(10)))
    d = ImageDraw.Draw(bg)
    d.polygon([(hx + dx * 16, hy + dy * 16), (hx - dx * 10 + nx * 6, hy - dy * 10 + ny * 6), (hx - dx * 10 - nx * 6, hy - dy * 10 - ny * 6)], fill=(255, 255, 255, 255))
    d.text((W - 90, H - 150), "REVOLT", font=ImageFont.truetype(FONT, 64), fill=(240, 240, 245), anchor="rs")
    d.text((W - 90, H - 105), subtitle, font=ImageFont.truetype(FONT, subtitle_size), fill=CYAN, anchor="rs")
    bg.convert("RGB").save(out, optimize=True)


if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "data")
    render("live / rescue", os.path.join(root, "grub-theme", "background.png"))
    render("Grand Unified Bootloader for GNU", os.path.join(root, "grub-theme-installed", "background.png"), 24)
    print("ok")
