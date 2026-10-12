#!/usr/bin/env python3
"""Sinh các file Rive (.riv) gốc (tự vẽ bằng code, không vướng bản quyền) cho app.

    python3 -I tool/make_rive.py

Đầu ra: assets/animations/rive/{angel,dove,candle,sparkle,bloom}.riv
Mỗi file: 1 artboard vuông 200×200 nền trong suốt, hoạt cảnh lặp 60 fps (hoạt cảnh đầu tiên luôn là
vòng lặp chính) và state machine "State Machine 1" (entry → hoạt cảnh chính; riêng bloom: nở → đung đưa).

Chỉ dùng các kiểu đối tượng lõi lâu đời của định dạng Rive 7 (Backboard, Artboard, Node, Shape, Ellipse,
Rectangle, PointsPath + đỉnh, Fill/Stroke, SolidColor, Linear/RadialGradient, LinearAnimation, KeyFrame,
CubicEaseInterpolator, StateMachine) nên chạy được cả trên gói Flutter `rive` 0.13.x lẫn runtime C++/wasm mới.
Người thiết kế có thể thay bằng file làm trong Rive editor, miễn giữ đúng tên file và tên state machine.

Định dạng nhị phân .riv: "RIVE" + varuint(major=7) + varuint(minor) + varuint(fileId) + bảng mục lục thuộc
tính (khoá varuint kết thúc bằng 0, rồi kiểu trường 2 bit/khoá, 4 khoá mỗi uint32) + chuỗi đối tượng:
varuint(typeKey), các cặp varuint(propertyKey)+giá trị, kết thúc bằng 0.
Giá trị: uint/id = varuint (LEB128), double = float32 LE, color = uint32 ARGB LE, string = varuint độ dài + UTF-8,
bool = 1 byte.
"""
from __future__ import annotations

import math
import struct
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "animations" / "rive"
SIZE = 200
FPS = 60
MAJOR, MINOR = 7, 0          # rive 0.13.x (Dart) chỉ kiểm tra major == 7.
STATE_MACHINE = "State Machine 1"

# ───────────────────────── Khoá định nghĩa lõi Rive ─────────────────────────
# Lấy từ mã sinh tự động chính thức và đối chiếu khớp nhau từng khoá dùng ở đây:
#   - rive-app/rive-runtime (nhánh main, 10/2026): include/rive/generated/**/*_base.hpp + core_registry.hpp
#   - rive-app/rive-flutter 0.13.20 (commit e922617, bản cuối trước rive_native): lib/src/generated/**
# Kiểu trường: U = uint/id (varuint), S = string, D = double (float32), C = color (uint32), B = bool (1 byte).
U, S, D, C, B = "uint", "string", "double", "color", "bool"
TOC_FIELD = {U: 0, B: 0, S: 1, D: 2, C: 3}   # mã kiểu trong mục lục (bool ghi như uint)

T_ARTBOARD = 1
T_NODE = 2
T_SHAPE = 3
T_ELLIPSE = 4
T_STRAIGHT_VERTEX = 5
T_CUBIC_DETACHED_VERTEX = 6
T_RECTANGLE = 7
T_POINTS_PATH = 16
T_RADIAL_GRADIENT = 17
T_SOLID_COLOR = 18
T_GRADIENT_STOP = 19
T_FILL = 20
T_LINEAR_GRADIENT = 22
T_BACKBOARD = 23
T_STROKE = 24
T_KEYED_OBJECT = 25
T_KEYED_PROPERTY = 26
T_CUBIC_EASE_INTERPOLATOR = 28
T_KEYFRAME_DOUBLE = 30
T_LINEAR_ANIMATION = 31
T_KEYFRAME_COLOR = 37
T_STATE_MACHINE = 53
T_STATE_MACHINE_LAYER = 57
T_ANIMATION_STATE = 61
T_ANY_STATE = 62
T_ENTRY_STATE = 63
T_EXIT_STATE = 64
T_STATE_TRANSITION = 65

PROPS = {
    # Component
    "name": (4, S), "parentId": (5, U),
    # LayoutComponent / Artboard
    "width": (7, D), "height": (8, D), "originX": (11, D), "originY": (12, D), "clip": (196, B),
    # Node / TransformComponent / WorldTransformComponent
    "x": (13, D), "y": (14, D), "rotation": (15, D), "scaleX": (16, D), "scaleY": (17, D), "opacity": (18, D),
    # ParametricPath (Ellipse, Rectangle), Rectangle
    "pathWidth": (20, D), "pathHeight": (21, D), "cornerRadiusTL": (31, D),
    # PointsPath, Vertex, CubicDetachedVertex
    "isClosed": (32, B), "vx": (24, D), "vy": (25, D),
    "inRotation": (84, D), "inDistance": (85, D), "outRotation": (86, D), "outDistance": (87, D),
    # Fill, Stroke, SolidColor
    "fillRule": (40, U), "thickness": (47, D), "cap": (48, U), "join": (49, U), "colorValue": (37, C),
    # LinearGradient / RadialGradient, GradientStop
    "startX": (42, D), "startY": (33, D), "endX": (34, D), "endY": (35, D),
    "stopColor": (38, C), "stopPosition": (39, D),
    # CubicInterpolator
    "x1": (63, D), "y1": (64, D), "x2": (65, D), "y2": (66, D),
    # Animation / LinearAnimation (StateMachine cũng dùng animName)
    "animName": (55, S), "fps": (56, U), "duration": (57, U), "loopValue": (59, U),
    # KeyedObject, KeyedProperty, KeyFrame / InterpolatingKeyFrame / KeyFrameDouble / KeyFrameColor
    "objectId": (51, U), "propertyKey": (53, U), "frame": (67, U), "interpolationType": (68, U),
    "interpolatorId": (69, U), "valueDouble": (70, D), "valueColor": (88, C),
    # StateMachineComponent, AnimationState, StateTransition
    "layerName": (138, S), "animationId": (149, U), "stateToId": (151, U),
    "transitionFlags": (152, U), "transitionDuration": (158, U), "exitTime": (160, U),
}

