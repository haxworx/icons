#!/usr/bin/env python3
"""Build the theme artwork from the Crazy Lab originals."""

from pathlib import Path
import re

from PIL import Image

ROOT = Path(__file__).resolve().parent
# Shadows, midtones, accent and highlights. The first three palettes follow
# Elaro's Midnight, Verdigris and Porcelain artwork respectively.
PALETTES = {
    "midnight": ("131a2a", "30415b", "7bb1ff", "edf4ff"),
    "observatory": ("101927", "32465e", "72dbd0", "e7fff7"),
    "atelier": ("352a27", "806457", "bf896c", "fff6e4"),
    "default elementary": ("202020", "505050", "a5a5a5", "f4f4f4"),
}
LEVELS = (0.0, 0.30, 0.68, 1.0)
HEX_PAINT = re.compile(
    r"""((?:fill|stroke|stop-color|flood-color|lighting-color|color)\s*"""
    r"""(?:=\s*["']|:\s*))#([\da-fA-F]{6}|[\da-fA-F]{3})(?![\da-fA-F])"""
)


def rgb(value):
    if len(value) == 3:
        value = "".join(component * 2 for component in value)
    return tuple(bytes.fromhex(value))


def tint(color, palette):
    red, green, blue = color
    lightness = (0.299 * red + 0.587 * green + 0.114 * blue) / 255
    upper = next(index for index in range(1, len(LEVELS)) if lightness <= LEVELS[index])
    lower = upper - 1
    fraction = (lightness - LEVELS[lower]) / (LEVELS[upper] - LEVELS[lower])
    # Retain some of the source hue so small controls and status lights
    # remain distinguishable from the much larger case and screen surfaces.
    return tuple(
        round(0.76 * (start + (end - start) * fraction) + 0.24 * original)
        for start, end, original in zip(palette[lower], palette[upper], color)
    )


def recolor_svg(source, destination, palette):
    def replace(match):
        return match[1] + "#" + bytes(tint(rgb(match[2]), palette)).hex()

    destination.write_text(HEX_PAINT.sub(replace, source.read_text(encoding="utf-8")),
                           encoding="utf-8")


def recolor_png(source, destination, palette):
    with Image.open(source) as original:
        image = original.convert("RGBA")
        colors = {}
        pixels = []
        for red, green, blue, alpha in image.getdata():
            color = (red, green, blue)
            if color not in colors:
                colors[color] = tint(color, palette)
            pixels.append((*colors[color], alpha))
        image.putdata(pixels)
        image.save(destination)


def main():
    originals = ROOT / "crazy lab"
    for theme, colors in PALETTES.items():
        directory = ROOT / theme
        directory.mkdir(exist_ok=True)
        palette = [rgb(color) for color in colors]
        for source in sorted(originals.glob("*.svg")):
            recolor_svg(source, directory / source.name, palette)
        for source in sorted(originals.glob("*.png")):
            if not source.with_suffix(".svg").exists():
                recolor_png(source, directory / source.name, palette)


if __name__ == "__main__":
    main()
