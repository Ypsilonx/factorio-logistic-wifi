"""Model Wi-Fi vysílače a render spritů pro Factorio.

Spuštění: blender -b --factory-startup --python blender/build_sprites.py [-- --draft | --entity | --charger]
(--draft = méně vzorků, jen kontrolní náhled bez zápisu do modu; --entity = jen sprity vysílače, bez ikon a náhledu,
--charger = místo vysílače nabíječka: charger-{base,shadow,pulse}.png, ikona a prototypes/charger_sprites.lua)

Výstupy: graphics/entity/transmitter-{base,shadow,door,pulse}.png (door a pulse jsou pásy snímků animace), graphics/{icons,technology}/transmitter.png, thumbnail.png a
prototypes/transmitter_sprites.lua (rozměry, posuny a místa nabíjení spočítané z renderu, needitovat ručně).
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
CHARGER = "--charger" in sys.argv
sys.path.insert(0, str(HERE))
for _name in list(sys.modules):
    _file = getattr(sys.modules[_name], "__file__", None)
    if _file and Path(_file).parent == HERE:
        del sys.modules[_name]

import lw_model  # noqa: E402
import lw_render as R  # noqa: E402

CFG = tomllib.loads((HERE / "camera.toml").read_text(encoding="utf-8"))
PPT = CFG["camera"]["px_per_tile"]
# Animace
DOOR_FRAMES = 4 if DRAFT else 12   # zavřeno → otevřeno
PULSE_FRAMES = 32                  # jeden pulz; rychlost je v prototypes/transmitter.lua (PULSE_SECONDS)
PULSE_LOW = 0.25                   # nejslabší svit (0 = úplně zhasne)
PULSE_LAG = 0.09                   # zpoždění každého dalšího oblouku, část pulzu (0 = vše naráz)
IDLE_GLOW = 0.35                   # svit namalovaný přímo v budově, pod pulzující vrstvou
COLUMNS = 8
CHARGE_LIFT = 1.3                  # hra kreslí nabíjené roboty ve výšce; o tolik dlaždic se místa nabíjení posunou dolů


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


def render_layer(scene, name, model, ground):
    """Vyrenderuje vrstvu a zmenší ji na cílové rozlišení.

    base (bez dvířek, slabě svítí), closed (celá budova pro ikony), shadow, door (jen dvířka) nebo jméno skupiny záře.
    """
    doors = [obj for obj, _ in model["doors"]]
    group = model["glow"].get(name)
    for obj in model["parts"]:
        obj.is_holdout = (name == "door" and obj not in doors) or (group is not None and obj not in group)
    strength = lw_model.GLOW_STRENGTH * (IDLE_GLOW if name == "base" else 1.0)
    next(n for n in bpy.data.materials["LW_glow"].node_tree.nodes if n.type == "EMISSION").inputs["Strength"].default_value = strength
    path = str(WORK / f"{name}.png")
    hidden = doors if name == "base" else []
    R.render_pass(scene, path, "shadow" if name == "shadow" else "base", model["parts"], ground, hidden)
    pixels = R.downsample(R.load_pixels(path))
    if name != "shadow":
        return pixels
    pixels = R.shadow_only(pixels)
    pixels[..., 3][pixels[..., 3] < 0.05] = 0.0     # slabý šum po odšumění by jinak roztáhl ořez na celý snímek
    return pixels


def door_frames(scene, model, ground):
    """Snímky dvířek od zavřených po otevřená; dvířka se zasouvají do stran pod límec."""
    start = [obj.location.x for obj, _ in model["doors"]]
    frames = []
    for i in range(DOOR_FRAMES):
        t = i / (DOOR_FRAMES - 1)
        slide = (3 * t * t - 2 * t ** 3) * (lw_model.HATCH_R + 0.03)
        for (obj, side), x in zip(model["doors"], start):
            obj.location.x = x + side * slide
        frames.append(render_layer(scene, "door", model, ground))
    for (obj, _), x in zip(model["doors"], start):
        obj.location.x = x
    return frames


def pulse_frames(scene, model, ground):
    """Snímky pulzující záře: vlna jde od bodu přes oblouky ven, ostatní světla pulzují s bodem."""
    lags = {"ring": 0, "dot": 0, "arc1": 1, "arc2": 2, "arc3": 3}
    layers = {name: render_layer(scene, name, model, ground) for name in lags if name in model["glow"]}
    frames = []
    for i in range(PULSE_FRAMES):
        frame = np.zeros_like(layers["dot"])
        for name in layers:
            wave = 0.5 + 0.5 * math.cos(2 * math.pi * (i / PULSE_FRAMES - lags[name] * PULSE_LAG))
            layer = layers[name].copy()
            layer[..., 3] *= PULSE_LOW + (1 - PULSE_LOW) * wave
            stronger = layer[..., 3] > frame[..., 3]
            frame[stronger] = layer[stronger]
        frames.append(frame)
    return frames


def sheet(frames):
    """Ořízne snímky společným ořezem a složí je do pásu; vrátí (pás, rozměr snímku, posun, počet)."""
    union = np.max(np.stack(frames), axis=0)
    ys, xs = np.where(union[..., 3] > 0.01)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    h, w = y1 - y0, x1 - x0
    rows = math.ceil(len(frames) / COLUMNS)
    out = np.zeros((h * rows, w * min(COLUMNS, len(frames)), 4), dtype=np.float32)
    for i, frame in enumerate(frames):
        r, c = divmod(i, COLUMNS)
        out[r * h:(r + 1) * h, c * w:(c + 1) * w] = frame[y0:y1, x0:x1]
    size = union.shape[0]
    return {"image": out, "size": (w, h), "shift": ((x0 + x1 - size) / 2, (y0 + y1 - size) / 2), "frames": len(frames)}


def paste(canvas, sprite, cx, cy, opacity=1.0):
    """Vloží sprite do plátna se středem v (cx, cy) px."""
    h, w = sprite.shape[:2]
    x, y = int(round(cx - w / 2)), int(round(cy - h / 2))
    layer = sprite.copy()
    layer[..., 3] *= opacity
    canvas[y:y + h, x:x + w] = R.over(canvas[y:y + h, x:x + w], layer)


def preview(stages):
    """Kontrolní náhled na trávě vedle vanilla roboportu: zavřený, pootevřený a otevřený vysílač (není součástí modu)."""
    grass = R.load_pixels(str(GAME / "base/graphics/terrain/grass-1.png"))[:64, :256]
    canvas = np.tile(grass, (8, 4, 1))[:512, :1024].copy()
    canvas[..., 3] = 1.0
    ent = GAME / "base/graphics/entity"
    robo = R.load_pixels(str(ent / "roboport/roboport-base.png"))
    robo_shadow = R.load_pixels(str(ent / "roboport/roboport-shadow.png"))
    paste(canvas, robo_shadow, 230 + 57, 290 + 18, 0.5)
    paste(canvas, robo, 230 + 4, 290 - 4)
    for i, (shadow, *layers) in enumerate(stages):
        paste(canvas, shadow[40:344, 70:314], 460 + i * 210, 300, 0.5)
        for layer in layers:
            paste(canvas, layer[40:344, 70:314], 460 + i * 210, 300)
    R.save_pixels(canvas, str(WORK / "preview.png"))


def write_lua(sprites, camera, scene, chargers, file_name="transmitter_sprites.lua"):
    """Zapíše rozměry a posuny vrstev a místa nabíjení (ve hře scale 0.5 → posun v dlaždicích = px / 64)."""
    lines = ["--- Vygenerováno skriptem blender/build_sprites.py, needitovat ručně.", "return {"]
    for name, s in sprites.items():
        (w, h), (dx, dy) = s["size"], s["shift"]
        frames = f", frame_count = {s['frames']}, line_length = {min(COLUMNS, s['frames'])}" if s["frames"] > 1 else ""
        lines.append(f"  {name} = {{ width = {w}, height = {h}, shift = {{ {dx / PPT:.4f}, {dy / PPT:.4f} }}{frames} }},")
    points = [R.to_game(scene, camera, CFG["camera"]["frame_tiles"], p) for p in chargers]
    lines.append("  chargers = { " + ", ".join(f"{{ {x:.3f}, {y + CHARGE_LIFT:.3f} }}" for x, y in points) + " },")
    (MOD / "prototypes" / file_name).write_text("\n".join(lines + ["}", ""]), encoding="utf-8", newline="\n")


def render_square(scene, camera, px, tiles, center_tiles, model, ground):
    """Čtvercový render (ikona, náhled) s menším záběrem posunutým nahoru o center_tiles."""
    R.setup_render(scene, px)
    camera.data.ortho_scale = tiles
    camera.data.shift_y = center_tiles / tiles
    return {n: render_layer(scene, n, model, ground) for n in ("closed", "shadow")}


def build_charger(scene, camera, model, ground):
    """Sprity a ikona nabíječky."""
    base, shadow = (render_layer(scene, n, model, ground) for n in ("base", "shadow"))
    pulse = pulse_frames(scene, model, ground)
    preview([(shadow, base, pulse[0]), (shadow, base, pulse[PULSE_FRAMES // 2])])
    sprites = {"base": sheet([base]), "shadow": sheet([shadow]), "pulse": sheet(pulse)}
    if DRAFT:
        return
    for name, s in sprites.items():
        R.save_pixels(s["image"], str(MOD / f"graphics/entity/charger-{name}.png"))
    write_lua(sprites, camera, scene, model["chargers"], "charger_sprites.lua")
    icon = render_square(scene, camera, 64, 1.55, 0.36, model, ground)
    R.save_pixels(icon["closed"], str(MOD / "graphics/icons/charger.png"))


def main():
    """Postaví scénu, vyrenderuje vrstvy a zapíše výstupy."""
    WORK.mkdir(exist_ok=True)
    scene = bpy.context.scene
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    collection = bpy.data.collections.new("LW_Transmitter")
    scene.collection.children.link(collection)
    model = lw_model.build(collection, "charger" if CHARGER else "transmitter")
    ground = R.add_shadow_catcher(collection)
    camera = setup_view(scene)
    R.SAMPLES = 24 if DRAFT else R.SAMPLES
    R.setup_render(scene, int(CFG["camera"]["frame_tiles"] * PPT))
    if CHARGER:
        build_charger(scene, camera, model, ground)
        return
    base, shadow = (render_layer(scene, n, model, ground) for n in ("base", "shadow"))
    doors, pulse = door_frames(scene, model, ground), pulse_frames(scene, model, ground)
    preview([(shadow, base, doors[0], pulse[0]), (shadow, base, doors[len(doors) // 2], pulse[PULSE_FRAMES // 4]),
             (shadow, base, doors[-1], pulse[PULSE_FRAMES // 2])])
    sprites = {"base": sheet([base]), "shadow": sheet([shadow]), "door": sheet(doors), "pulse": sheet(pulse)}
    rgb = base[base[..., 3] > 0.9][:, :3]
    print("LW rozmery", {n: (s["size"], s["frames"]) for n, s in sprites.items()}, "jas %.2f kontrast %.2f sytost %.2f" % (
        rgb.mean(), rgb.mean(axis=1).std(), ((rgb.max(1) - rgb.min(1)) / np.maximum(rgb.max(1), 1e-3)).mean()))
    if DRAFT:
        return
    for folder in ("graphics/entity", "graphics/icons", "graphics/technology"):
        (MOD / folder).mkdir(parents=True, exist_ok=True)
    for name, s in sprites.items():
        R.save_pixels(s["image"], str(MOD / f"graphics/entity/transmitter-{name}.png"))
    write_lua(sprites, camera, scene, model["chargers"])
    if ENTITY_ONLY:
        return
    icon = render_square(scene, camera, 64, 3.3, 0.72, model, ground)
    R.save_pixels(icon["closed"], str(MOD / "graphics/icons/transmitter.png"))
    technology = render_square(scene, camera, 256, 3.3, 0.72, model, ground)
    R.save_pixels(technology["closed"], str(MOD / "graphics/technology/transmitter.png"))
    thumb = render_square(scene, camera, 144, 3.7, 0.72, model, ground)
    background = np.ones_like(thumb["closed"])
    background[..., :3] = (0.13, 0.15, 0.17)
    thumb["shadow"][..., 3] *= 0.6
    R.save_pixels(R.over(R.over(background, thumb["shadow"]), thumb["closed"]), str(MOD / "thumbnail.png"))


main()
