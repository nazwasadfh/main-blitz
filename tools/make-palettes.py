#!/usr/bin/env python3
"""Generate Revolt's colour palettes (src/.../usr/share/revolt-os/palettes/*.json).

The files use the named-scheme format of illogical-impulse / end4-pC (scripts/colors/named_scheme.py renders them
through the matugen templates), so the shell, GTK/Qt, the terminal and the wallpaper accents all follow them.
Each palette is written from a small spec: a dark background + foreground, a light paper + ink, the accents and the
8 base terminal colours; the surface ramps, light-mode accents and bright terminal colours are derived.
Run: tools/make-palettes.py   (then tools/bundle.sh)
"""
import json, pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "src/profile/blitzart/live-overlay/usr/share/revolt-os/palettes"

def rgb(h): h = h.lstrip("#"); return [int(h[i:i + 2], 16) for i in (0, 2, 4)]
def hx(c): return "#" + "".join(f"{max(0, min(255, round(v))):02x}" for v in c)
def mix(a, b, t): return hx([x + (y - x) * t for x, y in zip(rgb(a), rgb(b))])
def lum(h):
    def ch(v): v /= 255; return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = map(ch, rgb(h)); return 0.2126 * r + 0.7152 * g + 0.0722 * b
def contrast(a, b): la, lb = sorted((lum(a), lum(b)), reverse=True); return (la + 0.05) / (lb + 0.05)

def darken_for(accent, paper, ink, need=3.6):
    """light mode: pull the accent toward the ink until it reads on the paper"""
    t = 0.0
    c = accent
    while contrast(c, paper) < need and t < 0.95:
        t += 0.05; c = mix(accent, ink, t)
    return c

def brighten(c, fg): return mix(c, fg, 0.22)

PALETTES = {
    "revolt": dict(
        name="Revolt", defaults=("magenta", "cyan", "violet"),
        bg="#0a0a10", fg="#ece6f5", paper="#f6f2fb", ink="#1c0e28",
        accents={"magenta": "#d946ef", "cyan": "#22d3ee", "violet": "#a78bfa", "pink": "#f472b6",
                 "blue": "#60a5fa", "green": "#4ade80", "amber": "#fbbf24", "red": "#f43f5e"},
        term=["#0a0a10", "#f43f5e", "#4ade80", "#fbbf24", "#60a5fa", "#d946ef", "#22d3ee", "#c9c2d6"],
        error="red"),
    "revolt-crimson": dict(
        name="Revolt Crimson", defaults=("crimson", "orchid", "ember"),
        bg="#100a0c", fg="#f0e4e6", paper="#fbf3f3", ink="#2a0c10",
        accents={"crimson": "#e0455a", "blood": "#c0392b", "rose": "#f2768a", "orchid": "#c27bd0",
                 "indigo": "#8a6bd1", "ember": "#f08a4b", "gold": "#e8b84a", "steel": "#8aa4c8"},
        term=["#100a0c", "#e0455a", "#9cc47a", "#e8b84a", "#8aa4c8", "#c27bd0", "#7cc4c4", "#d6c8ca"],
        error="blood"),
    "revolt-ink": dict(
        name="Revolt Ink", defaults=("bone", "violet", "silver"),
        bg="#0c0c0e", fg="#e8e4dc", paper="#f4f1ea", ink="#16161a",
        accents={"bone": "#e8e2d4", "silver": "#b8bcc6", "violet": "#9d7cd8", "ash": "#8e8e98",
                 "rust": "#c26a4a", "moss": "#8fae7a", "steel": "#7d9cc0", "blood": "#c4475a"},
        term=["#0c0c0e", "#c4475a", "#8fae7a", "#cdb27a", "#7d9cc0", "#9d7cd8", "#83b2b0", "#c8c4bc"],
        error="blood"),
    "revolt-volt": dict(
        name="Revolt Volt", defaults=("volt", "spark", "plasma"),
        bg="#070b14", fg="#e3edf9", paper="#f1f6fc", ink="#0b1730",
        accents={"volt": "#38bdf8", "electric": "#22d3ee", "plasma": "#818cf8", "spark": "#facc15",
                 "neon": "#a3e635", "arc": "#f472b6", "ion": "#2dd4bf", "flare": "#fb7185"},
        term=["#070b14", "#fb7185", "#a3e635", "#facc15", "#38bdf8", "#818cf8", "#2dd4bf", "#c3cfdf"],
        error="flare"),
    "revolt-ember": dict(
        name="Revolt Ember", defaults=("ember", "amber", "flame"),
        bg="#110c09", fg="#f2e6da", paper="#fbf4ec", ink="#2b1508",
        accents={"ember": "#f97316", "amber": "#f59e0b", "flame": "#ef4444", "ash": "#d6c7b5",
                 "copper": "#c2805a", "olive": "#a3a35a", "smoke": "#9ca3af", "plum": "#b4729a"},
        term=["#110c09", "#ef4444", "#a3a35a", "#f59e0b", "#8aa0b8", "#b4729a", "#7fb0a0", "#d6c7b5"],
        error="flame"),
    "revolt-toxic": dict(
        name="Revolt Toxic", defaults=("toxic", "mint", "hazard"),
        bg="#090f0a", fg="#e4f2e4", paper="#f2f9f0", ink="#0c2310",
        accents={"toxic": "#84cc16", "acid": "#bef264", "mint": "#34d399", "teal": "#2dd4bf",
                 "hazard": "#facc15", "rad": "#fb7185", "violet": "#a78bfa", "sky": "#7dd3fc"},
        term=["#090f0a", "#fb7185", "#84cc16", "#facc15", "#7dd3fc", "#a78bfa", "#2dd4bf", "#c6d6c6"],
        error="rad"),
}

