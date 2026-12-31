"""Zpracuje snímky tipů: tips_images.py shots|gif <složka snímků> <složka pro GIF> (volá tips.sh)."""

import sys
from pathlib import Path

from PIL import Image

mode, shots, target = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])

if mode == "shots":
    images = [Image.open(p).crop((375, 205, 1065, 715)) for p in sorted(shots.glob("tip-*.png"), key=lambda p: p.stat().st_mtime)]
    sheet = Image.new("RGB", (690 * min(3, len(images)), 510 * ((len(images) + 2) // 3)))
    for i, image in enumerate(images):
        sheet.paste(image, (i % 3 * 690, i // 3 * 510))
    sheet.save(shots / "tips.png")
    print(shots / "tips.png")
else:
    target.mkdir(parents=True, exist_ok=True)
    for info in sorted(shots.glob("tip-*.txt")):
        frames = [Image.open(p).convert("RGB") for p in sorted(shots.glob(f"{info.stem}-*.png"))]
        step = int(info.read_text().strip()) / len(frames)
        # Společná paleta bez rozptylu: menší soubor a neblikající pozadí. Vybírá se z odstínů bez ohledu na plochu,
        # jinak by malé barevné ikony přišly o barvu.
        shades = {c for f in frames[::4] for _, c in f.quantize(256, dither=Image.Dither.NONE).convert("RGB").getcolors()}
        sample = Image.new("RGB", (len(shades), 1))
        sample.putdata(sorted(shades))
        palette = sample.quantize(255)
        frames = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
        path = target / f"{info.stem}.gif"
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=round(step / 10) * 10, loop=0, optimize=True)
        print(f"{path}: {len(frames)} snímků po {step:.0f} ms, {path.stat().st_size / 1e6:.1f} MB")
