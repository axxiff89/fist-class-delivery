#!/usr/bin/env python3
"""Erzeugt die Pixel-Art-Sprite-Sheets von Fritz Gabelmann, Lagerleiter und
Boss des Verteilzentrums, für seine drei Phasen:

    python3 tools/sprites/make_fritz.py

- fritz_forklift: auf dem Gabelstapler (144x144). Gabelspitzen liegen dort,
  wo FighterView beim Anlauf die Funken zeichnet.
- fritz_shelf: oben im Hochregal (das Regal selbst zeichnet FighterView),
  mit Kaffeetasse in der Kaffeepause.
- fritz_foot: zu Fuß mit Klemmbrett und Wutanfall.

Fritz: Halbglatze mit Strähne, riesiger Schnurrbart, Bauch, braune Weste
über weißem Hemd mit hochgekrempelten Ärmeln, rote ZACK!-Krawatte.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_kit as kit  # noqa: E402
from pixel_kit import joint  # noqa: E402

OUTLINE = (0x24, 0x1A, 0x28)
MATERIALS = {
    "skin": ((0xF2, 0xC2, 0x9C), (0xDA, 0x9E, 0x7A), (0xA8, 0x70, 0x56)),
    "vest": ((0xA8, 0x8A, 0x64), (0x8A, 0x6D, 0x4A), (0x5E, 0x48, 0x32)),
    "shirt": ((0xF6, 0xF4, 0xEC), (0xE4, 0xE0, 0xD6), (0xB8, 0xB2, 0xA6)),
    "pants": ((0x6A, 0x68, 0x7E), (0x4E, 0x4C, 0x60), (0x36, 0x34, 0x46)),
    "hair": ((0xC8, 0xCC, 0xD8), (0x94, 0x9A, 0xAC), (0x62, 0x68, 0x7C)),  # grau wie Metall
    "zack": ((0xF0, 0x5A, 0x4E), (0xD0, 0x36, 0x36), (0x92, 0x22, 0x2A)),
    "fork": ((0xF2, 0xB0, 0x52), (0xD9, 0x8C, 0x2B), (0x9C, 0x5E, 0x1C)),   # Stapler-Orange
    "metal": ((0xC8, 0xCC, 0xD8), (0x94, 0x9A, 0xAC), (0x62, 0x68, 0x7C)),
    "paper": ((0xF6, 0xF4, 0xEC),) * 3,
    "steam": ((0xE4, 0xE0, 0xD6),) * 3,
    "dark": (OUTLINE,) * 3,
}
FLAT = ("dark", "paper", "steam")
SWAP = MATERIALS["vest"]


def FP(**kw):
    pose = dict(
        bob=0, lean=0, head_dx=0, head_dy=0,
        f_arm=(20, 40), b_arm=(-6, 30), f_leg=(6, -4), b_leg=(-6, -4),
        crouch=0, mouth="grumpy", eyes="open", clip="hand", cup=False, steam=False, sweat=False,
    )
    pose.update(kw)
    return pose


def fritz_body(c, pose, hip, legs=True):
    """Fritz ab der Hüfte nach oben (und auf Wunsch mit Beinen) zeichnen."""
    lean = pose["lean"]
    shoulder_y = hip[1] - 25 + pose["crouch"] // 3
    neck = (hip[0] + lean, shoulder_y - 2)
    sh_f = (neck[0] + 7, shoulder_y + 1)
    sh_b = (neck[0] - 7, shoulder_y + 1)

    def leg(side, spec, back):
        hp = (hip[0] + side * 4, hip[1] + 2)
        knee = joint(hp, 14, spec[0])
        foot = joint(knee, 15 - pose["crouch"] // 2, spec[0] + spec[1])
        c.limb("pants", [hp, knee, foot], 6, back)
        c.shape("dark", lambda d: d.ellipse([foot[0] - 3, foot[1] - 2, foot[0] + 6, foot[1] + 2], fill=1), back)

    def arm(sh, spec, back):
        el = joint(sh, 11, spec[0])
        hand = joint(el, 11, spec[0] + spec[1])
        c.limb("shirt", [sh, el], 6, back)
        c.limb("skin", [el, hand], 5, back)
        c.shape("skin", lambda d: d.ellipse([hand[0] - 3, hand[1] - 3, hand[0] + 3, hand[1] + 3], fill=1), back)
        return hand

    if legs:
        leg(-1, pose["b_leg"], True)
    hand_b = arm(sh_b, pose["b_arm"], True)
    # Bauch und Weste
    c.shape("shirt", lambda d: d.ellipse([hip[0] - 9, shoulder_y + 6, hip[0] + 14 + lean, hip[1] + 4], fill=1))
    c.shape("vest", lambda d: d.polygon([
        (sh_b[0] - 2, shoulder_y - 1), (sh_f[0] + 1, shoulder_y - 1), (hip[0] + 13 + lean, hip[1] - 8),
        (hip[0] + 9, hip[1] + 4), (hip[0] - 10, hip[1] + 4)], fill=1))
    c.shape("shirt", lambda d: d.polygon([(neck[0], shoulder_y), (neck[0] + 6, shoulder_y),
                                          (hip[0] + 12 + lean, hip[1] - 6), (hip[0] + 7, hip[1] - 4)], fill=1))
    c.shape("zack", lambda d: d.polygon([(neck[0] + 2, shoulder_y), (neck[0] + 4, shoulder_y),
                                         (neck[0] + 6 + lean // 2, shoulder_y + 16), (neck[0] + 3 + lean // 2, shoulder_y + 18)], fill=1))
    if legs:
        leg(1, pose["f_leg"], False)
        c.shape("dark", lambda d: d.line([(hip[0] - 9, hip[1] + 3), (hip[0] + 9, hip[1] + 3)], fill=1, width=2))  # Gürtel
    # Kopf: Halbglatze, Haarkranz, Strähne, Schnurrbart
    hx = neck[0] + 2 + pose["head_dx"]
    hy = shoulder_y - 9 + pose["head_dy"]
    c.shape("skin", lambda d: d.rectangle([neck[0] - 3, shoulder_y - 4, neck[0] + 3, shoulder_y], fill=1))
    c.shape("skin", lambda d: d.ellipse([hx - 8, hy - 9, hx + 8, hy + 8], fill=1))
    c.shape("hair", lambda d: d.pieslice([hx - 9, hy - 6, hx + 1, hy + 6], 90, 270, fill=1))
    c.shape("hair", lambda d: d.line([(hx - 6, hy - 7), (hx + 1, hy - 10), (hx + 6, hy - 8)], fill=1))
    ex, ey = hx + 4, hy - 2
    if pose["eyes"] == "open":
        c.shape("dark", lambda d: d.rectangle([ex, ey, ex, ey + 1], fill=1))
        c.shape("dark", lambda d: d.line([(ex - 2, ey - 3), (ex + 3, ey - 1)], fill=1))
    elif pose["eyes"] == "rage":
        c.shape("zack", lambda d: d.rectangle([ex - 1, ey, ex + 1, ey + 1], fill=1))
        c.shape("dark", lambda d: d.line([(ex - 2, ey - 4), (ex + 3, ey - 1)], fill=1, width=2))
    else:
        c.shape("dark", lambda d: d.line([(ex - 1, ey + 1), (ex + 2, ey + 1)], fill=1))
    c.shape("skin", lambda d: d.ellipse([hx + 5, hy - 1, hx + 10, hy + 3], fill=1))           # Nase
    c.shape("hair", lambda d: d.polygon([(hx - 1, hy + 3), (hx + 11, hy + 2), (hx + 12, hy + 6),
                                         (hx + 6, hy + 5), (hx, hy + 7)], fill=1))           # Schnurrbart
    m = pose["mouth"]
    if m == "shout":
        c.shape("dark", lambda d: d.rectangle([hx + 3, hy + 6, hx + 7, hy + 9], fill=1))
    elif m == "sip":
        c.shape("dark", lambda d: d.point((hx + 5, hy + 7), fill=1))
    if pose["sweat"]:
        c.shape("steam", lambda d: d.rectangle([hx - 9, hy - 6, hx - 8, hy - 4], fill=1))
    if pose["steam"]:
        for dx, dy in ((-10, -12), (-4, -16), (3, -13)):
            c.shape("steam", lambda d, dx=dx, dy=dy: d.ellipse([hx + dx, hy + dy, hx + dx + 4, hy + dy + 3], fill=1))
    hand = arm(sh_f, pose["f_arm"], False)
    if pose["clip"] == "hand":
        c.shape("vest", lambda d: d.rectangle([hand[0] - 2, hand[1] - 10, hand[0] + 7, hand[1] + 2], fill=1))
        c.shape("paper", lambda d: d.rectangle([hand[0] - 1, hand[1] - 8, hand[0] + 6, hand[1] + 1], fill=1))
        c.shape("metal", lambda d: d.rectangle([hand[0] + 1, hand[1] - 11, hand[0] + 4, hand[1] - 9], fill=1))
        c.shape("dark", lambda d: d.line([(hand[0], hand[1] - 5), (hand[0] + 5, hand[1] - 5)], fill=1))
    if pose["cup"]:
        c.shape("paper", lambda d: d.rectangle([hand[0] - 2, hand[1] - 7, hand[0] + 3, hand[1] - 1], fill=1))
        c.shape("zack", lambda d: d.line([(hand[0] - 2, hand[1] - 5), (hand[0] + 3, hand[1] - 5)], fill=1))
        c.shape("steam", lambda d: d.line([(hand[0], hand[1] - 9), (hand[0] + 1, hand[1] - 12)], fill=1))
    return hx, hy


def lying_fn(draw, frame, feet):
    return lambda p, a, at: kit.lying(draw, p, a, at, frame, feet)


# --- Phase 3: zu Fuß ------------------------------------------------------------

FOOT_FRAME = 112
FOOT_FEET = (56, 108)


def draw_foot(pose):
    c = kit.Canvas(MATERIALS, OUTLINE, FOOT_FRAME, flat=FLAT)
    fx, fy = FOOT_FEET
    fritz_body(c, pose, (fx, fy - 34 + pose["bob"] + pose["crouch"]))
    return c.render()


def foot_anims():
    lie = lying_fn(draw_foot, FOOT_FRAME, FOOT_FEET)
    A = {}
    A["idle"] = ([FP(bob=b, steam=s, f_arm=(30, 50 + b * 4)) for b, s in [(0, False), (1, True), (1, True), (0, False)]], 5)
    walk = []
    for i in range(8):
        t = i / 8 * 2 * math.pi
        sw = math.sin(t) * 22
        walk.append(FP(bob=-int(abs(math.sin(t)) * 1.5), f_leg=(sw, -max(0.0, math.cos(t)) * 30 - 4),
                       b_leg=(-sw, -max(0.0, -math.cos(t)) * 30 - 4), f_arm=(30 - sw * 0.3, 50),
                       b_arm=(sw * 0.6 - 6, 30), lean=2))
    A["walk"] = (walk, 10)
    # Klemmbrett-Hieb
    A["attack"] = ([FP(lean=-2, f_arm=(160, 20), b_arm=(20, 30), mouth="shout", f_leg=(14, -4), b_leg=(-14, -6)),
                    FP(lean=4, f_arm=(80, 10), b_arm=(-30, 30), mouth="shout", f_leg=(22, -4), b_leg=(-16, -6)),
                    FP(lean=3, f_arm=(50, 30), b_arm=(-20, 30), f_leg=(16, -4), b_leg=(-14, -6))], 1)
    # Wutanfall-Ansturm: Kopf runter, Dampf aus den Ohren
    A["rage"] = ([FP(crouch=4, lean=6, f_arm=(-40, 60), b_arm=(-50, 60), eyes="rage", mouth="shout", steam=True,
                     f_leg=(30, -40), b_leg=(-30, -20), head_dy=3),
                  FP(crouch=2, lean=10, f_arm=(70, 10), b_arm=(60, 10), eyes="rage", mouth="shout", steam=True,
                     f_leg=(40, -20), b_leg=(-40, -20), head_dy=4),
                  FP(lean=4, f_arm=(40, 30), b_arm=(20, 30), eyes="rage", steam=True)], 1)
    A["hurt"] = ([FP(lean=-4, head_dx=-2, f_arm=(30, 60), b_arm=(-40, 30), eyes="closed", sweat=True),
                  FP(lean=-5, head_dx=-3, f_arm=(40, 70), b_arm=(-50, 30), eyes="closed", sweat=True)], 1)
    limp = FP(f_arm=(160, 0), b_arm=(-160, 0), eyes="closed", f_leg=(10, 0), b_leg=(-10, 0), clip=None)
    A["launched"] = ([lie(limp, 40, (84, 90)), lie(limp, 70, (94, 94))], 1)
    A["down"] = ([lie(limp, 90, (100, 90))], 1)
    A["getup"] = ([lie(FP(f_arm=(100, 0), b_arm=(60, 0), eyes="closed", clip=None), 50, (86, 96)),
                   FP(crouch=8, lean=4, f_arm=(40, 20), b_arm=(30, 20), f_leg=(50, -70), b_leg=(-20, -60))], 1)
    A["jump"] = ([FP(f_leg=(30, -60), b_leg=(-10, -40), f_arm=(140, 20), mouth="shout"), FP(f_leg=(10, -20))], 1)
    A["land"] = ([FP(crouch=4, f_leg=(20, -40), b_leg=(-20, -30))], 1)
    return A


# --- Phase 2: im Hochregal ---------------------------------------------------------

def shelf_anims():
    lie = lying_fn(draw_foot, FOOT_FRAME, FOOT_FEET)
    A = {}
    A["idle"] = ([FP(bob=b, f_arm=(120, 40), b_arm=(-10, 30), mouth="shout" if b else "grumpy") for b in (0, 1)], 3)
    A["walk"] = ([FP(f_leg=(s, -10), b_leg=(-s, -10), f_arm=(40, 50)) for s in (14, -14)], 6)
    # Kiste schubsen: beide Hände nach vorn
    A["attack"] = ([FP(lean=-2, f_arm=(60, 60), b_arm=(50, 60), clip=None, mouth="shout"),
                    FP(lean=4, f_arm=(90, 0), b_arm=(85, 0), clip=None, mouth="shout"),
                    FP(lean=2, f_arm=(70, 20), b_arm=(60, 20), clip=None)], 1)
    # Kaffeepause unten am Boden
    A["break"] = ([FP(f_arm=(60, 90), clip=None, cup=True, mouth="sip", eyes="closed"),
                   FP(f_arm=(70, 100), clip=None, cup=True, mouth="grumpy", head_dy=1)], 2)
    A["hurt"] = ([FP(lean=-4, head_dx=-2, f_arm=(30, 60), eyes="closed", sweat=True),
                  FP(lean=-5, head_dx=-3, f_arm=(40, 70), eyes="closed", sweat=True)], 1)
    limp = FP(f_arm=(160, 0), b_arm=(-160, 0), eyes="closed", f_leg=(10, 0), b_leg=(-10, 0), clip=None)
    A["launched"] = ([lie(limp, 40, (84, 90)), lie(limp, 70, (94, 94))], 1)
    A["down"] = ([lie(limp, 90, (100, 90))], 1)
    A["getup"] = ([FP(crouch=8, lean=4, f_leg=(50, -70), b_leg=(-20, -60))], 1)
    return A


# --- Phase 1: Gabelstapler -----------------------------------------------------------

LIFT_FRAME = 144
LIFT_FEET = (72, 138)


def LP(**kw):
    pose = dict(fork_h=10, wheel=0, shake=0, lean=0, pallet=False, smoke=False, sparks=False, driver=None)
    pose.update(kw)
    if pose["driver"] is None:
        pose["driver"] = FP(f_arm=(60, 30), b_arm=(50, 30), clip=None)
    return pose


def draw_lift(pose):
    c = kit.Canvas(MATERIALS, OUTLINE, LIFT_FRAME, flat=FLAT)
    fx, fy = LIFT_FEET
    y0 = fy + pose["shake"]
    ln = pose["lean"]
    # Hinteres Gegengewicht und Rahmen
    c.shape("fork", lambda d: d.rounded_rectangle([fx - 38, y0 - 38, fx - 18, y0 - 10], 5, fill=1))
    c.shape("fork", lambda d: d.polygon([(fx - 34, y0 - 30), (fx + 30, y0 - 30 + ln), (fx + 30, y0 - 10), (fx - 34, y0 - 10)], fill=1))
    c.shape("dark", lambda d: d.rectangle([fx - 32, y0 - 24, fx - 22, y0 - 20], fill=1))
    c.shape("zack", lambda d: d.rectangle([fx - 8, y0 - 26 + ln // 2, fx + 8, y0 - 18 + ln // 2], fill=1))
    # Fahrer
    fritz_body(c, pose["driver"], (fx - 6, y0 - 34 + ln // 2), legs=False)
    # Schutzdach
    c.shape("metal", lambda d: d.line([(fx - 22, y0 - 30), (fx - 20, y0 - 84)], fill=1, width=3))
    c.shape("metal", lambda d: d.line([(fx + 26, y0 - 30 + ln), (fx + 25, y0 - 84 + ln)], fill=1, width=3))
    c.shape("metal", lambda d: d.line([(fx - 24, y0 - 84), (fx + 28, y0 - 84 + ln)], fill=1, width=3))
    # Hubmast vorne
    c.shape("metal", lambda d: d.rectangle([fx + 30, y0 - 90 + ln, fx + 36, y0 - 6], fill=1))
    c.shape("dark", lambda d: d.line([(fx + 33, y0 - 88 + ln), (fx + 33, y0 - 8)], fill=1))
    fh = pose["fork_h"]
    c.shape("metal", lambda d: d.rectangle([fx + 34, y0 - fh - 12, fx + 38, y0 - fh + 2], fill=1))
    c.shape("metal", lambda d: d.rectangle([fx + 36, y0 - fh - 2, fx + 62, y0 - fh + 2], fill=1))     # Gabeln
    if pose["pallet"]:
        c.shape("hair", lambda d: d.rectangle([fx + 38, y0 - fh - 8, fx + 62, y0 - fh - 3], fill=1))
        c.shape("dark", lambda d: d.line([(fx + 44, y0 - fh - 6), (fx + 56, y0 - fh - 6)], fill=1))
    if pose["sparks"]:
        for k, (dx, dy) in enumerate(((62, -2), (64, -6), (60, -8))):
            c.shape("steam" if k % 2 else "fork", lambda d, dx=dx, dy=dy: d.rectangle([fx + dx, y0 - fh + dy, fx + dx + 1, y0 - fh + dy + 1], fill=1))
    # Räder
    for wx, r in ((fx - 24, 10), (fx + 20, 11)):
        c.shape("dark", lambda d, wx=wx, r=r: d.ellipse([wx - r, y0 - 2 * r, wx + r, y0], fill=1))
        c.shape("metal", lambda d, wx=wx, r=r: d.ellipse([wx - 4, y0 - r - 4, wx + 4, y0 - r + 4], fill=1))
        a = pose["wheel"] * 60
        sx, sy = joint((wx, y0 - r), 3, a)
        c.shape("dark", lambda d, sx=sx, sy=sy: d.point((sx, sy), fill=1))
    if pose["smoke"]:
        for dx, dy, r in ((-40, -50, 4), (-46, -60, 5), (-38, -70, 3)):
            c.shape("steam", lambda d, dx=dx, dy=dy, r=r: d.ellipse([fx + dx - r, y0 + dy - r, fx + dx + r, y0 + dy + r], fill=1))
    return c.render()


def lift_anims():
    A = {}
    A["idle"] = ([LP(shake=s) for s in (0, -1)], 10)
    A["walk"] = ([LP(wheel=i, shake=-(i % 2)) for i in range(3)], 12)
    # Ramme: Anlauf (Gabeln wippen, Funken), Fahrt, Erholung (qualmt)
    A["attack"] = ([LP(fork_h=14, sparks=True, driver=FP(f_arm=(70, 20), b_arm=(60, 20), clip=None, mouth="shout", eyes="rage")),
                    LP(fork_h=8, lean=-3, wheel=1, driver=FP(f_arm=(80, 10), b_arm=(70, 10), clip=None, mouth="shout", eyes="rage", lean=4)),
                    LP(fork_h=10, smoke=True, driver=FP(f_arm=(60, 60), b_arm=(40, 60), clip=None, eyes="closed", sweat=True))], 1)
    # Palette hochheben und werfen
    A["throw"] = ([LP(fork_h=20, pallet=True, driver=FP(f_arm=(70, 30), clip=None)),
                   LP(fork_h=52, lean=-2, driver=FP(f_arm=(130, 10), clip=None, mouth="shout")),
                   LP(fork_h=40, driver=FP(f_arm=(90, 30), clip=None))], 1)
    A["block"] = ([LP(fork_h=16, sparks=True, driver=FP(f_arm=(60, 30), clip=None, mouth="shout"))], 1)
    A["hurt"] = ([LP(shake=1, driver=FP(f_arm=(60, 60), clip=None, eyes="closed", sweat=True, head_dx=-2)),
                  LP(shake=0, driver=FP(f_arm=(60, 60), clip=None, eyes="closed", sweat=True, head_dx=-3))], 1)
    A["down"] = ([LP(smoke=True, fork_h=4, driver=FP(f_arm=(40, 60), clip=None, eyes="closed", sweat=True))], 1)
    A["launched"] = ([LP(smoke=True, driver=FP(clip=None, eyes="closed"))], 1)
    A["getup"] = ([LP(smoke=True, driver=FP(clip=None))], 1)
    return A


def main():
    kit.write_sheet("fritz_forklift", lift_anims(), draw_lift, LIFT_FRAME, LIFT_FEET, MATERIALS, OUTLINE, SWAP)
    kit.write_sheet("fritz_shelf", shelf_anims(), draw_foot, FOOT_FRAME, FOOT_FEET, MATERIALS, OUTLINE, SWAP)
    kit.write_sheet("fritz_foot", foot_anims(), draw_foot, FOOT_FRAME, FOOT_FEET, MATERIALS, OUTLINE, SWAP)


if __name__ == "__main__":
    sys.exit(main())