ONE_SHOT, LOOP, PING_PONG = 0, 1, 2              # LinearAnimation.loopValue
HOLD, LINEAR, CUBIC = 0, 1, 2                    # InterpolatingKeyFrame.interpolationType
CAP_BUTT, CAP_ROUND = 0, 1
JOIN_ROUND = 1
EXIT_TIME, EXIT_TIME_PERCENT = 1 << 2, 1 << 3    # StateTransitionFlags

# Đường cong thời gian (CubicEaseInterpolator x1, y1, x2, y2).
EASE = (0.42, 0.0, 0.58, 1.0)        # vào-ra mềm (mặc định của Rive)
EASE_OUT = (0.0, 0.0, 0.58, 1.0)
EASE_IN = (0.42, 0.0, 1.0, 1.0)


# ───────────────────────── Ghi nhị phân ─────────────────────────

def varuint(n: int) -> bytes:
    out = bytearray()
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def encode(kind: str, value) -> bytes:
    if kind == U:
        return varuint(int(value))
    if kind == D:
        return struct.pack("<f", float(value))
    if kind == C:
        return struct.pack("<I", value)
    if kind == S:
        raw = value.encode("utf-8")
        return varuint(len(raw)) + raw
    if kind == B:
        return bytes([1 if value else 0])
    raise ValueError(kind)


def argb(c) -> int:
    """'#RRGGBB' hoặc ('#RRGGBB', alpha 0..1) → uint32 ARGB."""
    h, a = c if isinstance(c, tuple) else (c, 1.0)
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return (round(a * 255) << 24) | (r << 16) | (g << 8) | b


# ───────────────────────── Dựng cảnh ─────────────────────────

def _xf(x=0.0, y=0.0, r=0.0, s=1.0, o=1.0):
    """Biến đổi của Node/Shape/Path (r theo độ, s là số hoặc (sx, sy))."""
    sx, sy = s if isinstance(s, tuple) else (s, s)
    props = []
    if x:
        props.append(("x", x))
    if y:
        props.append(("y", y))
    if r:
        props.append(("rotation", math.radians(r)))
    if sx != 1:
        props.append(("scaleX", sx))
    if sy != 1:
        props.append(("scaleY", sy))
    if o != 1:
        props.append(("opacity", o))
    return props


class Pen:
    """Bút vẽ kiểu SVG (M/L/C/Q/Z) → danh sách đỉnh [x, y, điểm điều khiển vào, điểm điều khiển ra]."""

    def __init__(self, x, y):
        self.v = [[x, y, None, None]]
        self.closed = False

    def line(self, x, y):
        self.v.append([x, y, None, None])
        return self

    def curve(self, c1, c2, p):
        self.v[-1][3] = c1
        self.v.append([p[0], p[1], c2, None])
        return self

    def quad(self, c, p):
        x0, y0 = self.v[-1][:2]
        c1 = (x0 + 2 / 3 * (c[0] - x0), y0 + 2 / 3 * (c[1] - y0))
        c2 = (p[0] + 2 / 3 * (c[0] - p[0]), p[1] + 2 / 3 * (c[1] - p[1]))
        return self.curve(c1, c2, p)

    def close(self):
        first, last = self.v[0], self.v[-1]
        if len(self.v) > 1 and abs(first[0] - last[0]) < 1e-6 and abs(first[1] - last[1]) < 1e-6:
            first[2] = last[2]
            self.v.pop()
        self.closed = True
        return self


def smooth(points, closed=True, k=1.0, sharp=()):
    """Đường cong mượt (Catmull-Rom → Bézier) đi qua các điểm; chỉ số trong `sharp` là góc nhọn."""
    n = len(points)
    v = []
    for i, (x, y) in enumerate(points):
        if i in sharp or (not closed and i in (0, n - 1)):
            v.append([x, y, None, None])
            continue
        px, py = points[(i - 1) % n]
        nx, ny = points[(i + 1) % n]
        tx, ty = (nx - px) / 6 * k, (ny - py) / 6 * k
        v.append([x, y, (x - tx, y - ty), (x + tx, y + ty)])
    pen = Pen(0, 0)
    pen.v, pen.closed = v, closed
    return pen


