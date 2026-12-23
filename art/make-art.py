#!/usr/bin/env python3
"""Draws the pictures for the start-up screen and the boot menu from the logo. Needs: pip install cairosvg pillow"""
import io, os
import cairosvg
from PIL import Image, ImageDraw
here = os.path.dirname(os.path.abspath(__file__)); top = os.path.dirname(here)
def logo(size):
    return Image.open(io.BytesIO(cairosvg.svg2png(url=os.path.join(here, "logo-white.svg"), output_width=size, output_height=size))).convert("RGBA")
def pill(w, h, r, color):
    s = 8; m = Image.new("L", (w * s, h * s), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * s - 1, h * s - 1), r * s, fill=255)
    im = Image.new("RGBA", (w, h), color[:3] + (0,)); a = m.resize((w, h), Image.LANCZOS)
    im.putalpha(a.point(lambda v: v * color[3] // 255)); return im
P = os.path.join(top, "packages/lonaos/files/plymouth/"); G = os.path.join(top, "iso/grub/themes/lonaos/")
logo(512).save(P + "logo.png")
pill(96, 4, 2, (255, 255, 255, 48)).save(P + "track.png"); pill(34, 4, 2, (255, 255, 255, 255)).save(P + "line.png")
logo(112).save(G + "logo.png")
sel = pill(60, 48, 15, (255, 255, 255, 255))
sel.crop((0, 0, 16, 48)).save(G + "select_w.png"); sel.crop((28, 0, 30, 48)).save(G + "select_c.png"); sel.crop((44, 0, 60, 48)).save(G + "select_e.png")
# the older (BIOS) boot menu can only show one picture behind its text
bg = Image.new("RGB", (1024, 768), (0, 0, 0)); l = logo(112); bg.paste(l, ((1024 - 112) // 2, 150), l); bg.save(os.path.join(top, "iso/syslinux/splash.png"))
