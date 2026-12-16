"""Gemeinsame Bausteine für die prozeduralen Pixel-Art-Figuren
(tools/sprites/make_*.py).

Eine Figur wird aus Körperteilen nach einer Pose gezeichnet. Jedes Teil
bekommt ein Material mit drei Tönen (hell, mittel, dunkel); Licht kommt von
oben links, also werden obere Kanten heller und untere/rechte Kanten
dunkler. Teile mit back=True (hinterer Arm, hinteres Bein) sind eine Stufe
dunkler. Zum Schluss ein farbiger dunkler Umriss außen.
"""
import json
import math
import os

from PIL import Image, ImageDraw


def palette(materials, outline):
    cols = {outline}
    for ramp in materials.values():
        cols.update(ramp)
    return sorted(cols)


class Canvas:
    """Zeichnet Teile in eine Label-Karte (pro Pixel: Teil-Nummer)."""

    def __init__(self, materials, outline, size, flat=("dark",)):
        self.materials = materials
        self.outline = outline
        self.flat = set(flat)
        self.size = size
        self.labels = Image.new("I", (size, size), 0)
        self.parts = [None]  # Index -> (Material, dunkler?)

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
                ramp = self.materials[mat]
                if mat in self.flat:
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
            px[x, y] = self.outline + (255,)
        return out


def joint(p, length, angle_deg):
    """Punkt in length Pixeln Abstand; 0 Grad = nach unten, 90 = nach vorn
    (rechts), 180 = nach oben."""
    a = math.radians(angle_deg)
    return (p[0] + length * math.sin(a), p[1] + length * math.cos(a))


def lying(draw, pose, angle, feet_at, frame, feet):
    """Pose rendern, um die Füße drehen (Kopf nach hinten) und so in den
    Frame legen, dass die Füße bei feet_at liegen."""
    img = draw(pose)
    big = Image.new("RGBA", (frame * 2, frame * 2), (0, 0, 0, 0))
    off = (frame // 2, frame // 2)
    big.paste(img, off)
    fx, fy = feet[0] + off[0], feet[1] + off[1]
    rot = big.rotate(angle, resample=Image.NEAREST, center=(fx, fy))
    left, top = fx - feet_at[0], fy - feet_at[1]
    return rot.crop((left, top, left + frame, top + frame))


def write_sheet(name, anims, draw, frame, feet, materials, outline, swap, prepare=None, max_colors=24):
    """Alle Animationen zeichnen und als assets/sprites/<name>.png + .json
    ablegen (Format: siehe SpriteSheetData). anims: Name -> (Liste von
    Posen oder fertigen Bildern, Bilder pro Sekunde)."""
    root = os.path.join(os.path.dirname(__file__), "..", "..")
    frames = []
    table = []
    for anim, (lst, fps) in anims.items():
        start = len(frames)
        for item in lst:
            if isinstance(item, dict):
                if prepare:
                    prepare(item)
                frames.append(draw(item))
            else:
                frames.append(item)
        table.append((anim, start, len(lst), fps))
    cols = 10
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * frame, rows * frame), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, ((i % cols) * frame, (i // cols) * frame))
    used = {px[:3] for px in sheet.get_flattened_data() if px[3]}
    allowed = set(palette(materials, outline))
    assert used <= allowed, used - allowed
    assert len(allowed) <= max_colors, len(allowed)
    out_dir = os.path.join(root, "assets", "sprites")
    os.makedirs(out_dir, exist_ok=True)
    sheet.save(os.path.join(out_dir, "%s.png" % name))
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save("/tmp/%s_preview.png" % name)
    meta = {
        "frame_size": [frame, frame],
        "columns": cols,
        "origin": list(feet),
        "anims": {a: [start, count, fps] for a, start, count, fps in table},
        "swap_colors": ["%02x%02x%02x" % c for c in swap],
    }
    # Eine Animation pro Zeile, damit Änderungen im Diff lesbar bleiben.
    lines = ["{"]
    for key in ("frame_size", "columns", "origin", "swap_colors"):
        lines.append(' "%s": %s,' % (key, json.dumps(meta[key])))
    lines.append(' "anims": {')
    items = list(meta["anims"].items())
    for i, (a, v) in enumerate(items):
        lines.append('  "%s": %s%s' % (a, json.dumps(v), "," if i < len(items) - 1 else ""))
    lines += [" }", "}"]
    with open(os.path.join(out_dir, "%s.json" % name), "w") as fh:
        fh.write("\n".join(lines) + "\n")
    print("%s: Frames: %d, Farben: %d von %d" % (name, len(frames), len(used), len(allowed)))
    return sheet