def arc_pen(cx, cy, r, a0, a1, segments=None):
    """Cung tròn (góc theo độ, chiều kim đồng hồ khi a1 > a0) dạng Bézier."""
    segments = segments or max(1, math.ceil(abs(a1 - a0) / 90))
    step = math.radians(a1 - a0) / segments
    k = 4 / 3 * math.tan(step / 4) * r
    a = math.radians(a0)
    pen = Pen(cx + r * math.cos(a), cy + r * math.sin(a))
    for _ in range(segments):
        b = a + step
        p0 = (cx + r * math.cos(a), cy + r * math.sin(a))
        p1 = (cx + r * math.cos(b), cy + r * math.sin(b))
        c1 = (p0[0] - k * math.sin(a), p0[1] + k * math.cos(a))
        c2 = (p1[0] + k * math.sin(b), p1[1] - k * math.cos(b))
        pen.curve(c1, c2, p1)
        a = b
    return pen


def star4(r, pinch=0.16, rot=0.0):
    """Ngôi sao lấp lánh 4 cánh (cạnh cong lõm vào tâm)."""
    tips = [(r * math.cos(math.radians(rot + 90 * i - 90)), r * math.sin(math.radians(rot + 90 * i - 90)))
            for i in range(4)]
    pen = Pen(*tips[0])
    for i in range(4):
        a, b = tips[i], tips[(i + 1) % 4]
        pen.curve((a[0] * pinch, a[1] * pinch), (b[0] * pinch, b[1] * pinch), b)
    return pen.close()


class Anim:
    def __init__(self, name, frames, loop=LOOP):
        self.name, self.frames, self.loop = name, frames, loop
        self.keys: dict[int, dict[str, list]] = {}

    def key(self, obj, prop, keys, ease=EASE):
        """keys: [(khung, giá trị), ...] hoặc (khung, giá trị, ease); góc quay tính bằng độ."""
        rows = []
        for k in keys:
            f, val, e = (k[0], k[1], k[2]) if len(k) == 3 else (k[0], k[1], ease)
            if prop == "rotation":
                val = math.radians(val)
            elif PROPS[prop][1] == C:
                val = argb(val)
            rows.append((int(f), val, e))
        rows.sort(key=lambda r: r[0])
        self.keys.setdefault(obj, {})[prop] = rows
        return self


