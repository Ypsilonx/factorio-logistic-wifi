"""Složí snímky frame-*.png do animace: make_gif.py <složka se snímky> <výstupní gif>."""

import sys
from pathlib import Path

from PIL import Image

FRAME_MS = 150  # 9 ticků hry

frames = [Image.open(p).convert("RGB") for p in sorted(Path(sys.argv[1]).glob("frame-*.png"))]
frames[0].save(sys.argv[2], save_all=True, append_images=frames[1:], duration=FRAME_MS, loop=0, optimize=True)
