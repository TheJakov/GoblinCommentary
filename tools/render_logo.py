"""Render an SVG (default tools/logo.svg) to PNG or TGA with headless Chrome.

Usage: python render_logo.py <out.png|out.tga> [size|WxH] [svg]   (needs Pillow and Google Chrome)
  logo:  python render_logo.py docs/logo.png 512
  icon:  python render_logo.py media/icon.tga 64 tools/icon.svg
  cover: python render_logo.py docs/cover.png 1920x220 tools/cover.svg
"""
import os
import subprocess
import sys

from PIL import Image

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def main():
    out = sys.argv[1]
    spec = sys.argv[2] if len(sys.argv) > 2 else "512"
    w, h = (int(v) for v in spec.split("x")) if "x" in spec else (int(spec), int(spec))
    svg = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else \
        os.path.join(os.path.dirname(os.path.abspath(__file__)), "logo.svg")
    # render large, then downsample for clean edges
    k = max(2, -(-512 // min(w, h)))  # at least 2x, and at least 512px on the short side
    bw, bh = w * k, h * k
    html = os.path.join(os.path.dirname(os.path.abspath(out)), "_logo.html")
    with open(html, "w") as fh:
        fh.write(f'<html><body style="margin:0;background:transparent">'
                 f'<img src="file://{svg}" width="{bw}" height="{bh}"></body></html>')
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--default-background-color=00000000", f"--window-size={bw},{bh}",
                    f"--screenshot={out if out.endswith('.png') else out + '.png'}", f"file://{html}"], check=True, capture_output=True)
    os.remove(html)
    png = out if out.endswith(".png") else out + ".png"
    img = Image.open(png).convert("RGBA").crop((0, 0, bw, bh)).resize((w, h), Image.LANCZOS)
    if out.endswith(".tga"):
        img.save(out, compression=None)
        os.remove(png)
    else:
        img.save(out)
    print(out)


if __name__ == "__main__":
    main()
