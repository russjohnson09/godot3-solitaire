#!/usr/bin/env python3
# Generate the "wallpaper" card backs (BackNN_scene*.svg) under
# godot/solitaire_godot3/assets/cards/. Two flavours:
#
#   * composed - wraps sprites from assets/cards/back_src/ in
#     translate/scale/flip transforms (Kenney Fish Pack, CC0); the
#     vendored sources keep their own provenance README.
#   * procedural - plain SVG shapes for pattern scenes.
#
# Every back shares the OpenClipart frame: cream border + rounded
# corners, 140x190 viewBox to match Back01-Back10. Re-run after
# editing a scene or adding back_src sprites, then commit the svg +
# the .svg.import sidecar (copy an existing one; the .stex name is
# md5("res://assets/cards/<name>")).
#
#   python scripts/generate-card-backs.py
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CARDS = ROOT / "godot/solitaire_godot3/assets/cards"
SRC = CARDS / "back_src/kenney_fish"
W, H = 140, 190
FRAME, RIM = "#f8f4e8", "#1d1d1b"
INSET = 6  # border thickness before the scene clip


def sprite_paths(name):
    """Inner <g> markup of a vendored 64x64 Kenney sprite."""
    text = (SRC / name).read_text()
    body = re.search(r"<g>(.*)</g>", text, re.S).group(1)
    return body.strip()


def sprite(name, x, y, scale=1.0, flip=False):
    if flip:
        return (
            f'<g transform="translate({x},{y}) scale({-scale},{scale})">'
            f"{sprite_paths(name)}</g>"
        )
    return (
        f'<g transform="translate({x},{y}) scale({scale})">'
        f"{sprite_paths(name)}</g>"
    )


def svg(scene, defs, name):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <defs>
    <clipPath id="rim"><rect x="{INSET}" y="{INSET}" width="{W-2*INSET}" height="{H-2*INSET}" rx="7"/></clipPath>
{defs}
  </defs>
  <!-- {name} -->
  <rect x="0" y="0" width="{W}" height="{H}" rx="10" fill="{FRAME}" stroke="{RIM}" stroke-width="2"/>
  <g clip-path="url(#rim)">
{scene}
  </g>
</svg>
'''


def fish_tank():
    defs = '''    <linearGradient id="water" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#7ec8e8"/>
      <stop offset="0.55" stop-color="#2f8ac6"/>
      <stop offset="1" stop-color="#14689f"/>
    </linearGradient>'''
    scene = f'''    <rect x="0" y="0" width="{W}" height="{H}" fill="url(#water)"/>
    <!-- light shafts -->
    <path d="M30 0 L55 0 L30 190 L5 190 Z" fill="#ffffff" opacity="0.07"/>
    <path d="M70 0 L85 0 L70 190 L55 190 Z" fill="#ffffff" opacity="0.05"/>
    <!-- sand -->
    <rect x="0" y="158" width="{W}" height="32" fill="#e8d49a"/>
    <path d="M0 158 Q35 148 70 158 T140 158 L140 168 0 168 Z" fill="#f2e2ae"/>
    {sprite("background_seaweed_a.svg", -14, 128, 1.0)}
    {sprite("background_seaweed_c.svg", 96, 132, 0.9, flip=True)}
    {sprite("background_terrain_top.svg", -30, 148, 0.6)}
    <!-- fish -->
    {sprite("fish_orange.svg", 28, 62, 1.15)}
    {sprite("fish_blue.svg", 88, 34, 0.8, flip=True)}
    {sprite("fish_blue.svg", 66, 108, 0.55)}
    <!-- bubbles -->
    {sprite("bubble_a.svg", 96, 78, 0.45)}
    {sprite("bubble_b.svg", 104, 58, 0.4)}
    {sprite("bubble_c.svg", 100, 40, 0.35)}'''
    return svg(scene, defs, "fish tank - Kenney Fish Pack (CC0) sprites")


def sunset():
    defs = '''    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#2a1a4a"/>
      <stop offset="0.5" stop-color="#a83a6e"/>
      <stop offset="1" stop-color="#f98b4d"/>
    </linearGradient>
    <linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#f98b4d"/>
      <stop offset="1" stop-color="#3a1f5d"/>
    </linearGradient>'''
    scene = f'''    <rect x="0" y="0" width="{W}" height="118" fill="url(#sky)"/>
    <!-- sun dipping into the sea, retro stripes -->
    <g>
      <circle cx="70" cy="108" r="34" fill="#ffcf3f"/>
      <rect x="34" y="98" width="72" height="4" fill="url(#sky)" opacity="0.85"/>
      <rect x="34" y="106" width="72" height="6" fill="url(#sky)" opacity="0.9"/>
      <rect x="34" y="115" width="72" height="8" fill="url(#sky)"/>
    </g>
    <!-- sea -->
    <rect x="0" y="118" width="{W}" height="{H-118}" fill="url(#sea)"/>
    <path d="M8 130 H60 M80 138 H128 M14 150 H50 M70 160 H124 M20 172 H64" stroke="#ffcf3f" stroke-width="2" opacity="0.45"/>
    <!-- dark shoreline -->
    <path d="M0 176 Q30 168 62 174 T140 172 L140 190 0 190 Z" fill="#241443"/>'''
    return svg(scene, defs, "retro sunset - procedural, CC0")


BACKS = {
    "Back11.svg": fish_tank,
    "Back12.svg": sunset,
}


def main():
    for name, build in BACKS.items():
        out = CARDS / name
        out.write_text(build())
        print(f"wrote {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
