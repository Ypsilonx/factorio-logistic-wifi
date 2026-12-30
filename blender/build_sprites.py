"""Model Wi-Fi vysílače a render spritů pro Factorio.

Spuštění: blender -b --factory-startup --python blender/build_sprites.py [-- --draft | --entity]
(--draft = méně vzorků, jen kontrolní náhled bez zápisu do modu; --entity = jen sprity budovy, bez ikon a náhledu)

Výstupy: graphics/entity/transmitter-{base,shadow,glow}.png, graphics/{icons,technology}/transmitter.png, thumbnail.png a
prototypes/transmitter_sprites.lua (rozměry a posuny spočítané z ořezu, needitovat ručně).
Laditelné hodnoty: kamera a světla v camera.toml, barva a tvar znaku nahoře v lw_model.py.
"""

import math
import os
import sys
import tomllib
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
MOD = HERE.parent / "logistic-wifi"
WORK = HERE / "renders"
GAME = Path(os.environ.get("FACTORIO_DATA", "C:/STEAM/steamapps/common/Factorio/data"))
DRAFT = "--draft" in sys.argv
ENTITY_ONLY = "--entity" in sys.argv
sys.path.insert(0, str(HERE))
for _name in list(sys.modules):
    _file = getattr(sys.modules[_name], "__file__", None)
    if _file and Path(_file).parent == HERE:
        del sys.modules[_name]

import lw_model  # noqa: E402
import lw_render as R  # noqa: E402

CFG = tomllib.loads((HERE / "camera.toml").read_text(encoding="utf-8"))
PPT = CFG["camera"]["px_per_tile"]


