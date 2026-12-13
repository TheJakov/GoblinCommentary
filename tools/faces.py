"""Generate Grizzik's mood faces.

SVG -> PNG via headless Chrome -> 128x128 TGA via Pillow.
Usage: python faces.py <out_dir>                    mood faces as TGA
       python faces.py --logo <face> <out.png>      512x512 store logo
(needs Pillow and Google Chrome)
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SIZE = 512   # render size
OUT = 128    # texture size (power of two)

SKIN, SKIN_DARK, OUTLINE = "#7cbf45", "#5a9a2e", "#24400f"


def ear(side, droop):
    # side: -1 left, 1 right. droop moves the tip down.
    tip_y = 70 + droop
    x = lambda v: 128 + side * (128 - v)
    outer = f"M{x(74)},112 Q{x(30)},{tip_y + 20} {x(4)},{tip_y} Q{x(28)},{150 + droop / 3} {x(76)},158 Z"
    inner = f"M{x(72)},122 Q{x(40)},{tip_y + 30} {x(20)},{tip_y + 12} Q{x(40)},{146 + droop / 3} {x(74)},148 Z"
    return (f'<path d="{outer}" fill="{SKIN}" stroke="{OUTLINE}" stroke-width="5" stroke-linejoin="round"/>'
            f'<path d="{inner}" fill="#c9786b" opacity=".55"/>')


def earring(droop):
    return (f'<circle cx="214" cy="{132 + droop / 3}" r="9" fill="none" stroke="#f2c230" stroke-width="4"/>'
            f'<circle cx="214" cy="{132 + droop / 3}" r="9" fill="none" stroke="#8a6410" stroke-width="1"/>')


def head():
    return (f'<path d="M70,120 Q72,58 128,56 Q184,58 186,120 Q192,176 160,206 Q128,226 96,206 Q64,176 70,120 Z" '
            f'fill="{SKIN}" stroke="{OUTLINE}" stroke-width="5" stroke-linejoin="round"/>'
            # a bit of shading on the jaw
            f'<path d="M78,160 Q92,204 128,214 Q164,204 178,160 Q170,196 128,206 Q86,196 78,160Z" fill="{SKIN_DARK}" opacity=".5"/>')


def eyes(kind):
    out = []
    for cx in (102, 154):
        if kind == "happy":  # closed ^ ^
            out.append(f'<path d="M{cx-14},126 Q{cx},108 {cx+14},126" fill="none" stroke="{OUTLINE}" stroke-width="6" stroke-linecap="round"/>')
            continue
        if kind == "dollar":
            out.append(f'<circle cx="{cx}" cy="120" r="18" fill="#f2c230" stroke="#8a6410" stroke-width="4"/>'
                       f'<text x="{cx}" y="131" text-anchor="middle" font-family="Georgia, serif" font-weight="bold" '
                       f'font-size="30" fill="#5c3d00">$</text>')
            continue
        r = 16 if kind == "wide" else 14
        out.append(f'<ellipse cx="{cx}" cy="120" rx="{r}" ry="{r - 1}" fill="#f6ea6a" stroke="{OUTLINE}" stroke-width="4"/>')
        py = 124 if kind == "sad" else 121
        out.append(f'<circle cx="{cx + (2 if cx < 128 else -2)}" cy="{py}" r="6" fill="#1a1a1a"/>'
                   f'<circle cx="{cx + (4 if cx < 128 else 0)}" cy="{py - 3}" r="2" fill="#fff"/>')
        if kind == "lidded":  # heavy upper lids
            out.append(f'<path d="M{cx-17},122 Q{cx},100 {cx+17},122 L{cx+17},104 L{cx-17},104Z" fill="{SKIN}" '
                       f'stroke="{OUTLINE}" stroke-width="4" stroke-linejoin="round"/>')
    return "".join(out)


def brows(kind):
    # (inner_y, outer_y) offsets: angry = inner low, sad = inner high
    shapes = {"neutral": (98, 98), "raised": (90, 88), "angry": (106, 90), "sad": (92, 104), "none": None}
    s = shapes[kind]
    if not s:
        return ""
    inner, outer = s
    return (f'<path d="M82,{outer} L116,{inner}" stroke="{OUTLINE}" stroke-width="8" stroke-linecap="round"/>'
            f'<path d="M174,{outer} L140,{inner}" stroke="{OUTLINE}" stroke-width="8" stroke-linecap="round"/>')


def nose():
    return (f'<path d="M122,124 Q138,146 150,166 Q142,178 124,172 Q114,166 118,150 Q118,136 122,124Z" '
            f'fill="{SKIN_DARK}" stroke="{OUTLINE}" stroke-width="4" stroke-linejoin="round"/>')


def mouth(kind):
    if kind == "grin":
        return ('<path d="M90,182 Q128,228 166,182 Q128,198 90,182Z" fill="#5a1414" stroke="#24400f" stroke-width="4" stroke-linejoin="round"/>'
                '<path d="M100,187 L108,198 L114,189Z M142,189 L148,198 L156,187Z" fill="#fff8e0"/>'
                '<path d="M118,208 L122,196 L126,208Z M130,208 L134,196 L138,208Z" fill="#fff8e0"/>')
    if kind == "smirk":
        return ('<path d="M102,194 Q132,204 158,184" fill="none" stroke="#24400f" stroke-width="6" stroke-linecap="round"/>'
                '<path d="M140,198 L144,188 L148,197Z" fill="#fff8e0" stroke="#24400f" stroke-width="2"/>')
    if kind == "frown":
        return ('<path d="M100,204 Q128,184 156,204" fill="none" stroke="#24400f" stroke-width="6" stroke-linecap="round"/>'
                '<path d="M108,198 L111,188 L116,196Z M140,196 L145,188 L148,198Z" fill="#fff8e0" stroke="#24400f" stroke-width="2"/>')
    if kind == "wobble":
        return '<path d="M98,202 q8,-8 15,0 t15,0 t15,0 t15,0" fill="none" stroke="#24400f" stroke-width="6" stroke-linecap="round"/>'
    if kind == "scream":
        return ('<ellipse cx="128" cy="196" rx="22" ry="20" fill="#5a1414" stroke="#24400f" stroke-width="4"/>'
                '<ellipse cx="128" cy="206" rx="12" ry="7" fill="#d9555b"/>'
                '<path d="M114,182 L118,192 L122,180Z M134,180 L138,192 L142,182Z" fill="#fff8e0"/>')
    return ""


def extras(kind):
    if kind == "blush":
        return ('<ellipse cx="88" cy="152" rx="12" ry="7" fill="#ff6f7a" opacity=".45"/>'
                '<ellipse cx="168" cy="152" rx="12" ry="7" fill="#ff6f7a" opacity=".45"/>')
    if kind == "sparkle":
        star = lambda x, y, s: (f'<path d="M{x},{y-s} L{x+s*.25},{y-s*.25} L{x+s},{y} L{x+s*.25},{y+s*.25} '
                                f'L{x},{y+s} L{x-s*.25},{y+s*.25} L{x-s},{y} L{x-s*.25},{y-s*.25}Z" fill="#ffe35c" '
                                f'stroke="#8a6410" stroke-width="2"/>')
        return star(40, 40, 16) + star(220, 34, 12) + star(226, 210, 14) + extras("blush")
    if kind == "tears":
        drop = lambda x: (f'<path d="M{x},134 Q{x+4},158 {x-2},186 Q{x+10},176 {x+6},134Z" fill="#7cc8ff" opacity=".9"/>'
                          f'<path d="M{x+2},188 Q{x-8},202 {x+2},208 Q{x+12},202 {x+2},188Z" fill="#7cc8ff"/>')
        return drop(98) + drop(152)
    if kind == "steam":
        puff = lambda x, y: (f'<circle cx="{x}" cy="{y}" r="9" fill="#e8e8e8" stroke="#888" stroke-width="2"/>'
                             f'<circle cx="{x+10}" cy="{y-8}" r="7" fill="#e8e8e8" stroke="#888" stroke-width="2"/>')
        return puff(30, 60) + puff(214, 56)
    if kind == "coins":
        coin = lambda x, y: f'<circle cx="{x}" cy="{y}" r="11" fill="#f2c230" stroke="#8a6410" stroke-width="3"/>'
        return coin(34, 44) + coin(222, 40) + coin(30, 214) + coin(228, 208)
    return ""


FACES = {
    #               eyes      brows      mouth     extra      ear droop
    "ecstatic":   ("happy",  "raised",  "grin",   "sparkle", -14),
    "giddy":      ("wide",   "raised",  "grin",   "blush",   -6),
    "content":    ("normal", "neutral", "smirk",  "",        0),
    "grumpy":     ("lidded", "angry",   "frown",  "steam",   10),
    "despairing": ("sad",    "sad",     "wobble", "tears",   48),
    "jackpot":    ("dollar", "raised",  "scream", "coins",   -18),
}


def svg(name):
    e, b, m, x, droop = FACES[name]
    body = (ear(-1, droop) + ear(1, droop) + earring(droop) + head() + eyes(e) + brows(b)
            + nose() + mouth(m) + extras(x))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 256 256">'
            f'{body}</svg>')


def render(name, tmp, out_dir):
    svg_path = os.path.join(tmp, f"{name}.svg")
    png_path = os.path.join(tmp, f"{name}.png")
    with open(svg_path, "w") as fh:
        fh.write(svg(name))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--default-background-color=00000000", f"--window-size={SIZE},{SIZE}",
                    f"--screenshot={png_path}", f"file://{svg_path}"],
                   check=True, capture_output=True)
    img = Image.open(png_path).convert("RGBA").crop((0, 0, SIZE, SIZE)).resize((OUT, OUT), Image.LANCZOS)
    img.save(os.path.join(out_dir, f"face_{name}.tga"), compression=None)
    return img


LOGO_BG = (
    '<defs><radialGradient id="bg" cx="50%" cy="42%" r="65%">'
    '<stop offset="0%" stop-color="#3b2a12"/><stop offset="100%" stop-color="#120c05"/></radialGradient></defs>'
    '<rect x="4" y="4" width="248" height="248" rx="36" fill="url(#bg)" stroke="#d9a520" stroke-width="7"/>'
    '<rect x="13" y="13" width="230" height="230" rx="29" fill="none" stroke="#8a6410" stroke-width="2"/>'
)


def logo_svg(face, size=512):
    """Face on a framed dark-gold tile, for store pages (CurseForge avatar etc.)."""
    e, b, m, x, droop = FACES[face]
    body = (ear(-1, droop) + ear(1, droop) + earring(droop) + head() + eyes(e) + brows(b)
            + nose() + mouth(m) + extras(x))
    # scale the face down a touch so the ears clear the frame
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 256 256">'
            f'{LOGO_BG}<g transform="translate(128 134) scale(0.86) translate(-128 -134)">{body}</g></svg>')


def render_logo(face, out_path, size=512):
    tmp = tempfile.mkdtemp()
    svg_path = os.path.join(tmp, "logo.svg")
    with open(svg_path, "w") as fh:
        fh.write(logo_svg(face, size))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--default-background-color=00000000", f"--window-size={size},{size}",
                    f"--screenshot={out_path}", f"file://{svg_path}"],
                   check=True, capture_output=True)
    Image.open(out_path).convert("RGBA").crop((0, 0, size, size)).save(out_path)


def main():
    # python faces.py --logo <face> <out.png>
    if len(sys.argv) > 1 and sys.argv[1] == "--logo":
        render_logo(sys.argv[2], sys.argv[3])
        print(sys.argv[3])
        return
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "media")
    os.makedirs(out_dir, exist_ok=True)
    tmp = tempfile.mkdtemp()
    imgs = [render(n, tmp, out_dir) for n in FACES]
    sheet = Image.new("RGBA", (OUT * len(imgs), OUT), (40, 40, 40, 255))
    for i, im in enumerate(imgs):
        sheet.alpha_composite(im, (OUT * i, 0))
    sheet.save(os.path.join(tmp, "sheet.png"))
    print(os.path.join(tmp, "sheet.png"))


if __name__ == "__main__":
    main()