class Scene:
    def __init__(self, name):
        self.name = name
        self.objs: list[tuple[int, list]] = []    # thành phần artboard; chỉ số = vị trí + 1 (artboard = 0)
        self.anims: list[Anim] = []
        self.chain: list[str] = []                 # state machine: entry → chain[0] → chain[1] ...
        self.eases: list[tuple] = []

    # -- thành phần --
    def _add(self, typ, parent, props, name=None):
        head = [("name", name)] if name else []
        self.objs.append((typ, head + [("parentId", parent)] + props))
        return len(self.objs)

    def node(self, parent, name, **xf):
        return self._add(T_NODE, parent, _xf(**xf), name)

    def shape(self, parent, name, **xf):
        return self._add(T_SHAPE, parent, _xf(**xf), name)

    def ellipse(self, shape, w, h, x=0.0, y=0.0, r=0.0):
        return self._add(T_ELLIPSE, shape, _xf(x, y, r) + [("pathWidth", w), ("pathHeight", h)])

    def rect(self, shape, w, h, r=0.0, x=0.0, y=0.0):
        props = _xf(x, y) + [("pathWidth", w), ("pathHeight", h)]
        if r:
            props.append(("cornerRadiusTL", r))   # linkCornerRadius mặc định true → cả 4 góc
        return self._add(T_RECTANGLE, shape, props)

    def path(self, shape, pen: Pen, **xf):
        p = self._add(T_POINTS_PATH, shape, _xf(**xf) + ([("isClosed", True)] if pen.closed else []))
        for x, y, cin, cout in pen.v:
            if cin is None and cout is None:
                self._add(T_STRAIGHT_VERTEX, p, [("vx", x), ("vy", y)])
                continue
            cin, cout = cin or (x, y), cout or (x, y)
            props = [("vx", x), ("vy", y)]
            for pre, (cx, cy) in (("in", cin), ("out", cout)):
                d = math.hypot(cx - x, cy - y)
                props += [(pre + "Rotation", math.atan2(cy - y, cx - x) if d else 0.0), (pre + "Distance", d)]
            self._add(T_CUBIC_DETACHED_VERTEX, p, props)
        return p

    def fill(self, shape, color):
        """Tô màu đặc; trả về id SolidColor (để tạo khoá màu)."""
        f = self._add(T_FILL, shape, [])
        return self._add(T_SOLID_COLOR, f, [("colorValue", argb(color))])

    def stroke(self, shape, color, width, cap=CAP_ROUND, join=JOIN_ROUND):
        st = self._add(T_STROKE, shape, [("thickness", width), ("cap", cap), ("join", join)])
        return self._add(T_SOLID_COLOR, st, [("colorValue", argb(color))])

    def _stops(self, grad, stops):
        for pos, color in stops:
            self._add(T_GRADIENT_STOP, grad, [("stopColor", argb(color)), ("stopPosition", pos)])

    def fill_linear(self, shape, p0, p1, stops):
        f = self._add(T_FILL, shape, [])
        g = self._add(T_LINEAR_GRADIENT, f, [("startX", p0[0]), ("startY", p0[1]), ("endX", p1[0]), ("endY", p1[1])])
        self._stops(g, stops)
        return g

    def fill_radial(self, shape, c, r, stops):
        f = self._add(T_FILL, shape, [])
        g = self._add(T_RADIAL_GRADIENT, f, [("startX", c[0]), ("startY", c[1]), ("endX", c[0] + r), ("endY", c[1])])
        self._stops(g, stops)
        return g

    # -- hoạt cảnh --
    def anim(self, name, seconds, loop=LOOP):
        a = Anim(name, round(seconds * FPS), loop)
        self.anims.append(a)
        return a

    # -- xuất file --
    def build(self) -> bytes:
        objects = [(T_BACKBOARD, []),
                   (T_ARTBOARD, [("name", self.name), ("width", SIZE), ("height", SIZE), ("clip", True)])]
        objects += self.objs
        # Bộ nội suy nằm trong danh sách đối tượng của artboard, ngay sau các thành phần (trước hoạt cảnh)
        # để chỉ số interpolatorId giống nhau trên runtime Dart lẫn C++.
        eases = []
        for a in self.anims:
            for props in a.keys.values():
                for rows in props.values():
                    for _, _, e in rows:
                        if isinstance(e, tuple) and e not in eases:
                            eases.append(e)
        ease_id = {e: 1 + len(self.objs) + i for i, e in enumerate(eases)}
        for e in eases:
            objects.append((T_CUBIC_EASE_INTERPOLATOR, list(zip(("x1", "y1", "x2", "y2"), e))))

        anim_index = {}
        for i, a in enumerate(self.anims):
            anim_index[a.name] = i
            objects.append((T_LINEAR_ANIMATION, [("animName", a.name), ("fps", FPS), ("duration", a.frames),
                                                 ("loopValue", a.loop)]))
            for obj, props in a.keys.items():
                objects.append((T_KEYED_OBJECT, [("objectId", obj)]))
                for prop, rows in props.items():
                    key, kind = PROPS[prop]
                    objects.append((T_KEYED_PROPERTY, [("propertyKey", key)]))
                    for f, val, e in rows:
                        kf = [("frame", f)]
                        if e == "linear":
                            kf.append(("interpolationType", LINEAR))
                        elif e == "hold":
                            kf.append(("interpolationType", HOLD))
                        else:
                            kf += [("interpolationType", CUBIC), ("interpolatorId", ease_id[e])]
                        if kind == C:
                            objects.append((T_KEYFRAME_COLOR, kf + [("valueColor", val)]))
                        else:
                            objects.append((T_KEYFRAME_DOUBLE, kf + [("valueDouble", val)]))

        # State machine: trạng thái 0 = Entry, 1 = Any, 2 = Exit, 3.. = các hoạt cảnh trong chain.
        chain = self.chain or [self.anims[0].name]
        objects += [(T_STATE_MACHINE, [("animName", STATE_MACHINE)]),
                    (T_STATE_MACHINE_LAYER, [("layerName", "Layer 1")]),
                    (T_ENTRY_STATE, []),
                    (T_STATE_TRANSITION, [("stateToId", 3)]),
                    (T_ANY_STATE, []),
                    (T_EXIT_STATE, [])]
        for i, name in enumerate(chain):
            objects.append((T_ANIMATION_STATE, [("animationId", anim_index[name])]))
            if i + 1 < len(chain):   # chuyển khi hoạt cảnh trước chạy xong (exit time 100%)
                objects.append((T_STATE_TRANSITION, [("stateToId", 4 + i), ("transitionFlags", EXIT_TIME | EXIT_TIME_PERCENT),
                                                     ("exitTime", 100)]))

        # Mục lục thuộc tính (giống file editor xuất ra; giúp runtime bỏ qua khoá lạ nếu có).
        used = sorted({PROPS[p][0]: PROPS[p][1] for _, props in objects for p, _ in props}.items())
        out = bytearray(b"RIVE") + varuint(MAJOR) + varuint(MINOR) + varuint(0)
        for key, _ in used:
            out += varuint(key)
        out += varuint(0)
        for i in range(0, len(used), 4):
            word = 0
            for j, (_, kind) in enumerate(used[i:i + 4]):
                word |= TOC_FIELD[kind] << (2 * j)
            out += struct.pack("<I", word)
        for typ, props in objects:
            out += varuint(typ)
            for p, val in props:
                key, kind = PROPS[p]
                out += varuint(key) + encode(kind, val)
            out += varuint(0)
        return bytes(out)


# ───────────────────────── Các hoạt cảnh ─────────────────────────
# Màu theo bộ Lottie (tool/make_lottie.py) và Thiên Thần vẽ bằng code (lib/ui/anim/effects.dart).