def dark_block(p):
    bg, fg = p["bg"], p["fg"]
    surf = lambda t: mix(bg, fg, t)
    acc = dict(p["accents"])
    term = p["term"][:]; term[0] = surf(0.05)
    return {
        "surface_dim": bg, "surface": surf(0.035), "surface_bright": surf(0.17),
        "surface_container_lowest": mix(bg, "#000000", 0.25), "surface_container_low": surf(0.06),
        "surface_container": surf(0.09), "surface_container_high": surf(0.13), "surface_container_highest": surf(0.18),
        "on_surface": fg, "on_surface_variant": mix(fg, bg, 0.22), "outline": mix(fg, bg, 0.52),
        "outline_variant": mix(fg, bg, 0.78), "error": acc[p["error"]], "on_accent": bg,
        "accents": acc,
        "term": term + [mix(fg, bg, 0.55)] + [brighten(c, fg) for c in term[1:7]] + [fg],
    }

def light_block(p):
    paper, ink = p["paper"], p["ink"]
    surf = lambda t: mix(paper, ink, t)
    acc = {k: darken_for(v, paper, ink) for k, v in p["accents"].items()}
    base = [paper] + [darken_for(c, paper, ink, 3.2) for c in p["term"][1:7]] + [mix(ink, paper, 0.35)]
    return {
        "surface_dim": surf(0.10), "surface": paper, "surface_bright": paper,
        "surface_container_lowest": mix(paper, "#ffffff", 0.6), "surface_container_low": surf(0.03),
        "surface_container": surf(0.06), "surface_container_high": surf(0.10), "surface_container_highest": surf(0.15),
        "on_surface": ink, "on_surface_variant": mix(ink, paper, 0.22), "outline": mix(ink, paper, 0.5),
        "outline_variant": mix(ink, paper, 0.75), "error": acc[p["error"]], "on_accent": paper,
        "accents": acc,
        "term": base + [mix(ink, paper, 0.5)] + [mix(c, ink, 0.2) for c in base[1:7]] + [ink],
    }

def build(p):
    d = p["defaults"]
    return {"name": p["name"], "defaults": {"primary": d[0], "secondary": d[1], "tertiary": d[2]},
            "dark": dark_block(p), "light": light_block(p)}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for pid, spec in PALETTES.items():
        (OUT / f"{pid}.json").write_text(json.dumps(build(spec), indent=4) + "\n")
    tpl = build(PALETTES["revolt"]); tpl = {"_help": "Copy this file to ~/.config/revolt-os/palettes/<id>.json, rename "
        "\"name\", edit the #RRGGBB values (or: revolt palette new <id>). Then pick it with revolt palette set <id> or in "
        "the shell's settings (Interface > Revolt palettes).", **tpl, "name": "My palette"}
    (OUT / "_template.json").write_text(json.dumps(tpl, indent=4) + "\n")
    print("\n".join(sorted(p.name for p in OUT.glob("*.json"))))
