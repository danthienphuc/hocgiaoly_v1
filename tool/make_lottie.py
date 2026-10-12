#!/usr/bin/env python3
"""Sinh các file Lottie gốc (tự vẽ, không vướng bản quyền) cho app.

    python3 -I tool/make_lottie.py

Đầu ra: assets/animations/lottie/{dove,sparkle,heart,check,sunrise,star,bell,bloom,candle,leaf}.json
Mỗi file là hoạt cảnh lặp (khung 200×200, 30 fps), chỉ dùng hình khối cơ bản để nhẹ và chạy mượt trên máy cũ.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "animations" / "lottie"
FR = 30
EASE_I = {"x": 0.42, "y": 1}
EASE_O = {"x": 0.58, "y": 0}


def hexc(h: str, a: float = 1.0) -> list[float]:
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [a]


def static(v):
    return {"a": 0, "k": v}


def anim(frames: list[tuple[int, object]]):
    """frames: [(t, value), ...] — giá trị số hoặc mảng."""
    k = []
    for idx, (t, v) in enumerate(frames):
        s = v if isinstance(v, list) else [v]
        item = {"t": t, "s": s}
        if idx < len(frames) - 1:
            item["i"] = EASE_I
            item["o"] = EASE_O
        k.append(item)
    return {"a": 1, "k": k}


def tr(p=(0, 0), s=(100, 100), r=0, o=100, a=(0, 0)):
    def wrap(v):
        return v if isinstance(v, dict) else static(list(v) if isinstance(v, tuple) else v)
    return {"ty": "tr", "p": wrap(p), "a": wrap(a), "s": wrap(s), "r": wrap(r), "o": wrap(o),
            "sk": static(0), "sa": static(0), "nm": "Transform"}


def ellipse(w, h, p=(0, 0)):
    return {"ty": "el", "p": static(list(p)), "s": static([w, h]), "d": 1, "nm": "Ellipse"}


def rect(w, h, r=0, p=(0, 0)):
    return {"ty": "rc", "p": static(list(p)), "s": static([w, h]), "r": static(r), "d": 1, "nm": "Rect"}


def path(vertices, closed=True, ins=None, outs=None):
    n = len(vertices)
    return {"ty": "sh", "d": 1, "nm": "Path", "ks": static({
        "i": ins or [[0, 0]] * n, "o": outs or [[0, 0]] * n, "v": [list(v) for v in vertices], "c": closed})}


def fill(color, o=100):
    return {"ty": "fl", "c": static(color), "o": o if isinstance(o, dict) else static(o), "r": 1, "nm": "Fill"}


def stroke(color, w, o=100):
    return {"ty": "st", "c": static(color), "o": static(o), "w": static(w), "lc": 2, "lj": 2, "nm": "Stroke"}


def trim(end):
    return {"ty": "tm", "s": static(0), "e": end, "o": static(0), "m": 1, "nm": "Trim"}


def group(items, transform=None, name="Group"):
    return {"ty": "gr", "it": items + [transform or tr()], "nm": name}


def layer(name, shapes, op, p=(100, 100), s=None, r=None, o=None, ind=1, a=(0, 0)):
    ks = {
        "o": o or static(100),
        "r": r or static(0),
        "p": p if isinstance(p, dict) else static([p[0], p[1], 0]),
        "a": static([a[0], a[1], 0]),
        "s": s or static([100, 100, 100]),
    }
    return {"ddd": 0, "ind": ind, "ty": 4, "nm": name, "sr": 1, "ks": ks, "ao": 0,
            "shapes": shapes, "ip": 0, "op": op, "st": 0, "bm": 0}


def comp(name, layers, op):
    # Lottie vẽ lớp đầu danh sách ở trên cùng.
    for i, ly in enumerate(layers, 1):
        ly["ind"] = i
    return {"v": "5.7.4", "fr": FR, "ip": 0, "op": op, "w": 200, "h": 200, "nm": name, "ddd": 0,
            "assets": [], "layers": layers, "markers": []}


def star_points(n, r_out, r_in, rot=-math.pi / 2):
    pts = []
    for i in range(n * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + i * math.pi / n
        pts.append((round(r * math.cos(a), 2), round(r * math.sin(a), 2)))
    return pts


def scale3(v):
    return [v, v, 100]


# ───────────────────────── Các hoạt cảnh ─────────────────────────

def sparkle():
    op = 60
    layers = []
    spots = [((100, 96), 34, 0, "#FFD45A"), ((52, 58), 18, 12, "#FFE9A8"), ((150, 140), 22, 24, "#FFC94D")]
    for i, (p, size, delay, col) in enumerate(spots):
        shape = group([path(star_points(4, size, size * .28)), fill(hexc(col))])
        sc = anim([(delay, scale3(0)), (delay + 12, scale3(110)), (delay + 22, scale3(80)), (min(op, delay + 34), scale3(0))])
        rot = anim([(delay, 0), (min(op, delay + 34), 90)])
        layers.append(layer(f"sparkle{i}", [shape], op, p=p, s=sc, r=rot))
    return comp("sparkle", layers, op)


HEART = [(0, 30), (-38, -8), (-24, -40), (0, -24), (24, -40), (38, -8)]


def heart_path():
    v = [[0, 34], [-40, -6], [0, -22], [40, -6]]
    i = [[22, -14], [0, 22], [-14, -26], [0, -26]]
    o = [[-22, -14], [0, -26], [14, -26], [0, 22]]
    return path(v, True, i, o)


def heart():
    op = 45
    beat = anim([(0, scale3(100)), (6, scale3(118)), (12, scale3(100)), (18, scale3(114)), (26, scale3(100)), (op, scale3(100))])
    ring_s = anim([(0, scale3(60)), (op, scale3(170))])
    ring_o = anim([(0, 70), (op, 0)])
    return comp("heart", [
        layer("heart", [group([heart_path(), fill(hexc("#FF6B8B"))])], op, s=beat),
        layer("ring", [group([ellipse(90, 90), stroke(hexc("#FF9EB1"), 4)])], op, s=ring_s, o=ring_o),
    ], op)


def check():
    op = 50
    circle_s = anim([(0, scale3(0)), (12, scale3(112)), (18, scale3(100)), (op, scale3(100))])
    tick = group([path([(-24, 2), (-6, 20), (26, -16)], closed=False), stroke(hexc("#FFFFFF"), 12), trim(anim([(10, 0), (26, 100), (op, 100)]))])
    return comp("check", [
        layer("tick", [tick], op),
        layer("circle", [group([ellipse(120, 120), fill(hexc("#3BA776"))])], op, s=circle_s),
        layer("halo", [group([ellipse(120, 120), fill(hexc("#8BE28B", 1))])], op,
              s=anim([(8, scale3(90)), (op, scale3(150))]), o=anim([(8, 60), (op, 0)])),
    ], op)


def dove():
    op = 48
    body = group([ellipse(70, 34), fill(hexc("#FFFFFF"))], tr(p=(0, 6)))
    head = group([ellipse(24, 22), fill(hexc("#FFFFFF"))], tr(p=(34, -8)))
    beak = group([path([(44, -10), (54, -6), (44, -4)]), fill(hexc("#FFB347"))])
    eye = group([ellipse(4, 4), fill(hexc("#2B2440"))], tr(p=(37, -10)))
    tail = group([path([(-34, 4), (-58, -6), (-56, 14)]), fill(hexc("#EAF4FF"))])
    olive = group([path([(52, -4), (70, 6)], closed=False), stroke(hexc("#59B36B"), 3)])
    leaf1 = group([ellipse(10, 5), fill(hexc("#59B36B"))], tr(p=(62, 0), r=30))
    wing_shape = path([(0, 0), (-18, -46), (18, -40)], True, [[0, 0], [-6, 10], [-10, -8]], [[-6, -14], [10, -8], [0, 0]])
    flap = anim([(0, -15), (12, 35), (24, -15), (36, 35), (op, -15)])
    wing_far = layer("wing_far", [group([wing_shape, fill(hexc("#DCEBFA"))])], op, p=(96, 100), r=anim([(0, 15), (12, -25), (24, 15), (36, -25), (op, 15)]))
    wing_near = layer("wing_near", [group([wing_shape, fill(hexc("#F4F9FF")), stroke(hexc("#B9D6F2"), 2)])], op, p=(100, 100), r=flap)
    bodyl = layer("body", [eye, beak, head, olive, leaf1, body, tail], op, p=anim([(0, [100, 104, 0]), (24, [100, 94, 0]), (op, [100, 104, 0])]))
    wing_near["ks"]["p"] = anim([(0, [100, 100, 0]), (24, [100, 90, 0]), (op, [100, 100, 0])])
    wing_far["ks"]["p"] = anim([(0, [96, 100, 0]), (24, [96, 90, 0]), (op, [96, 100, 0])])
    return comp("dove", [wing_near, bodyl, wing_far], op)


def hill_points(r=96):
    """Ngọn đồi: mép trên lượn sóng, mép dưới bám theo vòng tròn bầu trời (bán kính r)."""
    top = [(-92, 28), (-50, 8), (0, 20), (50, 4), (92, 24)]
    a_right = math.atan2(top[-1][1], top[-1][0])
    a_left = math.atan2(top[0][1], top[0][0])
    arc = [(round(r * math.cos(a), 2), round(r * math.sin(a), 2))
           for a in [a_right + (a_left - a_right) * k / 12 for k in range(1, 12)]]
    return top + arc


def sunrise():
    op = 90
    rays = []
    for i in range(12):
        a = i * math.pi / 6
        rays.append(group([path([(math.cos(a) * 44, math.sin(a) * 44), (math.cos(a) * 62, math.sin(a) * 62)], closed=False),
                           stroke(hexc("#FFD45A"), 6)]))
    sun_p = anim([(0, [100, 150, 0]), (40, [100, 92, 0]), (op, [100, 92, 0])])
    return comp("sunrise", [
        layer("hill", [group([path(hill_points()), fill(hexc("#59B36B"))])], op, p=(100, 100)),
        layer("sun", [group([ellipse(70, 70), fill(hexc("#FFC94D"))])], op, p=sun_p),
        layer("rays", rays, op, p=sun_p, r=anim([(0, 0), (op, 60)]), o=anim([(20, 0), (45, 100), (op, 100)])),
        layer("sky", [group([ellipse(196, 196), fill(hexc("#CDEBFF"))])], op, p=(100, 100)),
    ], op)


def star():
    op = 60
    s = anim([(0, scale3(0)), (14, scale3(118)), (22, scale3(96)), (30, scale3(100)), (op, scale3(100))])
    r = anim([(0, -40), (22, 8), (30, 0), (op, 0)])
    glow_o = anim([(10, 0), (30, 60), (45, 20), (op, 50)])
    return comp("star", [
        layer("star", [group([path(star_points(5, 58, 26)), fill(hexc("#FFD45A")), stroke(hexc("#F2A93B"), 4)])], op, s=s, r=r),
        layer("glow", [group([ellipse(150, 150), fill(hexc("#FFE9A8"))])], op, o=glow_o),
    ], op)


def bell():
    op = 60
    swing = anim([(0, 0), (8, 22), (20, -18), (32, 12), (44, -6), (54, 0), (op, 0)])
    bell_v = [(-36, 30), (-28, -18), (0, -40), (28, -18), (36, 30)]
    bell_i = [[0, 0], [-2, 14], [-18, 0], [0, -16], [4, -10]]
    bell_o = [[4, -10], [0, -16], [18, 0], [2, 14], [0, 0]]
    shapes = [
        group([ellipse(14, 14), fill(hexc("#C98A1A"))], tr(p=(0, 40))),
        group([rect(84, 10, 5), fill(hexc("#D9A12A"))], tr(p=(0, 30))),
        group([path(bell_v, True, bell_i, bell_o), fill(hexc("#F2C14E"))]),
        group([ellipse(12, 12), fill(hexc("#C98A1A"))], tr(p=(0, -46))),
    ]
    return comp("bell", [layer("bell", shapes, op, p=(100, 60), a=(0, -46), r=swing)], op)


def bloom():
    op = 60
    layers = []
    colors = ["#FF9EC4", "#FFB3D1", "#FF8FB8", "#FFC2DA", "#FF9EC4"]
    for i in range(5):
        delay = i * 4
        petal = group([ellipse(36, 60), fill(hexc(colors[i]))], tr(p=(0, -30)))
        layers.append(layer(f"petal{i}", [petal], op, r=static(i * 72),
                            s=anim([(delay, scale3(0)), (delay + 14, scale3(108)), (delay + 20, scale3(100)), (op, scale3(100))])))
    center = layer("center", [group([ellipse(34, 34), fill(hexc("#FFC94D"))])], op,
                   s=anim([(16, scale3(0)), (28, scale3(115)), (34, scale3(100)), (op, scale3(100))]))
    stem = layer("stem", [group([rect(8, 70, 4), fill(hexc("#59B36B"))], tr(p=(0, 60)))], op)
    return comp("bloom", [center] + layers + [stem], op)


def candle():
    op = 40
    flame_v = [(0, 0), (-12, -22), (0, -52), (12, -22)]
    flame_i = [[8, 2], [0, 14], [-4, -14], [10, -12]]
    flame_o = [[-8, 2], [-2, -14], [4, -14], [0, 14]]
    flick = anim([(0, [100, 100, 100]), (10, [92, 110, 100]), (20, [104, 94, 100]), (30, [96, 106, 100]), (op, [100, 100, 100])])
    return comp("candle", [
        layer("flame_core", [group([path(flame_v, True, flame_i, flame_o), fill(hexc("#FFF6C8"))], tr(s=(55, 60)))], op, p=(100, 74), s=flick),
        layer("flame", [group([path(flame_v, True, flame_i, flame_o), fill(hexc("#FFA62B"))])], op, p=(100, 74), s=flick),
        layer("glow", [group([ellipse(110, 110), fill(hexc("#FFE08A"))])], op, p=(100, 50),
              o=anim([(0, 35), (20, 55), (op, 35)])),
        layer("wick", [group([rect(3, 10, 1), fill(hexc("#3B2A20"))])], op, p=(100, 78)),
        layer("wax", [group([rect(48, 96, 8), fill(hexc("#F4ECDC"))])], op, p=(100, 130)),
    ], op)


def leaf():
    op = 72
    leaf_v = [(0, 40), (-26, 0), (0, -44), (26, 0)]
    leaf_i = [[10, 4], [0, 26], [-20, 0], [0, -26]]
    leaf_o = [[-10, 4], [0, -26], [20, 0], [0, 26]]
    sway = anim([(0, -12), (36, 12), (op, -12)])
    pos = anim([(0, [100, 104, 0]), (36, [100, 96, 0]), (op, [100, 104, 0])])
    return comp("leaf", [
        layer("vein", [group([path([(0, 38), (0, -40)], closed=False), stroke(hexc("#D8F3DC"), 3)])], op, p=pos, r=sway, a=(0, 40)),
        layer("leaf", [group([path(leaf_v, True, leaf_i, leaf_o), fill(hexc("#59B36B"))])], op, p=pos, r=sway, a=(0, 40)),
    ], op)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    makers = {"sparkle": sparkle, "heart": heart, "check": check, "dove": dove, "sunrise": sunrise,
              "star": star, "bell": bell, "bloom": bloom, "candle": candle, "leaf": leaf}
    for name, fn in makers.items():
        data = fn()
        (OUT / f"{name}.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
        print(f"  {name}.json  ({len(data['layers'])} lớp, {data['op'] / FR:.1f}s)")


if __name__ == "__main__":
    main()