def angel():
    """Thiên Thần Nhỏ: lơ lửng nhẹ, vỗ cánh, vầng sáng toả. Toạ độ quanh tâm (0, 0)."""
    sc = Scene("angel")
    root = sc.node(0, "angel", x=100, y=104, s=0.9)
    halo_n = sc.node(root, "halo", y=-74)
    # Phần tử đầu danh sách vẽ trên cùng (giống Lottie).
    halo = sc.shape(halo_n, "halo_ring")
    sc.ellipse(halo, 50, 14)
    sc.stroke(halo, "#E9B949", 5)
    glow = sc.shape(halo_n, "halo_glow", o=0.5)
    sc.ellipse(glow, 74, 30)
    sc.fill_radial(glow, (0, 0), 37, [(0, ("#FFE27A", 0.9)), (0.55, ("#FFE27A", 0.45)), (1, ("#FFE27A", 0))])

    head = sc.node(root, "head", y=-32)
    face = sc.shape(head, "face")
    eye = sc.shape(face, "eyes")
    for ex in (-11, 11):
        sc.path(eye, Pen(ex - 5, 0).curve((ex - 5, -6.5), (ex + 5, -6.5), (ex + 5, 0)), y=2)
    sc.path(eye, Pen(-6, 10).curve((-3, 14.5), (3, 14.5), (6, 10)))
    sc.stroke(eye, "#3B2A20", 3.4)
    cheeks = sc.shape(face, "cheeks")
    sc.ellipse(cheeks, 11, 9, x=-19, y=10)
    sc.ellipse(cheeks, 11, 9, x=19, y=10)
    sc.fill(cheeks, ("#FF9EB1", 0.65))
    hair = sc.shape(head, "hair")
    sc.path(hair, Pen(-31, 2).curve((-34, -24), (-16, -34), (0, -34)).curve((16, -34), (34, -24), (31, 2))
            .curve((28, -8), (22, -14), (14, -13)).curve((9, -19), (-2, -20), (-7, -14))
            .curve((-14, -18), (-26, -12), (-31, 2)).close())
    sc.fill(hair, "#8A5A3B")
    skin = sc.shape(head, "skin")
    sc.ellipse(skin, 60, 60)
    sc.fill(skin, "#FFE0C2")

    hands = sc.shape(root, "hands")
    sc.ellipse(hands, 14, 16, x=0, y=10)
    sc.fill(hands, "#FFE0C2")
    sleeves = sc.shape(root, "sleeves")
    sc.path(sleeves, smooth([(-24, -12), (-4, 4), (-2, 16), (-14, 18), (-30, 6)]))
    sc.path(sleeves, smooth([(24, -12), (4, 4), (2, 16), (14, 18), (30, 6)]))
    sc.fill(sleeves, "#F7FAFF")
    sc.stroke(sleeves, "#C9DAF5", 2)
    belt = sc.shape(root, "belt")
    sc.path(belt, Pen(-24, 40).curve((-8, 44), (8, 44), (24, 40)))
    sc.stroke(belt, "#E9B949", 6)
    robe = sc.shape(root, "robe")
    sc.path(robe, Pen(0, -20).curve((24, -20), (44, 30), (46, 82)).curve((30, 92), (-30, 92), (-46, 82))
            .curve((-44, 30), (-24, -20), (0, -20)).close())
    sc.fill_linear(robe, (-46, 0), (46, 0), [(0, "#FFFFFF"), (1, "#D6E4FF")])
    sc.stroke(robe, "#C9DAF5", 2)

    wing = lambda d: (Pen(0, -4).curve((14 * d, -30), (44 * d, -50), (66 * d, -46))
                      .curve((76 * d, -44), (78 * d, -32), (68 * d, -28))
                      .curve((74 * d, -20), (68 * d, -10), (58 * d, -11))
                      .curve((60 * d, -2), (50 * d, 5), (41 * d, 1))
                      .curve((40 * d, 9), (28 * d, 13), (19 * d, 7))
                      .curve((12 * d, 10), (2 * d, 6), (0, -4)).close())
    wings = []
    for d in (-1, 1):
        wn = sc.node(root, "wing_" + ("left" if d < 0 else "right"), x=16 * d, y=0)
        ws = sc.shape(wn, "feathers")
        sc.path(ws, wing(d))
        sc.fill_linear(ws, (0, -40), (0, 10), [(0, "#FFFFFF"), (1, "#DCEBFA")])
        sc.stroke(ws, "#B9D6F2", 2.4)
        wings.append((wn, d))

    a = sc.anim("idle", 2.4)
    a.key(root, "y", [(0, 99), (72, 109), (144, 99)])
    for wn, d in wings:
        a.key(wn, "rotation", [(0, -8 * d), (36, 14 * d), (72, -8 * d), (108, 14 * d), (144, -8 * d)])
    a.key(halo_n, "y", [(0, -74), (72, -77), (144, -74)])
    a.key(glow, "opacity", [(0, 0.35), (36, 1), (72, 0.35), (108, 1), (144, 0.35)])
    a.key(glow, "scaleX", [(0, 0.9), (36, 1.12), (72, 0.9), (108, 1.12), (144, 0.9)])
    a.key(glow, "scaleY", [(0, 0.9), (36, 1.12), (72, 0.9), (108, 1.12), (144, 0.9)])
    return sc


