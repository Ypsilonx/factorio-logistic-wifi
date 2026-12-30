"""Geometrie Wi-Fi vysílače 2×2: kulatý podstavec s otevíracím poklopem, nabíjecí ramena a šikmý stožár s Wi-Fi oblouky.

Rozměry jsou v dlaždicích. Osa Y se škáluje × √2 (kořenový objekt), aby po projekci pod 45° seděl půdorys na mřížku;
svislé tvary čelem ke kameře se ze stejného důvodu protahují × √2 v ose Z.
"""

import math
from types import SimpleNamespace

import bpy

import lw_charger
import lw_materials as M

S2 = math.sqrt(2.0)
# Laditelné hodnoty
GLOW = (0.02, 0.42, 1.0)          # barva Wi-Fi oblouků a kontrolek (lineární RGB)
GLOW_STRENGTH = 1.7
HATCH = (0.13, -0.17)             # střed poklopu
HATCH_R = 0.42                    # poloměr otvoru
MAST = (-0.40, 0.46)              # patka stožáru (vlevo nahoře)
MAST_LENGTH = 0.82                # délka stožáru na obrazovce
TILT_DEG = 20.0                   # náklon antény doleva
ARC_RADII = (0.23, 0.42, 0.61)    # poloměry oblouků
CHARGERS_DEG = (38, 176, 236, 318)  # úhly nabíjecích ramen


def _materials():
    """Vytvoří materiály modelu."""
    glow = bpy.data.materials.get("LW_glow") or bpy.data.materials.new("LW_glow")
    glow.use_nodes = True
    nt = glow.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emission = nt.nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = (*GLOW, 1.0)
    emission.inputs["Strength"].default_value = GLOW_STRENGTH
    nt.links.new(emission.outputs["Emission"], out.inputs["Surface"])
    return {
        "dark": M.weathered_metal("LW_dark", (0.04, 0.037, 0.035), rust=0.7, wear=0.8),
        "steel": M.weathered_metal("LW_steel", (0.2, 0.175, 0.14), rust=0.75, wear=1.0),
        "plate": M.weathered_metal("LW_plate", (0.085, 0.075, 0.062), rust=0.8, wear=1.0, tread_plate=True),
        "paint": M.chipped_paint("LW_paint", (0.035, 0.15, 0.3), chipping=0.54),
        "red": M.chipped_paint("LW_red", (0.42, 0.02, 0.012), chipping=0.75),
        "white": M.chipped_paint("LW_white", (0.5, 0.48, 0.43), chipping=0.6),
        "warn": M.chipped_paint("LW_warn", (0.6, 0.27, 0.015), chipping=0.56),
        "copper": M.weathered_metal("LW_copper", (0.32, 0.12, 0.045), rust=0.35, wear=0.8, metallic=0.7),
        "void": M.void("LW_void"),
        "glow": glow,
    }


