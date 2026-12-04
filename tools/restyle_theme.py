"""Applies the 'storybook at night' style to ui/theme.tres: deep indigo cards with thick
lantern-amber borders, chunky pill buttons and hard offset shadows.
Run: python3 tools/restyle_theme.py"""
import re

def c(hexs, a=1.0):
    h = hexs.lstrip('#'); r, g, b = (int(h[i:i+2], 16) / 255 for i in (0, 2, 4))
    return f"Color({r:.4f}, {g:.4f}, {b:.4f}, {a})"

INK = '#1a1430'
SHADOW = c('#07050f', 0.9)

def box(bg, border=None, width=3, radius=22, shadow=(0, 6), expand=0, margins=None, bga=1.0):
    p = {"bg_color": bg if bg.startswith("Color") else c(bg, bga)}
    if border:
        for s in ("left", "top", "right", "bottom"):
            p[f"border_width_{s}"] = width
        p["border_color"] = c(*border) if isinstance(border, tuple) else c(border)
    for k in ("top_left", "top_right", "bottom_right", "bottom_left"):
        p[f"corner_radius_{k}"] = radius
    p["corner_detail"] = 10
    if shadow:
        p["shadow_color"] = SHADOW
        p["shadow_size"] = 1
        p["shadow_offset"] = f"Vector2({shadow[0]}, {shadow[1]})"
    if expand:
        for s in ("left", "top", "right", "bottom"):
            p[f"expand_margin_{s}"] = expand
    if margins:
        for s, v in zip(("left", "top", "right", "bottom"), margins):
            p[f"content_margin_{s}"] = v
    return p

STYLES = {
    # Button: normal / hover / pressed / focus / disabled
    "StyleBoxFlat_de4b7": box('#2c2452', ('#f5c46b', 0.55), radius=30, shadow=(0, 5), margins=(18, 6, 18, 8)),
    "StyleBoxFlat_mo6nk": box('#3d3172', '#f5c46b', radius=30, shadow=(0, 7), margins=(18, 4, 18, 10)),
    "StyleBoxFlat_qijjd": box('#211a40', '#f5c46b', radius=30, shadow=(0, 1), margins=(18, 9, 18, 5)),
    "StyleBoxFlat_2j8s8": {**box(c('#000000', 0.0), '#fff0d1', width=4, radius=34, shadow=None, expand=5)},
    "StyleBoxFlat_47c11": box('#241f38', ('#8a7fa3', 0.4), radius=30, shadow=None, bga=0.7),
    # Accent button: lantern amber with ink outline
    "StyleBoxFlat_rtqkv": box('#f5b94e', INK, radius=30, shadow=(0, 6), margins=(18, 6, 18, 8)),
    "StyleBoxFlat_3fgq6": box('#ffd07a', INK, radius=30, shadow=(0, 8), margins=(18, 4, 18, 10)),
    "StyleBoxFlat_y5ki2": box('#e2a43c', INK, radius=30, shadow=(0, 1), margins=(18, 9, 18, 5)),
    # Panels
    "StyleBoxFlat_5hoqc": box('#1d1736', ('#f5c46b', 0.85), width=3, radius=28, shadow=(0, 10), bga=0.97),
    "StyleBoxFlat_rjlhu": box('#fbeacb', INK, width=4, radius=28, shadow=(0, 10)),
    "StyleBoxFlat_ukikx": box('#3b2d63', INK, width=4, radius=24, shadow=None),
    "StyleBoxFlat_2kqek": box('#fbeacb', INK, width=4, radius=28, shadow=(0, 10)),
    "StyleBoxFlat_p7okc": box('#fbeacb', INK, width=3, radius=20, shadow=(0, 6)),
    "StyleBoxFlat_tdyqp": box('#1d1736', '#f5c46b', width=2, radius=14, shadow=(0, 4), margins=(12, 8, 12, 8)),
}

COLORS = {
    "AccentButton/colors/font_": c(INK),
    "GoldLabel/colors/font_color": c('#f5c46b'),
    "SubtitleLabel/colors/font_color": c('#f5c46b'),
    "MutedLabel/colors/font_color": c('#c3bbdd'),
    "InkHeadingLabel/colors/font_color": c(INK),
    "InkLabel/colors/font_color": c(INK),
}

path = "ui/theme.tres"
text = open(path).read()
for sid, props in STYLES.items():
    pattern = re.compile(r'(\[sub_resource type="StyleBoxFlat" id="%s"\]\n)(.*?)(?=\n\[|\n\Z)' % sid, re.S)
    body = "\n".join(f"{k} = {v}" for k, v in props.items())
    text, n = pattern.subn(lambda m: m.group(1) + body + "\n", text)
    assert n == 1, sid
for key, value in COLORS.items():
    text = re.sub(r'^(%s[a-z_]*) = Color\([^)]*\)' % re.escape(key), lambda m: f"{m.group(1)} = {value}", text, flags=re.M)
open(path, "w").write(text)
print("restyled")
