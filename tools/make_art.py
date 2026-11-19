"""Draws the game's paper-cutout art as SVG files.

    python tools/make_art.py

writes art/items/*.svg (bag icons), art/buildings/*.svg (the "My Town"
plaque), art/townsfolk and art/animals (passers-by), art/people/<id>_<mood>.svg (heads, for
the list, the map and the story cards) and art/people/<id>_<mood>_body.svg
(whole figures, for the cut-outs standing in town). Mood is "sick" (troubled:
before they are helped) or "happy". Everything is one flat style: chunky shapes, a dark blue outline,
and a white paper edge all round, like a sticker.

Any of these files can be replaced by a hand-drawn one of the same name
(.svg or .png); the game only looks at the file names.
"""
import os

INK = "#1b2140"
PAPER = "#ffffff"
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")


class Art:
    """A list of shapes, drawn twice: once fat and white (the paper edge),
    once for real."""

    def __init__(self):
        self.shapes = []  # (tag, attrs, fill, outlined, in_edge)

    def add(self, tag, attrs, fill, outline=True, edge=True, width=5):
        self.shapes.append((tag, attrs, fill, outline, edge, width))
        return self

    def circle(self, cx, cy, r, fill, **k):
        return self.add("circle", f'cx="{cx}" cy="{cy}" r="{r}"', fill, **k)

    def ellipse(self, cx, cy, rx, ry, fill, rot=0, **k):
        t = f' transform="rotate({rot} {cx} {cy})"' if rot else ""
        return self.add("ellipse", f'cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"{t}', fill, **k)

    def rect(self, x, y, w, h, fill, r=6, rot=0, **k):
        t = f' transform="rotate({rot} {x + w / 2} {y + h / 2})"' if rot else ""
        return self.add("rect", f'x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"{t}', fill, **k)

    def path(self, d, fill, **k):
        return self.add("path", f'd="{d}"', fill, **k)

    def line(self, d, color=INK, width=5):
        """A stroke with no fill (mouths, brows, steam). Not part of the edge."""
        self.shapes.append(("path", f'd="{d}"', None, color, False, width))
        return self

    def extend(self, other, dx=0.0, dy=0.0, scale=1.0):
        self.shapes.append(("group", (other, dx, dy, scale), None, None, None, None))
        return self

    def _draw(self, edge_pass):
        out = []
        for tag, attrs, fill, outline, edge, width in self.shapes:
            if tag == "group":
                other, dx, dy, scale = attrs
                inner = other._draw(edge_pass)
                if inner:
                    out.append(f'<g transform="translate({dx} {dy}) scale({scale})">{inner}</g>')
                continue
            if edge_pass:
                if edge:
                    out.append(f'<{tag} {attrs} fill="{PAPER}" stroke="{PAPER}" stroke-width="17" stroke-linejoin="round"/>')
            elif fill is None:
                out.append(f'<{tag} {attrs} fill="none" stroke="{outline}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')
            elif outline:
                out.append(f'<{tag} {attrs} fill="{fill}" stroke="{INK}" stroke-width="{width}" stroke-linejoin="round"/>')
            else:
                out.append(f'<{tag} {attrs} fill="{fill}"/>')
        return "".join(out)

    def save(self, folder, name, view_w, view_h, pixels_w):
        os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
        pixels_h = round(pixels_w * view_h / view_w)
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{pixels_w}" height="{pixels_h}" '
               f'viewBox="0 0 {view_w} {view_h}">{self._draw(True)}{self._draw(False)}</svg>\n')
        with open(os.path.join(ROOT, folder, name + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg)


import math


# --- Items ------------------------------------------------------------------------

## The main colour of each item, for ItemData.color in the game's data.
ITEM_COLOURS = {
    "stew": "#d9783a", "wheel": "#b8864a", "milk": "#8fc4f0", "cider": "#e8a03a",
    "water": "#5aa8e8", "scarecrow": "#e8c25a",
    "wood": "#a8683a", "hay": "#f0c84a", "apples": "#e23b3b", "stone": "#9aa0ac",
    "pumpkins": "#f08a24", "corn": "#ffd23c",
    "eggs": "#f0d2a8", "pancakes": "#e8b05a", "blanket": "#9a7ad8", "cake": "#f6c33c",
    "book": "#3f9a5a", "bouquet": "#ff7fb0",
    "syrup": "#c8762a", "wool": "#f2ead8", "honey": "#f6b21e", "bricks": "#c9553a",
    "sunflowers": "#ffc81e", "popcorn": "#fff3c4",
}


def _steam(a, xs, y=34):
    for x in xs:
        a.line(f"M{x} {y} Q{x - 8} {y - 8} {x} {y - 16} Q{x + 8} {y - 24} {x} {y - 30}", "#ffffff", 5)


def _pumpkin(a, cx, cy, rx, ry, colour="#f08a24", dark="#c9641a"):
    a.rect(cx - 5, cy - ry - 12, 10, 18, "#4a7a3a", r=3, width=4)
    a.ellipse(cx, cy, rx, ry, colour)
    a.line(f"M{cx} {cy - ry + 4} Q{cx - rx * 0.5} {cy} {cx} {cy + ry - 4}", dark, 4)
    a.line(f"M{cx} {cy - ry + 4} Q{cx + rx * 0.5} {cy} {cx} {cy + ry - 4}", dark, 4)


def _apple(a, cx, cy, r, colour="#e23b3b"):
    a.circle(cx, cy, r, colour, width=4)
    a.line(f"M{cx} {cy - r} L{cx + 3} {cy - r - 7}", "#5a3a1a", 4)
    a.circle(cx - r * 0.35, cy - r * 0.35, r * 0.22, "#ffb0a8", outline=False, edge=False)


def _cob(a, cx, cy, rot=0, scale=1.0):
    """A corn cob about 22 wide and 64 tall, husk leaves at the bottom."""
    w, h = 11 * scale, 32 * scale
    a.ellipse(cx, cy, w, h, "#ffd23c", rot=rot, width=4)
    a.ellipse(cx - w * 0.9, cy + h * 0.55, w * 0.7, h * 0.6, "#6fae4a", rot=rot - 22, width=4)
    a.ellipse(cx + w * 0.9, cy + h * 0.55, w * 0.7, h * 0.6, "#6fae4a", rot=rot + 22, width=4)
    for dy in (-0.5, -0.15, 0.2):
        a.line(f"M{cx - w * 0.6} {cy + h * dy} L{cx + w * 0.6} {cy + h * dy}", "#e0a020", 3)


def items():
    a = Art()  # stew: an iron pot, steaming
    a.line("M26 56 Q64 14 102 56", "#4a4f5c", 7)
    a.path("M18 58 L110 58 L104 100 Q100 114 84 114 L44 114 Q28 114 24 100 Z", "#4a4f5c")
    a.ellipse(64, 58, 46, 11, "#d9783a")
    a.circle(50, 57, 5, "#f2c94c", outline=False, edge=False)
    a.circle(72, 60, 5, "#7ed957", outline=False, edge=False)
    a.circle(86, 56, 4, "#f2c94c", outline=False, edge=False)
    _steam(a, (48, 76), 40)
    a.save("items", "stew", 128, 128, 256)

    a = Art()  # wheel: a wooden wagon wheel
    a.circle(64, 64, 52, "#b8864a")
    a.circle(64, 64, 38, "#f4e3b5", width=4, edge=False)
    for i in range(8):
        ang = i * math.pi / 4
        x, y = 64 + math.cos(ang) * 38, 64 + math.sin(ang) * 38
        a.line(f"M64 64 L{x:.1f} {y:.1f}", "#8a5a2a", 8)
    a.circle(64, 64, 12, "#8a5a2a", width=4, edge=False)
    a.circle(64, 64, 4, INK, outline=False, edge=False)
    a.save("items", "wheel", 128, 128, 256)

    a = Art()  # milk: a bottle with a blue label
    a.rect(50, 8, 28, 14, "#8fc4f0", r=5)
    a.path("M52 20 L76 20 L78 40 Q98 50 98 70 L98 106 Q98 118 86 118 L42 118 Q30 118 30 106 L30 70 Q30 50 50 40 Z", "#ffffff")
    a.rect(32, 68, 64, 30, "#8fc4f0", r=0, width=4, edge=False)
    a.circle(64, 83, 9, "#ffffff", width=3, edge=False)
    a.save("items", "milk", 128, 128, 256)

    a = Art()  # cider: a steaming mug with an apple on it
    a.path("M90 62 Q120 60 118 82 Q116 100 88 98", "#b8763a")
    a.path("M92 71 Q108 70 107 82 Q106 90 91 89", "#16223f", outline=False, edge=False)
    a.path("M22 50 L94 50 L90 104 Q88 114 76 114 L40 114 Q28 114 26 104 Z", "#b8763a")
    a.ellipse(58, 50, 36, 9, "#e8a03a")
    _apple(a, 58, 84, 13)
    _steam(a, (44, 70), 36)
    a.save("items", "cider", 128, 128, 256)

    a = Art()  # water: a wooden bucket, full
    a.line("M22 52 Q64 2 106 52", "#8a8f9c", 6)
    a.path("M18 50 L110 50 L100 108 Q98 116 88 116 L40 116 Q30 116 28 108 Z", "#b8864a")
    a.rect(22, 66, 84, 8, "#6a7080", r=0, outline=False, edge=False)
    a.rect(27, 96, 74, 8, "#6a7080", r=0, outline=False, edge=False)
    a.ellipse(64, 50, 46, 11, "#5aa8e8")
    a.line("M44 49 Q54 44 64 49", "#ffffff", 4)
    a.save("items", "water", 128, 128, 256)

    a = Art()  # scarecrow: straw hat, button eyes, arms out on a pole
    a.rect(60, 70, 8, 52, "#8a5a2a", r=2)
    a.rect(10, 70, 108, 16, "#c9483f", r=7)
    a.line("M10 72 L2 66 M10 78 L0 80 M10 84 L4 92", "#e8c25a", 4)
    a.line("M118 72 L126 66 M118 78 L128 80 M118 84 L124 92", "#e8c25a", 4)
    a.path("M44 70 L84 70 L88 106 L40 106 Z", "#c9483f")
    a.rect(54, 86, 12, 12, "#3d6fb8", r=2, width=3, edge=False)
    a.circle(64, 48, 22, "#f4e3b5")
    a.circle(56, 46, 4, INK, outline=False, edge=False)
    a.circle(72, 46, 4, INK, outline=False, edge=False)
    a.line("M54 57 Q64 65 74 57", INK, 4)
    a.path("M40 32 Q44 8 64 8 Q84 8 88 32 Z", "#e8c25a")
    a.rect(28, 28, 72, 10, "#e8c25a", r=5)
    a.save("items", "scarecrow", 128, 128, 256)

    a = Art()  # wood: a stack of logs
    for x, y in ((38, 92), (64, 92), (90, 92), (51, 68), (77, 68), (64, 44)):
        a.circle(x, y, 15, "#a8683a")
    for x, y in ((38, 92), (64, 92), (90, 92), (51, 68), (77, 68), (64, 44)):
        a.circle(x, y, 9, "#f0cf9a", width=3, edge=False)
        a.circle(x, y, 3, "#c9966a", outline=False, edge=False)
    a.save("items", "wood", 128, 128, 256)

    a = Art()  # hay: a bale tied with two cords
    a.rect(12, 38, 104, 64, "#f0c84a", r=10)
    for x in (30, 52, 76, 98):
        a.line(f"M{x} 46 L{x - 4} 60", "#c99a2a", 3)
        a.line(f"M{x - 6} 78 L{x} 94", "#c99a2a", 3)
    a.rect(40, 38, 8, 64, "#a8482e", r=0, outline=False, edge=False)
    a.rect(80, 38, 8, 64, "#a8482e", r=0, outline=False, edge=False)
    a.line("M20 38 L14 28 M34 38 L36 26 M96 38 L102 27 M110 40 L118 32", "#f0c84a", 4)
    a.save("items", "hay", 128, 128, 256)

    a = Art()  # apples: a crate heaped with red apples
    _apple(a, 44, 52, 16)
    _apple(a, 84, 52, 16)
    _apple(a, 64, 40, 17)
    a.path("M12 60 L116 60 L108 112 L20 112 Z", "#b8864a")
    a.line("M17 78 L111 78", "#8a5a2a", 4)
    a.line("M19 95 L109 95", "#8a5a2a", 4)
    a.save("items", "apples", 128, 128, 256)

    a = Art()  # stone: grey blocks
    a.rect(10, 74, 52, 38, "#9aa0ac", r=6)
    a.rect(64, 74, 54, 38, "#8a909c", r=6)
    a.rect(34, 36, 60, 38, "#aab0bc", r=6)
    a.line("M44 48 L56 46", "#ffffff", 4)
    a.line("M20 86 L30 84", "#ffffff", 4)
    a.line("M96 100 L108 98", "#6a7080", 4)
    a.save("items", "stone", 128, 128, 256)

    a = Art()  # pumpkins: a big one and a small one
    _pumpkin(a, 54, 72, 40, 34)
    _pumpkin(a, 96, 92, 22, 18, "#f6a03a", "#d97a20")
    a.save("items", "pumpkins", 128, 128, 256)

    a = Art()  # corn: three cobs
    _cob(a, 34, 66, -18, 1.3)
    _cob(a, 94, 66, 18, 1.3)
    _cob(a, 64, 60, 0, 1.5)
    a.save("items", "corn", 128, 128, 256)

    a = Art()  # turbo: a lightning bolt, for the boost meter
    a.path("M74 6 L24 72 L56 72 L44 122 L104 50 L70 50 Z", "#ffd23c")
    a.save("items", "turbo", 128, 128, 256)

    a = Art()  # home: a little house under autumn leaves
    a.rect(30, 58, 68, 52, "#f4e3b5", r=6)
    a.path("M18 64 L64 20 L110 64 Z", "#b8402e")
    a.rect(78, 26, 12, 22, "#8a4a3a", r=2)
    a.rect(54, 78, 20, 32, "#6b3d24", r=4, width=4)
    a.rect(38, 70, 14, 14, "#8fc4f0", r=2, width=3)
    a.rect(78, 70, 14, 14, "#8fc4f0", r=2, width=3)
    a.save("items", "home", 128, 128, 256)

    a = Art()  # trailer: a small wooden trailer
    a.line("M96 74 L124 74", INK, 7)
    a.rect(10, 40, 88, 46, "#b8864a", r=6)
    a.line("M14 55 L94 55", "#8a5a2a", 4)
    a.line("M14 70 L94 70", "#8a5a2a", 4)
    a.circle(52, 94, 20, "#2a2a36")
    a.circle(52, 94, 8, "#c9ccd6", width=3, edge=False)
    a.save("items", "trailer", 128, 128, 256)

    a = Art()  # you, seen from above, for the map
    a.path("M64 14 L96 96 L64 80 L32 96 Z", "#ffd66b")
    a.save("items", "you", 128, 128, 128)


# --- Buildings: icons for the "My Town" plaque ------------------------------------

def buildings():
    a = Art()  # workshop: a timber shed with a saw on the wall
    a.rect(18, 54, 92, 58, "#b8864a", r=4)
    a.path("M8 60 L64 16 L120 60 Z", "#6a4a3a")
    a.rect(30, 76, 26, 36, "#6b3d24", r=3, width=4)
    a.circle(84, 82, 15, "#c9ccd6", width=4, edge=False)
    a.circle(84, 82, 4, INK, outline=False, edge=False)
    a.save("buildings", "workshop", 128, 128, 256)

    a = Art()  # barn: red, with a white cross-braced door
    a.path("M16 112 L16 62 L36 30 L92 30 L112 62 L112 112 Z", "#c9372e")
    a.line("M12 64 L35 27 L93 27 L116 64", "#f4f1ea", 7)
    a.rect(44, 68, 40, 44, "#a82a24", r=2, width=4)
    a.line("M46 70 L82 110 M82 70 L46 110", "#f4f1ea", 5)
    a.rect(56, 40, 16, 14, "#3a2a1a", r=2, width=3)
    a.save("buildings", "barn", 128, 128, 256)

    a = Art()  # cider mill: stone house, big apple sign, a barrel
    a.rect(22, 52, 76, 60, "#c9b89a", r=4)
    a.path("M12 58 L60 18 L108 58 Z", "#8a4a2e")
    a.rect(34, 80, 20, 32, "#6b3d24", r=3, width=4)
    _apple(a, 76, 76, 13)
    a.ellipse(104, 96, 16, 20, "#b8864a")
    a.line("M90 88 L118 88 M90 104 L118 104", "#6a7080", 4)
    a.save("buildings", "cider_mill", 128, 128, 256)

    a = Art()  # well: stone ring, little roof, a bucket
    a.rect(26, 34, 8, 54, "#8a5a2a", r=2)
    a.rect(94, 34, 8, 54, "#8a5a2a", r=2)
    a.path("M14 40 L64 10 L114 40 Z", "#b8402e")
    a.line("M64 40 L64 60", INK, 4)
    a.path("M54 60 L74 60 L71 76 L57 76 Z", "#b8864a", width=4)
    a.rect(20, 82, 88, 34, "#9aa0ac", r=8)
    a.line("M20 98 L108 98 M48 84 L48 98 M80 84 L80 98 M34 98 L34 114 M64 98 L64 114 M94 98 L94 114", "#6a7080", 3)
    a.save("buildings", "well", 128, 128, 256)

    a = Art()  # market: a stall with a striped awning and pumpkins
    a.rect(20, 50, 8, 62, "#8a5a2a", r=2)
    a.rect(100, 50, 8, 62, "#8a5a2a", r=2)
    a.rect(16, 80, 96, 32, "#b8864a", r=4)
    a.path("M10 52 L20 22 L108 22 L118 52 Z", "#e23b3b")
    for x in (34, 64, 94):
        a.path(f"M{x - 9} 52 L{x - 6} 22 L{x + 6} 22 L{x + 9} 52 Z", "#ffffff", outline=False, edge=False)
    a.line("M10 52 L118 52", INK, 5)
    _pumpkin(a, 44, 72, 13, 10)
    _apple(a, 72, 72, 9)
    _apple(a, 90, 72, 9, "#7ed957")
    a.save("buildings", "market", 128, 128, 256)

    a = Art()  # festival: a striped tent under bunting
    a.path("M16 112 L24 62 L64 26 L104 62 L112 112 Z", "#ffd23c")
    a.path("M46 112 L52 60 L64 26 L76 60 L82 112 Z", "#e8503f", width=4, edge=False)
    a.path("M56 112 L60 82 L68 82 L72 112 Z", "#3a2a1a", width=3, edge=False)
    a.line("M64 26 L64 10", INK, 4)
    a.path("M64 8 L84 14 L64 20 Z", "#3d6fb8", width=3)
    a.line("M4 30 Q34 50 64 26 Q94 50 124 30", INK, 3)
    for x, y, c in ((16, 36, "#e23b3b"), (34, 41, "#7ed957"), (94, 41, "#4a9be8"), (112, 36, "#f08a24")):
        a.path(f"M{x - 7} {y} L{x + 7} {y} L{x} {y + 14} Z", c, width=3)
    a.save("buildings", "festival", 128, 128, 256)


# --- More items and buildings (the bigger town) -----------------------------------

def _flower(a, cx, cy, r, petal, centre="#8a5a2a", n=8):
    """A daisy-like flower head: a ring of petals round a centre."""
    for i in range(n):
        ang = i * 2 * math.pi / n
        a.circle(round(cx + math.cos(ang) * r, 1), round(cy + math.sin(ang) * r, 1), round(r * 0.55, 1), petal, width=3)
    a.circle(cx, cy, round(r * 0.7, 1), centre, width=3, edge=False)


def _shop(a, wall, roof, door="#6b3d24"):
    """A little shop front: walls, a pitched roof and a door on the left."""
    a.rect(18, 54, 92, 58, wall, r=4)
    a.path("M8 60 L64 16 L120 60 Z", roof)
    a.rect(30, 76, 24, 36, door, r=3, width=4)


def items_more():
    a = Art()  # eggs: three eggs in a straw nest
    a.ellipse(42, 62, 15, 20, "#fff6e0", width=4)
    a.ellipse(86, 62, 15, 20, "#f0d2a8", width=4)
    a.ellipse(64, 54, 16, 21, "#fffaf0", width=4)
    a.path("M10 70 Q64 96 118 70 Q114 114 64 116 Q14 114 10 70 Z", "#d9a441")
    a.line("M22 86 L40 96 M52 92 L72 100 M84 96 L104 86 M34 104 L56 108 M74 108 L96 102", "#a8782a", 3)
    a.save("items", "eggs", 128, 128, 256)

    a = Art()  # pancakes: a stack with syrup and butter
    a.ellipse(64, 104, 54, 12, "#e8eaf2")
    for y in (92, 78, 64):
        a.ellipse(64, y, 44, 13, "#e8b05a")
    a.path("M24 60 Q24 46 64 46 Q104 46 104 60 Q104 70 96 70 L96 84 Q92 92 88 84 L88 72 Q76 76 62 74 L62 90 Q58 98 54 90 L54 74 Q40 74 36 70 L36 78 Q32 84 28 78 L28 68 Q24 66 24 60 Z", "#a8521e", width=4, edge=False)
    a.rect(54, 44, 22, 14, "#ffe27a", r=3, width=3, edge=False)
    a.save("items", "pancakes", 128, 128, 256)

    a = Art()  # blanket: folded, woolly, striped
    a.rect(12, 62, 104, 50, "#7a5ab8", r=12)
    a.rect(12, 34, 104, 44, "#9a7ad8", r=12)
    a.line("M22 48 L106 48 M22 62 L106 62", "#f4e3b5", 5)
    a.line("M22 92 L106 92", "#f4e3b5", 5)
    a.line("M16 112 L16 122 M30 112 L30 122 M44 112 L44 122 M58 112 L58 122 M72 112 L72 122 M86 112 L86 122 M100 112 L100 122 M112 112 L112 122", "#7a5ab8", 4)
    a.save("items", "blanket", 128, 128, 256)

    a = Art()  # cake: two layers, honey icing, a cherry
    a.ellipse(64, 108, 54, 10, "#e8eaf2")
    a.rect(18, 60, 92, 46, "#e8b05a", r=8)
    a.line("M20 84 L108 84", "#fff6e0", 6)
    a.path("M18 66 Q18 50 64 50 Q110 50 110 66 Q110 76 100 72 Q94 86 86 74 Q78 68 70 76 Q62 90 54 76 Q46 68 38 76 Q30 86 26 74 Q18 76 18 66 Z", "#f6c33c", width=4, edge=False)
    a.circle(64, 42, 11, "#e23b3b", width=4)
    a.line("M64 32 Q70 22 78 22", "#4a7a3a", 4)
    a.save("items", "cake", 128, 128, 256)

    a = Art()  # book: a closed green garden book with a flower on it
    a.rect(26, 14, 80, 102, "#fff6e0", r=6)
    a.rect(20, 10, 80, 102, "#3f9a5a", r=6)
    a.rect(20, 10, 14, 102, "#2c7443", r=4, width=4, edge=False)
    a.line("M68 92 L68 62", "#bfe8a8", 5)
    a.ellipse(56, 78, 10, 5, "#bfe8a8", rot=30, width=3, edge=False)
    _flower(a, 68, 46, 13, "#ffd23c", "#e8733a", 6)
    a.save("items", "book", 128, 128, 256)

    a = Art()  # bouquet: flowers in a paper wrap with a bow
    _flower(a, 40, 40, 13, "#ff7fb0", "#ffd23c", 6)
    _flower(a, 88, 40, 13, "#ffd23c", "#e8733a", 6)
    _flower(a, 64, 28, 14, "#e8503f", "#ffd23c", 6)
    a.path("M24 56 L104 56 L72 118 L56 118 Z", "#f4e3b5")
    a.path("M24 56 L64 78 L104 56", "#e8d0a0", width=4, edge=False)
    a.path("M64 96 L44 86 L46 106 Z", "#e23b3b", width=3, edge=False)
    a.path("M64 96 L84 86 L82 106 Z", "#e23b3b", width=3, edge=False)
    a.circle(64, 96, 6, "#c92a2a", width=3, edge=False)
    a.save("items", "bouquet", 128, 128, 256)

    a = Art()  # syrup: a jug of maple syrup with a leaf on the label
    a.rect(50, 6, 28, 14, "#8a4a1e", r=4)
    a.path("M84 36 Q112 36 108 58 Q106 70 90 68", "#c8762a")
    a.path("M52 18 L76 18 L78 34 Q100 46 100 68 L100 104 Q100 118 86 118 L42 118 Q28 118 28 104 L28 68 Q28 46 50 34 Z", "#c8762a")
    a.rect(38, 62, 52, 42, "#fff6e0", r=6, width=4, edge=False)
    a.path("M64 68 L69 77 L78 74 L75 83 L84 88 L74 91 L75 99 L64 94 L53 99 L54 91 L44 88 L53 83 L50 74 L59 77 Z", "#e2452e", width=3, edge=False)
    a.save("items", "syrup", 128, 128, 256)

    a = Art()  # wool: a big ball of yarn with a loose end
    a.line("M96 100 Q116 112 104 122 Q92 126 84 118", "#f2ead8", 7)
    a.circle(60, 62, 48, "#f2ead8")
    a.line("M20 44 Q60 20 100 44 M14 64 Q60 40 106 64 M20 86 Q60 62 100 86", "#c9bfa4", 4)
    a.line("M40 22 Q24 62 44 104 M64 14 Q50 62 68 110 M86 24 Q78 62 92 96", "#c9bfa4", 4)
    a.save("items", "wool", 128, 128, 256)

    a = Art()  # honey: a pot, dripping, with a dipper
    a.line("M82 10 L66 44", "#8a5a2a", 7)
    a.ellipse(86, 10, 10, 8, "#b8864a", width=4)
    a.path("M22 56 Q16 118 44 118 L84 118 Q112 118 106 56 Z", "#f6b21e")
    a.rect(16, 42, 96, 18, "#d98a12", r=8)
    a.path("M30 58 Q34 82 42 82 Q50 82 50 66 Q56 74 62 60 Z", "#ffe27a", width=3, edge=False)
    a.rect(40, 88, 48, 18, "#fff6e0", r=5, width=3, edge=False)
    a.line("M48 97 L80 97", "#d98a12", 4)
    a.save("items", "honey", 128, 128, 256)

    a = Art()  # bricks: a stack of red bricks
    for x, y in ((8, 86), (66, 86)):
        a.rect(x, y, 54, 28, "#c9553a", r=4)
    for x, y in ((36, 56),):
        a.rect(x, y, 54, 28, "#d8664a", r=4)
        a.rect(x - 28, y, 26, 28, "#b8482e", r=4)
        a.rect(x + 56, y, 26, 28, "#b8482e", r=4)
    a.rect(22, 26, 54, 28, "#c9553a", r=4)
    a.line("M30 34 L44 34 M46 64 L60 64 M16 94 L30 94 M74 94 L88 94", "#f0a08a", 4)
    a.save("items", "bricks", 128, 128, 256)

    a = Art()  # sunflowers: two tall ones
    a.line("M44 118 L44 66", "#4a8a3a", 7)
    a.line("M88 118 L88 76", "#4a8a3a", 7)
    a.ellipse(58, 98, 12, 6, "#6fae4a", rot=-25, width=3)
    a.ellipse(76, 104, 11, 6, "#6fae4a", rot=25, width=3)
    _flower(a, 44, 44, 21, "#ffc81e", "#6b3d24", 10)
    _flower(a, 88, 58, 16, "#ffc81e", "#6b3d24", 9)
    a.save("items", "sunflowers", 128, 128, 256)

    a = Art()  # popcorn: a striped bucket, heaped
    for x, y, r in ((36, 50, 14), (64, 40, 16), (92, 50, 14), (50, 34, 12), (80, 32, 12), (50, 54, 12), (78, 54, 12)):
        a.circle(x, y, r, "#fff3c4", width=4)
    a.path("M22 56 L106 56 L94 118 L34 118 Z", "#ffffff")
    for x0, x1 in ((22, 36), (50, 64), (78, 92)):
        b0 = 34 + (x0 - 22) * 60 / 84
        b1 = 34 + (x1 - 22) * 60 / 84
        a.path(f"M{x0} 56 L{x1} 56 L{b1:.1f} 118 L{b0:.1f} 118 Z", "#e23b3b", outline=False, edge=False)
    a.path("M22 56 L106 56 L94 118 L34 118 Z", "none", edge=False)
    a.save("items", "popcorn", 128, 128, 256)


def buildings_more():
    a = Art()  # coop: a little hen house on legs, a hen in front
    a.rect(26, 92, 8, 22, "#8a5a2a", r=2)
    a.rect(74, 92, 8, 22, "#8a5a2a", r=2)
    a.rect(16, 50, 78, 46, "#e8c25a", r=4)
    a.path("M6 54 L55 16 L104 54 Z", "#b8402e")
    a.path("M42 96 L42 76 Q42 64 55 64 Q68 64 68 76 L68 96 Z", "#3a2a1a", width=4, edge=False)
    a.ellipse(98, 96, 18, 15, "#ffffff", width=4)
    a.circle(110, 78, 10, "#ffffff", width=4)
    a.path("M104 68 Q108 60 112 68 Q116 60 119 70 Z", "#e23b3b", width=3)
    a.path("M119 78 L127 81 L119 85 Z", "#f6a03a", width=3)
    a.circle(112, 77, 2.5, INK, outline=False, edge=False)
    a.line("M94 110 L94 118 M104 110 L104 118", "#f6a03a", 4)
    a.save("buildings", "coop", 128, 128, 256)

    a = Art()  # pancake house: a diner with a pancake-stack sign
    _shop(a, "#f4e3b5", "#3d8fb8")
    a.rect(62, 74, 40, 24, "#8fc4f0", r=3, width=4, edge=False)
    a.circle(64, 30, 21, "#fff6e0", width=4)
    for y in (38, 31, 24):
        a.ellipse(64, y, 14, 5, "#e8b05a", width=3, edge=False)
    a.rect(60, 16, 8, 6, "#ffe27a", r=1, width=2, edge=False)
    a.save("buildings", "pancake_house", 128, 128, 256)

    a = Art()  # weaver: a thatched cottage with a ball of wool sign
    _shop(a, "#d8c8a8", "#c9a04a")
    a.rect(64, 76, 14, 14, "#8fc4f0", r=2, width=3, edge=False)
    a.circle(92, 86, 18, "#f2ead8", width=4)
    a.line("M78 80 Q92 70 106 80 M76 90 Q92 80 108 90 M86 70 Q80 86 88 102 M98 70 Q94 86 100 100", "#c9bfa4", 3)
    a.save("buildings", "weaver", 128, 128, 256)

    a = Art()  # bakery: pink shop, oven chimney, a cake in the window
    a.rect(84, 14, 16, 34, "#c9553a", r=2)
    a.line("M92 10 Q86 4 92 -2", "#c9ccd6", 4)
    _shop(a, "#f6c8c0", "#a8523a")
    a.rect(60, 72, 42, 30, "#fff6e0", r=3, width=4, edge=False)
    a.rect(68, 84, 26, 14, "#e8b05a", r=3, width=3, edge=False)
    a.path("M68 86 Q68 80 81 80 Q94 80 94 86 Q88 90 81 86 Q74 90 68 86 Z", "#f6c33c", width=2, edge=False)
    a.circle(81, 77, 4, "#e23b3b", width=2, edge=False)
    a.save("buildings", "bakery", 128, 128, 256)

    a = Art()  # school: a red schoolhouse with a bell tower
    a.rect(50, 8, 28, 26, "#f4f1ea", r=3)
    a.path("M44 12 L64 -4 L84 12 Z", "#5a5f73")
    a.path("M57 28 Q57 14 64 14 Q71 14 71 28 Z", "#ffd23c", width=3, edge=False)
    a.rect(18, 56, 92, 56, "#c9372e", r=4)
    a.path("M8 60 L64 26 L120 60 Z", "#5a5f73")
    a.rect(52, 78, 24, 34, "#f4f1ea", r=3, width=4)
    a.rect(26, 70, 16, 18, "#8fc4f0", r=2, width=3, edge=False)
    a.rect(86, 70, 16, 18, "#8fc4f0", r=2, width=3, edge=False)
    a.save("buildings", "school", 128, 128, 256)

    a = Art()  # flower shop: green shop, striped awning, flowers out front
    _shop(a, "#bfe0b0", "#3f9a5a")
    a.path("M56 66 L60 52 L104 52 L108 66 Z", "#ff7fb0", width=4, edge=False)
    a.path("M70 66 L72 52 L82 52 L82 66 Z", "#ffffff", outline=False, edge=False)
    a.path("M94 66 L92 52 L102 52 L105 66 Z", "#ffffff", outline=False, edge=False)
    a.rect(60, 100, 46, 14, "#b8864a", r=3, width=4)
    a.line("M70 100 L70 88 M83 100 L83 84 M96 100 L96 88", "#4a8a3a", 4)
    _flower(a, 70, 84, 7, "#e8503f", "#ffd23c", 6)
    _flower(a, 83, 78, 7, "#ffd23c", "#e8733a", 6)
    _flower(a, 96, 84, 7, "#ff7fb0", "#ffd23c", 6)
    a.save("buildings", "flower_shop", 128, 128, 256)



# --- People -------------------------------------------------------------------------

def face(a, skin, mood, nose=None, cheeks="#ff9aa2", small_mouth=False, drop=False, cross=False):
    """The shared head: ears, face, then eyes and mouth for the mood."""
    shade = nose or "#e3a583"
    a.circle(44, 112, 12, skin)
    a.circle(156, 112, 12, skin)
    a.circle(100, 108, 58, skin)
    if mood == "calm":  # townsfolk: dot eyes and a little smile
        a.circle(66, 126, 12, cheeks, outline=False, edge=False)
        a.circle(134, 126, 12, cheeks, outline=False, edge=False)
        a.circle(80, 106, 6.5, INK, outline=False, edge=False)
        a.circle(120, 106, 6.5, INK, outline=False, edge=False)
        a.circle(82, 104, 2, "#ffffff", outline=False, edge=False)
        a.circle(122, 104, 2, "#ffffff", outline=False, edge=False)
        a.line("M84 138 Q100 150 116 138", INK, 5)
    elif mood == "happy":
        a.circle(66, 126, 12, cheeks, outline=False, edge=False)
        a.circle(134, 126, 12, cheeks, outline=False, edge=False)
        a.line("M68 106 Q80 92 92 106", INK, 6)
        a.line("M108 106 Q120 92 132 106", INK, 6)
        a.path("M76 128 Q100 160 124 128 Z", "#8a2231", width=4, edge=False)
        a.path("M86 144 Q100 152 114 144 Q100 138 86 144 Z", "#ff8a8a", outline=False, edge=False)
    else:
        a.circle(66, 126, 12, cheeks, outline=False, edge=False)
        a.circle(134, 126, 12, cheeks, outline=False, edge=False)
        a.circle(80, 106, 6.5, INK, outline=False, edge=False)
        a.circle(120, 106, 6.5, INK, outline=False, edge=False)
        a.circle(82, 104, 2, "#ffffff", outline=False, edge=False)
        a.circle(122, 104, 2, "#ffffff", outline=False, edge=False)
        if cross:
            a.line("M64 86 L90 96", INK, 6)
            a.line("M110 96 L136 86", INK, 6)
        else:
            a.line("M66 94 L90 86", INK, 5)
            a.line("M110 86 L134 94", INK, 5)
        if small_mouth:
            a.ellipse(100, 142, 6, 8, "#8a2231", width=4, edge=False)
        else:
            a.line("M80 144 Q90 134 100 142 Q110 150 120 140", INK, 5)
        if drop:
            a.path("M146 74 Q156 90 148 96 Q138 96 140 86 Z", "#7cc8ff", width=3, edge=False)
    a.ellipse(100, 122, 9, 7, shade, outline=nose is not None, edge=False, width=3)


# --- Townsfolk: every one a different person ---------------------------------------
#
# Each townsperson is generated from a spec (age, skin, hair, hat, coat,
# extras). The specs come from a fixed seed and no two are alike, apart from
# the twins, who share a spec and stand side by side in town. Files go in
# art/townsfolk/ as tf_NN_calm_body and tf_NN_wave_body (twins: twin_*).

SKINS = [("#fbd9c0", "#e8a98a"), ("#f6cfae", "#e3a583"), ("#f2c9a6", "#e0a07c"), ("#eeb48c", "#d48e66"),
         ("#d9a27a", "#b77a55"), ("#a8714f", "#8a5638"), ("#8d5a3c", "#6e4128"), ("#6b4430", "#4f2e1e")]
HAIR = {"black": "#1f1a24", "dark": "#4a2e1c", "brown": "#7a4a2a", "auburn": "#8a3a22",
        "ginger": "#d9542b", "blonde": "#f6cf4a", "grey": "#9a9aa6", "white": "#e8e8ee"}
COAT_COLOURS = ["#5a5f73", "#2f6b5a", "#7a4f8a", "#8a5a34", "#3aa0a0", "#2e4a8a", "#b8402e", "#c98a2e",
                "#6a3a4a", "#4a7a3a", "#3d6fb8", "#8a8f9c", "#c95a7a", "#2a2a36", "#a86a4a", "#5a8a8a"]
BRIGHT = ["#d8402e", "#ffd23c", "#ffffff", "#4a9be8", "#7ed957", "#ff6fa5", "#f4e3b5", "#e8933a", "#9a5ad0"]
LEGS = ["#3a3a48", "#26304f", "#4a4a5a", "#5a4a3a", "#3a4a7a", "#2a2a36"]
BOOTS = ["#16182a", "#2a2a36", "#3a2a1a", "#4a3426", "#6a2a2a"]

HATS = {  # who may wear what
    "man": ["top", "bowler", "cap", "bobble", "ushanka", "none", "none", "beret"],
    "woman": ["bonnet", "bobble", "earmuffs", "beret", "ushanka", "none", "none", "hood"],
    "oldman": ["top", "bowler", "cap", "ushanka", "none"],
    "oldwoman": ["bonnet", "hood", "beret", "none", "none"],
    "boy": ["bobble", "cap", "earmuffs", "ushanka", "none"],
    "girl": ["bobble", "earmuffs", "beret", "hood", "none"],
}
HAIRDOS = {
    "man": ["short", "short", "curly", "long"],
    "woman": ["bun", "long", "bob", "curly", "plait"],
    "oldman": ["tufts", "short"],
    "oldwoman": ["bun", "curly"],
    "boy": ["short", "curly", "short"],
    "girl": ["pigtails", "bob", "long", "plait"],
}
EXTRAS = {
    "man": ["scarf", "scarf", "satchel", "parcel", "none", "none", "lantern", "apron"],
    "woman": ["scarf", "shawl", "parcel", "basket", "none", "muff"],
    "oldman": ["scarf", "cane", "none", "lantern"],
    "oldwoman": ["shawl", "shawl", "basket", "cane", "scarf"],
    "boy": ["scarf", "sled", "none", "scarf"],
    "girl": ["scarf", "muff", "none", "doll"],
}
HEIGHTS = {"man": (0.96, 1.0), "woman": (0.91, 0.96), "oldman": (0.86, 0.92), "oldwoman": (0.84, 0.88),
           "boy": (0.72, 0.8), "girl": (0.72, 0.8)}
AGES = ["man", "woman", "man", "woman", "oldman", "oldwoman", "boy", "girl", "man", "woman"]


def folk_specs(count, seed=1224):
    import random
    rng = random.Random(seed)
    specs = {}
    seen = set()
    i = 0
    while len(specs) < count:
        age = AGES[i % len(AGES)]
        i += 1
        skin = rng.choice(SKINS)
        if age.startswith("old"):
            hair = rng.choice(["grey", "white", "white"])
        else:
            hair = rng.choice(["black", "dark", "brown", "auburn", "ginger", "blonde"])
        spec = {
            "age": age, "skin": skin, "hair": hair, "hairdo": rng.choice(HAIRDOS[age]),
            "hat": rng.choice(HATS[age]), "hat_colour": rng.choice(BRIGHT + COAT_COLOURS),
            "coat": rng.choice(COAT_COLOURS), "trim": rng.choice(BRIGHT), "legs": rng.choice(LEGS),
            "boots": rng.choice(BOOTS), "extra": rng.choice(EXTRAS[age]),
            "glasses": rng.random() < (0.55 if age.startswith("old") else 0.15),
            "whiskers": rng.choice(["moustache", "beard", "whiskers", "none", "none"]) if age in ("man", "oldman") else "none",
            "tall": rng.uniform(*HEIGHTS[age]),
        }
        # Nobody alike: no two share a coat and hat, or a face and hair.
        keys = [("coat", age, spec["coat"], spec["hat"]), ("face", spec["skin"], spec["hair"], spec["hairdo"], spec["hat"])]
        if any(k in seen for k in keys):
            continue
        seen.update(keys)
        specs[f"tf_{len(specs):02d}"] = spec
    # Twins: one spec each, used for two people standing together.
    specs["twin_girls"] = {"age": "girl", "skin": SKINS[1], "hair": "blonde", "hairdo": "pigtails", "hat": "none",
                           "hat_colour": "#ff6fa5", "coat": "#ff8fbb", "trim": "#ffffff", "legs": "#ffffff",
                           "boots": "#8a3a4a", "extra": "scarf", "glasses": False, "whiskers": "none", "tall": 0.74}
    specs["twin_boys"] = {"age": "boy", "skin": SKINS[6], "hair": "black", "hairdo": "short", "hat": "bobble",
                          "hat_colour": "#7ed957", "coat": "#2f6b5a", "trim": "#d8402e", "legs": "#3a4a7a",
                          "boots": "#16182a", "extra": "scarf", "glasses": False, "whiskers": "none", "tall": 0.76}
    return specs


FOLK = folk_specs(84)


def _hat(a, hat, colour):
    if hat == "top":
        a.rect(62, 0, 76, 66, "#22222e", r=5)
        a.rect(62, 44, 76, 10, colour, r=0, outline=False, edge=False)
        a.rect(38, 60, 124, 14, "#22222e", r=7)
    elif hat == "bowler":
        a.path("M52 74 Q52 22 100 20 Q148 22 148 74 Z", "#2a2a36")
        a.rect(34, 66, 132, 14, "#2a2a36", r=7)
        a.rect(54, 58, 92, 8, colour, r=0, outline=False, edge=False)
    elif hat == "cap":
        a.path("M40 84 Q42 38 100 36 Q158 38 160 84 Q100 70 40 84 Z", colour)
        a.path("M60 84 Q100 74 150 84 L166 98 Q100 90 52 96 Z", "#2a2a36")
    elif hat == "bobble":
        a.path("M40 86 Q42 34 100 32 Q158 34 160 86 Q100 70 40 86 Z", colour)
        a.rect(34, 76, 132, 20, "#f4f1ea", r=10)
        a.circle(100, 26, 15, "#f4f1ea")
    elif hat == "ushanka":
        a.rect(30, 80, 30, 64, "#8a6a4a", r=14)
        a.rect(140, 80, 30, 64, "#8a6a4a", r=14)
        a.path("M42 80 Q44 30 100 28 Q156 30 158 80 Z", colour)
        a.rect(34, 66, 132, 24, "#8a6a4a", r=12)
    elif hat == "beret":
        a.ellipse(96, 54, 66, 26, colour, rot=-8)
        a.circle(96, 26, 6, colour)
    elif hat == "bonnet":
        a.path("M30 120 Q24 30 100 26 Q176 30 170 120 Q150 70 100 66 Q50 70 30 120 Z", colour)
        a.path("M40 128 L60 170 L70 160 Z", "#f4f1ea", width=4)
        a.path("M160 128 L140 170 L130 160 Z", "#f4f1ea", width=4)
    elif hat == "hood":
        a.path("M24 150 Q14 20 100 18 Q186 20 176 150 Q164 66 100 62 Q36 66 24 150 Z", colour)
        a.line("M30 146 Q22 28 100 26 Q178 28 170 146", "#f4f1ea", 7)  # fur trim
    elif hat == "earmuffs":
        a.line("M40 100 Q40 30 100 30 Q160 30 160 100", INK, 8)
        a.circle(38, 108, 20, colour)
        a.circle(162, 108, 20, colour)


def townsfolk_head(who, mood):
    """Townsfolk are never poorly: "calm" walking about, "wave" waving."""
    f = FOLK[who]
    a = Art()
    m = "happy" if mood == "wave" else "calm"
    hair = HAIR[f["hair"]]
    hat = f["hat"]
    do = f["hairdo"]
    skin, nose = f["skin"]
    covered = hat in ("hood", "bonnet", "ushanka")
    # Hair that shows behind the head.
    if not covered:
        if do == "long":
            a.path("M40 100 Q34 60 100 56 Q166 60 160 100 L170 186 Q150 198 132 190 L140 110 L60 110 L68 190 Q50 198 30 186 Z", hair)
        elif do == "bob":
            a.path("M38 120 Q32 50 100 46 Q168 50 162 120 L162 160 L138 160 L140 100 L60 100 L62 160 L38 160 Z", hair)
        elif do == "pigtails":
            a.ellipse(30, 120, 18, 30, hair, rot=14)
            a.ellipse(170, 120, 18, 30, hair, rot=-14)
        elif do == "plait":
            a.path("M140 120 Q176 150 160 196 Q150 200 146 190 Q160 150 132 128 Z", hair)
        elif do == "bun" and hat in ("none", "earmuffs"):
            a.circle(100, 40, 22, hair)
        elif do == "curly":
            for x, y in ((42, 96), (158, 96), (46, 130), (154, 130)):
                a.circle(x, y, 18, hair)
        elif do == "tufts":
            a.path("M44 96 Q40 130 54 146 L60 100 Z", hair)
            a.path("M156 96 Q160 130 146 146 L140 100 Z", hair)
        if do in ("short", "curly", "bob", "long", "plait", "bun") and hat == "none":
            a.path("M42 108 Q34 48 100 44 Q166 48 158 108 Q140 80 100 80 Q60 80 42 108 Z", hair)
    face(a, skin, m, nose=nose)
    if f["whiskers"] == "beard":
        a.path("M52 128 Q60 176 100 178 Q140 176 148 128 Q124 150 100 134 Q76 150 52 128 Z", hair, edge=False)
    elif f["whiskers"] == "moustache":
        a.path("M100 130 Q84 124 72 134 Q86 142 100 136 Q114 142 128 134 Q116 124 100 130 Z", hair, width=4, edge=False)
    elif f["whiskers"] == "whiskers":
        a.path("M46 110 Q44 150 70 156 L64 122 Z", hair, edge=False)
        a.path("M154 110 Q156 150 130 156 L136 122 Z", hair, edge=False)
    if f["glasses"]:
        a.line("M66 106 A13 13 0 1 0 92 106 A13 13 0 1 0 66 106", INK, 4)
        a.line("M108 106 A13 13 0 1 0 134 106 A13 13 0 1 0 108 106", INK, 4)
        a.line("M92 106 L108 106", INK, 4)
    # A fringe in front, when no hat hides it.
    if hat in ("none", "earmuffs") and do != "tufts":
        a.path("M46 100 Q52 60 100 58 Q148 60 154 100 Q126 78 100 84 Q74 78 46 100 Z", hair, edge=False)
    if do == "pigtails" and not covered:
        a.circle(36, 96, 7, f["trim"], width=3, edge=False)
        a.circle(164, 96, 7, f["trim"], width=3, edge=False)
    _hat(a, hat, f["hat_colour"])
    return a


def folk_extras(b, f, happy):
    """Things a townsperson wears or carries, drawn over the coat."""
    e = f["extra"]
    if e == "scarf":
        b.path("M60 166 Q100 186 140 166 L144 188 Q100 206 56 188 Z", f["trim"], width=4)
        b.rect(116, 180, 20, 46, f["trim"], r=5, width=4)
    elif e == "shawl":
        b.path("M58 172 Q100 150 142 172 L150 236 Q100 214 50 236 Z", f["trim"], width=4, edge=False)
    elif e == "satchel":
        b.path("M62 176 L150 290 L136 298 L56 188 Z", "#6a4a2a", width=4, edge=False)
        b.rect(118, 250, 50, 40, "#8a6a3a", r=6, width=4)
    elif e == "apron":
        b.path("M76 196 L124 196 L132 296 Q100 304 68 296 Z", "#f4f1ea", width=4, edge=False)
    elif e == "parcel" and not happy:
        b.rect(66, 222, 68, 50, "#c9483f", r=4)
        b.rect(94, 222, 12, 50, "#ffd23c", r=0, width=3, edge=False)
        b.rect(66, 240, 68, 12, "#ffd23c", r=0, width=3, edge=False)
    elif e == "basket" and not happy:
        b.line("M140 252 Q166 214 190 252", "#8a6a3a", 6)
        b.path("M134 250 L196 250 L188 290 L142 290 Z", "#b8864a", width=4)
    elif e == "muff" and not happy:
        b.ellipse(100, 250, 40, 22, "#f4f1ea")
    elif e == "lantern" and not happy:
        b.line("M162 258 L162 272", INK, 4)
        b.rect(148, 272, 28, 34, "#ffd23c", r=5, width=4)
    elif e == "cane" and not happy:
        b.line("M164 258 L176 352", "#6a4a2a", 8)
    elif e == "sled" and not happy:
        b.line("M150 256 L190 330", "#8a6a3a", 4)
        b.rect(160, 330, 40, 12, "#d8402e", r=4, width=4)
    elif e == "doll" and not happy:
        b.circle(52, 236, 12, "#f6cfae", width=3)
        b.rect(42, 246, 20, 26, f["trim"], r=6, width=3)
    if f["age"] in ("woman", "oldwoman", "girl"):  # a skirt to the boots
        b.path("M50 290 Q100 304 150 290 L160 334 Q100 348 40 334 Z", f["coat"], edge=False)
    if e not in ("scarf", "shawl", "apron"):
        for y in (196, 226, 256):
            b.circle(100, y, 5, f["trim"], width=3, edge=False)


def _glasses(a):
    a.line("M65 106 A15 15 0 1 0 95 106 A15 15 0 1 0 65 106", INK, 4)
    a.line("M105 106 A15 15 0 1 0 135 106 A15 15 0 1 0 105 106", INK, 4)
    a.line("M95 106 L105 106", INK, 4)


def _shiver(a):
    """Little wobble marks either side of a cold head."""
    for x, s in ((22, 1), (178, -1)):
        a.line(f"M{x} 84 L{x + 8 * s} 92 L{x} 100", "#8fc4f0", 5)
        a.line(f"M{x} 116 L{x + 8 * s} 124 L{x} 132", "#8fc4f0", 5)


def head(who, mood):
    """The people who need help (mood "sick" = troubled, before being helped;
    "happy" = after), and the rider. 200 x 200."""
    if who in FOLK:
        return townsfolk_head(who, mood)
    a = Art()
    sick = mood == "sick"
    if who == "woodcutter":  # big brown beard, red wool cap; blue with cold
        a.path("M44 110 Q36 186 100 192 Q164 186 156 110 Z", "#7a4a2a")
        face(a, "#f2c9a6", mood, nose="#7fa8e8" if sick else "#f0a58c", cheeks="#b8cdf0" if sick else "#ff9aa2")
        a.path("M50 126 Q56 184 100 188 Q144 184 150 126 Q124 152 100 134 Q76 152 50 126 Z", "#7a4a2a", edge=False)
        a.path("M40 86 Q42 30 100 28 Q158 30 160 86 Q100 70 40 86 Z", "#c9372e")
        a.rect(34, 72, 132, 22, "#a82a24", r=10)
        for x in (56, 78, 100, 122, 144):
            a.line(f"M{x} 76 L{x} 90", "#7a1a18", 3)
        if sick:
            _shiver(a)
    elif who == "farmer":  # hay farmer: wide straw hat, ginger sideburns, freckles
        a.path("M44 104 Q40 146 60 156 L62 110 Z", "#d9542b")
        a.path("M156 104 Q160 146 140 156 L138 110 Z", "#d9542b")
        face(a, "#eeb48c", mood, drop=sick)
        for x, y in ((72, 120), (80, 124), (120, 124), (128, 120)):
            a.circle(x, y, 2.2, "#b9734a", outline=False, edge=False)
        a.line("M118 150 Q134 150 150 138", "#c99a2a", 4)  # a straw to chew
        a.path("M52 70 Q54 22 100 20 Q146 22 148 70 Z", "#f0c84a")
        a.ellipse(100, 72, 92, 16, "#f0c84a")
        a.rect(54, 54, 92, 10, "#a8482e", r=0, outline=False, edge=False)
    elif who == "apple_grower":  # older woman: grey hair, red spotted headscarf, glasses
        a.path("M42 112 Q38 150 56 160 L58 108 Z", "#b8b8c4")
        a.path("M158 112 Q162 150 144 160 L142 108 Z", "#b8b8c4")
        face(a, "#f6cfae", mood, drop=sick)
        _glasses(a)
        a.path("M38 100 Q36 36 100 32 Q164 36 162 100 Q140 70 100 70 Q60 70 38 100 Z", "#d8402e")
        a.path("M150 60 L186 50 L176 74 L190 92 L156 84 Z", "#d8402e")
        for x, y in ((66, 60), (100, 48), (134, 60), (84, 66), (118, 66)):
            a.circle(x, y, 4, "#ffffff", outline=False, edge=False)
        a.path("M60 84 Q100 70 140 84 Q100 80 60 84 Z", "#b8b8c4", width=3, edge=False)
    elif who == "stonemason":  # sturdy woman: dark skin, black hair, grey cap, a smudge of dust
        a.path("M40 116 Q34 60 100 54 Q166 60 160 116 Q162 150 150 158 L148 108 L52 108 L50 158 Q38 150 40 116 Z", "#1f1a24")
        face(a, "#a8714f", mood, nose="#7f8fc8" if sick else "#8a5638", cheeks="#9aa8d8" if sick else "#d9785a",
             small_mouth=False)
        if sick:  # teeth chattering
            a.rect(84, 136, 32, 14, "#ffffff", r=3, width=4, edge=False)
            a.line("M84 143 L116 143 M92 136 L92 150 M100 136 L100 150 M108 136 L108 150", INK, 2)
            _shiver(a)
        a.ellipse(128, 134, 9, 5, "#d9d2c4", rot=-20, outline=False, edge=False)
        a.path("M40 84 Q42 38 100 36 Q158 38 160 84 Q100 70 40 84 Z", "#8a8f9c")
        a.path("M60 84 Q100 74 150 84 L168 98 Q100 90 50 96 Z", "#6a7080")
    elif who == "pumpkin_grower":  # young man: curly black hair, round glasses
        for x, y in ((46, 84), (154, 84), (44, 114), (156, 114), (62, 58), (138, 58), (100, 46), (80, 50), (120, 50)):
            a.circle(x, y, 20, "#2a2030")
        face(a, "#d9a27a", mood, nose="#b77a55", drop=sick)
        _glasses(a)
        for x, y in ((62, 74), (86, 66), (114, 66), (138, 74)):
            a.circle(x, y, 15, "#2a2030", edge=False)
    elif who == "corn_farmer":  # tall: blue bandana, blond moustache; cross when the crows come
        a.path("M44 104 Q42 140 56 150 L60 108 Z", "#f6cf4a")
        a.path("M156 104 Q158 140 144 150 L140 108 Z", "#f6cf4a")
        face(a, "#f0c4a0", mood, cross=True)
        a.path("M100 130 Q84 124 68 138 Q84 148 100 138 Q116 148 132 138 Q116 124 100 130 Z", "#f6cf4a", width=4, edge=False)
        a.path("M42 92 Q46 44 100 42 Q154 44 158 92 Q100 72 42 92 Z", "#3d6fb8")
        a.path("M156 74 L184 60 L176 82 L188 98 L158 90 Z", "#3d6fb8")
        for x, y in ((74, 70), (100, 60), (126, 70)):
            a.circle(x, y, 4, "#ffffff", outline=False, edge=False)
    elif who == "rider":  # the player: open-face helmet, long brown hair, red scarf
        a.path("M40 100 Q34 60 100 56 Q166 60 160 100 L172 188 Q150 198 132 190 L140 110 L60 110 L68 190 Q50 198 28 188 Z", "#6b3d1e")
        face(a, "#f2c7a2", "happy")
        a.path("M58 156 Q100 176 142 156 L146 180 Q100 198 54 180 Z", "#d84a3a")
        a.path("M34 112 Q26 22 100 20 Q174 22 166 112 L150 112 Q150 78 100 76 Q50 78 50 112 Z", "#2fb0a8")
        a.path("M96 20 L104 20 L106 76 L94 76 Z", "#ffffff", outline=False, edge=False)
        a.rect(48, 56, 104, 24, "#26304f", r=11)  # goggles pushed up
        a.rect(58, 60, 36, 16, "#8fd8ff", r=7, width=3, edge=False)
        a.rect(106, 60, 36, 16, "#8fd8ff", r=7, width=3, edge=False)
    return a


COATS = {
    # who: (coat, mittens, legs, boots, height of the figure 0..1)
    "woodcutter": ("#c9372e", "#8a5a34", "#4a4a5a", "#3a2a1a", 1.0),
    "farmer": ("#3d6fb8", "#eeb48c", "#3d6fb8", "#4a3426", 0.97),
    "apple_grower": ("#5a8a6a", "#f6cfae", "#7a5a8a", "#4a3426", 0.88),
    "stonemason": ("#8a6a4a", "#d9d2c4", "#4a4a5a", "#2a2a36", 0.95),
    "pumpkin_grower": ("#4a8a3a", "#d9a27a", "#4a8a3a", "#6a4a2a", 0.93),
    "corn_farmer": ("#e8c25a", "#f0c4a0", "#5a4a3a", "#3a2a1a", 1.0),
    "rider": ("#2fb0a8", "#26304f", "#26304f", "#16182a", 0.9),
}

## How each person holds their arms: "down", "up", "hug" (cold), "scratch"
## (one hand to the head), "hold" (both hands in front).
POSES = {
    ("woodcutter", "sick"): "hug", ("woodcutter", "happy"): "up",
    ("farmer", "sick"): "scratch", ("farmer", "happy"): "up",
    ("apple_grower", "sick"): "down", ("apple_grower", "happy"): "hold",
    ("stonemason", "sick"): "hug", ("stonemason", "happy"): "up",
    ("pumpkin_grower", "sick"): "down", ("pumpkin_grower", "happy"): "hold",
    ("corn_farmer", "sick"): "up", ("corn_farmer", "happy"): "up",
    ("rider", "happy"): "up",
}


def _plaid(b, dark, light):
    for x in (80, 100, 120):
        b.line(f"M{x} 172 L{x + (x - 100) * 0.4} 302", dark, 5)
    for y in (200, 232, 264):
        b.line(f"M{56 - (y - 172) * 0.1} {y} Q100 {y + 10} {144 + (y - 172) * 0.1} {y}", light, 4)


def _axe(b, x0, y0, x1, y1, flip=1):
    b.line(f"M{x0} {y0} L{x1} {y1}", "#8a5a2a", 8)
    b.path(f"M{x1 - 4 * flip} {y1 - 6} L{x1 - 30 * flip} {y1 - 14} Q{x1 - 36 * flip} {y1 + 8} {x1 - 30 * flip} {y1 + 26} L{x1 - 2 * flip} {y1 + 14} Z",
           "#c9ccd6", width=4)


def _clothes(b, who, happy):
    """What is worn over the coat, drawn after the torso."""
    if who == "woodcutter":
        _plaid(b, "#7a1a18", "#f2c94c")
    elif who == "farmer":  # dungarees over a cream shirt: bib, straps
        b.path("M62 172 Q100 158 138 172 L142 206 L58 206 Z", "#f4e3b5", width=4, edge=False)
        b.rect(70, 168, 12, 44, "#3d6fb8", r=3, width=4, edge=False)
        b.rect(118, 168, 12, 44, "#3d6fb8", r=3, width=4, edge=False)
        b.circle(76, 208, 4, "#ffd23c", width=2, edge=False)
        b.circle(124, 208, 4, "#ffd23c", width=2, edge=False)
    elif who == "apple_grower":  # a long skirt and a white apron
        b.path("M50 290 Q100 304 150 290 L160 340 Q100 354 40 340 Z", "#5a8a6a", edge=False)
        b.path("M76 200 L124 200 L134 318 Q100 326 66 318 Z", "#f4f1ea", width=4, edge=False)
    elif who == "stonemason":  # a dusty leather apron, a hammer in the belt
        b.path("M74 188 L126 188 L134 298 Q100 306 66 298 Z", "#b8a890", width=4, edge=False)
        b.rect(60, 238, 80, 10, "#3a2a1a", r=3, width=3, edge=False)
        if not happy:
            b.rect(122, 222, 8, 44, "#8a5a2a", r=2, width=3, edge=False)
            b.rect(112, 214, 28, 14, "#8a8f9c", r=3, width=3, edge=False)
    elif who == "pumpkin_grower":  # green dungarees over an orange jumper
        b.path("M62 172 Q100 158 138 172 L142 206 L58 206 Z", "#f6a03a", width=4, edge=False)
        b.rect(70, 168, 12, 44, "#4a8a3a", r=3, width=4, edge=False)
        b.rect(118, 168, 12, 44, "#4a8a3a", r=3, width=4, edge=False)
        b.rect(86, 224, 28, 22, "#3a6a2e", r=4, width=3, edge=False)
    elif who == "corn_farmer":  # a checked shirt
        _plaid(b, "#b8402e", "#ffffff")
    elif who == "rider":  # a zipped jacket with a stripe
        b.line("M100 176 L100 300", "#ffffff", 5)
        b.path("M50 268 Q100 284 150 268 L152 282 Q100 298 48 282 Z", "#ffd23c", width=3, edge=False)


def _props(b, who, happy):
    """What each person holds, drawn over everything but the head."""
    if who == "woodcutter":
        if happy:  # a steaming bowl in one hand, the axe up in the other
            b.path("M-2 122 L42 122 Q38 146 20 146 Q2 146 -2 122 Z", "#f4e3b5", width=4)
            b.ellipse(20, 122, 22, 6, "#d9783a", width=3, edge=False)
            _axe(b, 184, 150, 182, 64, 1)
        else:  # too cold to swing it: the axe leans beside him
            _axe(b, 176, 356, 170, 262, -1)
    elif who == "farmer":
        x, top, bottom = (184, 70, 356) if happy else (166, 150, 356)
        if not happy:
            x = 170
        b.line(f"M{x} {bottom} L{x} {top}", "#8a5a2a", 7)
        b.line(f"M{x - 10} {top - 30} L{x - 10} {top} L{x + 10} {top} L{x + 10} {top - 30} M{x} {top} L{x} {top - 32}", "#8a8f9c", 5)
    elif who == "apple_grower":
        if happy:  # the ginger cat, safe in her arms
            b.path("M72 214 L76 188 L92 208 Z", "#e8933a", width=4)
            b.path("M128 214 L124 188 L108 208 Z", "#e8933a", width=4)
            b.ellipse(100, 252, 34, 30, "#e8933a")
            b.circle(100, 228, 28, "#e8933a")
            b.circle(90, 224, 4.5, INK, outline=False, edge=False)
            b.circle(110, 224, 4.5, INK, outline=False, edge=False)
            b.path("M96 234 L104 234 L100 239 Z", "#ff8a9a", width=2, edge=False)
            b.line("M92 242 Q100 248 108 242", INK, 3)
            b.circle(64, 250, 14, "#f6cfae")
            b.circle(136, 250, 14, "#f6cfae")
        else:  # a basket of apples on her arm
            b.line("M14 262 Q38 222 62 262", "#8a6a3a", 6)
            for x in (26, 40, 52):
                b.circle(x, 262, 10, "#e23b3b", width=3)
            b.path("M8 262 L68 262 L60 300 L16 300 Z", "#b8864a", width=4)
    elif who == "stonemason" and happy:  # a hot mug in one hand, the hammer in the other
        b.rect(2, 108, 30, 34, "#b8763a", r=5, width=4)
        b.line("M10 100 Q4 92 10 84 Q16 76 10 70", "#ffffff", 4)
        b.line("M24 100 Q18 92 24 84 Q30 76 24 70", "#ffffff", 4)
        b.line("M184 150 L184 80", "#8a5a2a", 8)
        b.rect(164, 62, 34, 22, "#8a8f9c", r=4, width=4)
    elif who == "pumpkin_grower":
        if happy:  # a great big pumpkin
            b.rect(95, 196, 10, 18, "#4a7a3a", r=3, width=4)
            b.ellipse(100, 254, 50, 42, "#f08a24")
            b.line("M100 214 Q76 254 100 294", "#c9641a", 4)
            b.line("M100 214 Q124 254 100 294", "#c9641a", 4)
            b.circle(48, 250, 14, "#d9a27a")
            b.circle(152, 250, 14, "#d9a27a")
        else:  # an empty watering can
            b.path("M176 262 L198 242 L200 250 L182 272 Z", "#8fa8b8", width=4)
            b.line("M150 260 Q162 236 174 260", "#6a7f8f", 6)
            b.path("M144 260 L182 260 L178 300 L148 300 Z", "#8fa8b8", width=4)
    elif who == "corn_farmer":
        if happy:  # a corn cob in each hand
            _cob(b, 16, 104, -14, 1.1)
            _cob(b, 184, 104, 14, 1.1)
        else:  # a cheeky crow, just out of reach
            b.path("M150 40 L132 30 L150 28 Z", "#f0a020", width=3)
            b.ellipse(170, 40, 22, 14, "#2a2a36", rot=-12)
            b.path("M176 34 L198 18 L192 44 Z", "#2a2a36", width=4)
            b.circle(158, 36, 3, "#ffffff", outline=False, edge=False)


def body(who, mood):
    """A whole standing figure, 200 wide by 380 tall, feet at the bottom."""
    if who in FOLK:
        f = FOLK[who]
        coat, trim, legs, boots, tall = f["coat"], f["trim"], f["legs"], f["boots"], f["tall"]
        pose = "up" if mood == "wave" else "down"
    else:
        coat, trim, legs, boots, tall = COATS[who]
        pose = POSES.get((who, mood), "up" if mood == "happy" else "down")
    a = Art()
    happy = mood in ("happy", "wave")
    top = 380 - 380 * tall
    b = Art()  # drawn as if full height, then squashed to `tall`
    b.rect(72, 286, 22, 62, legs, r=6)
    b.rect(106, 286, 22, 62, legs, r=6)
    b.ellipse(80, 356, 20, 12, boots)
    b.ellipse(120, 356, 20, 12, boots)
    # Arms behind the body: up and waving, or down by the sides.
    if pose == "up":
        b.rect(20, 132, 26, 82, coat, r=12, rot=-28)
        b.rect(154, 132, 26, 82, coat, r=12, rot=28)
        b.circle(16, 130, 14, trim)
        b.circle(184, 130, 14, trim)
    elif pose in ("down", "scratch", "hold"):
        b.rect(34, 170, 26, 86, coat, r=12, rot=12)
        if pose != "hold":
            b.circle(38, 258, 14, trim)
        if pose == "scratch":  # the other hand up to the hat
            b.rect(150, 110, 26, 82, coat, r=12, rot=-20)
            b.circle(150, 108, 14, trim)
        else:
            b.rect(140, 170, 26, 86, coat, r=12, rot=-12)
            if pose != "hold":
                b.circle(162, 258, 14, trim)
    b.path("M62 172 Q100 158 138 172 L154 300 Q100 316 46 300 Z", coat)
    if who in FOLK:
        folk_extras(b, FOLK[who], happy)
    else:
        _clothes(b, who, happy)
    if pose == "hug":  # arms wrapped round, hands tucked under them
        b.rect(48, 206, 100, 26, coat, r=12, rot=-10)
        b.rect(52, 222, 100, 26, coat, r=12, rot=10)
        b.circle(146, 204, 13, trim)
        b.circle(54, 222, 13, trim)
    if who not in FOLK:
        _props(b, who, happy)
    b.extend(head(who, mood), 5, 0, 0.95)
    a.extend(b, 100 - 100 * tall, top, tall)
    return a


# --- Animals: side view, facing right -------------------------------------------------

def dog(fur, patch, collar, run):
    """300 x 200, paws at the bottom."""
    a = Art()
    if run:  # stretched out mid-bound
        a.rect(56, 120, 20, 56, fur, r=8, rot=40)
        a.rect(92, 124, 20, 52, fur, r=8, rot=-30)
        a.rect(176, 124, 20, 52, fur, r=8, rot=34)
        a.rect(212, 120, 20, 56, fur, r=8, rot=-44)
        a.path("M60 112 Q34 90 28 64 Q40 70 70 100 Z", fur)  # tail up
    else:
        for x in (70, 104, 178, 212):
            a.rect(x - 10, 128, 22, 58, fur, r=8)
        a.path("M62 110 Q30 100 26 70 Q42 78 70 98 Z", fur)
    a.ellipse(142, 118, 92, 40, fur)
    a.ellipse(120, 110, 30, 22, patch, outline=False, edge=False)
    a.rect(198, 72, 36, 22, collar, r=8, rot=-30)
    a.circle(232, 70, 40, fur)
    a.ellipse(266, 84, 26, 18, fur)
    a.circle(288, 80, 9, INK, outline=False, edge=False)
    a.circle(240, 60, 6.5, INK, outline=False, edge=False)
    a.circle(242, 58, 2, "#ffffff", outline=False, edge=False)
    a.line("M262 98 Q272 104 282 98", INK, 4)
    if run:
        a.path("M270 98 Q276 120 266 120 Q260 116 264 100 Z", "#ff7a8a", width=3, edge=False)
    a.ellipse(214, 66, 14, 30, patch, rot=20)  # floppy ear
    return a


def cat(fur, stripe, run):
    """240 x 200."""
    a = Art()
    if run:
        a.path("M40 90 Q14 70 20 40 Q30 60 50 80 Z", fur)
        a.rect(56, 124, 16, 50, fur, r=7, rot=40)
        a.rect(150, 124, 16, 50, fur, r=7, rot=-40)
        a.ellipse(110, 118, 70, 28, fur)
        for x in (90, 112, 134):
            a.line(f"M{x} 94 L{x - 6} 110", stripe, 6)
        hx, hy = 180, 98
    else:  # sitting
        a.path("M56 180 Q10 176 20 140 Q30 160 70 168 Z", fur)
        a.ellipse(104, 140, 52, 46, fur)
        a.rect(116, 140, 18, 50, fur, r=8)
        a.rect(140, 140, 18, 50, fur, r=8)
        for y in (116, 136, 156):
            a.line(f"M68 {y} L84 {y + 4}", stripe, 6)
        hx, hy = 148, 84
    a.path(f"M{hx - 30} {hy - 14} L{hx - 26} {hy - 52} L{hx - 4} {hy - 26} Z", fur)
    a.path(f"M{hx + 30} {hy - 14} L{hx + 26} {hy - 52} L{hx + 4} {hy - 26} Z", fur)
    a.circle(hx, hy, 36, fur)
    a.circle(hx + 8, hy - 4, 5.5, INK, outline=False, edge=False)
    a.circle(hx + 26, hy - 4, 5.5, INK, outline=False, edge=False)
    a.path(f"M{hx + 14} {hy + 8} L{hx + 22} {hy + 8} L{hx + 18} {hy + 13} Z", "#ff8a9a", width=2, edge=False)
    a.line(f"M{hx + 34} {hy + 10} L{hx + 52} {hy + 6}", INK, 3)
    a.line(f"M{hx + 34} {hy + 16} L{hx + 52} {hy + 18}", INK, 3)
    return a


def horse(coat, mane, blanket):
    """360 x 300, standing."""
    a = Art()
    for x in (90, 124, 236, 270):
        a.rect(x - 11, 170, 24, 112, coat, r=8)
        a.rect(x - 13, 268, 28, 18, INK, r=5, outline=False)
    a.path("M70 120 Q30 140 40 220 Q54 180 76 150 Z", mane)  # tail
    a.ellipse(180, 150, 120, 52, coat)
    a.path("M120 108 Q180 96 230 108 L236 176 Q180 190 116 176 Z", blanket, width=4)
    a.rect(120, 140, 116, 8, "#ffd23c", r=3, outline=False, edge=False)
    a.path("M258 130 Q262 70 288 40 L318 52 Q300 100 300 140 Z", coat)
    a.ellipse(312, 66, 38, 22, coat, rot=30)
    a.path("M262 120 Q258 70 282 34 Q276 80 286 120 Z", mane)
    a.path("M286 34 L292 12 L302 36 Z", coat)
    a.circle(306, 52, 6, INK, outline=False, edge=False)
    a.circle(308, 50, 2, "#ffffff", outline=False, edge=False)
    a.circle(340, 82, 4, INK, outline=False, edge=False)
    return a


ANIMALS = {
    "dog_brown": lambda run: dog("#a8683a", "#f4e3c8", "#d8402e", run),
    "dog_spotty": lambda run: dog("#f4f1ea", "#2a2a36", "#3d6fb8", run),
    "cat_ginger": lambda run: cat("#e8933a", "#b8622a", run),
    "cat_grey": lambda run: cat("#8a8f9c", "#5a5f6c", run),
}


def animals():
    for name, draw in ANIMALS.items():
        w = 300 if name.startswith("dog") else 240
        draw(False).save("animals", name, w, 200, w)
        draw(True).save("animals", name + "_run", w, 200, w)
    horse("#8a4a24", "#3a2014", "#c9483f").save("animals", "horse_chestnut", 360, 300, 360)
    horse("#e8e4dc", "#b8b0a0", "#2f6b5a").save("animals", "horse_grey", 360, 300, 360)


def townsfolk():
    for who in FOLK:
        for mood in ("calm", "wave"):
            body(who, mood).save("townsfolk", f"{who}_{mood}_body", 200, 380, 300)


def people():
    for who in COATS:
        for mood in ("sick", "happy"):
            if who == "rider" and mood == "sick":
                continue
            head(who, mood).save("people", f"{who}_{mood}", 200, 200, 400)
            body(who, mood).save("people", f"{who}_{mood}_body", 200, 380, 300)


if __name__ == "__main__":
    items()
    items_more()
    buildings()
    buildings_more()
    people()
    townsfolk()
    animals()
    print("art written to", os.path.normpath(ROOT))
    print("item colours:")
    for name, colour in ITEM_COLOURS.items():
        print(f"  {name:10s} {colour}")