def build(collection, variant="transmitter"):
    """Postaví model do kolekce; varianta "charger" je nabíječka z lw_charger.py.

    Vrátí slovník: parts (všechny díly), doors [(díl, směr −1/1)], glow {skupina: díly}, chargers (špičky ramen, xyz ve světě).
    """
    mat = _materials()
    root = bpy.data.objects.new("LW_root", None)
    root.scale = (1.0, S2, 1.0)
    collection.objects.link(root)
    parts, doors, chargers = [], [], []
    glow = {}

    def add(obj, material, bevel=0.0, smooth=False, group="ring"):
        """Zařadí objekt do modelu, přidělí materiál a případně zkosí hrany; svítící díl patří do skupiny záře."""
        for c in list(obj.users_collection):
            c.objects.unlink(obj)
        collection.objects.link(obj)
        obj.parent = root
        obj.data.materials.clear()
        obj.data.materials.append(mat[material])
        if bevel:
            mod = obj.modifiers.new("bevel", "BEVEL")
            mod.width, mod.segments = bevel, 2
        if smooth:
            for poly in obj.data.polygons:
                poly.use_smooth = True
            obj.data.set_sharp_from_angle(angle=math.radians(40))
        parts.append(obj)
        if material == "glow":
            glow.setdefault(group, []).append(obj)
        return obj

    def box(x, y, z, sx, sy, sz, material, bevel=0.02, rot=0.0):
        """Kvádr se spodní stranou ve výšce z."""
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, y, z + sz / 2), rotation=(0, 0, rot))
        obj = bpy.context.active_object
        obj.scale = (sx, sy, sz)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return add(obj, material, bevel)

    def cyl(x, y, z, r1, r2, h, material, sides=32, bevel=0.012, group="ring"):
        """Válec nebo komolý kužel se spodní stranou ve výšce z."""
        bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2, depth=h, location=(x, y, z + h / 2))
        return add(bpy.context.active_object, material, bevel, smooth=sides > 12, group=group)

    def tube(points, radius, material, group="ring"):
        """Trubka nebo kabel vedený body (poly křivka převedená na síť)."""
        curve = bpy.data.curves.new("LW_tube", "CURVE")
        curve.dimensions, curve.bevel_depth, curve.bevel_resolution = "3D", radius, 4
        curve.use_fill_caps = True
        spline = curve.splines.new("POLY")
        spline.points.add(len(points) - 1)
        for p, co in zip(spline.points, points):
            p.co = (*co, 1.0)
        temp = bpy.data.objects.new("LW_tube", curve)
        collection.objects.link(temp)
        mesh = bpy.data.meshes.new_from_object(temp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bpy.data.objects.remove(temp, do_unlink=True)
        return _link(mesh, material, group)

    def _link(mesh, material, group):
        """Vytvoří objekt z hotové sítě a zařadí ho."""
        obj = bpy.data.objects.new("LW_mesh", mesh)
        collection.objects.link(obj)
        return add(obj, material, smooth=True, group=group)

    def polar(r, deg, center=(0.0, 0.0)):
        """Bod na kružnici."""
        a = math.radians(deg)
        return center[0] + r * math.cos(a), center[1] + r * math.sin(a)

    def ring(r, z, thickness, material, start=0, end=360, center=(0.0, 0.0)):
        """Trubka stočená do oblouku nebo celého kruhu."""
        return tube([(*polar(r, a, center), z) for a in range(start, end + 1, 5)], thickness, material)

    if variant == "charger":
        lw_charger.build(SimpleNamespace(box=box, cyl=cyl, tube=tube, ring=ring, polar=polar), chargers)
        return {"parts": parts, "doors": doors, "glow": glow, "chargers": chargers}

    hx, hy = HATCH
    # Řezné válce: šachta skrz podstavec a výřez, ve kterém jsou vidět dvířka
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=HATCH_R, depth=0.9, location=(hx, hy, 0.62))
    cutter = bpy.context.active_object
    cutter.name, cutter.parent, cutter.hide_render = "LW_cutter", root, True

    def cut(obj, operation="DIFFERENCE"):
        """Vyřízne z dílu šachtu, nebo z něj nechá jen část uvnitř šachty (INTERSECT)."""
        mod = obj.modifiers.new("shaft", "BOOLEAN")
        mod.operation, mod.object, mod.solver = operation, cutter, "EXACT"
        return obj

    # Podstavec: základna s kotevními patkami a nýty, lakovaný plášť, svítící prstenec a horní plech
    cyl(0, 0, 0.0, 0.96, 0.94, 0.10, "dark", 72, 0.025)
    cut(cyl(0, 0, 0.10, 0.88, 0.83, 0.28, "paint", 72, 0.04))
    cut(cyl(0, 0, 0.38, 0.82, 0.77, 0.07, "plate", 72, 0.025))
    ring(0.885, 0.135, 0.022, "glow")
    for deg in range(0, 360, 15):
        cyl(*polar(0.925, deg), 0.095, 0.018, 0.018, 0.02, "steel", 8, 0.0)
    for deg in (205, 275, 345):
        box(*polar(0.90, deg), 0.03, 0.16, 0.16, 0.12, "steel", 0.03, math.radians(deg))
        cyl(*polar(0.92, deg), 0.15, 0.03, 0.03, 0.025, "dark", 6, 0.0)
    # Plášť: svislé spáry, větrání, výstražný štítek a servisní dvířka
    for deg in (190, 222, 292, 334, 0):
        box(*polar(0.858, deg), 0.14, 0.03, 0.02, 0.22, "void", 0.0, math.radians(deg))
    for deg in range(296, 330, 6):
        box(*polar(0.862, deg), 0.18, 0.03, 0.045, 0.14, "void", 0.0, math.radians(deg))
    box(*polar(0.855, 206), 0.17, 0.05, 0.24, 0.17, "warn", 0.012, math.radians(206))
    box(*polar(0.86, 250), 0.16, 0.05, 0.26, 0.20, "steel", 0.02, math.radians(250))
    box(*polar(0.885, 253), 0.24, 0.02, 0.06, 0.03, "glow", 0.0, math.radians(253))

    # Poklop: dno šachty, zvýšený límec s nýty a žlutými svorkami, dvoudílná dvířka se zapuštěnými madly
    cyl(hx, hy, 0.16, HATCH_R + 0.02, HATCH_R + 0.02, 0.012, "void", 48, 0.0)
    ring(HATCH_R - 0.02, 0.30, 0.012, "steel", center=HATCH)
    cut(cyl(hx, hy, 0.43, 0.60, 0.52, 0.10, "dark", 48, 0.02))
    cut(cyl(hx, hy, 0.52, 0.535, 0.50, 0.07, "steel", 48, 0.02))
    for k in range(16):
        cyl(*polar(0.465, k * 22.5 + 11, HATCH), 0.585, 0.017, 0.017, 0.016, "dark", 8, 0.0)
    for deg in (30, 100, 160, 215, 280, 335):
        box(*polar(0.54, deg, HATCH), 0.45, 0.10, 0.13, 0.11, "warn", 0.018, math.radians(deg))
    for side in (-1, 1):
        door = box(hx + side * 0.225, hy, 0.515, 0.435, 0.90, 0.04, "plate", 0.008)
        handle = box(hx + side * 0.19, hy, 0.55, 0.05, 0.30, 0.03, "warn", 0.008)
        seam = box(hx + side * 0.036, hy, 0.55, 0.03, 0.80, 0.012, "warn", 0.0)
        for obj in (door, handle, seam):
            cut(obj, "INTERSECT")
            doors.append((obj, side))

    # Nabíjecí ramena jako na roboportu: patka, modré rameno, bílé táhlo, červený kabel a svítící špička
    for deg in CHARGERS_DEG:
        a = math.radians(deg)
        foot, elbow, tip = polar(0.72, deg), polar(0.84, deg), polar(0.80, deg)
        box(*foot, 0.40, 0.20, 0.17, 0.12, "steel", 0.025, a)
        tube([(*foot, 0.48), (*elbow, 0.66)], 0.045, "paint")
        tube([(*elbow, 0.66), (*tip, 0.84)], 0.036, "paint")
        cyl(*elbow, 0.625, 0.058, 0.058, 0.07, "dark", 16)
        tube([(*polar(0.68, deg + 7), 0.50), (*polar(0.78, deg + 5), 0.80)], 0.016, "white")
        tube([(*polar(0.70, deg - 9), 0.47), (*polar(0.80, deg - 9), 0.58), (*polar(0.82, deg - 4), 0.72), (*tip, 0.80)], 0.014, "red")
        cyl(*tip, 0.82, 0.05, 0.04, 0.05, "dark", 16)
        cyl(*tip, 0.87, 0.042, 0.02, 0.075, "glow", 16, 0.0)
        x, y = polar(0.80, deg)
        chargers.append((x, y * S2, 0.92))

    # Trubky přes přední hranu se svorkou
    for i, material in enumerate(("copper", "steel", "copper")):
        x = -0.16 + i * 0.085
        front = -math.sqrt(0.875 ** 2 - x * x)
        tube([(x, -0.62, 0.44), (x, -0.68, 0.50), (x, front + 0.05, 0.49), (x, front - 0.015, 0.42), (x, front - 0.02, 0.13)], 0.030, material)
    box(-0.075, -0.895, 0.27, 0.30, 0.05, 0.045, "dark", 0.01)

    # Strojovna vpravo vzadu: dva tlakové válce, chladič a tenká prutová anténa
    for x, y, r, height, material in ((0.36, 0.58, 0.13, 0.42, "steel"), (0.12, 0.66, 0.105, 0.32, "copper")):
        cyl(x, y, 0.42, r, r, height, material, 32, 0.02)
        cyl(x, y, 0.42 + height, r, r * 0.45, 0.07, "dark", 32, 0.01)
        for z in (0.50, 0.42 + height - 0.09):
            cyl(x, y, z, r + 0.014, r + 0.014, 0.03, "dark", 32, 0.0)
    tube([(0.36, 0.45, 0.70), (0.30, 0.40, 0.62), (0.24, 0.40, 0.50)], 0.024, "copper")
    box(-0.12, 0.62, 0.44, 0.20, 0.20, 0.20, "dark", 0.02)
    for i in range(5):
        box(-0.19 + i * 0.036, 0.62, 0.62, 0.014, 0.20, 0.05, "steel", 0.0)
    cyl(0.52, 0.42, 0.44, 0.035, 0.025, 0.10, "dark", 12)
    tube([(0.52, 0.42, 0.50), (0.56, 0.42, 1.25)], 0.010, "dark")

    # Rozvaděč vlevo s kontrolkami a kabely k poklopu
    box(-0.60, 0.16, 0.42, 0.26, 0.26, 0.26, "paint", 0.03)
    box(-0.60, 0.16, 0.68, 0.20, 0.20, 0.02, "steel", 0.008)
    box(-0.60, 0.025, 0.55, 0.15, 0.012, 0.05, "glow", 0.0)
    for k, (material, dy) in enumerate((("red", 0.0), ("void", 0.05), ("red", 0.10))):
        tube([(-0.47, 0.08 + dy, 0.56), (-0.41, 0.07 + dy, 0.60 - 0.03 * k), (-0.38, 0.04 + dy, 0.52), (-0.36, 0.02 + dy, 0.47)], 0.017, material)
    box(-0.50, -0.30, 0.44, 0.22, 0.26, 0.045, "steel", 0.015, 0.5)
    box(-0.50, -0.30, 0.485, 0.12, 0.04, 0.02, "void", 0.0, 0.5)

    # Šikmý stožár. Pracuje se v souřadnicích obrazovky (u doprava, v nahoru), z = v × √2, aby oblouky zůstaly kruhové.
    mx, my = MAST
    tilt = math.radians(TILT_DEG)
    base_z = 0.52
    sign = (mx - MAST_LENGTH * math.sin(tilt), MAST_LENGTH * math.cos(tilt))

    def on_mast(t, dy=0.0):
        """Bod na ose stožáru, t = 0 patka až 1 střed znaku."""
        return mx + (sign[0] - mx) * t, my + dy, base_z + sign[1] * S2 * t

    def on_sign(r, deg, dy=0.0):
        """Bod znaku v polárních souřadnicích, 90° = směr stožáru."""
        a = math.radians(deg) + tilt
        return sign[0] + r * math.cos(a), my + dy, base_z + (sign[1] + r * math.sin(a)) * S2

    cyl(mx, my, 0.42, 0.21, 0.16, 0.10, "steel", 32, 0.02)
    cyl(mx, my, 0.51, 0.12, 0.09, 0.08, "dark", 32, 0.01)
    tube([on_mast(0), on_mast(0.55)], 0.066, "steel")
    tube([on_mast(0.5), on_mast(1)], 0.046, "steel")
    for t in (0.18, 0.52, 0.80):
        tube([on_mast(t - 0.02), on_mast(t + 0.025)], 0.09, "dark")
    for x, y in ((-0.12, 0.40), (-0.30, 0.72), (-0.62, 0.52)):
        tube([(x, y, 0.44), on_mast(0.5)], 0.018, "dark")
    tube([(-0.55, 0.22, 0.69), (-0.52, 0.30, 0.86), on_mast(0.34, -0.09), on_mast(0.52, -0.09), on_mast(0.9, -0.05)], 0.016, "red")

    # Wi-Fi znak: bod a tři oblouky, každý v ocelovém žlábku na společném nosníku
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.092, location=on_sign(0, 0, -0.12))
    bpy.context.active_object.scale = (1.0, 0.7, 1.25)
    add(bpy.context.active_object, "glow", smooth=True, group="dot")
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.11, location=on_sign(0, 0, 0.02))
    bpy.context.active_object.scale = (1.0, 1.0, 1.25)
    add(bpy.context.active_object, "dark", smooth=True)
    for i, r in enumerate(ARC_RADII):
        degrees = [44 + 92 * k / 24 for k in range(25)]
        tube([on_sign(r, d, 0.02) for d in degrees], 0.056, "steel")
        tube([on_sign(r, d, -0.035) for d in degrees[1:-1]], 0.033, "glow", f"arc{i + 1}")
    tube([on_sign(0, 90, 0.05), on_sign(ARC_RADII[-1], 90, 0.05)], 0.03, "dark")
    return {"parts": parts, "doors": doors, "glow": glow, "chargers": chargers}
