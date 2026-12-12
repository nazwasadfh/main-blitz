#!/usr/bin/env python3
"""Revolt palettes: illogical-impulse colour schemes made from the OFFICIAL palettes of the themes.

tools/palettes-data.json holds the upstream colours of every variant, unchanged, with their sources (catppuccin/palette,
tokyonight.nvim extras, kanagawa.nvim, rose-pine, gruvbox.vim, everforest, nordtheme, draculatheme.com/spec, solarized).
This script only decides which official colour plays which role in the shell (surfaces, text, accents, the 16
terminal colours) and writes one scheme per variant (src/data/palettes/<family>-<variant>.json, the format of
illogical-impulse's named schemes) plus _index.json (the "_" keeps the shell from reading it as a scheme) for `revolt palette` and the settings. No colour is made up here:
every value is one of the variant's official colours.

    python3 tools/make-palettes.py
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = json.loads((ROOT / "tools/palettes-data.json").read_text())
OUT = ROOT / "src/data/palettes"


def block(surf, accents, term):
    keys = ["surface_dim", "surface", "surface_bright", "surface_container_lowest", "surface_container_low",
            "surface_container", "surface_container_high", "surface_container_highest", "on_surface",
            "on_surface_variant", "outline", "outline_variant", "error", "on_accent"]
    b = {k: surf[k] for k in keys}
    b["accents"] = accents
    b["term"] = term
    return b


def S(dim, surface, bright, lowest, low, container, high, highest, fg, fg_variant, outline, outline_variant, error, on_accent):
    return dict(surface_dim=dim, surface=surface, surface_bright=bright, surface_container_lowest=lowest,
                surface_container_low=low, surface_container=container, surface_container_high=high,
                surface_container_highest=highest, on_surface=fg, on_surface_variant=fg_variant, outline=outline,
                outline_variant=outline_variant, error=error, on_accent=on_accent)


# ---- one function per family: variant -> (surfaces, accents, terminal)
def catppuccin(v):
    c = v["colors"]
    dark = v["mode"] == "dark"
    acc = {k: c[k] for k in ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach", "yellow", "green",
                             "teal", "sky", "sapphire", "blue", "lavender"]}
    if dark:
        s = S(c["crust"], c["base"], c["surface1"], c["crust"], c["mantle"], c["surface0"], c["surface1"], c["surface2"],
              c["text"], c["subtext0"], c["overlay0"], c["surface2"], c["red"], c["crust"])
    else:
        s = S(c["crust"], c["base"], c["base"], c["base"], c["mantle"], c["surface0"], c["surface1"], c["surface2"],
              c["text"], c["subtext0"], c["overlay1"], c["surface2"], c["red"], c["base"])
    return s, acc, v["term"]


def tokyonight(v):
    c = v["colors"]
    acc = {k: c[k] for k in ["red", "orange", "yellow", "green", "teal", "cyan", "blue", "magenta", "purple"]}
    s = S(c["bg_dark"], c["bg"], c["bg_highlight"], c["bg_dark1"], c["bg_dark"], c["bg_highlight"], c["fg_gutter"],
          c["dark3"], c["fg"], c["fg_dark"], c["comment"], c["fg_gutter"], c["red"],
          c["bg_dark"] if v["mode"] == "dark" else c["bg"])
    return s, acc, v["term"]


def kanagawa(v):
    c = v["colors"]
    n = v["name"]
    if n == "Wave":
        acc = dict(red=c["waveRed"], orange=c["surimiOrange"], yellow=c["carpYellow"], green=c["springGreen"],
                   aqua=c["waveAqua2"], cyan=c["springBlue"], blue=c["crystalBlue"], violet=c["oniViolet"], pink=c["sakuraPink"])
        s = S(c["sumiInk0"], c["sumiInk3"], c["sumiInk5"], c["sumiInk0"], c["sumiInk2"], c["sumiInk4"], c["sumiInk5"],
              c["sumiInk6"], c["fujiWhite"], c["oldWhite"], c["fujiGray"], c["sumiInk6"], c["samuraiRed"], c["sumiInk0"])
    elif n == "Dragon":
        acc = dict(red=c["dragonRed"], orange=c["dragonOrange"], yellow=c["dragonYellow"], green=c["dragonGreen2"],
                   aqua=c["dragonAqua"], blue=c["dragonBlue2"], violet=c["dragonViolet"], pink=c["dragonPink"])
        s = S(c["dragonBlack0"], c["dragonBlack3"], c["dragonBlack5"], c["dragonBlack0"], c["dragonBlack1"], c["dragonBlack4"],
              c["dragonBlack5"], c["dragonBlack6"], c["dragonWhite"], c["dragonGray"], c["dragonAsh"], c["dragonBlack6"],
              c["dragonRed"], c["dragonBlack0"])
    else:  # Lotus
        acc = dict(red=c["lotusRed"], orange=c["lotusOrange"], yellow=c["lotusYellow"], green=c["lotusGreen"],
                   aqua=c["lotusAqua"], teal=c["lotusTeal1"], blue=c["lotusBlue4"], violet=c["lotusViolet4"], pink=c["lotusPink"])
        s = S(c["lotusWhite0"], c["lotusWhite3"], c["lotusWhite3"], c["lotusWhite3"], c["lotusWhite4"], c["lotusWhite2"],
              c["lotusWhite1"], c["lotusWhite0"], c["lotusInk1"], c["lotusGray2"], c["lotusGray3"], c["lotusWhite0"],
              c["lotusRed"], c["lotusWhite3"])
    return s, acc, v["term"]


def rosepine(v):
    c = v["colors"]
    acc = {k: c[k] for k in ["love", "gold", "rose", "pine", "foam", "iris"]}
    if v["mode"] == "dark":
        s = S(c["_nc"], c["base"], c["highlight_med"], c["_nc"], c["surface"], c["overlay"], c["highlight_med"],
              c["highlight_high"], c["text"], c["subtle"], c["muted"], c["highlight_med"], c["love"], c["base"])
    else:
        s = S(c["highlight_med"], c["base"], c["surface"], c["surface"], c["highlight_low"], c["overlay"], c["highlight_med"],
              c["highlight_high"], c["text"], c["subtle"], c["muted"], c["highlight_high"], c["love"], c["base"])
    return s, acc, v["term"]


def gruvbox(v):
    c = v["colors"]
    k = v["contrast"]
    if v["mode"] == "dark":
        bg0 = {"hard": "dark0_hard", "medium": "dark0", "soft": "dark0_soft"}[k]
        acc = {n: c["bright_" + n] for n in ["red", "orange", "yellow", "green", "aqua", "blue", "purple"]}
        s = S(c["dark0_hard"], c[bg0], c["dark2"], c["dark0_hard"], c["dark0_soft"] if k != "soft" else c["dark1"],
              c["dark1"], c["dark2"], c["dark3"], c["light1"], c["light3"], c["gray_245"], c["dark3"], c["bright_red"],
              c["dark0_hard"])
        term = [c[bg0], c["neutral_red"], c["neutral_green"], c["neutral_yellow"], c["neutral_blue"], c["neutral_purple"],
                c["neutral_aqua"], c["light4"], c["gray_245"], c["bright_red"], c["bright_green"], c["bright_yellow"],
                c["bright_blue"], c["bright_purple"], c["bright_aqua"], c["light1"]]
    else:
        bg0 = {"hard": "light0_hard", "medium": "light0", "soft": "light0_soft"}[k]
        acc = {n: c["faded_" + n] for n in ["red", "orange", "yellow", "green", "aqua", "blue", "purple"]}
        s = S(c["light2"], c[bg0], c["light0_hard"], c["light0_hard"], c["light0_soft"] if k != "soft" else c["light1"],
              c["light1"], c["light2"], c["light3"], c["dark1"], c["dark2"], c["dark4"], c["light3"], c["faded_red"], c[bg0])
        term = [c[bg0], c["neutral_red"], c["neutral_green"], c["neutral_yellow"], c["neutral_blue"], c["neutral_purple"],
                c["neutral_aqua"], c["dark4"], c["gray_244"], c["faded_red"], c["faded_green"], c["faded_yellow"],
                c["faded_blue"], c["faded_purple"], c["faded_aqua"], c["dark1"]]
    return s, acc, term


def everforest(v):
    c = v["colors"]
    acc = {k: c[k] for k in ["red", "orange", "yellow", "green", "aqua", "blue", "purple"]}
    if v["mode"] == "dark":
        s = S(c["bg_dim"], c["bg0"], c["bg3"], c["bg_dim"], c["bg1"], c["bg2"], c["bg3"], c["bg4"], c["fg"], c["grey2"],
              c["grey0"], c["bg5"], c["red"], c["bg0"])
        black, white = c["bg3"], c["fg"]
    else:
        s = S(c["bg_dim"], c["bg0"], c["bg0"], c["bg0"], c["bg1"], c["bg2"], c["bg3"], c["bg4"], c["fg"], c["grey2"],
              c["grey0"], c["bg5"], c["red"], c["bg0"])
        black, white = c["fg"], c["bg3"]
    # everforest's own terminal colours (colors/everforest.vim): black, red, green, yellow, blue, purple, aqua, white x2
    t = [black, c["red"], c["green"], c["yellow"], c["blue"], c["purple"], c["aqua"], white]
    return s, acc, t + t


def nord(v, light=False):
    c = v["colors"]
    acc = dict(red=c["nord11"], orange=c["nord12"], yellow=c["nord13"], green=c["nord14"], teal=c["nord7"],
               cyan=c["nord8"], blue=c["nord9"], deepblue=c["nord10"], purple=c["nord15"])
    if not light:
        s = S(c["nord0"], c["nord0"], c["nord2"], c["nord0"], c["nord1"], c["nord1"], c["nord2"], c["nord3"], c["nord6"],
              c["nord4"], c["nord3"], c["nord2"], c["nord11"], c["nord0"])
        return s, acc, v["term"]
    # Nord's "bright ambiance" (Snow Storm as backgrounds) - only for the light block of the scheme
    s = S(c["nord4"], c["nord6"], c["nord6"], c["nord6"], c["nord5"], c["nord5"], c["nord4"], c["nord4"], c["nord0"],
          c["nord3"], c["nord3"], c["nord4"], c["nord11"], c["nord6"])
    t = [c["nord5"], c["nord11"], c["nord14"], c["nord13"], c["nord10"], c["nord15"], c["nord8"], c["nord1"],
         c["nord4"], c["nord11"], c["nord14"], c["nord13"], c["nord10"], c["nord15"], c["nord7"], c["nord0"]]
    return s, acc, t


def dracula(v):
    c = v["colors"]
    acc = {k: c[k] for k in ["red", "orange", "yellow", "green", "cyan", "purple", "pink"]}
    if v["mode"] == "dark":
        s = S(c["bg_darker"], c["background"], c["selection"], c["bg_darker"], c["bg_dark"], c["bg_light"], c["bg_lighter"],
              c["selection"], c["foreground"], c["comment"], c["comment"], c["selection"], c["red"], c["background"])
    else:
        s = S(c["bg_darker"], c["background"], c["background"], c["background"], c["bg_floating"], c["bg_lighter"],
              c["bg_light"], c["bg_dark"], c["foreground"], c["comment"], c["comment"], c["bg_dark"], c["red"], c["background"])
    return s, acc, v["term"]


def solarized(v):
    c = v["colors"]
    acc = {k: c[k] for k in ["yellow", "orange", "red", "magenta", "violet", "blue", "cyan", "green"]}
    if v["mode"] == "dark":
        s = S(c["base03"], c["base03"], c["base02"], c["base03"], c["base03"], c["base02"], c["base02"], c["base01"],
              c["base0"], c["base01"], c["base01"], c["base02"], c["red"], c["base03"])
    else:
        s = S(c["base2"], c["base3"], c["base3"], c["base3"], c["base3"], c["base2"], c["base2"], c["base1"], c["base00"],
              c["base1"], c["base1"], c["base2"], c["red"], c["base3"])
    # Solarized's own terminal mapping (README): base02 red green yellow blue magenta cyan base2 / base03 orange
    # base01 base00 base0 violet base1 base3
    t = [c["base02"], c["red"], c["green"], c["yellow"], c["blue"], c["magenta"], c["cyan"], c["base2"], c["base03"],
         c["orange"], c["base01"], c["base00"], c["base0"], c["violet"], c["base1"], c["base3"]]
    return s, acc, t


FAMILIES = {
    # id: (builder, defaults (primary, secondary, tertiary accent), counterpart for the other mode {variant: variant})
    "catppuccin": (catppuccin, ("mauve", "blue", "pink"), {"latte": "mocha", "*": "latte"}),
    "tokyonight": (tokyonight, ("blue", "cyan", "purple"), {"day": "night", "*": "day"}),
    "kanagawa": (kanagawa, ("blue", "violet", "yellow"), {"lotus": "wave", "*": "lotus"}),
    "rosepine": (rosepine, ("iris", "rose", "foam"), {"dawn": "main", "*": "dawn"}),
    "gruvbox": (gruvbox, ("yellow", "aqua", "blue"), {"dark-hard": "light-hard", "dark-medium": "light-medium", "dark-soft": "light-soft",
                                                      "light-hard": "dark-hard", "light-medium": "dark-medium", "light-soft": "dark-soft"}),
    "everforest": (everforest, ("green", "aqua", "yellow"), {"dark-hard": "light-hard", "dark-medium": "light-medium", "dark-soft": "light-soft",
                                                            "light-hard": "dark-hard", "light-medium": "dark-medium", "light-soft": "dark-soft"}),
    "nord": (nord, ("cyan", "blue", "purple"), {}),
    "dracula": (dracula, ("purple", "pink", "cyan"), {"alucard": "dracula", "*": "alucard"}),
    "solarized": (solarized, ("blue", "cyan", "yellow"), {"light": "dark", "*": "light"}),
}


# the variant `revolt palette <family>` picks
DEFAULT = {"catppuccin": "catppuccin-mocha", "tokyonight": "tokyonight-night", "kanagawa": "kanagawa-wave",
           "rosepine": "rosepine-main", "gruvbox": "gruvbox-dark-medium", "everforest": "everforest-dark-medium",
           "nord": "nord-nord", "dracula": "dracula-dracula", "solarized": "solarized-dark"}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for f in OUT.glob("*.json"):
        f.unlink()
    index = []
    for fid, (build, (p, s2, t3), other) in FAMILIES.items():
        fam = DATA[fid]
        entry = {"id": fid, "name": fam["name"], "source": fam["source"], "variants": []}
        for vid, v in fam["variants"].items():
            own = block(*build(v))
            if fid == "nord":
                twin = block(*nord(v, light=True))
            else:
                tw = other.get(vid) or other["*"]
                twin = block(*build(fam["variants"][tw]))
            name = fam["name"] if fam["name"].endswith(v["name"]) else f"{fam['name']} {v['name']}"
            scheme = {
                "name": name,
                "_source": fam["source"] + " - generated by tools/make-palettes.py",
                "defaults": {"primary": p, "secondary": s2, "tertiary": t3},
                "dark": own if v["mode"] == "dark" else twin,
                "light": own if v["mode"] == "light" else twin,
            }
            sid = f"{fid}-{vid}"
            (OUT / f"{sid}.json").write_text(json.dumps(scheme, indent=2, ensure_ascii=False) + "\n")
            b = scheme[v["mode"]]
            entry["variants"].append({
                "id": sid, "name": v["name"], "mode": v["mode"],
                # preview: background, the three accents, text
                "preview": [b["surface"], b["accents"][p], b["accents"][s2], b["accents"][t3], b["on_surface"]],
            })
        entry["default"] = DEFAULT[fid]
        index.append(entry)
    (OUT / "_index.json").write_text(json.dumps(index, indent=1, ensure_ascii=False) + "\n")
    print(f"{sum(len(e['variants']) for e in index)} palettes in {len(index)} families -> {OUT}")


if __name__ == "__main__":
    main()