def dove():
    """Chim bồ câu Chúa Thánh Thần: bay lượn, vỗ cánh, ngậm cành ô-liu, vầng sáng nhẹ."""
    sc = Scene("dove")
    root = sc.node(0, "dove", x=95, y=120, s=1.1)
    wing_pts = [(0, 0), (16, -18), (18, -44), (8, -64), (-6, -58), (-10, -52), (-20, -48),
                (-24, -40), (-32, -36), (-34, -26), (-40, -20), (-34, -8)]
    wing_sharp = (3, 5, 7, 9, 10)
    # Phần tử tạo trước được vẽ đè lên phần tử tạo sau.
    wing_near_n = sc.node(root, "wing_near", x=4, y=-10)
    near = sc.shape(wing_near_n, "near")
    sc.path(near, smooth(wing_pts, sharp=wing_sharp, k=0.9))
    sc.fill_linear(near, (0, -60), (0, 0), [(0, "#FFFFFF"), (1, "#EAF4FF")])
    sc.stroke(near, "#B9D6F2", 2)

    shine = sc.shape(root, "eye_shine")
    sc.ellipse(shine, 2, 2, x=36.2, y=-19.2)
    sc.fill(shine, "#FFFFFF")
    eye = sc.shape(root, "eye")
    sc.ellipse(eye, 6, 6, x=35, y=-18)
    sc.fill(eye, "#2B2440")
    leaves = sc.shape(root, "olive_leaves")
    sc.ellipse(leaves, 13, 6, x=67, y=-12, r=-35)
    sc.ellipse(leaves, 13, 6, x=72, y=-1, r=40)
    sc.ellipse(leaves, 12, 5.5, x=82, y=-4, r=-10)
    sc.fill(leaves, "#59B36B")
    olive = sc.shape(root, "olive")
    sc.path(olive, Pen(52, -13).curve((62, -10), (70, -6), (80, -3)))
    sc.stroke(olive, "#3F9A52", 2.4)
    beak = sc.shape(root, "beak")
    sc.path(beak, Pen(44, -21).curve((50, -21), (56, -18), (59, -15)).line(45, -11).close())
    sc.fill(beak, "#FFB347")
    body = sc.shape(root, "body")
    sc.path(body, smooth([(45, -20), (40, -29), (30, -31), (21, -25), (17, -14), (2, -8), (-20, -6),
                          (-40, -10), (-64, -22), (-58, -8), (-70, 0), (-46, 8), (-24, 18), (0, 24),
                          (22, 20), (38, 8), (46, -10)], sharp=(8, 9, 10), k=0.95))
    sc.fill_linear(body, (0, -30), (0, 24), [(0, "#FFFFFF"), (1, "#E3EEFB")])
    sc.stroke(body, "#B9D6F2", 2)

    wing_far_n = sc.node(root, "wing_far", x=-6, y=-12)
    far = sc.shape(wing_far_n, "far", r=-22, s=0.92)
    sc.path(far, smooth(wing_pts, sharp=wing_sharp, k=0.9))
    sc.fill(far, "#D3E4F6")
    sc.stroke(far, "#B9D6F2", 1.6)

    glow = sc.shape(0, "glow", x=100, y=100)
    sc.ellipse(glow, 180, 180)
    sc.fill_radial(glow, (0, 0), 90, [(0, ("#FFF3C4", 0.8)), (0.55, ("#FFF3C4", 0.35)), (1, ("#FFF3C4", 0))])

    a = sc.anim("fly", 1.6)
    for wn in (wing_near_n, wing_far_n):   # hai cánh vỗ cùng nhịp; scaleY âm = cánh hạ xuống
        a.key(wn, "scaleY", [(0, 1), (24, -0.5), (48, 1), (72, -0.5), (96, 1)])
        a.key(wn, "rotation", [(0, -6), (24, 8), (48, -6), (72, 8), (96, -6)])
    a.key(root, "y", [(0, 124), (24, 116), (48, 124), (72, 116), (96, 124)])
    a.key(root, "rotation", [(0, -3), (48, 2), (96, -3)])
    a.key(glow, "opacity", [(0, 0.7), (48, 1), (96, 0.7)])
    return sc