def setup_view(scene):
    """Kamera a dvě světla podle camera.toml."""
    cam_cfg = CFG["camera"]
    elevation = math.radians(cam_cfg["elevation_deg"])
    data = bpy.data.cameras.new("LW_Camera")
    data.type, data.ortho_scale = "ORTHO", cam_cfg["frame_tiles"]
    camera = bpy.data.objects.new("LW_Camera", data)
    camera.location = (0, -cam_cfg["distance"] * math.cos(elevation), cam_cfg["distance"] * math.sin(elevation))
    camera.rotation_euler = (math.pi / 2 - elevation, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for name in ("sun", "fill"):
        cfg = CFG[name]
        light = bpy.data.lights.new("LW_" + name, "SUN")
        light.energy, light.color = cfg["energy"], cfg["color"]
        light.angle = math.radians(cfg.get("angle_deg", 0.0))
        light.use_shadow = name == "sun"
        obj = bpy.data.objects.new("LW_" + name, light)
        obj.rotation_euler = [math.radians(a) for a in cfg["rotation_deg"]]
        scene.collection.objects.link(obj)
    return camera


def render_layer(scene, name, parts, glowing, ground):
    """Vyrenderuje vrstvu base / shadow / glow a zmenší ji na cílové rozlišení."""
    for obj in parts:
        obj.is_holdout = name == "glow" and obj not in glowing
    path = str(WORK / f"{name}.png")
    R.render_pass(scene, path, "shadow" if name == "shadow" else "base", parts, ground)
    pixels = R.downsample(R.load_pixels(path))
    if name != "shadow":
        return pixels
    pixels = R.shadow_only(pixels)
    pixels[..., 3][pixels[..., 3] < 0.05] = 0.0     # slabý šum po odšumění by jinak roztáhl ořez na celý snímek
    return pixels


def crop(pixels):
    """Ořízne průhledné okraje; vrátí (výřez, posun středu výřezu od středu snímku v px)."""
    ys, xs = np.where(pixels[..., 3] > 0.01)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    h, w = pixels.shape[:2]
    return pixels[y0:y1, x0:x1], ((x0 + x1 - w) / 2, (y0 + y1 - h) / 2)


def paste(canvas, sprite, cx, cy, opacity=1.0):
    """Vloží sprite do plátna se středem v (cx, cy) px."""
    h, w = sprite.shape[:2]
    x, y = int(round(cx - w / 2)), int(round(cy - h / 2))
    layer = sprite.copy()
    layer[..., 3] *= opacity
    canvas[y:y + h, x:x + w] = R.over(canvas[y:y + h, x:x + w], layer)


def preview(sprites):
    """Kontrolní náhled na trávě vedle vanilla roboportu a radaru (není součástí modu)."""
    grass = R.load_pixels(str(GAME / "base/graphics/terrain/grass-1.png"))[:64, :256]
    canvas = np.tile(grass, (8, 4, 1))[:512, :1024].copy()
    canvas[..., 3] = 1.0
    ent = GAME / "base/graphics/entity"
    robo = R.load_pixels(str(ent / "roboport/roboport-base.png"))
    robo_shadow = R.load_pixels(str(ent / "roboport/roboport-shadow.png"))
    paste(canvas, robo_shadow, 230 + 57, 290 + 18, 0.5)
    paste(canvas, robo, 230 + 4, 290 - 4)
    for name, opacity in (("shadow", 0.5), ("base", 1.0)):
        image, (dx, dy) = sprites[name]
        paste(canvas, image, 560 + dx, 330 + dy, opacity)
    radar = R.load_pixels(str(ent / "radar/radar.png"))
    paste(canvas, radar[:radar.shape[0] // 8, :radar.shape[1] // 8], 860, 290)
    R.save_pixels(canvas, str(WORK / "preview.png"))


def write_lua(sprites):
    """Zapíše rozměry a posuny vrstev pro prototyp (ve hře scale 0.5 → posun v dlaždicích = px / 64)."""
    lines = ["--- Vygenerováno skriptem blender/build_sprites.py, needitovat ručně.", "return {"]
    for name, (image, (dx, dy)) in sprites.items():
        h, w = image.shape[:2]
        lines.append(f"  {name} = {{ width = {w}, height = {h}, shift = {{ {dx / PPT:.4f}, {dy / PPT:.4f} }} }},")
    (MOD / "prototypes/transmitter_sprites.lua").write_text("\n".join(lines + ["}", ""]), encoding="utf-8", newline="\n")


def render_square(scene, camera, px, tiles, center_tiles, parts, glowing, ground):
    """Čtvercový render (ikona, náhled) s menším záběrem posunutým nahoru o center_tiles."""
    R.setup_render(scene, px)
    camera.data.ortho_scale = tiles
    camera.data.shift_y = center_tiles / tiles
    return {n: render_layer(scene, n, parts, glowing, ground) for n in ("base", "shadow")}


def main():
    """Postaví scénu, vyrenderuje vrstvy a zapíše výstupy."""
    WORK.mkdir(exist_ok=True)
    scene = bpy.context.scene
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    collection = bpy.data.collections.new("LW_Transmitter")
    scene.collection.children.link(collection)
    _, parts, glowing = lw_model.build(collection)
    ground = R.add_shadow_catcher(collection)
    camera = setup_view(scene)
    R.SAMPLES = 24 if DRAFT else R.SAMPLES
    R.setup_render(scene, int(CFG["camera"]["frame_tiles"] * PPT))
    sprites = {n: crop(render_layer(scene, n, parts, glowing, ground)) for n in ("base", "shadow", "glow")}
    preview(sprites)
    solid = sprites["base"][0]
    rgb = solid[solid[..., 3] > 0.9][:, :3]
    print("LW rozmery", {n: s[0].shape[:2] for n, s in sprites.items()}, "jas %.2f kontrast %.2f sytost %.2f" % (
        rgb.mean(), rgb.mean(axis=1).std(), ((rgb.max(1) - rgb.min(1)) / np.maximum(rgb.max(1), 1e-3)).mean()))
    if DRAFT:
        return
    for folder in ("graphics/entity", "graphics/icons", "graphics/technology"):
        (MOD / folder).mkdir(parents=True, exist_ok=True)
    for name, (image, _) in sprites.items():
        R.save_pixels(image, str(MOD / f"graphics/entity/transmitter-{name}.png"))
    write_lua(sprites)
    if ENTITY_ONLY:
        return
    icon = render_square(scene, camera, 64, 3.3, 0.72, parts, glowing, ground)
    R.save_pixels(icon["base"], str(MOD / "graphics/icons/transmitter.png"))
    technology = render_square(scene, camera, 256, 3.3, 0.72, parts, glowing, ground)
    R.save_pixels(technology["base"], str(MOD / "graphics/technology/transmitter.png"))
    thumb = render_square(scene, camera, 144, 3.7, 0.72, parts, glowing, ground)
    background = np.ones_like(thumb["base"])
    background[..., :3] = (0.13, 0.15, 0.17)
    thumb["shadow"][..., 3] *= 0.6
    R.save_pixels(R.over(R.over(background, thumb["shadow"]), thumb["base"]), str(MOD / "thumbnail.png"))


main()
