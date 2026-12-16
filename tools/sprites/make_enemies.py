#!/usr/bin/env python3
"""Erzeugt die Pixel-Art-Sprite-Sheets der ZACK!-Gegner im Verteilzentrum:
Packer, Upselling-Verkäufer, Kundenservice-Bot und Lieferdrohne.

    python3 tools/sprites/make_enemies.py

Schreibt assets/sprites/<name>.png und .json (Format siehe pixel_kit.py)
sowie /tmp/<name>_preview.png. Gegner haben keine Kostüme; die drei
"Kostümfarben" sind nur gesetzt, damit das Format für alle gleich ist.

Alle ZACK!-Leute tragen das Konzern-Rot als Erkennungsfarbe (Kappe,
Krawatte, Logo), damit man sie neben den Helden sofort erkennt.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_kit as kit  # noqa: E402
from pixel_kit import joint  # noqa: E402

FRAME = 96
FEET = (48, 92)
OUTLINE = (0x22, 0x1A, 0x2E)
ZACK = ((0xF0, 0x5A, 0x4E), (0xD0, 0x36, 0x36), (0x92, 0x22, 0x2A))


# --- Menschen: Packer und Verkäufer -------------------------------------------

HUMAN_MATERIALS = {
    "packer": {
        "skin": ((0xF0, 0xC0, 0x98), (0xD4, 0x9C, 0x76), (0xA2, 0x6E, 0x52)),
        "top": ((0x9C, 0xB0, 0xC6), (0x7A, 0x8F, 0xA6), (0x56, 0x68, 0x80)),       # Overall
        "legs": ((0x7A, 0x8F, 0xA6), (0x56, 0x68, 0x80), (0x3C, 0x4A, 0x60)),
        "vest": ((0xF6, 0xE0, 0x4C), (0xE0, 0xC0, 0x28), (0xA8, 0x88, 0x1C)),      # Warnweste
        "zack": ZACK,
        "hair": ((0x6A, 0x46, 0x30), (0x52, 0x34, 0x24), (0x3A, 0x24, 0x1A)),
        "glove": ((0x8A, 0x6A, 0x4C), (0x6E, 0x52, 0x3A), (0x4E, 0x3A, 0x2A)),
        "white": ((0xF6, 0xF4, 0xEE),) * 3,
        "dark": (OUTLINE,) * 3,
    },
    "seller": {
        "skin": ((0xF4, 0xCC, 0xA8), (0xDC, 0xA8, 0x84), (0xAA, 0x78, 0x5C)),
        "top": ((0x5E, 0x9C, 0xD8), (0x3F, 0x7F, 0xBF), (0x2C, 0x58, 0x8A)),       # Anzug
        "legs": ((0x3F, 0x7F, 0xBF), (0x2C, 0x58, 0x8A), (0x1E, 0x3C, 0x62)),
        "vest": ((0xF6, 0xF4, 0xEE), (0xF6, 0xF4, 0xEE), (0xD0, 0xCC, 0xC4)),      # Hemd
        "zack": ZACK,
        "hair": ((0xF2, 0xCC, 0x5C), (0xD8, 0xA8, 0x36), (0xA0, 0x76, 0x22)),     # Gelfrisur
        "glove": ((0x4A, 0x4E, 0x5E), (0x34, 0x36, 0x44), (0x24, 0x24, 0x30)),    # Tablet
        "white": ((0xF6, 0xF4, 0xEE),) * 3,
        "dark": (OUTLINE,) * 3,
    },
}


def HP(**kw):
    pose = dict(
        bob=0, lean=0, head_dx=0, head_dy=0,
        f_arm=(20, 30), b_arm=(-6, 30), f_leg=(6, -4), b_leg=(-6, -4),
        crouch=0, mouth="grim", eyes="open", bubble=False, fist=False,
    )
    pose.update(kw)
    return pose


def draw_human(kind, pose):
    mats = HUMAN_MATERIALS[kind]
    c = kit.Canvas(mats, OUTLINE, FRAME, flat=("dark", "white"))
    fx, fy = FEET
    wide = kind == "packer"
    bob = pose["bob"] + pose["crouch"]
    hip = (fx, fy - 34 + bob)
    lean = pose["lean"]
    shoulder_y = hip[1] - 24 + pose["crouch"] // 3
    neck = (fx + lean, shoulder_y - 2)
    sw = 8 if wide else 6
    sh_f = (neck[0] + sw, shoulder_y + 1)
    sh_b = (neck[0] - sw, shoulder_y + 1)
    lw = 6 if wide else 5

    def leg(side, spec, back):
        hp = (hip[0] + side * 4, hip[1] + 2)
        knee = joint(hp, 15, spec[0])
        foot = joint(knee, 16 - pose["crouch"] // 2, spec[0] + spec[1])
        c.limb("legs", [hp, knee, foot], lw, back)
        shoe = "dark" if kind == "seller" else "glove"
        c.shape(shoe, lambda d: d.ellipse([foot[0] - 3, foot[1] - 2, foot[0] + 6, foot[1] + 2], fill=1), back)

    def arm(sh, spec, back):
        el = joint(sh, 11, spec[0])
        hand = joint(el, 11, spec[0] + spec[1])
        c.limb("top", [sh, el, hand], lw, back)
        r = 4 if (wide or pose["fist"]) else 2
        mat = "glove" if wide else "skin"
        c.shape(mat, lambda d: d.ellipse([hand[0] - r, hand[1] - r, hand[0] + r, hand[1] + r], fill=1), back)
        return hand

    leg(-1, pose["b_leg"], True)
    arm(sh_b, pose["b_arm"], True)
    # Rumpf
    c.shape("top", lambda d: d.polygon([
        (sh_b[0] - 2, shoulder_y - 1), (sh_f[0] + 2, shoulder_y - 1),
        (hip[0] + (10 if wide else 7), hip[1] + 3), (hip[0] - (10 if wide else 7), hip[1] + 3)], fill=1))
    leg(1, pose["f_leg"], False)
    if kind == "packer":
        # Warnweste mit Reflektorstreifen und ZACK!-Logo
        c.shape("vest", lambda d: d.polygon([
            (sh_b[0], shoulder_y + 1), (sh_f[0], shoulder_y + 1),
            (hip[0] + 9, hip[1]), (hip[0] - 9, hip[1])], fill=1))
        c.shape("white", lambda d: d.line([(hip[0] - 8, hip[1] - 6), (hip[0] + 9, hip[1] - 6)], fill=1))
        c.shape("zack", lambda d: d.rectangle([neck[0] + 1, shoulder_y + 5, neck[0] + 6, shoulder_y + 9], fill=1))
        c.shape("top", lambda d: d.line([(neck[0] - 2, shoulder_y + 1), (neck[0] - 2, hip[1] - 1)], fill=1, width=3))
    else:
        # Hemd im V, rote Krawatte, Namensschild
        c.shape("vest", lambda d: d.polygon([
            (neck[0] - 3, shoulder_y), (neck[0] + 4, shoulder_y), (neck[0] + 1, shoulder_y + 12)], fill=1))
        c.shape("zack", lambda d: d.polygon([
            (neck[0], shoulder_y + 1), (neck[0] + 2, shoulder_y + 1), (neck[0] + 3, shoulder_y + 12),
            (neck[0] + 1, shoulder_y + 14), (neck[0] - 1, shoulder_y + 12)], fill=1))
        c.shape("white", lambda d: d.rectangle([neck[0] - 7, shoulder_y + 6, neck[0] - 3, shoulder_y + 8], fill=1))
    # Kopf
    hx = neck[0] + 1 + pose["head_dx"]
    hy = shoulder_y - 9 + pose["head_dy"]
    c.shape("skin", lambda d: d.rectangle([neck[0] - 2, shoulder_y - 4, neck[0] + 2, shoulder_y], fill=1))
    if wide:
        c.shape("skin", lambda d: d.rounded_rectangle([hx - 8, hy - 8, hx + 8, hy + 8], 4, fill=1))
        c.shape("hair", lambda d: d.polygon([(hx - 2, hy + 2), (hx + 8, hy + 2), (hx + 7, hy + 8), (hx - 1, hy + 8)], fill=1))  # Bart
        c.shape("zack", lambda d: d.chord([hx - 9, hy - 13, hx + 7, hy + 1], 180, 360, fill=1))          # Kappe
        c.shape("zack", lambda d: d.rectangle([hx + 2, hy - 6, hx + 11, hy - 5], fill=1))
    else:
        c.shape("skin", lambda d: d.ellipse([hx - 7, hy - 8, hx + 7, hy + 8], fill=1))
        c.shape("hair", lambda d: d.polygon([(hx - 8, hy - 2), (hx - 7, hy - 9), (hx + 2, hy - 12), (hx + 10, hy - 9),
                                             (hx + 6, hy - 6), (hx - 3, hy - 6), (hx - 5, hy - 1)], fill=1))
        c.shape("dark", lambda d: d.line([(hx - 6, hy - 2), (hx - 6, hy + 4)], fill=1))               # Headset
        c.shape("dark", lambda d: d.line([(hx - 6, hy + 4), (hx + 3, hy + 6)], fill=1))
    ex, ey = hx + 4, hy - 1
    if pose["eyes"] == "open":
        c.shape("dark", lambda d: d.rectangle([ex, ey - 1, ex, ey + 1], fill=1))
        c.shape("dark", lambda d: d.line([(ex - 2, ey - 3), (ex + 2, ey - 2)], fill=1))              # böse Braue
    else:
        c.shape("dark", lambda d: d.line([(ex - 1, ey), (ex + 2, ey)], fill=1))
    my = hy + 5
    m = pose["mouth"]
    if m == "grim":
        c.shape("dark", lambda d: d.line([(hx + 2, my), (hx + 6, my)], fill=1))
    elif m == "smile":
        c.shape("dark", lambda d: d.line([(hx + 1, my - 1), (hx + 3, my), (hx + 6, my - 1)], fill=1))
        c.shape("white", lambda d: d.point((hx + 4, my - 1), fill=1))
    elif m == "shout":
        c.shape("dark", lambda d: d.rectangle([hx + 2, my - 1, hx + 5, my + 2], fill=1))
    else:
        c.shape("dark", lambda d: d.line([(hx + 2, my + 1), (hx + 6, my)], fill=1))
    hand = arm(sh_f, pose["f_arm"], False)
    if kind == "seller":
        # Tablet in der Hand
        c.shape("glove", lambda d: d.rectangle([hand[0] - 1, hand[1] - 9, hand[0] + 5, hand[1] + 1], fill=1))
        c.shape("white", lambda d: d.rectangle([hand[0], hand[1] - 8, hand[0] + 4, hand[1]], fill=1))
        c.shape("zack", lambda d: d.rectangle([hand[0] + 1, hand[1] - 6, hand[0] + 3, hand[1] - 3], fill=1))
    if pose["bubble"]:
        # Sprechblase mit Prozentzeichen
        bx, by = hx - 6, hy - 30
        c.shape("white", lambda d: d.rounded_rectangle([bx, by, bx + 20, by + 13], 3, fill=1))
        c.shape("white", lambda d: d.polygon([(bx + 6, by + 12), (bx + 11, by + 12), (bx + 6, by + 17)], fill=1))
        c.shape("zack", lambda d: d.line([(bx + 7, by + 10), (bx + 13, by + 3)], fill=1, width=2))
        c.shape("zack", lambda d: d.rectangle([bx + 6, by + 3, bx + 8, by + 5], fill=1))
        c.shape("zack", lambda d: d.rectangle([bx + 12, by + 8, bx + 14, by + 10], fill=1))
    return c.render()


def human_anims(kind):
    draw = lambda p: draw_human(kind, p)  # noqa: E731
    lie = lambda p, a, at: kit.lying(draw, p, a, at, FRAME, FEET)  # noqa: E731
    A = {}
    A["idle"] = ([HP(bob=b, f_arm=(20 + s, 30), b_arm=(-6 + s, 30)) for b, s in [(0, 0), (0, 2), (1, 3), (0, 2)]], 5)
    walk = []
    for i in range(8):
        t = i / 8 * 2 * math.pi
        sw = math.sin(t) * 22
        walk.append(HP(bob=-int(abs(math.sin(t)) * 1.5), f_leg=(sw, -max(0.0, math.cos(t)) * 30 - 4),
                       b_leg=(-sw, -max(0.0, -math.cos(t)) * 30 - 4), f_arm=(-sw * 0.6 + 14, 30),
                       b_arm=(sw * 0.6 - 6, 30), lean=1))
    A["walk"] = (walk, 9)
    A["jump"] = ([HP(f_leg=(30, -60), b_leg=(-10, -40), f_arm=(140, 20), b_arm=(-120, 10), mouth="shout"),
                  HP(f_leg=(10, -20), b_leg=(-20, -10), f_arm=(70, 10), b_arm=(-60, 10))], 1)
    A["land"] = ([HP(crouch=4, f_leg=(20, -40), b_leg=(-20, -30), f_arm=(40, 20), b_arm=(-30, 10))], 1)
    if kind == "packer":
        A["attack"] = ([HP(lean=-2, f_arm=(-50, 100), b_arm=(30, 60), fist=True, mouth="shout", f_leg=(14, -4), b_leg=(-14, -6)),
                        HP(lean=4, f_arm=(90, 0), b_arm=(-30, 40), fist=True, mouth="shout", f_leg=(22, -4), b_leg=(-16, -6)),
                        HP(lean=2, f_arm=(70, 20), b_arm=(-20, 40), fist=True, f_leg=(16, -4), b_leg=(-14, -6))], 1)
    else:
        # Anpreisen: Tablet hoch, Sprechblase
        A["attack"] = ([HP(f_arm=(90, 40), b_arm=(-30, 60), mouth="smile"),
                        HP(f_arm=(150, 10), b_arm=(60, 60), mouth="smile", bubble=True, head_dy=-1),
                        HP(f_arm=(140, 20), b_arm=(50, 60), mouth="smile", bubble=True)], 1)
    A["hurt"] = ([HP(lean=-4, head_dx=-2, f_arm=(30, 60), b_arm=(-40, 30), eyes="closed", mouth="ouch"),
                  HP(lean=-5, head_dx=-3, f_arm=(40, 70), b_arm=(-50, 30), eyes="closed", mouth="ouch")], 1)
    limp = HP(f_arm=(160, 0), b_arm=(-160, 0), eyes="closed", mouth="ouch", f_leg=(10, 0), b_leg=(-10, 0))
    A["launched"] = ([lie(limp, 40, (72, 74)), lie(limp, 70, (82, 80))], 1)
    A["down"] = ([lie(limp, 90, (88, 74))], 1)
    A["getup"] = ([lie(HP(f_arm=(100, 0), b_arm=(60, 0), eyes="closed"), 50, (74, 84)),
                   HP(crouch=8, lean=4, f_arm=(40, 20), b_arm=(30, 20), f_leg=(50, -70), b_leg=(-20, -60))], 1)
    A["taunt"] = ([HP(f_arm=(170, 0), b_arm=(-20, 20), mouth="shout", fist=True),
                   HP(f_arm=(160, 20), b_arm=(-20, 20), mouth="shout", fist=True, bob=-1)], 8)
    return A, draw


# --- Kundenservice-Bot -----------------------------------------------------------

BOT_MATERIALS = {
    "body": ((0xC4, 0xB2, 0xE2), (0x9A, 0x7F, 0xC2), (0x6C, 0x56, 0x92)),
    "metal": ((0xCC, 0xD0, 0xDC), (0x9C, 0xA2, 0xB4), (0x6C, 0x72, 0x86)),
    "shield": ((0xF2, 0xF2, 0xF8), (0xD8, 0xD8, 0xE8), (0xA8, 0xA8, 0xC0)),
    "screen": ((0x2A, 0x3A, 0x4A), (0x2A, 0x3A, 0x4A), (0x1C, 0x28, 0x36)),
    "glow": ((0x7C, 0xF0, 0xC8),) * 3,
    "zack": ZACK,
    "dark": (OUTLINE,) * 3,
}


def BP(**kw):
    pose = dict(bob=0, lean=0, shield_dx=0, shield_dy=0, face="smile", tread=0, tilt=0, spark=False)
    pose.update(kw)
    return pose


def draw_bot(pose):
    c = kit.Canvas(BOT_MATERIALS, OUTLINE, FRAME, flat=("dark", "glow"))
    fx, fy = FEET
    b = pose["bob"]
    # Kettenfahrwerk
    c.shape("metal", lambda d: d.rounded_rectangle([fx - 15, fy - 9, fx + 13, fy], 4, fill=1))
    for i in range(4):
        x = fx - 11 + i * 7 + pose["tread"] % 7
        if x < fx + 11:
            c.shape("dark", lambda d, x=x: d.line([(x, fy - 8), (x, fy - 1)], fill=1))
    # Säule und Körper
    c.shape("metal", lambda d: d.rectangle([fx - 4, fy - 20 + b, fx + 2, fy - 8], fill=1))
    tx = fx + pose["lean"]
    c.shape("body", lambda d: d.rounded_rectangle([tx - 14, fy - 58 + b, tx + 12, fy - 19 + b], 5, fill=1))
    c.shape("zack", lambda d: d.rectangle([tx - 10, fy - 30 + b, tx - 2, fy - 25 + b], fill=1))
    # Kopf mit Bildschirm-Gesicht und Antenne
    hx, hy = tx + 2, fy - 70 + b
    c.shape("metal", lambda d: d.line([(hx - 4, hy - 9), (hx - 6, hy - 17)], fill=1, width=1))
    c.shape("zack", lambda d: d.ellipse([hx - 8, hy - 20, hx - 4, hy - 16], fill=1))
    c.shape("body", lambda d: d.rounded_rectangle([hx - 12, hy - 10, hx + 12, hy + 10], 4, fill=1))
    c.shape("screen", lambda d: d.rounded_rectangle([hx - 8, hy - 7, hx + 10, hy + 7], 2, fill=1))
    f = pose["face"]
    if f == "smile":
        c.shape("glow", lambda d: d.rectangle([hx - 3, hy - 3, hx - 2, hy - 1], fill=1))
        c.shape("glow", lambda d: d.rectangle([hx + 4, hy - 3, hx + 5, hy - 1], fill=1))
        c.shape("glow", lambda d: d.line([(hx - 3, hy + 2), (hx, hy + 4), (hx + 2, hy + 4), (hx + 5, hy + 2)], fill=1))
    elif f == "angry":
        c.shape("glow", lambda d: d.line([(hx - 4, hy - 4), (hx - 1, hy - 2)], fill=1))
        c.shape("glow", lambda d: d.line([(hx + 7, hy - 4), (hx + 4, hy - 2)], fill=1))
        c.shape("glow", lambda d: d.line([(hx - 3, hy + 4), (hx + 6, hy + 4)], fill=1))
    elif f == "note":
        # Warteschleifen-Musik
        c.shape("glow", lambda d: d.rectangle([hx - 3, hy + 1, hx - 1, hy + 3], fill=1))
        c.shape("glow", lambda d: d.line([(hx - 1, hy + 2), (hx - 1, hy - 4), (hx + 4, hy - 5), (hx + 4, hy + 1)], fill=1))
        c.shape("glow", lambda d: d.rectangle([hx + 2, hy, hx + 4, hy + 2], fill=1))
    else:  # error
        c.shape("glow", lambda d: d.line([(hx - 4, hy - 4), (hx, hy)], fill=1))
        c.shape("glow", lambda d: d.line([(hx - 4, hy), (hx, hy - 4)], fill=1))
        c.shape("glow", lambda d: d.line([(hx + 3, hy - 4), (hx + 7, hy)], fill=1))
        c.shape("glow", lambda d: d.line([(hx + 3, hy), (hx + 7, hy - 4)], fill=1))
    if pose["spark"]:
        for dx, dy in ((14, -12), (-12, -14), (16, 4)):
            c.shape("glow", lambda d, dx=dx, dy=dy: d.line([(hx + dx, hy + dy), (hx + dx + 3, hy + dy - 3)], fill=1))
    # Arm und Schild vorne
    sx = tx + 14 + pose["shield_dx"]
    sy = fy - 62 + b + pose["shield_dy"]
    c.shape("metal", lambda d: d.line([(tx + 6, fy - 44 + b), (sx, sy + 22)], fill=1, width=4))
    c.shape("shield", lambda d: d.rounded_rectangle([sx - 3, sy, sx + 7, sy + 46], 3, fill=1))
    # Telefonhörer auf dem Schild
    c.shape("body", lambda d: d.arc([sx - 2, sy + 15, sx + 6, sy + 31], 120, 240, fill=1, width=3))
    return c.render()


def bot_anims():
    lie = lambda p, a, at: kit.lying(draw_bot, p, a, at, FRAME, FEET)  # noqa: E731
    A = {}
    A["idle"] = ([BP(bob=b, face=f) for b, f in [(0, "smile"), (0, "smile"), (1, "note"), (1, "note")]], 3)
    A["walk"] = ([BP(tread=i * 2, bob=i % 2) for i in range(4)], 8)
    A["attack"] = ([BP(lean=-3, shield_dx=-6, face="angry"),
                    BP(lean=4, shield_dx=10, face="angry", shield_dy=2),
                    BP(lean=2, shield_dx=4, face="angry")], 1)
    A["block"] = ([BP(lean=-1, shield_dx=2, face="note")], 1)
    A["hurt"] = ([BP(lean=-4, shield_dx=-5, face="error", spark=True), BP(lean=-5, shield_dx=-6, face="error")], 1)
    A["launched"] = ([lie(BP(face="error", spark=True), 40, (70, 76)), lie(BP(face="error"), 70, (80, 80))], 1)
    A["down"] = ([lie(BP(face="error"), 90, (86, 74))], 1)
    A["getup"] = ([lie(BP(face="error"), 45, (72, 86)), BP(face="note", bob=2)], 1)
    A["jump"] = ([BP(face="angry", bob=-1), BP(face="angry")], 1)
    A["land"] = ([BP(face="error", bob=3)], 1)
    return A


# --- Lieferdrohne --------------------------------------------------------------------

DRONE_FRAME = 96
DRONE_FEET = (48, 64)   # Unterkante des Körpers; darunter hängt das Paket
DRONE_MATERIALS = {
    "body": ((0x8C, 0xCE, 0xBE), (0x5E, 0x9E, 0x8F), (0x3C, 0x6C, 0x62)),
    "metal": ((0xCC, 0xD0, 0xDC), (0x9C, 0xA2, 0xB4), (0x6C, 0x72, 0x86)),
    "parcel": ((0xDC, 0xAA, 0x68), (0xC8, 0x92, 0x4A), (0x8E, 0x62, 0x30)),
    "blade": ((0xE8, 0xE8, 0xF2),) * 3,
    "eye": ((0xFF, 0xD2, 0x3F),) * 3,
    "zack": ZACK,
    "dark": (OUTLINE,) * 3,
}


def DP(**kw):
    pose = dict(blade=0, tilt=0, parcel=True, claw_open=False, eye="open", broken=False)
    pose.update(kw)
    return pose


def draw_drone(pose):
    c = kit.Canvas(DRONE_MATERIALS, OUTLINE, DRONE_FRAME, flat=("dark", "blade", "eye"))
    fx, fy = DRONE_FEET
    t = pose["tilt"]
    # Ausleger und Rotoren
    for side in (-1, 1):
        ax = fx + side * 17
        ay = fy - 22 - side * t
        c.shape("metal", lambda d, ax=ax, ay=ay: d.line([(fx, fy - 18), (ax, ay)], fill=1, width=3))
        c.shape("metal", lambda d, ax=ax, ay=ay: d.rectangle([ax - 1, ay - 5, ax + 1, ay], fill=1))
        if not pose["broken"]:
            w = 11 if pose["blade"] == 0 else 6
            c.shape("blade", lambda d, ax=ax, ay=ay, w=w: d.line([(ax - w, ay - 6), (ax + w, ay - 6)], fill=1, width=1))
        else:
            c.shape("blade", lambda d, ax=ax, ay=ay: d.line([(ax - 3, ay - 6), (ax + 4, ay - 3)], fill=1))
    # Körper mit Kamera-Auge und Logo
    c.shape("body", lambda d: d.rounded_rectangle([fx - 15, fy - 24 - t // 2, fx + 15, fy - 8 + t // 2], 5, fill=1))
    c.shape("zack", lambda d: d.rectangle([fx - 9, fy - 19, fx - 2, fy - 15], fill=1))
    c.shape("dark", lambda d: d.ellipse([fx + 4, fy - 20, fx + 12, fy - 12], fill=1))
    if pose["eye"] == "open":
        c.shape("eye", lambda d: d.ellipse([fx + 6, fy - 18, fx + 10, fy - 14], fill=1))
    elif pose["eye"] == "x":
        c.shape("eye", lambda d: d.line([(fx + 6, fy - 18), (fx + 10, fy - 14)], fill=1))
        c.shape("eye", lambda d: d.line([(fx + 6, fy - 14), (fx + 10, fy - 18)], fill=1))
    # Klaue mit Paket
    c.shape("metal", lambda d: d.rectangle([fx - 1, fy - 8, fx + 1, fy - 4], fill=1))
    spread = 7 if pose["claw_open"] else 5
    c.shape("metal", lambda d: d.line([(fx - spread, fy - 1), (fx - 2, fy - 4), (fx + 2, fy - 4), (fx + spread, fy - 1)], fill=1, width=2))
    if pose["parcel"]:
        c.shape("parcel", lambda d: d.rectangle([fx - 7, fy - 2, fx + 7, fy + 10], fill=1))
        c.shape("blade", lambda d: d.line([(fx, fy - 2), (fx, fy + 10)], fill=1))
    return c.render()


def drone_anims():
    A = {}
    A["idle"] = ([DP(blade=i % 2) for i in range(2)], 20)
    A["walk"] = ([DP(blade=i % 2, tilt=2) for i in range(2)], 20)
    A["attack"] = ([DP(blade=0, tilt=-2), DP(blade=1, claw_open=True, parcel=False, tilt=-1), DP(blade=0, parcel=False)], 1)
    A["hurt"] = ([DP(blade=1, tilt=5, eye="x"), DP(blade=0, tilt=6, eye="x")], 1)
    A["launched"] = ([DP(broken=True, tilt=8, eye="x", parcel=False), DP(broken=True, tilt=-8, eye="x", parcel=False)], 1)
    A["down"] = ([DP(broken=True, tilt=4, eye="x", parcel=False)], 1)
    A["getup"] = ([DP(broken=True, eye="x", parcel=False), DP(blade=1, parcel=False)], 1)
    return A


def main():
    for kind in ("packer", "seller"):
        anims, draw = human_anims(kind)
        mats = HUMAN_MATERIALS[kind]
        kit.write_sheet(kind, anims, draw, FRAME, FEET, mats, OUTLINE, mats["top"])
    kit.write_sheet("service_bot", bot_anims(), draw_bot, FRAME, FEET, BOT_MATERIALS, OUTLINE, BOT_MATERIALS["body"])
    kit.write_sheet("drone", drone_anims(), draw_drone, DRONE_FRAME, DRONE_FEET, DRONE_MATERIALS, OUTLINE,
                    DRONE_MATERIALS["body"])


if __name__ == "__main__":
    sys.exit(main())