def candle():
    """Ngọn nến lung linh: lửa rung rinh, quầng sáng thở."""
    sc = Scene("candle")
    flame_n = sc.node(0, "flame", x=100, y=80)
    core = sc.shape(flame_n, "flame_core", y=-2, s=(0.5, 0.55))
    flame_pen = lambda: smooth([(0, 0), (-13, -14), (-10, -32), (0, -54), (10, -32), (13, -14)], sharp=(3,), k=1.0)
    sc.path(core, flame_pen())
    sc.fill(core, "#FFF6C8")
    mid = sc.shape(flame_n, "flame_mid", y=-1, s=(0.75, 0.8))
    sc.path(mid, flame_pen())
    sc.fill(mid, "#FFC94D")
    outer = sc.shape(flame_n, "flame_outer")
    sc.path(outer, flame_pen())
    sc.fill_linear(outer, (0, -54), (0, 0), [(0, "#FF8A1F"), (1, "#FFB347")])

    wick = sc.shape(0, "wick", x=100, y=80)
    sc.rect(wick, 3.5, 12, 1.5)
    sc.fill(wick, "#3B2A20")
    drip = sc.shape(0, "drip", x=100, y=86)
    sc.path(drip, smooth([(-25, 0), (25, 0), (25, 10), (19, 12), (16, 24), (12, 26), (9, 12),
                          (-6, 10), (-10, 18), (-14, 16), (-16, 9), (-25, 10)], sharp=(0, 1), k=0.8))
    sc.fill(drip, "#FFFDF6")
    wax = sc.shape(0, "wax", x=100, y=134)
    sc.rect(wax, 50, 100, 9)
    sc.fill_linear(wax, (-25, 0), (25, 0), [(0, "#FFF8EA"), (0.6, "#F6ECD8"), (1, "#E8D8BC")])
    dish = sc.shape(0, "dish", x=100, y=182)
    sc.ellipse(dish, 86, 18)
    sc.fill_linear(dish, (-43, 0), (43, 0), [(0, "#F2C14E"), (1, "#C98A1A")])
    dish_base = sc.shape(0, "dish_base", x=100, y=188)
    sc.ellipse(dish_base, 62, 12)
    sc.fill(dish_base, "#B9821B")

    glow = sc.shape(0, "glow", x=100, y=56)
    sc.ellipse(glow, 150, 150)
    sc.fill_radial(glow, (0, 0), 75, [(0, ("#FFE08A", 0.85)), (0.45, ("#FFE08A", 0.35)), (1, ("#FFE08A", 0))])

    a = sc.anim("flicker", 1.2)
    a.key(flame_n, "scaleY", [(0, 1), (10, 1.08), (22, 0.94), (34, 1.06), (46, 0.97), (58, 1.05), (72, 1)])
    a.key(flame_n, "scaleX", [(0, 1), (10, 0.93), (22, 1.05), (34, 0.95), (46, 1.03), (58, 0.96), (72, 1)])
    a.key(flame_n, "rotation", [(0, 0), (14, -4), (30, 3), (44, -2), (60, 3), (72, 0)])
    a.key(core, "scaleY", [(0, 0.55), (18, 0.62), (36, 0.52), (54, 0.6), (72, 0.55)])
    a.key(glow, "opacity", [(0, 0.8), (18, 1), (36, 0.75), (54, 0.95), (72, 0.8)])
    a.key(glow, "scaleX", [(0, 1), (18, 1.06), (36, 0.97), (54, 1.04), (72, 1)])
    a.key(glow, "scaleY", [(0, 1), (18, 1.06), (36, 0.97), (54, 1.04), (72, 1)])
    return sc


def sparkle():
    """Lấp lánh ăn mừng: sao lớn ở giữa thở và xoay, các sao nhỏ thay nhau loé lên."""
    sc = Scene("sparkle")
    a = sc.anim("twinkle", 2.0)
    n = a.frames
    life = 44                       # mỗi sao nhỏ: hiện → to vượt → co → tắt trong 44 khung
    small = [((50, 56), 20, "#FFE08A", 0), ((152, 142), 24, "#FFC94D", 24), ((150, 52), 15, "#FFD45A", 48),
             ((52, 148), 13, "#FFE08A", 72), ((100, 170), 9, "#FFD45A", 12), ((172, 98), 9, "#FFE08A", 60)]
    for i, ((x, y), r, col, d) in enumerate(small):
        node = sc.shape(0, f"spark{i}", x=x, y=y, s=0)
        sc.path(node, star4(r))
        sc.fill(node, col)
        ks = sorted({(0, 0), (d, 0), (d + 16, 1.12), (d + 28, 0.85), (d + life, 0), (n, 0)})
        a.key(node, "scaleX", ks)
        a.key(node, "scaleY", ks)
        a.key(node, "rotation", ([(0, 0, "hold")] if d else []) + [(d, 0, "linear"), (d + life, 60), (n, 60)])
    dots = [((76, 34), 7, 40), ((128, 76), 6, 10), ((30, 104), 6, 64), ((124, 130), 5, 92)]
    for i, ((x, y), dsz, d) in enumerate(dots):
        dot = sc.shape(0, f"dot{i}", x=x, y=y, s=0)
        sc.ellipse(dot, dsz, dsz)
        sc.fill(dot, "#FFC94D")
        ks = sorted({(0, 0), (d, 0), (d + 12, 1), (d + 26, 0), (n, 0)})
        a.key(dot, "scaleX", ks)
        a.key(dot, "scaleY", ks)

    big = sc.node(0, "star", x=100, y=100)
    hi = sc.shape(big, "star_highlight")
    sc.path(hi, star4(17, pinch=0.3))
    sc.fill(hi, "#FFF6D5")
    main = sc.shape(big, "star_main")
    sc.path(main, star4(48, pinch=0.3))
    sc.fill_linear(main, (0, -42), (0, 42), [(0, "#FFE27A"), (1, "#FFC22E")])
    glow = sc.shape(0, "glow", x=100, y=100)
    sc.ellipse(glow, 120, 120)
    sc.fill_radial(glow, (0, 0), 60, [(0, ("#FFE9A8", 0.8)), (1, ("#FFE9A8", 0))])

    a.key(big, "scaleX", [(0, 0.82), (30, 1.02), (60, 0.82), (90, 1.02), (120, 0.82)])
    a.key(big, "scaleY", [(0, 0.82), (30, 1.02), (60, 0.82), (90, 1.02), (120, 0.82)])
    a.key(big, "rotation", [(0, -8), (60, 8), (120, -8)])
    a.key(glow, "opacity", [(0, 0.5), (30, 1), (60, 0.5), (90, 1), (120, 0.5)])
    return sc


