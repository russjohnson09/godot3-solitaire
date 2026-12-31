#!/usr/bin/env python3
"""Build every app-icon variant from the rasterized card art.

Reads godot/solitaire_godot3/assets/icons/app_icon_card.png (produced
by tools/svg_to_png.gd from the Back01 card art) and writes the files
export_presets.cfg and project.godot point at:

  app_icon_512.png        master square tile (felt + rounded corners)
  app_icon_192.png        Android legacy launcher icon
  app_icon_round_192.png  Android round launcher icon
  app_icon_fg_432.png     adaptive-icon foreground (card on transparent)
  app_icon_bg_432.png     adaptive-icon background (solid felt green)
  icon.png                project.godot application/config/icon

The Windows exe icon (app_icon.ico) is packed from the 512px master
by the png-to-ico Rust tool - see scripts/generate-app-icon.sh.

Run from the repo root:  python scripts/generate-app-icon.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

ICONS = Path(__file__).resolve().parent.parent / "godot/solitaire_godot3/assets/icons"
CARD = ICONS / "app_icon_card.png"
FELT = (29, 92, 55)  # sampled from assets/textures/card_table_felt.png

# Adaptive launchers mask the foreground into a ~66% center safe zone;
# keep the card well inside it. Legacy icons can fill more of the tile.
ADAPTIVE_CARD_HEIGHT = 0.50
LEGACY_CARD_HEIGHT = 0.72
CORNER_RADIUS = 0.12


def card_at(canvas, height_fraction):
    """Return the card scaled to height_fraction of canvas, centered."""
    card = Image.open(CARD).convert("RGBA")
    h = int(canvas * height_fraction)
    w = int(card.width * h / card.height)
    card = card.resize((w, h), Image.LANCZOS)
    layer = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    layer.paste(card, ((canvas - w) // 2, (canvas - h) // 2), card)
    return layer


def rounded_mask(size, radius_fraction=0.0):
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    if radius_fraction > 0:
        draw.rounded_rectangle((0, 0, size - 1, size - 1),
                               radius=int(size * radius_fraction), fill=255)
    else:
        draw.ellipse((0, 0, size - 1, size - 1), fill=255)
    return mask


def main():
    if not CARD.exists():
        raise SystemExit(f"{CARD} missing - run svg_to_png.gd first")

    # Master square tile: felt bg + rounded corners, card ~72%. The
    # 192 launcher icon and the Rust-packed .ico both derive from it.
    master = Image.new("RGBA", (512, 512), FELT + (255,))
    master.alpha_composite(card_at(512, LEGACY_CARD_HEIGHT))
    master.putalpha(rounded_mask(512, CORNER_RADIUS))
    master.save(ICONS / "app_icon_512.png")
    master.resize((192, 192), Image.LANCZOS).save(ICONS / "app_icon_192.png")

    # Round variant: same but masked to a circle.
    rnd = Image.new("RGBA", (192, 192), FELT + (255,))
    rnd.alpha_composite(card_at(192, LEGACY_CARD_HEIGHT))
    rnd.putalpha(rounded_mask(192))
    rnd.save(ICONS / "app_icon_round_192.png")

    # Adaptive-icon layers.
    card_at(432, ADAPTIVE_CARD_HEIGHT).save(ICONS / "app_icon_fg_432.png")
    Image.new("RGBA", (432, 432), FELT + (255,)).save(ICONS / "app_icon_bg_432.png")

    # The project window icon from the master tile.
    master.resize((128, 128), Image.LANCZOS).save(ICONS / "icon.png")

    for p in sorted(ICONS.glob("app_icon*.png")) + [ICONS / "app_icon.ico", ICONS / "icon.png"]:
        print("wrote", p.name)


if __name__ == "__main__":
    main()
