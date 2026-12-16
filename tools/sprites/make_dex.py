#!/usr/bin/env python3
"""Erzeugt das Pixel-Art-Sprite-Sheet von Dex "Dash" Dorado, 79,
Fahrradkurier.

    python3 tools/sprites/make_dex.py

Schreibt assets/sprites/dex.png und dex.json (Format wie bei Oma Hilde,
siehe pixel_kit.py) sowie /tmp/dex_preview.png. Die Kurierjacke nutzt die
drei JACKET-Töne, die der Shader für Kostüme austauscht.

Dex ist lang und drahtig: rote Kappe mit Schirm, weißer Schnurrbart,
Kuriertasche quer über der Brust, Radlerhose, lange Beine für Tritte.
Für den Wheelie-Dash sitzt er auf seinem Rad.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_kit as kit  # noqa: E402
from pixel_kit import joint  # noqa: E402

FRAME = 112
FEET = (56, 108)

OUTLINE = (0x1E, 0x1C, 0x2C)
MATERIALS = {
    "skin": ((0xE6, 0xB0, 0x86), (0xC8, 0x8E, 0x66), (0x96, 0x62, 0x46)),
    "jacket": ((0x5C, 0xC8, 0xB4), (0x2F, 0x9D, 0x8F), (0x1E, 0x6A, 0x66)),
    "cap": ((0xEE, 0x5A, 0x4A), (0xC8, 0x3A, 0x34), (0x8C, 0x26, 0x26)),
    "shorts": ((0x4A, 0x4E, 0x6A), (0x34, 0x36, 0x4E), (0x24, 0x24, 0x36)),
    "bag": ((0xD8, 0xA8, 0x62), (0xB0, 0x80, 0x44), (0x7C, 0x56, 0x2E)),
    "hair": ((0xF4, 0xF4, 0xF6),) * 3,
    "metal": ((0xB8, 0xC0, 0xD0), (0x8A, 0x92, 0xA8), (0x5C, 0x62, 0x78)),
    "dark": (OUTLINE, OUTLINE, OUTLINE),
}
FLAT = {"dark", "hair"}
JACKET = MATERIALS["jacket"]


def Canvas():
    return kit.Canvas(MATERIALS, OUTLINE, FRAME, flat=FLAT)


def P(**kw):
    pose = dict(
        bob=0, lean=1, head_dx=0, head_dy=0,
        f_arm=(30, 80), b_arm=(20, 90),       # Schulter, Ellbogen (Grad); Fäuste vor der Brust
        f_leg=(8, -4), b_leg=(-6, -4),        # Hüfte, Knie
        crouch=0, mouth="grin", eyes="open", bike=None, parcel=None,
    )
    pose.update(kw)
    return pose


def draw_bike(c, fx, fy, wheelie):
    """Rennrad unter Dex; wheelie hebt das Vorderrad."""
    rear = (fx - 20, fy - 8)
    front = (fx + 22, fy - 8 - wheelie)
    crank = (fx - 1, fy - 10 - wheelie // 3)
    seat = (fx - 8, fy - 30 - wheelie // 2)
    bar = (fx + 16, fy - 32 - wheelie)
    for w in (rear, front):
        c.shape("dark", lambda d, w=w: d.ellipse([w[0] - 9, w[1] - 9, w[0] + 9, w[1] + 9], outline=1, width=2))
        c.shape("metal", lambda d, w=w: d.point(w, fill=1))
    c.shape("cap", lambda d: d.line([rear, crank, front], fill=1, width=2))
    c.shape("cap", lambda d: d.line([rear, seat, crank], fill=1, width=2))
    c.shape("cap", lambda d: d.line([seat, bar, front], fill=1, width=2))
    c.shape("dark", lambda d: d.line([(seat[0] - 3, seat[1] - 1), (seat[0] + 3, seat[1] - 1)], fill=1, width=2))
    c.shape("metal", lambda d: d.line([bar, (bar[0] + 4, bar[1] + 2)], fill=1, width=2))
    return seat, bar, crank


def draw_dex(pose):
    c = Canvas()
    fx, fy = FEET
    bob = pose["bob"] + pose["crouch"]
    seat = bar = crank = None
    if pose["bike"] is not None:
        seat, bar, crank = draw_bike(c, fx, fy, pose["bike"])
        hip = (seat[0], seat[1] - 2)
    else:
        hip = (fx, fy - 40 + bob)
    lean = pose["lean"]
    shoulder_y = hip[1] - 26 + pose["crouch"] // 3
    neck = (hip[0] + lean, shoulder_y - 2)
    sh_f = (neck[0] + 5, shoulder_y + 1)
    sh_b = (neck[0] - 5, shoulder_y + 1)

    def leg(side, spec, back):
        hp = (hip[0] + side * 3, hip[1] + 2)
        if crank is not None:
            # Pedale: Fuß auf dem Kurbelkreis
            ang = spec[0]
            foot = (crank[0] + 6 * math.cos(math.radians(ang)), crank[1] + 6 * math.sin(math.radians(ang)))
            mid = ((hp[0] + foot[0]) / 2 + 8, (hp[1] + foot[1]) / 2 - 2)
            knee = mid
        else:
            knee = joint(hp, 18, spec[0])
            foot = joint(knee, 18 - pose["crouch"] // 2, spec[0] + spec[1])
        c.limb("shorts", [hp, joint(hp, 9, math.degrees(math.atan2(knee[0] - hp[0], knee[1] - hp[1])))], 6, back)
        c.limb("skin", [joint(hp, 8, math.degrees(math.atan2(knee[0] - hp[0], knee[1] - hp[1]))), knee, foot], 4, back)
        # Turnschuh, zeigt in Trittrichtung
        toe = joint(foot, 5, spec[0] + spec[1] + 90 if crank is None else 90)
        c.shape("cap", lambda d: d.line([foot, toe], fill=1, width=4), back)
        c.shape("hair", lambda d: d.line([(foot[0], foot[1] + 1), (toe[0], toe[1] + 1)], fill=1), back)

    def arm(sh, spec, back):
        el = joint(sh, 12, spec[0])
        hand = joint(el, 11, spec[0] + spec[1])
        if bar is not None and not back:
            hand = bar
        c.limb("jacket", [sh, el], 5, back)
        c.limb("skin", [el, hand], 4, back)
        c.shape("dark", lambda d: d.ellipse([hand[0] - 2, hand[1] - 2, hand[0] + 2, hand[1] + 2], fill=1), back)  # Handschuh
        return hand

    leg(-1, pose["b_leg"], True)
    arm(sh_b, pose["b_arm"], True)

    # Rumpf: schmale Kurierjacke
    c.shape("jacket", lambda d: d.polygon([
        (sh_b[0] - 2, shoulder_y - 1), (sh_f[0] + 2, shoulder_y - 1),
        (hip[0] + 7, hip[1] + 3), (hip[0] - 7, hip[1] + 3)], fill=1))
    c.shape("shorts", lambda d: d.rectangle([hip[0] - 7, hip[1], hip[0] + 7, hip[1] + 5], fill=1))
    # Reflektorstreifen
    c.shape("hair", lambda d: d.line([(hip[0] - 6, hip[1] - 6), (hip[0] + 6 + lean // 2, hip[1] - 6)], fill=1))
    leg(1, pose["f_leg"], False)
    # Kuriertasche: Gurt quer über die Brust, Tasche an der Hüfte hinten
    c.shape("dark", lambda d: d.line([(sh_f[0], shoulder_y), (hip[0] - 7, hip[1] - 2)], fill=1, width=2))
    c.shape("bag", lambda d: d.rounded_rectangle([hip[0] - 16, hip[1] - 8, hip[0] - 4, hip[1] + 3], 2, fill=1))
    c.shape("bag", lambda d: d.line([(hip[0] - 16, hip[1] - 5), (hip[0] - 4, hip[1] - 5)], fill=1))

    # Kopf
    hx = neck[0] + 2 + pose["head_dx"]
    hy = shoulder_y - 9 + pose["head_dy"]
    c.shape("skin", lambda d: d.rectangle([neck[0] - 2, shoulder_y - 4, neck[0] + 2, shoulder_y], fill=1))
    c.shape("skin", lambda d: d.ellipse([hx - 7, hy - 8, hx + 7, hy + 8], fill=1))
    c.shape("skin", lambda d: d.ellipse([hx + 4, hy - 2, hx + 8, hy + 2], fill=1))            # Nase
    c.shape("hair", lambda d: d.rectangle([hx - 7, hy - 3, hx - 4, hy + 3], fill=1))          # Koteletten
    # Kappe mit Schirm nach vorn
    c.shape("cap", lambda d: d.chord([hx - 8, hy - 12, hx + 7, hy + 2], 180, 360, fill=1))
    c.shape("cap", lambda d: d.polygon([(hx + 3, hy - 5), (hx + 13, hy - 4), (hx + 12, hy - 2), (hx + 3, hy - 3)], fill=1))
    c.shape("hair", lambda d: d.point((hx - 1, hy - 10), fill=1))                             # Knopf
    ex, ey = hx + 3, hy - 1
    if pose["eyes"] == "open":
        c.shape("dark", lambda d: d.rectangle([ex, ey, ex, ey + 1], fill=1))
    else:
        c.shape("dark", lambda d: d.line([(ex - 1, ey + 1), (ex + 1, ey + 1)], fill=1))
    c.shape("dark", lambda d: d.line([(ex - 1, ey - 2), (ex + 2, ey - 2)], fill=1))          # Braue
    # Schnurrbart, weiß und buschig
    c.shape("hair", lambda d: d.polygon([(hx + 1, hy + 3), (hx + 8, hy + 3), (hx + 7, hy + 5), (hx + 1, hy + 6)], fill=1))
    m = pose["mouth"]
    if m == "shout":
        c.shape("dark", lambda d: d.rectangle([hx + 3, hy + 6, hx + 6, hy + 8], fill=1))
    elif m == "ouch":
        c.shape("dark", lambda d: d.line([(hx + 2, hy + 7), (hx + 6, hy + 6)], fill=1))

    arm(sh_f, pose["f_arm"], False)
    if pose["parcel"]:
        px, py = pose["parcel"]
        c.shape("bag", lambda d: d.rectangle([px - 5, py - 4, px + 5, py + 4], fill=1))
        c.shape("hair", lambda d: d.line([(px, py - 4), (px, py + 4)], fill=1))
    return c.render()


def lying(pose, angle, feet_at):
    return kit.lying(draw_dex, pose, angle, feet_at, FRAME, FEET)


def build():
    A = {}
    A["idle"] = ([P(bob=b, f_arm=(30 + s, 80), b_arm=(20 + s, 90), head_dy=0)
                  for b, s in [(0, 0), (0, 2), (1, 3), (1, 3), (0, 2), (0, 0)]], 6)
    walk = []
    for i in range(8):
        t = i / 8 * 2 * math.pi
        swing = math.sin(t) * 26
        lift_f = -max(0.0, math.cos(t)) * 36
        lift_b = -max(0.0, -math.cos(t)) * 36
        walk.append(P(bob=-int(abs(math.sin(t)) * 2), f_leg=(swing, lift_f - 4), b_leg=(-swing, lift_b - 4),
                      f_arm=(-swing * 0.8 + 10, -40), b_arm=(swing * 0.8 - 6, -40), lean=2))
    A["walk"] = (walk, 11)
    A["jump"] = ([P(f_leg=(40, -80), b_leg=(-10, -50), f_arm=(150, -20), b_arm=(-140, 10), mouth="shout"),
                  P(f_leg=(20, -40), b_leg=(-20, -20), f_arm=(80, -20), b_arm=(-60, 10))], 1)
    A["land"] = ([P(crouch=5, f_leg=(30, -50), b_leg=(-20, -40), f_arm=(40, -20), b_arm=(-30, 10))], 1)
    # Tritt nach vorn: Knie hoch, Bein gestreckt, zurück
    A["attack"] = ([P(lean=-2, f_leg=(70, -100), b_leg=(-6, 0), f_arm=(-30, -40), b_arm=(40, -60)),
                    P(lean=-4, f_leg=(92, 0), b_leg=(-10, 0), f_arm=(-50, -20), b_arm=(60, -40), mouth="shout"),
                    P(lean=-2, f_leg=(60, -60), b_leg=(-8, 0), f_arm=(-30, -30), b_arm=(40, -50))], 1)
    A["attack_up"] = ([P(crouch=4, f_leg=(60, -90), b_leg=(-10, -10), f_arm=(30, -40)),
                       P(lean=-6, f_leg=(160, 0), b_leg=(-10, 0), f_arm=(-60, -10), b_arm=(70, -30), mouth="shout"),
                       P(lean=-4, f_leg=(130, -20), b_leg=(-10, 0), f_arm=(-40, -20))], 1)
    # Axt-Tritt von oben nach unten
    A["attack_down"] = ([P(lean=-5, f_leg=(165, 0), b_leg=(-8, 0), f_arm=(-60, -10), b_arm=(60, -20)),
                         P(lean=3, crouch=4, f_leg=(55, -10), b_leg=(-20, -30), f_arm=(-20, -40), mouth="shout"),
                         P(lean=2, crouch=3, f_leg=(40, -20), b_leg=(-20, -30), f_arm=(-10, -40))], 1)
    A["air"] = ([P(lean=-3, f_leg=(100, 0), b_leg=(-30, -60), f_arm=(-60, -20), b_arm=(80, -20), mouth="shout")], 1)
    # Wheelie-Dash und Same-Day-Super auf dem Rad
    A["wheelie"] = ([P(bike=16, f_leg=(0, 0), b_leg=(180, 0), b_arm=(60, -40), lean=6, mouth="shout"),
                     P(bike=18, f_leg=(90, 0), b_leg=(270, 0), b_arm=(60, -40), lean=6, mouth="shout"),
                     P(bike=16, f_leg=(180, 0), b_leg=(0, 0), b_arm=(60, -40), lean=6, mouth="shout"),
                     P(bike=18, f_leg=(270, 0), b_leg=(90, 0), b_arm=(60, -40), lean=6, mouth="shout")], 16)
    # Paket-Frisbee: ausholen über die Schulter, werfen, nachschwingen
    A["frisbee"] = ([P(lean=-2, f_arm=(-110, 40), b_arm=(40, -40), parcel="hand", f_leg=(14, -4), b_leg=(-14, -6)),
                     P(lean=3, f_arm=(90, 0), b_arm=(-30, -20), mouth="shout", f_leg=(20, -4), b_leg=(-16, -6)),
                     P(lean=2, f_arm=(70, 20), b_arm=(-20, -20), f_leg=(16, -4), b_leg=(-14, -6))], 1)
    # Unterschrift hier! Paket hoch, Daumen hoch
    A["sign"] = ([P(f_arm=(160, 10), b_arm=(100, -60), parcel="high", mouth="shout"),
                  P(f_arm=(165, 0), b_arm=(110, -70), parcel="high", mouth="grin", bob=-1)], 8)
    A["hurt"] = ([P(lean=-4, head_dx=-2, f_arm=(30, 60), b_arm=(-40, 30), eyes="closed", mouth="ouch"),
                  P(lean=-5, head_dx=-3, f_arm=(40, 70), b_arm=(-50, 30), eyes="closed", mouth="ouch")], 1)
    limp = P(f_arm=(160, 0), b_arm=(-160, 0), eyes="closed", mouth="ouch", f_leg=(10, 0), b_leg=(-10, 0))
    A["launched"] = ([lying(limp, 40, (82, 88)), lying(limp, 70, (94, 94))], 1)
    A["down"] = ([lying(limp, 90, (100, 90))], 1)
    A["getup"] = ([lying(P(f_arm=(100, 0), b_arm=(60, 0), eyes="closed"), 50, (86, 94)),
                   P(crouch=8, lean=4, f_arm=(40, 20), b_arm=(30, 20), f_leg=(50, -70), b_leg=(-20, -60))], 1)
    A["dodge"] = ([P(crouch=6, lean=-6, f_arm=(-20, -30), b_arm=(-40, -20), f_leg=(30, -50), b_leg=(-40, -30))], 1)
    A["grab"] = ([P(lean=3, f_arm=(80, 10), b_arm=(70, 20), f_leg=(14, -4), b_leg=(-14, -6))], 1)
    A["taunt"] = ([P(f_arm=(170, 0), b_arm=(-20, -40), mouth="shout"),
                   P(f_arm=(150, -30), b_arm=(-20, -40), mouth="shout", bob=-1)], 8)
    return A


def _prepare(pose):
    fx, fy = FEET
    if pose.get("parcel") == "hand":
        pose["parcel"] = (fx - 16, fy - 74)
    elif pose.get("parcel") == "high":
        pose["parcel"] = (fx + 8, fy - 96)


def main():
    kit.write_sheet("dex", build(), draw_dex, FRAME, FEET, MATERIALS, OUTLINE, JACKET, prepare=_prepare)


if __name__ == "__main__":
    sys.exit(main())