def bloom():
    """Hoa nở rồi đung đưa nhẹ. Hoạt cảnh 0 'sway' (lặp), 1 'bloom' (một lần); SM: bloom → sway."""
    sc = Scene("bloom")
    plant = sc.node(0, "plant", x=100, y=192, r=-3)
    head = sc.node(plant, "head", y=-112)
    center = sc.node(head, "center")
    seeds = sc.shape(center, "seeds")
    for sx, sy in [(-6, -3), (5, -6), (7, 5), (-3, 7), (0, 0)]:
        sc.ellipse(seeds, 3.5, 3.5, x=sx, y=sy)
    sc.fill(seeds, "#E0952A")
    disc = sc.shape(center, "disc")
    sc.ellipse(disc, 34, 34)
    sc.fill_radial(disc, (-5, -5), 22, [(0, "#FFE27A"), (1, "#F5B335")])
    colors = ["#FF9EC4", "#FFB3D1", "#FF8FB8", "#FFC2DA", "#FFA8CB"]
    petals = []
    for i in range(5):
        pn = sc.node(head, f"petal{i}", r=i * 72)
        ps = sc.shape(pn, "petal")
        sc.path(ps, smooth([(0, 0), (-18, -22), (-16, -46), (0, -58), (16, -46), (18, -22)], sharp=(0,), k=1.0))
        sc.fill_linear(ps, (0, 0), (0, -58), [(0, "#FF7AA8"), (0.55, colors[i]), (1, colors[i])])
        petals.append(pn)
    leaves = []
    for d in (-1, 1):
        ln = sc.node(plant, "leaf_" + ("left" if d < 0 else "right"), x=-2 * d, y=-38 if d < 0 else -58, r=-10 * d)
        ls = sc.shape(ln, "leaf")
        sc.path(ls, smooth([(0, 0), (16 * d, -14), (40 * d, -12), (54 * d, -2), (36 * d, 8), (14 * d, 8)],
                           sharp=(0, 3), k=1.0))
        sc.fill(ls, "#59B36B")
        vein = sc.shape(ln, "vein")
        sc.path(vein, Pen(4 * d, -1).curve((20 * d, -4), (36 * d, -4), (48 * d, -2)))
        sc.stroke(vein, "#8BD39A", 2)
        leaves.append(ln)
    stem_n = sc.node(plant, "stem")
    stem = sc.shape(stem_n, "stem_shape")
    sc.path(stem, Pen(0, 0).curve((-4, -40), (6, -70), (0, -104)))
    sc.stroke(stem, "#4FA460", 7)

    sway = sc.anim("sway", 3.0)
    sway.key(plant, "rotation", [(0, -3), (90, 3), (180, -3)])
    sway.key(head, "rotation", [(0, 2), (90, -2), (180, 2)])
    for i, pn in enumerate(petals):
        sway.key(pn, "scaleX", [(0, 1), (45 + i * 6, 1.05), (90 + i * 6, 1), (135 + i * 6, 1.05), (180, 1)])
        sway.key(pn, "scaleY", [(0, 1), (45 + i * 6, 1.04), (90 + i * 6, 1), (135 + i * 6, 1.04), (180, 1)])
    sway.key(center, "scaleX", [(0, 1), (90, 1.06), (180, 1)])
    sway.key(center, "scaleY", [(0, 1), (90, 1.06), (180, 1)])

    b = sc.anim("bloom", 1.4, loop=ONE_SHOT)
    b.key(stem_n, "scaleY", [(0, 0), (20, 1, EASE_OUT), (84, 1)], ease=EASE_OUT)
    b.key(plant, "rotation", [(0, 0), (60, 2), (84, -3)])
    b.key(head, "y", [(0, 0), (20, -112, EASE_OUT), (84, -112)], ease=EASE_OUT)
    b.key(head, "rotation", [(0, -70), (66, 6), (84, 2)], ease=EASE_OUT)   # xoắn nhẹ khi bung cánh
    for i, ln in enumerate(leaves):
        s0 = 10 + i * 6
        b.key(ln, "scaleX", [(0, 0), (s0, 0), (s0 + 16, 1.1), (s0 + 24, 1), (84, 1)])
        b.key(ln, "scaleY", [(0, 0), (s0, 0), (s0 + 16, 1.1), (s0 + 24, 1), (84, 1)])
    for i, pn in enumerate(petals):   # nụ khép (hẹp, ngắn) → bung to vượt → về cỡ thật
        s0 = i * 2
        b.key(pn, "scaleX", [(0, 0), (16, 0), (36, 0.32), (56 + s0, 1.1), (66 + s0, 1), (84, 1)])
        b.key(pn, "scaleY", [(0, 0), (16, 0), (36, 0.62), (56 + s0, 1.08), (66 + s0, 1), (84, 1)])
    b.key(center, "scaleX", [(0, 0), (44, 0), (58, 1.18), (66, 1), (84, 1)])
    b.key(center, "scaleY", [(0, 0), (44, 0), (58, 1.18), (66, 1), (84, 1)])
    sc.chain = ["bloom", "sway"]
    return sc


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for fn in (angel, dove, candle, sparkle, bloom):
        sc = fn()
        data = sc.build()
        (OUT / f"{sc.name}.riv").write_bytes(data)
        anims = ", ".join(f"{a.name} {a.frames / FPS:.1f}s{'' if a.loop else ' (1 lần)'}" for a in sc.anims)
        print(f"  {sc.name}.riv  ({len(data)} byte, {len(sc.objs)} thành phần; {anims}; '{STATE_MACHINE}')")


if __name__ == "__main__":
    main()
