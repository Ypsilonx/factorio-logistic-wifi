"""Geometrie Wi-Fi nabíječky 1×1: kulatá patka, sloupek s cívkou a čtyři nabíjecí ramena. Rozměry jsou v dlaždicích."""

import math

S2 = math.sqrt(2.0)
# Laditelné hodnoty
ARMS_DEG = (45, 135, 225, 315)
ARM_REACH = 0.40                  # vzdálenost špiček od středu


def build(kit, chargers):
    """Postaví model pomocí sady tvarů `kit` z lw_model; do `chargers` přidá místa nabíjení (xyz ve světě)."""
    box, cyl, tube, ring, polar = kit.box, kit.cyl, kit.tube, kit.ring, kit.polar
    # Patka
    cyl(0, 0, 0.0, 0.47, 0.455, 0.07, "dark", 48, 0.015)
    cyl(0, 0, 0.07, 0.41, 0.37, 0.15, "paint", 48, 0.025)
    cyl(0, 0, 0.21, 0.36, 0.31, 0.05, "plate", 48, 0.015)
    ring(0.415, 0.095, 0.016, "glow")
    for deg in range(0, 360, 30):
        cyl(*polar(0.44, deg), 0.065, 0.013, 0.013, 0.015, "steel", 8, 0.0)
    for deg in (250, 262, 274, 286):
        box(*polar(0.40, deg), 0.10, 0.02, 0.035, 0.09, "void", 0.0, math.radians(deg))
    box(*polar(0.395, 215), 0.10, 0.03, 0.13, 0.09, "warn", 0.008, math.radians(215))
    # Sloupek s měděnou cívkou a svítící hlavou
    cyl(0, 0, 0.25, 0.17, 0.13, 0.08, "steel", 32, 0.012)
    cyl(0, 0, 0.30, 0.085, 0.085, 0.62, "dark", 24)
    for i in range(6):
        ring(0.115, 0.38 + i * 0.062, 0.024, "copper")
    cyl(0, 0, 0.78, 0.15, 0.15, 0.05, "steel", 32, 0.012)
    cyl(0, 0, 0.83, 0.11, 0.11, 0.07, "glow", 32, 0.0, "dot")
    cyl(0, 0, 0.90, 0.15, 0.09, 0.07, "steel", 32, 0.012)
    cyl(0, 0, 0.97, 0.025, 0.012, 0.16, "dark", 12, 0.0)
    # Ramena: modré rameno, bílé táhlo, červený kabel a svítící špička
    for deg in ARMS_DEG:
        a = math.radians(deg)
        root, elbow, tip = polar(0.24, deg), polar(ARM_REACH, deg), polar(ARM_REACH - 0.02, deg)
        box(*root, 0.24, 0.12, 0.10, 0.08, "steel", 0.015, a)
        tube([(*root, 0.30), (*elbow, 0.46)], 0.030, "paint")
        tube([(*elbow, 0.46), (*tip, 0.62)], 0.025, "paint")
        cyl(*elbow, 0.435, 0.040, 0.040, 0.05, "dark", 16)
        tube([(*polar(0.20, deg + 14), 0.32), (*polar(ARM_REACH - 0.04, deg + 9), 0.58)], 0.011, "white")
        tube([(*polar(0.12, deg - 12), 0.72), (*polar(0.24, deg - 10), 0.62), (*tip, 0.58)], 0.011, "red")
        cyl(*tip, 0.60, 0.036, 0.030, 0.035, "dark", 16)
        cyl(*tip, 0.635, 0.030, 0.014, 0.055, "glow", 16, 0.0)
        x, y = polar(ARM_REACH + 0.22, deg)
        chargers.append((x, y * S2, 0.75))
