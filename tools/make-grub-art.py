#!/usr/bin/env python3
"""Revolt backgrounds (needs Pillow). Not run by build-iso - the PNGs are committed in src/data.

  tools/make-grub-art.py          -> src/data/grub-theme/background.png            (live ISO: "live / rescue")
                                     src/data/grub-theme-installed/background.png  (installed system: GRUB)
                                     src/data/luks-screen/background.png           (the disk passphrase, before GRUB)
                                     src/data/sddm-theme-revolt/background.png     (the login screen, SDDM)
All four show the Revolt logo on the right (tools/make-logo.py: the Artix logo in a red robe), REVOLT below it.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

MAG = (217, 70, 239); CYAN = (34, 211, 238); BG1 = (10, 10, 16); BG2 = (28, 14, 40); HOT = (255, 190, 255)
RED = (205, 24, 44)
FONT = next((f for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                         "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf") if os.path.exists(f)), None)
W, H = 1920, 1080


def background():
    bg = Image.new("RGB", (W, H)); px = bg.load()
    for y in range(H):
        for x in range(W):
            t = x / W * 0.6 + y / H * 0.4
            px[x, y] = tuple(int(BG1[i] + (BG2[i] - BG1[i]) * t) for i in range(3))
    return bg.convert("RGBA")


def title(bg, subtitle, subtitle_size):
    d = ImageDraw.Draw(bg)
    d.text((W - 90, H - 150), "REVOLT", font=ImageFont.truetype(FONT, 64), fill=(240, 240, 245), anchor="rs")
    if subtitle:
        d.text((W - 90, H - 105), subtitle, font=ImageFont.truetype(FONT, subtitle_size), fill=CYAN, anchor="rs")


def render_logo(subtitle, out, subtitle_size=26):
    """the Revolt logo on the right, where GRUB has its bolt, REVOLT below it"""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import importlib
    logo = importlib.import_module("make-logo")
    bg = background()
    L = logo.render(700)
    cx, cy = 1490, 470
    amb = Image.new("RGBA", (W, H), (0, 0, 0, 0)); a = ImageDraw.Draw(amb)
    a.ellipse((cx - 380, cy - 330, cx + 380, cy + 330), fill=MAG + (26,))
    a.ellipse((cx - 20, cy - 280, cx + 260, cy + 380), fill=RED + (18,))
    bg = Image.alpha_composite(bg, amb.filter(ImageFilter.GaussianBlur(120)))
    bg.alpha_composite(L, (cx - L.width // 2, cy - L.height // 2))
    title(bg, subtitle, subtitle_size)
    bg.convert("RGB").save(out, optimize=True)


if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "data")
    render_logo("live / rescue", os.path.join(root, "grub-theme", "background.png"))
    render_logo("Grand Unified Bootloader for GNU", os.path.join(root, "grub-theme-installed", "background.png"), 24)
    os.makedirs(os.path.join(root, "luks-screen"), exist_ok=True)
    os.makedirs(os.path.join(root, "sddm-theme-revolt"), exist_ok=True)
    render_logo("Linux Unified Key Setup (version 2)", os.path.join(root, "luks-screen", "background.png"), 24)
    render_logo("Simple Desktop Display Manager", os.path.join(root, "sddm-theme-revolt", "background.png"), 24)
    print("ok")
