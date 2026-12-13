"""Render an SVG (default tools/logo.svg) to PNG or TGA with headless Chrome.

Usage: python render_logo.py <out.png|out.tga> [size] [svg]   (needs Pillow and Google Chrome)
  logo: python render_logo.py docs/logo.png 512
  icon: python render_logo.py media/icon.tga 64 tools/icon.svg
"""
import os
import subprocess
import sys

from PIL import Image

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def main():
    out = sys.argv[1]
    size = int(sys.argv[2]) if len(sys.argv) > 2 else 512
    svg = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else \
        os.path.join(os.path.dirname(os.path.abspath(__file__)), "logo.svg")
    # render large, then downsample for clean edges
    big = max(size * 2, 512)
    html = os.path.join(os.path.dirname(os.path.abspath(out)), "_logo.html")
    with open(html, "w") as fh:
        fh.write(f'<html><body style="margin:0;background:transparent">'
                 f'<img src="file://{svg}" width="{big}" height="{big}"></body></html>')
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--default-background-color=00000000", f"--window-size={big},{big}",
                    f"--screenshot={out if out.endswith('.png') else out + '.png'}", f"file://{html}"], check=True, capture_output=True)
    os.remove(html)
    png = out if out.endswith(".png") else out + ".png"
    img = Image.open(png).convert("RGBA").crop((0, 0, big, big)).resize((size, size), Image.LANCZOS)
    if out.endswith(".tga"):
        img.save(out, compression=None)
        os.remove(png)
    else:
        img.save(out)
    print(out)


if __name__ == "__main__":
    main()
