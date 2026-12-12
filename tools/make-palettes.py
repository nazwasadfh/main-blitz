#!/usr/bin/env python3
"""Revolt palette presets -> src/data/palettes/presets.json

A Revolt palette is a preset for illogical-impulse's Material You colours (matugen: the shell, kitty, GTK, Qt ...):
  seed  an official colour of a theme (tools/palettes-data.json, copied from the themes' own sources)
  type  the Material scheme variant (tonal-spot, neutral, fidelity, content, expressive, rainbow, ...)
  mode  dark | light
The presets are in tools/revolt-presets.json. This script resolves the seeds and computes a preview with the same
Material engine illogical-impulse uses (materialyoucolor), and fails if two presets of a family look alike.
"""
import json, sys, pathlib, importlib
from materialyoucolor.hct import Hct
from materialyoucolor.dynamiccolor.material_dynamic_colors import MaterialDynamicColors as M
from materialyoucolor.utils.color_utils import rgba_from_argb, argb_from_rgb

root = pathlib.Path(__file__).resolve().parent.parent
data = json.load(open(root / "tools/palettes-data.json"))
spec = json.load(open(root / "tools/revolt-presets.json"))
out = root / "src/data/palettes"

SCHEMES = {
    "scheme-tonal-spot": ("scheme_tonal_spot", "SchemeTonalSpot"), "scheme-neutral": ("scheme_neutral", "SchemeNeutral"),
    "scheme-fidelity": ("scheme_fidelity", "SchemeFidelity"), "scheme-content": ("scheme_content", "SchemeContent"),
    "scheme-expressive": ("scheme_expressive", "SchemeExpressive"), "scheme-rainbow": ("scheme_rainbow", "SchemeRainbow"),
    "scheme-fruit-salad": ("scheme_fruit_salad", "SchemeFruitSalad"), "scheme-monochrome": ("scheme_monochrome", "SchemeMonochrome"),
}
TYPE_NAMES = {"scheme-tonal-spot": "Tonal", "scheme-neutral": "Soft", "scheme-fidelity": "Faithful", "scheme-content": "Content",
              "scheme-expressive": "Expressive", "scheme-rainbow": "Rainbow", "scheme-fruit-salad": "Fruit salad", "scheme-monochrome": "Mono"}

hexc = lambda argb: "#{:02x}{:02x}{:02x}".format(*map(round, rgba_from_argb(argb)[:3]))
toargb = lambda h: argb_from_rgb(int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16))

def preview(seed, typ, mode):
    mod, cls = SCHEMES[typ]
    Scheme = getattr(importlib.import_module(f"materialyoucolor.scheme.{mod}"), cls)
    s = Scheme(Hct.from_int(toargb(seed)), mode == "dark", 0.0)
    return [hexc(c.get_hct(s).to_int()) for c in (M.surfaceContainer, M.primary, M.secondary, M.tertiary, M.onSurface)]

def dist(a, b):
    return sum(abs(int(x[i:i+2], 16) - int(y[i:i+2], 16)) for x, y in zip(a, b) for i in (1, 3, 5))

families, bad = [], []
for fam in spec["families"]:
    src = data[fam["id"]]
    presets = []
    for p in fam["presets"]:
        f, v, c = p["seed"].split(".")
        seed = data[f]["variants"][v]["colors"][c]
        assert p["type"] in SCHEMES and p["mode"] in ("dark", "light"), p
        presets.append({"id": p["id"], "name": p["name"], "seed": seed, "seed_name": f"{data[f]['variants'][v]['name']} {c}",
                        "type": p["type"], "style": TYPE_NAMES[p["type"]], "mode": p["mode"],
                        "preview": preview(seed, p["type"], p["mode"])})
    for i, a in enumerate(presets):
        for b in presets[i + 1:]:
            if dist(a["preview"], b["preview"]) < 120:
                bad.append(f"{a['id']} ~ {b['id']} ({dist(a['preview'], b['preview'])})")
    assert fam["default"] in [p["id"] for p in presets], fam["id"]
    families.append({"id": fam["id"], "name": fam["name"], "source": src["source"], "default": fam["default"], "presets": presets})

if bad:
    sys.exit("presets that look alike:\n  " + "\n  ".join(bad))
out.mkdir(parents=True, exist_ok=True)
for old in out.glob("*.json"):
    old.unlink()
json.dump({"families": families}, open(out / "presets.json", "w"), ensure_ascii=False, indent=1)
n = sum(len(f["presets"]) for f in families)
print(f"{n} presets in {len(families)} families -> {out}/presets.json")
