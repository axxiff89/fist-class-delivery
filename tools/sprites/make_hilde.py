#!/usr/bin/env python3
"""Erzeugt das Pixel-Art-Sprite-Sheet von Oma Hilde.

    python3 tools/sprites/make_hilde.py

Schreibt assets/sprites/hilde.png (Sheet), assets/sprites/hilde.json
(Bildgröße, Fußpunkt, Animationstabelle, Kostümfarben) und
/tmp/hilde_preview.png (3-fach vergrößert, zum Anschauen).
tools/generate_data.gd liest die JSON-Datei und legt daraus
data/sprites/hilde_sprite.tres an.

Vorgehen: Die Figur wird aus Körperteilen nach einer Pose (Gelenkwinkel)
gezeichnet. Jedes Teil bekommt eine Materialfarbe mit drei Tönen; Licht
kommt von oben links, also werden obere Kanten heller und untere/rechte
Kanten dunkler. Zum Schluss ein farbiger dunkler Umriss außen.
Alle Farben stammen aus PALETTE (höchstens 24). Die Strickjacke nutzt die
drei CARDIGAN-Töne, die ein Shader für Kostüme austauscht.
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw

FRAME = 96
FEET = (48, 92)

OUTLINE = (0x2E, 0x1F, 0x3A)
# Material -> (hell, mittel, dunkel)
MATERIALS = {
    "skin": ((0xF6, 0xD2, 0xB0), (0xE8, 0xB4, 0x8F), (0xC2, 0x85, 0x66)),
    "hair": ((0xF4, 0xF4, 0xF8), (0xCF, 0xCF, 0xDB), (0x9A, 0x9A, 0xAE)),
    "cardigan": ((0xF0, 0xA8, 0xC4), (0xD4, 0x7C, 0x9E), (0xA0, 0x50, 0x6F)),
    "blouse": ((0xFB, 0xF8, 0xEF), (0xFB, 0xF8, 0xEF), (0xDC, 0xD4, 0xC4)),
    "skirt": ((0x8A, 0x6A, 0xB4), (0x6A, 0x4C, 0x92), (0x4A, 0x34, 0x68)),
    "bag": ((0x9A, 0x2E, 0x44), (0x9A, 0x2E, 0x44), (0x6A, 0x1C, 0x2E)),
    "shoe": ((0x5E, 0x41, 0x30), (0x5E, 0x41, 0x30), (0x42, 0x30, 0x2A)),
    "scooter": ((0xE0, 0x50, 0x3C), (0xB8, 0x38, 0x2A), (0x82, 0x26, 0x1C)),
    "dark": (OUTLINE, OUTLINE, OUTLINE),
    "pearl": ((0xFB, 0xF8, 0xEF),) * 3,
}
FLAT = {"dark", "pearl"}
CARDIGAN = MATERIALS["cardigan"]


def palette():
    cols = {OUTLINE}
    for ramp in MATERIALS.values():
        cols.update(ramp)
    return sorted(cols)


class Canvas:
    """Zeichnet Teile in eine Label-Karte (pro Pixel: Teil-Nummer)."""

    def __init__(self, size=FRAME):
        self.size = size
        self.labels = Image.new("I", (size, size), 0)
        self.parts = [None]  # Index -> (Material, flach?, dunkler?)

    def _part(self, material, back=False):
        self.parts.append((material, back))
        return len(self.parts) - 1

    def _paint(self, mask, idx):
        self.labels.paste(idx, (0, 0), mask)

    def new_mask(self):
        return Image.new("1", (self.size, self.size), 0)

    def shape(self, material, fn, back=False):
        m = self.new_mask()
        fn(ImageDraw.Draw(m))
        self._paint(m, self._part(material, back))

    def limb(self, material, pts, width, back=False, round_ends=True):
        def fn(d):
            for a, b in zip(pts, pts[1:]):
                d.line([a, b], fill=1, width=width)
            if round_ends:
                r = width / 2 - 0.5
                for p in pts:
                    d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=1)
        self.shape(material, fn, back)

    def render(self):
        w = h = self.size
        lab = self.labels.load()
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = out.load()
        for y in range(h):
            for x in range(w):
                k = lab[x, y]
                if k == 0:
                    continue
                mat, back = self.parts[k]
                ramp = MATERIALS[mat]
                if mat in FLAT:
                    px[x, y] = ramp[1] + (255,)
                    continue

                def other(dx, dy):
                    xx, yy = x + dx, y + dy
                    if not (0 <= xx < w and 0 <= yy < h):
                        return True
                    return lab[xx, yy] != k

                tone = 1
                if other(1, 0) or other(0, 1):
                    tone = 2
                elif other(0, -1) or (other(-1, 0) and other(-1, -1)):
                    tone = 0
                if back:
                    tone = min(2, tone + 1)
                px[x, y] = ramp[tone] + (255,)
        # Außenumriss
        alpha = out.split()[3].load()
        outline = []
        for y in range(h):
            for x in range(w):
                if alpha[x, y]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and alpha[xx, yy]:
                        outline.append((x, y))
                        break
        for x, y in outline:
            px[x, y] = OUTLINE + (255,)
        return out


def joint(p, length, angle_deg):
    a = math.radians(angle_deg)
    return (p[0] + length * math.sin(a), p[1] + length * math.cos(a))


def P(**kw):
    pose = dict(
        bob=0, lean=0, head_dx=0, head_dy=0,
        f_arm=(10, 20), b_arm=(-10, 15),      # Schulter, Ellbogen (Grad)
        f_leg=(4, 0), b_leg=(-4, 0),          # Hüfte, Knie
        crouch=0, bag="hand", bag_angle=None, mouth="smile", eyes="open",
        scooter=False, needle=False, fist=False, skirt_sway=0,
    )
    pose.update(kw)
    return pose


def draw_hilde(pose):
    c = Canvas()
    fx, fy = FEET
    bob = pose["bob"] + pose["crouch"]
    hip = (fx, fy - 32 + bob)
    lean = pose["lean"]
    shoulder_y = hip[1] - 23 + pose["crouch"] // 3
    neck = (fx + lean, shoulder_y - 2)
    sh_f = (fx + lean + 6, shoulder_y + 1)
    sh_b = (fx + lean - 6, shoulder_y + 1)

    # --- Elektromobil (hinter den Beinen) ---------------------------------
    if pose["scooter"]:
        sx = fx
        c.shape("scooter", lambda d: d.rounded_rectangle([sx - 22, fy - 14, sx + 20, fy - 5], 3, fill=1))
        c.shape("scooter", lambda d: d.polygon([(sx + 14, fy - 14), (sx + 20, fy - 14), (sx + 26, fy - 36), (sx + 22, fy - 37)], fill=1))
        c.shape("hair", lambda d: d.line([(sx + 20, fy - 37), (sx + 30, fy - 39)], fill=1, width=2))
        c.shape("hair", lambda d: d.rectangle([sx - 18, fy - 20, sx - 12, fy - 14], fill=1))  # Korb
        for wx in (sx - 15, sx + 15):
            c.shape("dark", lambda d, wx=wx: d.ellipse([wx - 5, fy - 9, wx + 5, fy + 1], fill=1))
            c.shape("hair", lambda d, wx=wx: d.ellipse([wx - 1, fy - 5, wx + 1, fy - 3], fill=1))

    # --- Beine ---------------------------------------------------------------
    def leg(side, spec, back):
        hp = (hip[0] + side * 4, hip[1] + 4)
        knee = joint(hp, 9, spec[0])
        foot = joint(knee, 15 - pose["crouch"] // 2, spec[0] + spec[1])
        if pose["scooter"]:
            foot = (foot[0], min(foot[1], fy - 14))
        c.limb("skin", [hp, knee, foot], 4, back)
        c.shape("shoe", lambda d: d.ellipse([foot[0] - 3, foot[1] - 2, foot[0] + 5, foot[1] + 2], fill=1), back)

    leg(-1, pose["b_leg"], True)

    # --- Hinterer Arm --------------------------------------------------------
    def arm(sh, spec, back, front):
        el = joint(sh, 10, spec[0])
        hand = joint(el, 9, spec[0] + spec[1])
        c.limb("cardigan", [sh, el], 5, back)
        c.limb("cardigan", [el, hand], 4, back)
        c.shape("skin", lambda d: d.ellipse([hand[0] - 2, hand[1] - 2, hand[0] + 2, hand[1] + 2], fill=1), back)
        return el, hand

    arm(sh_b, pose["b_arm"], True, False)

    # --- Rock und Rumpf --------------------------------------------------------
    sway = pose["skirt_sway"]
    sk_top = hip[1] - 3
    c.shape("skirt", lambda d: d.polygon([
        (hip[0] - 8, sk_top), (hip[0] + 8, sk_top),
        (hip[0] + 11 + sway, sk_top + 15), (hip[0] - 11 + sway, sk_top + 15)], fill=1))
    leg(1, pose["f_leg"], False)
    # Rock vorne noch einmal über das vordere Bein (Saum)
    c.shape("skirt", lambda d: d.polygon([
        (hip[0] - 8, sk_top), (hip[0] + 8, sk_top),
        (hip[0] + 11 + sway, sk_top + 13), (hip[0] - 11 + sway, sk_top + 13)], fill=1))
    c.shape("cardigan", lambda d: d.polygon([
        (sh_b[0] - 2, shoulder_y), (sh_f[0] + 2, shoulder_y),
        (hip[0] + 9, hip[1] + 1), (hip[0] - 9, hip[1] + 1)], fill=1))
    # Bluse und Perlenkette
    c.shape("blouse", lambda d: d.polygon([
        (neck[0] - 3, shoulder_y), (neck[0] + 3, shoulder_y), (neck[0], shoulder_y + 8)], fill=1))
    for i, dx in enumerate((-3, 0, 3)):
        yy = shoulder_y + 2 + (1 if dx == 0 else 0)
        c.shape("pearl", lambda d, dx=dx, yy=yy: d.point((neck[0] + dx, yy), fill=1))
    # Knöpfe
    for i in range(2):
        c.shape("dark", lambda d, i=i: d.point((neck[0] + 1, shoulder_y + 11 + i * 5), fill=1))

    # --- Kopf ------------------------------------------------------------------
    hx = neck[0] + 1 + pose["head_dx"]
    hy = shoulder_y - 9 + pose["head_dy"]
    c.shape("skin", lambda d: d.rectangle([neck[0] - 2, shoulder_y - 4, neck[0] + 2, shoulder_y], fill=1))
    c.shape("skin", lambda d: d.ellipse([hx - 8, hy - 9, hx + 8, hy + 8], fill=1))
    # Haare: Kappe hinten/oben, Dutt
    c.shape("hair", lambda d: d.chord([hx - 9, hy - 10, hx + 8, hy + 6], 180, 360, fill=1))
    c.shape("hair", lambda d: d.pieslice([hx - 9, hy - 9, hx + 3, hy + 6], 90, 270, fill=1))
    c.shape("hair", lambda d: d.ellipse([hx - 6, hy - 18, hx + 3, hy - 9], fill=1))
    # Gesicht (Blick nach rechts)
    ex = hx + 4
    ey = hy - 1
    c.shape("dark", lambda d: d.ellipse([ex - 3, ey - 2, ex + 1, ey + 2], outline=1))   # Brille
    c.shape("dark", lambda d: d.line([(ex + 1, ey), (ex + 3, ey)], fill=1))
    c.shape("dark", lambda d: d.ellipse([ex + 3, ey - 2, ex + 6, ey + 2], outline=1))
    if pose["eyes"] == "open":
        c.shape("dark", lambda d: d.point((ex - 1, ey), fill=1))
        c.shape("dark", lambda d: d.point((ex + 4, ey), fill=1))
    else:
        c.shape("dark", lambda d: d.line([(ex - 2, ey), (ex, ey)], fill=1))
    my = hy + 5
    if pose["mouth"] == "smile":
        c.shape("dark", lambda d: d.line([(hx + 2, my), (hx + 5, my)], fill=1))
    elif pose["mouth"] == "shout":
        c.shape("dark", lambda d: d.ellipse([hx + 2, my - 1, hx + 5, my + 2], fill=1))
    else:
        c.shape("dark", lambda d: d.line([(hx + 2, my + 1), (hx + 5, my)], fill=1))

    # --- Vorderer Arm mit Handtasche --------------------------------------------
    el, hand = arm(sh_f, pose["f_arm"], False, True)
    if pose["needle"]:
        tip = joint(hand, 14, pose["f_arm"][0] + pose["f_arm"][1])
        c.shape("hair", lambda d: d.line([hand, tip], fill=1, width=1))
    if pose["bag"]:
        if pose["bag"] == "hand":
            ang = pose["bag_angle"] if pose["bag_angle"] is not None else 0
            top = (hand[0], hand[1] + 1)
            bc = joint(top, 7, ang)
        else:
            bc = pose["bag"]
            top = hand
        c.shape("bag", lambda d: d.line([top, bc], fill=1, width=1))
        c.shape("bag", lambda d: d.rounded_rectangle([bc[0] - 5, bc[1] - 1, bc[0] + 5, bc[1] + 7], 2, fill=1))
        c.shape("hair", lambda d: d.point((bc[0], bc[1] + 2), fill=1))  # Verschluss
    if pose["fist"]:
        c.shape("skin", lambda d: d.ellipse([hand[0] - 3, hand[1] - 3, hand[0] + 3, hand[1] + 3], fill=1))
    return c.render()


def lying(pose, angle, feet_at):
    """Pose rendern, um die Füße drehen (Kopf nach hinten) und so in den
    Frame legen, dass die Füße bei feet_at liegen."""
    img = draw_hilde(pose)
    big = Image.new("RGBA", (FRAME * 2, FRAME * 2), (0, 0, 0, 0))
    off = (FRAME // 2, FRAME // 2)
    big.paste(img, off)
    fx, fy = FEET[0] + off[0], FEET[1] + off[1]
    rot = big.rotate(angle, resample=Image.NEAREST, center=(fx, fy))
    left, top = fx - feet_at[0], fy - feet_at[1]
    return rot.crop((left, top, left + FRAME, top + FRAME))


# Animationen: Name -> Liste von Frames (Pose oder fertiges Bild), fps
def build():
    A = {}
    A["idle"] = ([P(bob=b, b_arm=(-8 - s, 14), f_arm=(12 + s, 18 - s), bag_angle=s * 2)
                  for b, s in [(0, 0), (0, 1), (1, 2), (1, 2), (0, 1), (0, 0)]], 6)
    walk = []
    for i in range(8):
        t = i / 8 * 2 * math.pi
        swing = math.sin(t) * 22
        lift_f = -max(0.0, math.cos(t)) * 30
        lift_b = -max(0.0, -math.cos(t)) * 30
        walk.append(P(bob=-int(abs(math.sin(t)) * 1.5), f_leg=(swing, lift_f - 4),
                      b_leg=(-swing, lift_b - 4), f_arm=(-swing * 0.6 + 12, 18),
                      b_arm=(swing * 0.6 - 8, 15), bag_angle=-swing * 0.5, skirt_sway=int(-swing / 12), lean=1))
    A["walk"] = (walk, 10)
    A["jump"] = ([P(f_leg=(30, -60), b_leg=(-10, -40), f_arm=(140, 20), b_arm=(-120, 10), bag_angle=40, mouth="shout"),
                  P(f_leg=(10, -20), b_leg=(-20, -10), f_arm=(70, 10), b_arm=(-60, 10), bag_angle=20)], 1)
    A["land"] = ([P(crouch=4, f_leg=(20, -40), b_leg=(-20, -30), f_arm=(40, 20), b_arm=(-30, 10))], 1)
    # Handtaschen-Schlag: Ausholen, Treffer, Nachschwung
    A["attack"] = ([P(lean=-2, f_arm=(-60, 60), b_arm=(20, 20), bag_angle=-60, f_leg=(14, -4), b_leg=(-14, -6)),
                    P(lean=3, f_arm=(95, 0), b_arm=(-30, 10), bag_angle=95, mouth="shout", f_leg=(20, -4), b_leg=(-16, -6)),
                    P(lean=2, f_arm=(70, 30), b_arm=(-20, 10), bag_angle=60, f_leg=(16, -4), b_leg=(-14, -6))], 1)
    A["attack_up"] = ([P(crouch=3, f_arm=(30, 30), bag_angle=10, f_leg=(14, -20), b_leg=(-14, -20)),
                       P(f_arm=(165, 0), b_arm=(-40, 10), bag_angle=170, mouth="shout", head_dy=-1),
                       P(f_arm=(140, 20), bag_angle=150)], 1)
    A["attack_down"] = ([P(f_arm=(160, 10), bag_angle=170, b_arm=(-60, 10)),
                         P(crouch=5, lean=4, f_arm=(70, 40), bag_angle=40, mouth="shout", f_leg=(30, -40), b_leg=(-20, -30)),
                         P(crouch=4, lean=3, f_arm=(50, 40), bag_angle=10, f_leg=(30, -40), b_leg=(-20, -30))], 1)
    A["air"] = ([P(f_leg=(70, -10), b_leg=(-20, -40), f_arm=(40, 30), b_arm=(-90, 20), bag_angle=0, mouth="shout")], 1)
    A["counter"] = ([P(lean=-1, f_arm=(40, 60), bag=None, needle=True, eyes="squint"),
                     P(lean=4, f_arm=(90, 0), bag=None, needle=True, mouth="shout", f_leg=(24, -4), b_leg=(-18, -6))], 1)
    A["scooter"] = ([P(scooter=True, bob=-6, f_leg=(80, -80), b_leg=(70, -80), f_arm=(80, 0), b_arm=(75, 0),
                       bag=None, lean=3, mouth="shout"),
                     P(scooter=True, bob=-7, f_leg=(80, -80), b_leg=(70, -80), f_arm=(80, 0), b_arm=(75, 0),
                       bag=None, lean=3, mouth="shout")], 12)
    A["propeller"] = ([P(f_arm=(90, 0), bag_angle=90, mouth="shout"),
                       P(f_arm=(150, 0), b_arm=(-150, 0), bag_angle=180, mouth="shout"),
                       P(f_arm=(-90, 0), b_arm=(90, 0), bag_angle=-90, mouth="shout")], 14)
    A["hurt"] = ([P(lean=-4, head_dx=-2, f_arm=(30, 60), b_arm=(-40, 30), bag_angle=-30, eyes="squint", mouth="ouch"),
                  P(lean=-5, head_dx=-3, f_arm=(40, 70), b_arm=(-50, 30), bag_angle=-40, eyes="squint", mouth="ouch")], 1)
    limp = P(f_arm=(160, 0), b_arm=(-160, 0), bag_angle=180, eyes="squint", mouth="ouch", f_leg=(10, 0), b_leg=(-10, 0))
    A["launched"] = ([lying(limp, 40, (72, 74)), lying(limp, 70, (82, 80))], 1)
    A["down"] = ([lying(limp, 90, (88, 82))], 1)
    A["getup"] = ([lying(P(f_arm=(100, 0), b_arm=(60, 0), eyes="squint"), 50, (74, 84)),
                   P(crouch=8, lean=4, f_arm=(40, 20), b_arm=(30, 20), f_leg=(50, -70), b_leg=(-20, -60))], 1)
    A["dodge"] = ([P(crouch=6, lean=-6, f_arm=(-20, 30), b_arm=(-40, 20), f_leg=(30, -50), b_leg=(-40, -30), bag_angle=-40)], 1)
    A["grab"] = ([P(lean=3, f_arm=(80, 10), b_arm=(70, 20), bag="hip", f_leg=(14, -4), b_leg=(-14, -6))], 1)
    A["taunt"] = ([P(f_arm=(170, 0), b_arm=(-20, 20), bag_angle=180, mouth="shout", fist=True),
                   P(f_arm=(160, 20), b_arm=(-20, 20), bag_angle=160, mouth="shout", fist=True, bob=-1)], 8)
    return A


def main():
    root = os.path.join(os.path.dirname(__file__), "..", "..")
    anims = build()
    frames = []
    table = []
    for name, (lst, fps) in anims.items():
        start = len(frames)
        for item in lst:
            if isinstance(item, dict):
                if item.get("bag") == "hip":
                    item["bag"] = (FEET[0] - 9, FEET[1] - 38)
                frames.append(draw_hilde(item))
            else:
                frames.append(item)
        table.append((name, start, len(lst), fps))
    cols = 10
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * FRAME, rows * FRAME), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, ((i % cols) * FRAME, (i // cols) * FRAME))
    used = {px[:3] for px in sheet.get_flattened_data() if px[3]}
    allowed = set(palette())
    assert used <= allowed, used - allowed
    assert len(allowed) <= 24, len(allowed)
    out_dir = os.path.join(root, "assets", "sprites")
    os.makedirs(out_dir, exist_ok=True)
    sheet.save(os.path.join(out_dir, "hilde.png"))
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save("/tmp/hilde_preview.png")
    meta = {
        "frame_size": [FRAME, FRAME],
        "columns": cols,
        "origin": list(FEET),
        "anims": {name: [start, count, fps] for name, start, count, fps in table},
        "swap_colors": ["%02x%02x%02x" % c for c in CARDIGAN],
    }
    # Eine Animation pro Zeile, damit Änderungen im Diff lesbar bleiben.
    lines = ["{"]
    for key in ("frame_size", "columns", "origin", "swap_colors"):
        lines.append(' "%s": %s,' % (key, json.dumps(meta[key])))
    lines.append(' "anims": {')
    items = list(meta["anims"].items())
    for i, (name, a) in enumerate(items):
        lines.append('  "%s": %s%s' % (name, json.dumps(a), "," if i < len(items) - 1 else ""))
    lines += [" }", "}"]
    with open(os.path.join(out_dir, "hilde.json"), "w") as fh:
        fh.write("\n".join(lines) + "\n")
    print("Frames:", len(frames), "Farben:", len(used), "von", len(allowed))


if __name__ == "__main__":
    sys.exit(main())
