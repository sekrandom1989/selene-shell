#!/usr/bin/env python3
import argparse
import json
import math
import os
import subprocess
import sys

XN, YN, ZN = 0.95047, 1.0, 1.08883
EPS = 216.0 / 24389.0
KAPPA = 24389.0 / 27.0

def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def linear_to_srgb(v):
    v = 12.92 * v if v <= 0.0031308 else 1.055 * (v ** (1 / 2.4)) - 0.055
    return max(0, min(255, round(v * 255)))

def rgb_to_xyz(r, g, b):
    r, g, b = srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b)
    return (
        0.4124564 * r + 0.3575761 * g + 0.1804375 * b,
        0.2126729 * r + 0.7151522 * g + 0.0721750 * b,
        0.0193339 * r + 0.1191920 * g + 0.9503041 * b,
    )

def xyz_to_rgb(x, y, z):
    r = 3.2404542 * x - 1.5371385 * y - 0.4985314 * z
    g = -0.9692660 * x + 1.8760108 * y + 0.0415560 * z
    b = 0.0556434 * x - 0.2040259 * y + 1.0572252 * z
    return r, g, b

def f_lab(t):
    return t ** (1 / 3) if t > EPS else (KAPPA * t + 16) / 116

def f_lab_inv(t):
    t3 = t ** 3
    return t3 if t3 > EPS else (116 * t - 16) / KAPPA

def rgb_to_lch(r, g, b):
    x, y, z = rgb_to_xyz(r, g, b)
    fx, fy, fz = f_lab(x / XN), f_lab(y / YN), f_lab(z / ZN)
    L = 116 * fy - 16
    a = 500 * (fx - fy)
    bb = 200 * (fy - fz)
    C = math.hypot(a, bb)
    h = math.degrees(math.atan2(bb, a)) % 360 if C > 1e-6 else 0.0
    return L, C, h

def lch_to_rgb(L, C, h):
    L = max(0.0, min(100.0, L))
    for i in range(64):
        cc = C * (1 - i * 0.015)
        a = cc * math.cos(math.radians(h))
        bb = cc * math.sin(math.radians(h))
        fy = (L + 16) / 116
        fx = fy + a / 500
        fz = fy - bb / 200
        x, y, z = XN * f_lab_inv(fx), YN * f_lab_inv(fy), ZN * f_lab_inv(fz)
        rr, gg, b2 = xyz_to_rgb(x, y, z)
        if -0.001 <= rr <= 1.001 and -0.001 <= gg <= 1.001 and -0.001 <= b2 <= 1.001:
            return (
                linear_to_srgb(max(0.0, rr)),
                linear_to_srgb(max(0.0, gg)),
                linear_to_srgb(max(0.0, b2)),
            )
    return (255, 255, 255) if L > 50 else (0, 0, 0)

def hex_of(L, C, h):
    r, g, b = lch_to_rgb(L, C, h)
    return "%02x%02x%02x" % (r, g, b)

def parse_hex(s):
    s = s.strip().lstrip("#")
    if len(s) == 3:
        s = "".join(ch * 2 for ch in s)
    return int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)

def load_pixels(path, size=64):
    try:
        out = subprocess.run(
            ["magick", path + "[0]", "-resize", "%dx%d!" % (size, size), "-depth", "8", "rgb:-"],
            capture_output=True, check=True, timeout=30,
        ).stdout
    except (subprocess.CalledProcessError, FileNotFoundError, subprocess.TimeoutExpired):
        return [], 0.5
    px = []
    lum = 0.0
    for i in range(0, len(out) - 2, 3):
        r, g, b = out[i], out[i + 1], out[i + 2]
        px.append((r, g, b))
        lum += 0.2126 * r + 0.7152 * g + 0.0722 * b
    n = max(1, len(px))
    return px, lum / n / 255.0

def pick_seed(pixels):
    if not pixels:
        return (59, 110, 168)
    buckets = {}
    for r, g, b in pixels:
        key = (r >> 4, g >> 4, b >> 4)
        cnt, sr, sg, sb = buckets.get(key, (0, 0, 0, 0))
        buckets[key] = (cnt + 1, sr + r, sg + g, sb + b)

    best, best_score = None, -1.0
    fallback, fallback_score = None, -1.0
    for cnt, sr, sg, sb in buckets.values():
        if cnt < 3:
            continue
        r, g, b = sr // cnt, sg // cnt, sb // cnt
        L, C, _ = rgb_to_lch(r, g, b)
        score = cnt * (1.0 + C / 26.0) * (1.0 if 12 <= L <= 93 else 0.15)
        if L < 6 or L > 97:
            score *= 0.1
        if score > fallback_score:
            fallback, fallback_score = (r, g, b), score
        if C >= 10 and 18 <= L <= 88 and score > best_score:
            best, best_score = (r, g, b), score
    return best or fallback or (59, 110, 168)

def clamp(v, lo, hi):
    return max(lo, min(hi, v))

