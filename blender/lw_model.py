"""Geometrie Wi-Fi vysílače 2×2: podstavec s poklopem pro roboty, nabíjecí hroty a stožár s Wi-Fi oblouky.

Rozměry jsou v dlaždicích. Osa Y se škáluje × √2 (kořenový objekt), aby po projekci pod 45° seděl půdorys na mřížku;
svislé tvary čelem ke kameře se ze stejného důvodu protahují × √2 v ose Z.
"""

import math

import bpy

import lw_materials as M

S2 = math.sqrt(2.0)
GLOW = (0.02, 0.42, 1.0)          # barva Wi-Fi oblouků a kontrolek (lineární RGB)
GLOW_STRENGTH = 1.7
MAST_Y = 0.52                     # stožár stojí vzadu, ať nezakrývá poklop
SIGN_Z = 1.75                     # výška středu Wi-Fi znaku
ARC_RADII = (0.27, 0.50, 0.73)    # poloměry oblouků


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
        "warn": M.chipped_paint("LW_warn", (0.6, 0.27, 0.015), chipping=0.56),
        "copper": M.weathered_metal("LW_copper", (0.32, 0.12, 0.045), rust=0.35, wear=0.8, metallic=0.7),
        "void": M.void("LW_void"),
        "glow": glow,
    }


