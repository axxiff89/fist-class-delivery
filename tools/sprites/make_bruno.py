#!/usr/bin/env python3
"""Erzeugt das Pixel-Art-Sprite-Sheet von Bruno, dem Zirkusgorilla.

    python3 tools/sprites/make_bruno.py

Schreibt assets/sprites/bruno.png und bruno.json (Format wie bei Oma Hilde,
siehe make_hilde.py und pixel_kit.py) sowie /tmp/bruno_preview.png.
Die Strickjacke nutzt die drei JACKET-Töne, die der Shader für Kostüme
austauscht.

Bruno ist groß (Körper 96 px), deshalb 128er-Bilder. Gorilla-Haltung:
vorgebeugt, kurze Beine, lange Arme, kleiner Kopf vorne, Zirkus-Fes und
Fliege.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_kit as kit  # noqa: E402
from pixel_kit import joint  # noqa: E402

FRAME = 128
FEET = (64, 124)

OUTLINE = (0x26, 0x1C, 0x2A)
MATERIALS = {
    "fur": ((0x7A, 0x6C, 0x70), (0x58, 0x4C, 0x52), (0x3C, 0x32, 0x3A)),
    "skin": ((0xB8, 0xA4, 0x9C), (0x94, 0x7E, 0x78), (0x6C, 0x5A, 0x58)),
    "jacket": ((0xEC, 0xCA, 0x6E), (0xCC, 0xA0, 0x48), (0x96, 0x6C, 0x2E)),
    "fez": ((0xE2, 0x52, 0x44), (0xB8, 0x34, 0x2C), (0x7E, 0x20, 0x20)),
    "gold": ((0xF2, 0xD0, 0x5A),) * 3,
    "white": ((0xF6, 0xF2, 0xE6),) * 3,
    "dark": (OUTLINE, OUTLINE, OUTLINE),
}
FLAT = {"dark", "gold", "white"}
JACKET = MATERIALS["jacket"]


def Canvas():
    return kit.Canvas(MATERIALS, OUTLINE, FRAME, flat=FLAT)


def P(**kw):
    pose = dict(
        bob=0, lean=6, head_dx=0, head_dy=0,
        f_arm=(14, 12), b_arm=(4, 10),        # Schulter, Ellbogen (Grad)
        f_leg=(10, -8), b_leg=(-8, -4),       # Hüfte, Knie
        crouch=0, mouth="closed", eyes="open", fez_tilt=0,
        f_fist=False, b_fist=False, head_last=None,
    )
    pose.update(kw)
    if pose["head_last"] is None:
        pose["head_last"] = max(pose["f_arm"][0], pose["b_arm"][0]) >= 130
    return pose


def draw_bruno(pose):
    c = Canvas()
    fx, fy = FEET
    bob = pose["bob"] + pose["crouch"]
    hip = (fx - 4, fy - 28 + bob)
    lean = pose["lean"]
    sh = (hip[0] + lean, hip[1] - 38 + pose["crouch"] // 2)   # Schultermitte
    sh_f = (sh[0] + 10, sh[1] + 4)
    sh_b = (sh[0] - 8, sh[1] + 2)

    def leg(side, spec, back):
        hp = (hip[0] + side * 7, hip[1] + 1)
        knee = joint(hp, 11, spec[0] + 10)       # O-Beine: Knie leicht nach vorn
        foot = joint(knee, 13 - pose["crouch"] // 2, spec[0] + spec[1])
        c.limb("fur", [hp, knee], 12, back)
        c.limb("fur", [knee, foot], 10, back)
        c.shape("skin", lambda d: d.ellipse([foot[0] - 6, foot[1] - 4, foot[0] + 9, foot[1] + 2], fill=1), back)

    def arm(shp, spec, back, fist):
        el = joint(shp, 21, spec[0])
        hand = joint(el, 20, spec[0] + spec[1])
        c.limb("jacket", [shp, el], 13, back)               # Ärmel bis zum Ellbogen
        c.shape("jacket", lambda d: d.ellipse([el[0] - 7, el[1] - 7, el[0] + 7, el[1] + 7], fill=1), back)
        c.limb("fur", [el, hand], 11, back)
        r = 8 if fist else 7
        c.shape("skin", lambda d: d.ellipse([hand[0] - r, hand[1] - r + 1, hand[0] + r, hand[1] + r], fill=1), back)
        if fist:
            for k in range(3):
                kx, ky = joint(hand, 5, spec[0] + spec[1] + (k - 1) * 30)
                c.shape("dark", lambda d, kx=kx, ky=ky: d.point((kx, ky), fill=1))
        else:
            c.shape("dark", lambda d: d.line([joint(hand, 3, spec[0] + spec[1] + 90), joint(hand, 6, spec[0] + spec[1] + 60)], fill=1))
        return hand

    leg(-1, pose["b_leg"], True)
    arm(sh_b, pose["b_arm"], True, pose["b_fist"])

    # Rumpf: runder Buckel oben, Bauch nach vorn
    c.shape("jacket", lambda d: d.ellipse([sh[0] - 19, sh[1] - 10, sh[0] + 17, sh[1] + 22], fill=1))
    torso = [
        (hip[0] - 14, hip[1] + 2), (hip[0] + 13, hip[1] + 2),
        (hip[0] + 18 + lean // 3, hip[1] - 14), (sh[0] + 15, sh[1] + 6),
        (sh[0] - 17, sh[1] + 8), (hip[0] - 18 + lean // 4, hip[1] - 16),
    ]
    c.shape("jacket", lambda d: d.polygon(torso, fill=1))
    leg(1, pose["f_leg"], False)
    # Strickjacke vorne offen: helle Brust im V
    chest = [(sh[0] + 2, sh[1] - 2), (sh[0] + 15, sh[1] + 2), (hip[0] + 17 + lean // 3, hip[1] - 12),
             (hip[0] + 8, hip[1])]
    c.shape("skin", lambda d: d.polygon(chest, fill=1))
    for i in range(3):
        t = (i + 1) / 4
        bx = round(sh[0] + 2 + (hip[0] + 8 - sh[0] - 2) * t) - 1
        by = round(sh[1] - 2 + (hip[1] - sh[1] + 2) * t)
        c.shape("gold", lambda d, bx=bx, by=by: d.rectangle([bx - 1, by, bx, by + 1], fill=1))
    # Strickbund unten
    c.shape("jacket", lambda d: d.line([(hip[0] - 14, hip[1] + 1), (hip[0] + 9, hip[1] + 1)], fill=1, width=4))
    # Fliege oben auf der Brust
    bx, by = sh[0] + 9, sh[1] + 2
    c.shape("fez", lambda d: d.polygon([(bx - 6, by - 4), (bx, by), (bx - 6, by + 4)], fill=1))
    c.shape("fez", lambda d: d.polygon([(bx + 6, by - 4), (bx, by), (bx + 6, by + 4)], fill=1))
    c.shape("dark", lambda d: d.rectangle([bx - 1, by - 1, bx, by], fill=1))

    def head():
        # Kopf: vorne vor den Schultern, Stirnwulst, Schnauze
        hx = sh[0] + 13 + pose["head_dx"]
        hy = sh[1] - 8 + pose["head_dy"]
        c.shape("fur", lambda d: d.ellipse([hx - 12, hy - 12, hx + 10, hy + 10], fill=1))
        c.shape("fur", lambda d: d.ellipse([hx - 9, hy - 16, hx + 3, hy - 6], fill=1))      # Scheitelkamm
        c.shape("skin", lambda d: d.ellipse([hx - 3, hy - 6, hx + 10, hy + 3], fill=1))      # Gesicht
        c.shape("skin", lambda d: d.ellipse([hx, hy - 1, hx + 14, hy + 11], fill=1))         # Schnauze
        c.shape("fur", lambda d: d.rounded_rectangle([hx - 3, hy - 8, hx + 11, hy - 4], 2, fill=1))   # Stirnwulst
        ex, ey = hx + 6, hy - 3
        if pose["eyes"] == "open":
            c.shape("white", lambda d: d.rectangle([ex, ey, ex + 2, ey + 1], fill=1))
            c.shape("dark", lambda d: d.rectangle([ex + 1, ey, ex + 2, ey + 1], fill=1))
        else:
            c.shape("dark", lambda d: d.line([(ex - 1, ey + 1), (ex + 3, ey + 1)], fill=1))
        c.shape("dark", lambda d: d.rectangle([hx + 11, hy + 2, hx + 12, hy + 3], fill=1))   # Nasenloch
        m = pose["mouth"]
        my = hy + 8
        if m == "closed":
            c.shape("dark", lambda d: d.line([(hx + 6, my), (hx + 12, my)], fill=1))
        elif m == "grin":
            c.shape("dark", lambda d: d.line([(hx + 5, my - 1), (hx + 13, my)], fill=1))
            c.shape("white", lambda d: d.line([(hx + 7, my), (hx + 11, my)], fill=1))
        elif m == "roar":
            c.shape("dark", lambda d: d.ellipse([hx + 5, my - 3, hx + 13, my + 4], fill=1))
            c.shape("white", lambda d: d.line([(hx + 7, my - 3), (hx + 11, my - 3)], fill=1))
        elif m == "sing":
            c.shape("dark", lambda d: d.ellipse([hx + 6, my - 3, hx + 12, my + 5], fill=1))
        else:  # ouch
            c.shape("dark", lambda d: d.line([(hx + 5, my + 1), (hx + 9, my - 1), (hx + 13, my + 1)], fill=1))
        # Fes, leicht schräg, mit goldener Quaste
        t = pose["fez_tilt"]
        top = hy - 14
        fez = [(hx - 7, top + 3), (hx + 5, top + 2 - t), (hx + 4, top - 8 - t), (hx - 5, top - 7)]
        c.shape("fez", lambda d: d.polygon(fez, fill=1))
        c.shape("gold", lambda d: d.line([(hx - 1, top - 8), (hx - 8, top - 5), (hx - 9, top)], fill=1, width=1))
        c.shape("gold", lambda d: d.rectangle([hx - 10, top, hx - 8, top + 2], fill=1))

    if not pose["head_last"]:
        head()
    arm(sh_f, pose["f_arm"], False, pose["f_fist"])
    if pose["head_last"]:
        head()  # Arme hoch: Kopf bleibt vor den Fäusten sichtbar
    return c.render()


def lying(pose, angle, feet_at):
    return kit.lying(draw_bruno, pose, angle, feet_at, FRAME, FEET)


def build():
    A = {}
    A["idle"] = ([P(bob=b, f_arm=(14 + s, 12), b_arm=(4 + s, 10), head_dy=b)
                  for b, s in [(0, 0), (0, 1), (1, 2), (1, 2), (0, 1), (0, 0)]], 5)
    walk = []
    for i in range(8):
        t = i / 8 * 2 * math.pi
        swing = math.sin(t) * 18
        lift_f = -max(0.0, math.cos(t)) * 26
        lift_b = -max(0.0, -math.cos(t)) * 26
        walk.append(P(bob=-int(abs(math.sin(t)) * 2), f_leg=(10 + swing, lift_f - 8), b_leg=(-8 - swing, lift_b - 4),
                      f_arm=(18 - swing * 0.8, 14), b_arm=(6 + swing * 0.8, 12), lean=7))
    A["walk"] = (walk, 9)
    A["jump"] = ([P(f_leg=(40, -70), b_leg=(10, -60), f_arm=(150, 20), b_arm=(140, 20), mouth="roar", lean=4),
                  P(f_leg=(20, -40), b_leg=(-10, -30), f_arm=(80, 30), b_arm=(60, 30), lean=5)], 1)
    A["land"] = ([P(crouch=6, f_leg=(30, -50), b_leg=(-20, -40), f_arm=(30, 20), b_arm=(20, 20), lean=8)], 1)
    # Prankenhieb: ausholen, Treffer, Nachschwung
    A["attack"] = ([P(lean=3, f_arm=(-50, 40), b_arm=(20, 20), f_fist=True, f_leg=(16, -8), b_leg=(-14, -6)),
                    P(lean=10, f_arm=(92, 0), b_arm=(-20, 20), f_fist=True, mouth="roar", f_leg=(26, -8), b_leg=(-18, -6)),
                    P(lean=8, f_arm=(70, 20), b_arm=(-10, 20), f_fist=True, f_leg=(20, -8), b_leg=(-16, -6))], 1)
    A["attack_up"] = ([P(crouch=6, f_arm=(20, 20), f_fist=True, f_leg=(20, -30), b_leg=(-14, -30)),
                       P(lean=4, f_arm=(165, 0), b_arm=(-30, 20), f_fist=True, mouth="roar", head_dy=-2),
                       P(lean=5, f_arm=(140, 20), f_fist=True)], 1)
    A["attack_down"] = ([P(lean=2, f_arm=(170, 10), b_arm=(160, 10), f_fist=True, b_fist=True, mouth="roar"),
                         P(crouch=8, lean=12, f_arm=(60, 10), b_arm=(50, 10), f_fist=True, b_fist=True, mouth="roar",
                           f_leg=(30, -40), b_leg=(-20, -30)),
                         P(crouch=6, lean=11, f_arm=(40, 10), b_arm=(35, 10), f_fist=True, b_fist=True,
                           f_leg=(30, -40), b_leg=(-20, -30))], 1)
    # Bauchklatscher in der Luft: Arme und Beine weit
    A["air"] = ([lying(P(f_arm=(150, 0), b_arm=(120, 0), f_leg=(-30, 0), b_leg=(-50, 0), mouth="roar", lean=4), -90, (14, 84))], 1)
    # Stampfer (Spezial): beide Fäuste hoch, dann auf den Boden
    A["stomp"] = ([P(lean=2, f_arm=(170, 0), b_arm=(165, 0), f_fist=True, b_fist=True, mouth="roar", head_dy=-2),
                   P(crouch=10, lean=12, f_arm=(30, 0), b_arm=(25, 0), f_fist=True, b_fist=True, mouth="roar",
                     f_leg=(40, -50), b_leg=(-30, -40)),
                   P(crouch=8, lean=10, f_arm=(25, 10), b_arm=(20, 10), f_fist=True, b_fist=True,
                     f_leg=(40, -50), b_leg=(-30, -40))], 1)
    # Zirkus-Katapult: in die Hocke, dann mit beiden Armen nach oben
    A["catapult"] = ([P(crouch=10, lean=10, f_arm=(40, 60), b_arm=(30, 60), f_leg=(40, -60), b_leg=(-20, -50)),
                      P(lean=2, f_arm=(175, 0), b_arm=(170, 0), mouth="roar", head_dy=-3),
                      P(lean=3, f_arm=(150, 10), b_arm=(140, 10), mouth="grin")], 1)
    # Super: Opern-Arie, Arme weit, Mund auf
    A["aria"] = ([P(lean=0, f_arm=(120, 20), b_arm=(-120, -20), mouth="sing", eyes="closed", head_dy=-2),
                  P(lean=0, f_arm=(130, 10), b_arm=(-130, -10), mouth="sing", eyes="closed", head_dy=-3, bob=-1)], 6)
    A["hurt"] = ([P(lean=-2, head_dx=-3, f_arm=(40, 60), b_arm=(-30, 40), eyes="closed", mouth="ouch"),
                  P(lean=-4, head_dx=-4, f_arm=(50, 70), b_arm=(-40, 40), eyes="closed", mouth="ouch")], 1)
    limp = P(f_arm=(165, 0), b_arm=(-165, 0), eyes="closed", mouth="ouch", f_leg=(10, 0), b_leg=(-10, 0), lean=2)
    A["launched"] = ([lying(limp, 40, (92, 98)), lying(limp, 70, (104, 100))], 1)
    A["down"] = ([lying(limp, 90, (112, 100))], 1)
    A["getup"] = ([lying(P(f_arm=(100, 0), b_arm=(60, 0), eyes="closed"), 50, (98, 104)),
                   P(crouch=10, lean=12, f_arm=(20, 0), b_arm=(10, 0), f_leg=(50, -70), b_leg=(-20, -60))], 1)
    A["dodge"] = ([P(crouch=8, lean=-2, f_arm=(-20, 40), b_arm=(-40, 30), f_leg=(30, -50), b_leg=(-40, -30))], 1)
    A["grab"] = ([P(lean=10, f_arm=(80, 30), b_arm=(70, 40), f_leg=(16, -8), b_leg=(-14, -6), mouth="grin")], 1)
    # Bärenumarmung (Griff-Schlag) und Riesenschwung (Wurf)
    A["hug"] = ([P(lean=10, f_arm=(80, 70), b_arm=(70, 70), mouth="grin", eyes="closed"),
                 P(lean=11, f_arm=(85, 90), b_arm=(75, 90), mouth="grin", eyes="closed", bob=-1),
                 P(lean=10, f_arm=(80, 70), b_arm=(70, 70), mouth="grin")], 1)
    A["swing"] = ([P(lean=-2, f_arm=(-90, 10), b_arm=(-80, 10), mouth="roar", f_leg=(20, -10), b_leg=(-20, -10)),
                   P(lean=8, f_arm=(100, 0), b_arm=(95, 0), mouth="roar", f_leg=(30, -10), b_leg=(-10, -10)),
                   P(lean=6, f_arm=(80, 20), b_arm=(70, 20), mouth="grin")], 1)
    A["taunt"] = ([P(lean=2, f_arm=(160, 30), b_arm=(150, 30), f_fist=True, b_fist=True, mouth="roar", head_dy=-2),
                   P(lean=2, f_arm=(120, 80), b_arm=(110, 80), f_fist=True, b_fist=True, mouth="roar", head_dy=-1, bob=-1)], 8)
    return A


def main():
    kit.write_sheet("bruno", build(), draw_bruno, FRAME, FEET, MATERIALS, OUTLINE, JACKET)


if __name__ == "__main__":
    sys.exit(main())
