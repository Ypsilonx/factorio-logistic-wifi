"""Nakreslí ikony signálů Wi-Fi oblasti a tlačítka „Wi-Fi na mapě“: uv run --no-project --with pillow python tools/signal_icons.py"""

from pathlib import Path

from PIL import Image, ImageDraw

OUTPUT = Path(__file__).parent.parent / "logistic-wifi/graphics/icons"
SIZE = 64
SCALE = 8  # kreslí se zvětšeně a pak zmenší, ať jsou hrany hladké

# Laditelné barvy: šipky mají odstín šipek ze hry, oblast odstín světla vysílače
ARROW = (229, 229, 229, 255)
OUTLINE = (30, 30, 30, 255)
AREA = (70, 200, 255, 255)
AREA_FILL = (70, 200, 255, 70)
OLD_AREA = (150, 150, 150, 255)


def box(draw, corners, color, fill=None):
    """Obrys oblasti s tmavým lemem."""
    x1, y1, x2, y2 = (c * SCALE for c in corners)
    draw.rectangle((x1 - SCALE, y1 - SCALE, x2 + SCALE, y2 + SCALE), outline=OUTLINE, width=6 * SCALE)
    draw.rectangle((x1, y1, x2, y2), outline=color, width=4 * SCALE, fill=fill)


def arrow(draw, start, end, double):
    """Vodorovná šipka v půli ikony od `start` do `end`; `double` = hroty na obou koncích."""
    head, half, shaft = 13, 12, 4
    left = start + head if double else start
    points = [(left, 32 - shaft), (end - head, 32 - shaft), (end - head, 32 - half), (end, 32),
              (end - head, 32 + half), (end - head, 32 + shaft), (left, 32 + shaft)]
    if double:
        points += [(left, 32 + half), (start, 32), (left, 32 - half)]
    points = [(x * SCALE, y * SCALE) for x, y in points]
    draw.line(points + points[:2], fill=OUTLINE, width=5 * SCALE, joint="curve")
    draw.polygon(points, fill=ARROW)


def icon(shift):
    """Vodorovná varianta ikony: rozměr oblasti, nebo její posun."""
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE))
    draw = ImageDraw.Draw(image)
    if shift:
        box(draw, (4, 12, 34, 52), OLD_AREA)
        box(draw, (24, 12, 59, 52), AREA, AREA_FILL)
        arrow(draw, 12, 52, double=False)
    else:
        box(draw, (4, 12, 59, 52), AREA, AREA_FILL)
        arrow(draw, 10, 54, double=True)
    return image


def map_icon():
    """Bílá ikona tlačítka: složená mapa a nad ní Wi-Fi znak."""
    image = Image.new("RGBA", (SIZE * SCALE, SIZE * SCALE))
    draw = ImageDraw.Draw(image)
    white, width = (255, 255, 255, 255), 4 * SCALE
    top, bottom = [(5, 30), (23, 24), (41, 30), (59, 24)], [(5, 60), (23, 54), (41, 60), (59, 54)]
    scaled = [[(x * SCALE, y * SCALE) for x, y in side] for side in (top, bottom)]
    draw.line([*scaled[0], *reversed(scaled[1]), *scaled[0][:2]], fill=white, width=width, joint="curve")
    for upper, lower in list(zip(*scaled))[1:3]:
        draw.line((upper, lower), fill=white, width=width // 2)
    # Mapa se pod znakem vymaže, ať se tvary neslijí.
    x, y = 32, 38
    draw.pieslice([c * SCALE for c in (x - 38, y - 38, x + 38, y + 38)], 222, 318, fill=(0, 0, 0, 0))
    for radius in (12, 22, 32):
        draw.arc([c * SCALE for c in (x - radius, y - radius, x + radius, y + radius)], 228, 312, fill=white, width=5 * SCALE)
    draw.ellipse([c * SCALE for c in (x - 4, y - 4, x + 4, y + 4)], fill=white)
    return image


map_icon().resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(OUTPUT / "shortcut-map.png")
for name, shift, vertical in (("width", False, False), ("height", False, True),
                              ("shift-x", True, False), ("shift-y", True, True)):
    picture = icon(shift)
    if vertical:
        picture = picture.transpose(Image.Transpose.ROTATE_270)  # doprava → dolů
    picture.resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(OUTPUT / f"signal-{name}.png")