def build(collection):
    """Postaví model do kolekce; vrátí (kořen, všechny díly, svítící díly)."""
    mat = _materials()
    root = bpy.data.objects.new("LW_root", None)
    root.scale = (1.0, S2, 1.0)
    collection.objects.link(root)
    parts, glowing = [], []

    def add(obj, material, bevel=0.0, smooth=False):
        """Zařadí objekt do modelu, přidělí materiál a případně zkosí hrany."""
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
            glowing.append(obj)
        return obj

    def box(x, y, z, sx, sy, sz, material, bevel=0.02, rot=0.0):
        """Kvádr se spodní stranou ve výšce z."""
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, y, z + sz / 2), rotation=(0, 0, rot))
        obj = bpy.context.active_object
        obj.scale = (sx, sy, sz)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return add(obj, material, bevel)

    def cyl(x, y, z, r1, r2, h, material, sides=32, bevel=0.012):
        """Válec nebo komolý kužel se spodní stranou ve výšce z."""
        bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2, depth=h, location=(x, y, z + h / 2))
        return add(bpy.context.active_object, material, bevel, smooth=sides > 12)

    def tube(points, radius, material):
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
        return _link(mesh, material)

    def _link(mesh, material):
        """Vytvoří objekt z hotové sítě a zařadí ho."""
        obj = bpy.data.objects.new("LW_mesh", mesh)
        collection.objects.link(obj)
        return add(obj, material, smooth=True)

    # Podstavec: ocelová deska, tělo a rohové patky se šrouby
    box(0, 0, 0.0, 1.88, 1.88, 0.10, "dark", 0.03)
    box(0, 0, 0.10, 1.66, 1.66, 0.30, "paint", 0.07)
    box(0, 0, 0.38, 1.50, 1.50, 0.07, "plate", 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(sx * 0.78, sy * 0.78, 0.04, 0.26, 0.26, 0.40, "steel", 0.035)
            # Nabíjecí hrot: izolátor a svítící špička
            cyl(sx * 0.78, sy * 0.78, 0.44, 0.075, 0.055, 0.16, "dark", 16)
            cyl(sx * 0.78, sy * 0.78, 0.60, 0.05, 0.03, 0.08, "glow", 16, 0.0)
    # Přední stěna: větrání, výstražný pruh a kontrolky
    for i in range(5):
        box(-0.42 + i * 0.09, -0.835, 0.17, 0.045, 0.03, 0.16, "void", 0.0)
    box(0.28, -0.835, 0.16, 0.42, 0.03, 0.17, "warn", 0.01)
    box(0.0, -0.845, 0.13, 1.2, 0.02, 0.018, "steel", 0.0)

    # Poklop pro roboty: límec, šachta a dvoudílná dvířka
    hatch_y = -0.20
    cyl(0, hatch_y, 0.43, 0.56, 0.52, 0.11, "steel", 48, 0.02)
    cyl(0, hatch_y, 0.535, 0.45, 0.45, 0.012, "void", 48, 0.0)
    for side in (-1, 1):
        verts = [(0.018 * side, hatch_y - 0.42, 0), (0.018 * side, hatch_y + 0.42, 0)]
        verts += [(side * 0.42 * math.sin(a), hatch_y + 0.42 * math.cos(a), 0)
                  for a in [math.pi * k / 24 for k in range(1, 24)]]
        mesh = bpy.data.meshes.new("LW_door")
        mesh.from_pydata(verts, [], [list(range(len(verts)))])
        door = bpy.data.objects.new("LW_door", mesh)
        collection.objects.link(door)
        door.location.z = 0.55
        solid = door.modifiers.new("solid", "SOLIDIFY")
        solid.thickness = 0.035
        add(door, "plate", 0.008)
        box(side * 0.2, hatch_y, 0.565, 0.05, 0.30, 0.03, "warn", 0.008)
    for k in range(12):
        a = 2 * math.pi * k / 12
        cyl(0.49 * math.cos(a), hatch_y + 0.49 * math.sin(a), 0.535, 0.022, 0.022, 0.02, "dark", 8, 0.0)

    # Vedení po stranách poklopu, revizní víka a žebra chladiče
    for sx in (-1, 1):
        tube([(sx * 0.66, -0.60, 0.40), (sx * 0.66, -0.56, 0.49), (sx * 0.66, 0.40, 0.49), (sx * 0.56, 0.48, 0.49)], 0.030, "copper")
        tube([(sx * 0.585, -0.60, 0.40), (sx * 0.585, -0.56, 0.48), (sx * 0.585, 0.30, 0.48)], 0.020, "void")
        for y in (-0.42, -0.05, 0.28):
            box(sx * 0.63, y, 0.45, 0.17, 0.05, 0.07, "steel", 0.01)
        box(sx * 0.42, -0.66, 0.445, 0.24, 0.10, 0.03, "warn", 0.01)
    for i in range(5):
        box(0.41 + i * 0.045, 0.50, 0.64, 0.018, 0.22, 0.05, "dark", 0.0)
    for sx in (-1, 1):
        for i in range(3):
            box(sx * 0.845, -0.35 + i * 0.35, 0.14, 0.03, 0.16, 0.20, "dark", 0.01)

    # Stožár: patka, kónický sloup s límci, tři vzpěry a rozvaděč s kabelem
    cyl(0, MAST_Y, 0.42, 0.23, 0.17, 0.16, "steel", 32, 0.02)
    cyl(0, MAST_Y, 0.55, 0.085, 0.055, SIGN_Z - 0.55, "steel", 24, 0.0)
    for z in (0.80, 1.12, 1.42):
        cyl(0, MAST_Y, z, 0.11, 0.11, 0.06, "dark", 24, 0.01)
    for x, y in ((-0.46, 0.60), (0.46, 0.60), (0.0, 0.72)):
        tube([(x, y, 0.44), (0, MAST_Y, 1.14)], 0.022, "dark")
    box(-0.50, 0.50, 0.44, 0.30, 0.26, 0.30, "paint", 0.03)
    box(-0.50, 0.365, 0.55, 0.16, 0.012, 0.05, "glow", 0.0)
    box(0.50, 0.50, 0.44, 0.24, 0.24, 0.20, "steel", 0.03)
    tube([(-0.38, 0.46, 0.70), (-0.28, 0.44, 0.80), (-0.16, 0.46, 0.92), (-0.06, 0.48, 1.05)], 0.02, "void")

    # Wi-Fi znak čelem ke kameře: bod a tři oblouky, každý v ocelovém žlábku
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.10, location=(0, MAST_Y - 0.12, SIGN_Z))
    dot = bpy.context.active_object
    dot.scale = (1.0, 0.7, 1.0)
    add(dot, "glow", smooth=True)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.115, location=(0, MAST_Y + 0.02, SIGN_Z))
    add(bpy.context.active_object, "dark", smooth=True)
    for r in ARC_RADII:
        arc = [(r * math.cos(a), r * math.sin(a) * S2) for a in
               [math.radians(42 + 96 * k / 24) for k in range(25)]]
        tube([(x, MAST_Y + 0.02, SIGN_Z + z) for x, z in arc], 0.062, "steel")
        tube([(x, MAST_Y - 0.035, SIGN_Z + z) for x, z in arc[1:-1]], 0.036, "glow")
    tube([(0, MAST_Y + 0.05, SIGN_Z), (0, MAST_Y + 0.05, SIGN_Z + ARC_RADII[-1] * S2)], 0.03, "dark")
    return root, parts, glowing
