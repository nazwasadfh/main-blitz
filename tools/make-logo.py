#!/usr/bin/env python3
"""Revolt logo: the Artix logo wearing a red robe (needs Pillow).

  tools/make-logo.py   -> src/data/logo/revolt-logo.png      (transparent, 1024 px high)
                          src/data/logo/revolt-logo-512.png  (transparent, 512 px high)
Imported by tools/make-grub-art.py for the SDDM and LUKS screen backgrounds.

The A is the Artix logo's three triangles (Simple Icons' artixlinux.svg, 24 x 24 units), drawn like the bolt of
Revolt's GRUB: a violet neon outline over a faint violet fill with a glow. The robe is flat red cloth in two tones, with
straight edges and sharp folds: a hood lying on the tip with a sharp peak, and a cloak falling from the right
shoulder past the ground, over the right leg, its hem cut on a slant.
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageChops

MAG = (217, 70, 239)       # Revolt's violet (GRUB's bolt)
HOT = (255, 190, 255)
RED = (200, 22, 42)
RED_L = (255, 96, 108)
RED_D = (128, 10, 26)
SS = 3                     # supersampling

# the Artix logo (simpleicons.org, artixlinux): tip, left wing, right leg
A_TRIS = [
    [(12, 0), (7.873, 8.462), (19.231, 14.825)],
    [(6.626, 11.018), (0.295, 24), (19.083, 16.238)],
    [(20.472, 17.37), (14.546, 20.772), (23.706, 24)],
]
# the robe: flat, geometric cloth in two tones (lit from the left), like folded fabric - straight edges, sharp folds.
# Hood: a band lying on the tip's two edges with a sharp peak above it; its left half lit, its right half in shade.
HOOD_LEFT = [(12.0, -1.7), (5.8, 10.3), (8.1, 10.3), (12.0, 2.6)]
HOOD_RIGHT = [(12.0, -1.7), (12.0, 2.6), (15.9, 9.4), (18.0, 8.6)]
# the cloak: from the right shoulder past the ground, two facets split by one fold, the hem cut on a slant
CLOAK_LIT = [(15.9, 9.4), (18.0, 8.6), (18.7, 26.2), (15.3, 25.4)]
CLOAK_SHADE = [(18.0, 8.6), (21.6, 26.8), (18.7, 26.2)]


def smooth(pts, n=16):
    """Catmull-Rom through the points (open curve)"""
    P = [pts[0]] + pts + [pts[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t
                                    + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in range(2)))
    out.append(pts[-1])
    return out


XSCALE = 0.75   # the logo is drawn narrower than the Artix logo: taller, slimmer (the look of the first screens)


class Canvas:
    def __init__(self, height, xs=XSCALE):
        # the drawing spans x -1..25, y -2..27 (units); a margin for the glow
        self.u = height * SS / 33.0
        self.h = height * SS
        self.xs = xs
        self.w = int(30 * self.u * xs) + int(2 * self.u)
        self.ox, self.oy = 2.0 * self.u, 3.0 * self.u

    def P(self, pts):
        return [(self.ox + x * self.u * self.xs, self.oy + y * self.u) for x, y in pts]

    def mask(self):
        return Image.new("L", (self.w, self.h), 0)

    def layer(self, color, alpha_mask):
        l = Image.new("RGBA", (self.w, self.h), color + (0,)); l.putalpha(alpha_mask); return l


def erode(m, r):
    """shrink a mask by about r pixels (a blur and a threshold: fast also for big radii)"""
    return m.filter(ImageFilter.GaussianBlur(r / 2)).point(lambda v: 255 if v > 250 else 0)


def scaled(m, f):
    return m.point(lambda v: int(v * f))


def render(height=1024):
    c = Canvas(height)
    img = Image.new("RGBA", (c.w, c.h), (0, 0, 0, 0))
    u = c.u

    # ---- the A, like GRUB's bolt: glow, faint fill, bright outline
    am = c.mask(); outline = c.mask()
    for tri in A_TRIS:
        ImageDraw.Draw(am).polygon(c.P(tri), fill=255)
        ImageDraw.Draw(outline).polygon(c.P(tri), outline=255, width=max(2, int(0.2 * u)))
    img = Image.alpha_composite(img, c.layer(MAG, scaled(am.filter(ImageFilter.GaussianBlur(1.6 * u)), 0.55)))
    inner = ImageChops.multiply(am, ImageChops.invert(erode(am, 0.9 * u)))
    img = Image.alpha_composite(img, c.layer(MAG, scaled(am, 0.16)))
    img = Image.alpha_composite(img, c.layer(MAG, scaled(inner.filter(ImageFilter.GaussianBlur(0.5 * u)), 0.35)))
    img = Image.alpha_composite(img, c.layer(MAG, scaled(outline.filter(ImageFilter.GaussianBlur(0.3 * u)), 0.9)))
    img = Image.alpha_composite(img, c.layer(MAG, scaled(outline, 0.95)))

    # ---- the robe: flat red cloth, two tones, crisp edges
    lit = c.mask(); shade = c.mask()
    ImageDraw.Draw(lit).polygon(c.P(HOOD_LEFT), fill=255)
    ImageDraw.Draw(lit).polygon(c.P(CLOAK_LIT), fill=255)
    ImageDraw.Draw(shade).polygon(c.P(HOOD_RIGHT), fill=255)
    ImageDraw.Draw(shade).polygon(c.P(CLOAK_SHADE), fill=255)
    robe = ImageChops.lighter(lit, shade)
    # a soft shadow on the A and a faint red glow, so it sits in the neon picture
    sh = ImageChops.offset(robe.filter(ImageFilter.GaussianBlur(0.5 * u)), int(-0.2 * u), int(0.3 * u))
    img = Image.alpha_composite(img, c.layer((6, 4, 10), scaled(sh, 0.75)))
    img = Image.alpha_composite(img, c.layer(RED, scaled(robe.filter(ImageFilter.GaussianBlur(1.4 * u)), 0.28)))
    img = Image.alpha_composite(img, c.layer(RED, lit))
    img = Image.alpha_composite(img, c.layer(RED_D, shade))
    # the fold where the two tones meet catches a thin line of light
    fold = c.mask(); ImageDraw.Draw(fold).line(c.P([(12.0, -1.7), (12.0, 2.6)]), fill=255, width=max(1, int(0.08 * u)))
    ImageDraw.Draw(fold).line(c.P([(18.0, 8.6), (18.7, 26.2)]), fill=255, width=max(1, int(0.08 * u)))
    img = Image.alpha_composite(img, c.layer(RED_L, scaled(fold, 0.55)))
    return img.resize((c.w // SS, c.h // SS), Image.LANCZOS)


if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "data", "logo")
    os.makedirs(out, exist_ok=True)
    render(1024).save(os.path.join(out, "revolt-logo.png"))
    render(512).save(os.path.join(out, "revolt-logo-512.png"))
    print("ok")