def scheme(seed_rgb, mode):
    L, C, h = rgb_to_lch(*seed_rgb)
    c_pri = clamp(max(C, 26), 26, 52)
    c_sec = clamp(C * 0.45, 8, 18)
    c_ter = clamp(C * 0.75, 14, 30)
    h_ter = (h + 60) % 360
    c_neu, c_neuv = 3.0, 7.0
    h_err, c_err = 27.0, 55.0

    def t(tone, chroma, hue):
        return hex_of(tone, chroma, hue)

    dark = mode == "dark"
    if dark:
        tones = dict(
            primary=80, on_primary=20, primary_container=30, on_primary_container=90,
            secondary=80, on_secondary=20, secondary_container=30, on_secondary_container=90,
            tertiary=80, on_tertiary=20, tertiary_container=30, on_tertiary_container=90,
            error=80, on_error=20, error_container=30, on_error_container=90,
            surface=6, surface_lowest=4, surface_low=10, surface_container=13,
            surface_high=18, surface_highest=23,
            on_surface=90, on_surface_variant=80, outline=58, outline_variant=32,
            inverse_surface=90, inverse_on_surface=20,
        )
    else:
        tones = dict(
            primary=40, on_primary=100, primary_container=90, on_primary_container=10,
            secondary=40, on_secondary=100, secondary_container=90, on_secondary_container=10,
            tertiary=40, on_tertiary=100, tertiary_container=90, on_tertiary_container=10,
            error=40, on_error=100, error_container=90, on_error_container=10,
            surface=98, surface_lowest=100, surface_low=96, surface_container=94,
            surface_high=92, surface_highest=90,
            on_surface=10, on_surface_variant=30, outline=50, outline_variant=80,
            inverse_surface=20, inverse_on_surface=95,
        )

    cols = {
        "primary": t(tones["primary"], c_pri, h),
        "onPrimary": t(tones["on_primary"], c_pri * 0.3, h),
        "primaryContainer": t(tones["primary_container"], c_pri * 0.7, h),
        "onPrimaryContainer": t(tones["on_primary_container"], c_pri * 0.3, h),
        "secondary": t(tones["secondary"], c_sec, h),
        "onSecondary": t(tones["on_secondary"], c_sec * 0.35, h),
        "secondaryContainer": t(tones["secondary_container"], c_sec, h),
        "onSecondaryContainer": t(tones["on_secondary_container"], c_sec * 0.5, h),
        "tertiary": t(tones["tertiary"], c_ter, h_ter),
        "onTertiary": t(tones["on_tertiary"], c_ter * 0.3, h_ter),
        "tertiaryContainer": t(tones["tertiary_container"], c_ter * 0.8, h_ter),
        "onTertiaryContainer": t(tones["on_tertiary_container"], c_ter * 0.4, h_ter),
        "error": t(tones["error"], c_err * 0.7, h_err),
        "onError": t(tones["on_error"], c_err * 0.3, h_err),
        "errorContainer": t(tones["error_container"], c_err * 0.6, h_err),
        "onErrorContainer": t(tones["on_error_container"], c_err * 0.3, h_err),
        "surface": t(tones["surface"], c_neu, h),
        "surfaceContainerLowest": t(tones["surface_lowest"], c_neu, h),
        "surfaceContainerLow": t(tones["surface_low"], c_neu, h),
        "surfaceContainer": t(tones["surface_container"], c_neu, h),
        "surfaceContainerHigh": t(tones["surface_high"], c_neu, h),
        "surfaceContainerHighest": t(tones["surface_highest"], c_neu, h),
        "surfaceDim": t(tones["surface"] + 2, c_neu, h),
        "surfaceBright": t(tones["surface"] + 18, c_neu, h),
        "onSurface": t(tones["on_surface"], c_neu * 0.8, h),
        "onSurfaceVariant": t(tones["on_surface_variant"], c_neuv, h),
        "outline": t(tones["outline"], c_neuv, h),
        "outlineVariant": t(tones["outline_variant"], c_neuv, h),
        "inverseSurface": t(tones["inverse_surface"], c_neu, h),
        "inverseOnSurface": t(tones["inverse_on_surface"], c_neu, h),
        "scrim": "000000",
        "shadow": "000000",
    }

    term_hues = [
        (35.0, 1.00),
        (140.0, 0.95),
        (78.0, 0.95),
        (195.0, 0.85),
        (255.0, 1.00),
        (310.0, 0.85),
    ]
    c_term = clamp(c_pri * 0.85, 20, 45)
    if dark:
        t_norm, t_bright = 72, 86
        black, bright_black = 14, 52
    else:
        t_norm, t_bright = 42, 30
        black, bright_black = 90, 60
    cols["term0"] = t(black, c_neu * 2, h)
    for i, (hh, ch) in enumerate(term_hues):
        cols["term%d" % (i + 1)] = t(t_norm, c_term * ch, hh)
    cols["term7"] = cols["onSurface"]
    cols["term8"] = t(bright_black, c_neu * 2, h)
    for i, (hh, ch) in enumerate(term_hues):
        cols["term%d" % (i + 9)] = t(t_bright, c_term * ch * 0.9, hh)
    cols["term15"] = cols["onSurface"]

    return cols

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--image")
    ap.add_argument("--seed")
    ap.add_argument("--mode", default="auto", choices=["auto", "dark", "light"])
    ap.add_argument("--out")
    ap.add_argument("--print", dest="do_print", action="store_true")
    args = ap.parse_args()

    seed_rgb, lum = (None, 0.5)
    if args.seed:
        seed_rgb = parse_hex(args.seed)
    else:
        if not args.image or not os.path.exists(args.image):
            sys.exit("falta --image o --seed")
        pixels, lum = load_pixels(args.image)
        seed_rgb = pick_seed(pixels)

    mode = args.mode
    if mode == "auto":
        mode = "light" if lum > 0.58 else "dark"

    cols = scheme(seed_rgb, mode)
    data = {
        "name": "dynamic",
        "flavour": "dynamic",
        "mode": mode,
        "seed": "#%02x%02x%02x" % seed_rgb,
        "wallpaper": os.path.abspath(args.image) if args.image else "",
        "colours": cols,
    }

    if args.do_print:
        for k, v in cols.items():
            print("%-22s #%s" % (k, v))

    if args.out:
        tmp = args.out + ".tmp"
        with open(tmp, "w") as fh:
            json.dump(data, fh, indent=2)
            fh.write("\n")
        os.replace(tmp, args.out)

if __name__ == "__main__":
    main()
