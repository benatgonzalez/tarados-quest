#!/usr/bin/env python3
"""Reusable Hi-Bit CPS-1 Sprite Processor for Tarados Quest (1920x1080 Full HD native).

Processes Nano Banana 3 / PhotoCraft-graded sprite strips and portraits into uniform 640x480
bottom-center-anchored sheets (kept under 4096 px wide for OpenGL 3 Compatibility, e.g. 6x10 = 3840x4800 px) with:
  - Hard binary alpha (alpha < 128 -> 0, >= 128 -> 255)
  - Consistent Image.NEAREST scaling calibrated to target standing height
  - Semantic 4-tone ramp color remapping from the hero's locked palette JSON
  - Crisp dark tinted outlines (never pure #000000)
  - Distinct Lv. 0 -> Lv. 3 Overcharge armor tier variations + Triforce halo
  - 128x128 px 16-color Nearest-filtered arcade HUD portrait
"""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from typing import Dict, List, Sequence, Tuple

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def hex_to_rgba(hex_str: str) -> Tuple[int, int, int, int]:
    cleaned = hex_str.strip().lstrip("#")
    return (
        int(cleaned[0:2], 16),
        int(cleaned[2:4], 16),
        int(cleaned[4:6], 16),
        255,
    )


def load_palette_groups(palette_path: Path) -> Dict[str, List[Tuple[int, int, int, int]]]:
    data = json.loads(palette_path.read_text(encoding="utf-8"))
    groups: Dict[str, List[Tuple[int, int, int, int]]] = {}
    for key, hex_list in data.get("groups", {}).items():
        groups[key] = [hex_to_rgba(h) for h in hex_list]
    return groups


def rgb_to_hsv_np(rgb: np.ndarray) -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Vectorized RGB (0..255 uint8) -> H (0..360), S (0..1), V (0..1)."""
    arr = rgb.astype(np.float32) / 255.0
    r, g, b = arr[:, 0], arr[:, 1], arr[:, 2]
    cmax = np.maximum(np.maximum(r, g), b)
    cmin = np.minimum(np.minimum(r, g), b)
    delta = cmax - cmin

    h = np.zeros_like(cmax)
    nz = delta > 1e-6
    mask_r = nz & (cmax == r)
    mask_g = nz & (cmax == g)
    mask_b = nz & (cmax == b)
    h[mask_r] = (60.0 * (((g[mask_r] - b[mask_r]) / delta[mask_r]) % 6.0))
    h[mask_g] = (60.0 * (((b[mask_g] - r[mask_g]) / delta[mask_g]) + 2.0))
    h[mask_b] = (60.0 * (((r[mask_b] - g[mask_b]) / delta[mask_b]) + 4.0))
    h = np.mod(h, 360.0)

    s = np.where(cmax > 1e-6, delta / np.maximum(cmax, 1e-6), 0.0)
    v = cmax
    return h, s, v


def pick_ramp_step(v: np.ndarray, ramp: Sequence[Tuple[int, int, int, int]], v_min: float, v_max: float) -> np.ndarray:
    """Maps scalar values v in [v_min, v_max] onto a dark->light ordered RGBA ramp."""
    norm = np.clip((v - v_min) / max(1e-4, v_max - v_min), 0.0, 0.9999)
    idx = (norm * len(ramp)).astype(np.int32)
    lut = np.array(ramp, dtype=np.uint8)
    return lut[idx]


def slice_strip(path: Path, frame_w: int) -> List[Image.Image]:
    im = Image.open(path).convert("RGBA")
    arr = np.array(im)
    # Enforce hard binary alpha immediately
    arr[:, :, 3] = np.where(arr[:, :, 3] >= 128, 255, 0).astype(np.uint8)
    arr[arr[:, :, 3] == 0, :3] = 0
    clean = Image.fromarray(arr, mode="RGBA")
    count = max(1, clean.width // frame_w)
    frames: List[Image.Image] = []
    for i in range(count):
        frames.append(clean.crop((i * frame_w, 0, (i + 1) * frame_w, clean.height)))
    return frames


def measure_idle_reference(idle_frames: Sequence[Image.Image]) -> Tuple[float, float]:
    """Returns (median_height_px, median_center_x_px) of opaque pixels in Idle frames."""
    heights: List[int] = []
    centers: List[float] = []
    for frame in idle_frames:
        arr = np.array(frame)
        ys, xs = np.where(arr[:, :, 3] >= 128)
        if len(ys) > 0:
            heights.append(int(ys.max() - ys.min() + 1))
            centers.append(float(xs.min() + xs.max()) * 0.5)
    return float(np.median(heights)), float(np.median(centers))


def remap_nat_frame_colors(
    frame: Image.Image,
    tier: int,
    groups: Dict[str, List[Tuple[int, int, int, int]]],
    is_magic_frame: bool = False,
) -> Image.Image:
    """Remaps raw sprite pixels onto Ñat's locked 4-tone White/Gold/Espresso palette."""
    arr = np.array(frame.convert("RGBA"))
    mask = arr[:, :, 3] >= 128
    if not np.any(mask):
        return frame

    # Ordered dark -> light ramps
    outline_dark = groups["outlines"][0]
    white_ramp = list(reversed(groups["white_robe"]))       # shad -> mid -> base -> hi
    gold_ramp = list(reversed(groups["radiant_gold"]))      # shad -> mid -> base -> hi
    espresso_ramp = list(reversed(groups["espresso_brown"]))  # dark -> base -> hi
    skin_ramp = list(reversed(groups["skin_stubble"]))      # stubble -> mid -> base -> hi
    hair_dark = groups["hair"][0]
    hair_hi = groups["hair"][1]
    magic_glow = groups["magic_steam"][1]
    magic_core = groups["magic_steam"][0]

    pix = arr[mask][:, :3]
    h, s, v = rgb_to_hsv_np(pix)
    out_rgba = np.zeros((pix.shape[0], 4), dtype=np.uint8)
    assigned = np.zeros(pix.shape[0], dtype=bool)

    # 1. Bright magic / crystal / white spell bursts
    m_crystal = (h >= 165.0) & (h <= 225.0) & (v >= 0.65)
    if np.any(m_crystal):
        out_rgba[m_crystal] = pick_ramp_step(v[m_crystal], [gold_ramp[2], gold_ramp[3], magic_glow, magic_core], 0.65, 1.0)
        assigned |= m_crystal

    m_spell_white = (~assigned) & (s < 0.14) & (v >= 0.90)
    if np.any(m_spell_white):
        if is_magic_frame:
            out_rgba[m_spell_white] = magic_core
        else:
            out_rgba[m_spell_white] = white_ramp[3]
        assigned |= m_spell_white

    m_violet_glow = (~assigned) & (h >= 245.0) & (h <= 285.0) & (v >= 0.87)
    if np.any(m_violet_glow):
        out_rgba[m_violet_glow] = pick_ramp_step(v[m_violet_glow], [gold_ramp[2], gold_ramp[3], magic_glow], 0.87, 1.0)
        assigned |= m_violet_glow

    # 2. Existing yellow/gold trim
    m_gold = (~assigned) & (h >= 34.0) & (h <= 65.0) & (s >= 0.35)
    if np.any(m_gold):
        out_rgba[m_gold] = pick_ramp_step(v[m_gold], gold_ramp, 0.50, 1.0)
        assigned |= m_gold

    # 3. Skin & face highlights
    m_skin = (~assigned) & (h <= 34.0) & (s >= 0.20) & (s <= 0.62) & (v >= 0.45)
    if np.any(m_skin):
        if tier >= 3:
            # Lv.3 Overcharge: glowing golden eyes on brightest skin/eye highlight specks
            eye_glow = m_skin & (v >= 0.86)
            skin_norm = m_skin & (~eye_glow)
            out_rgba[skin_norm] = pick_ramp_step(v[skin_norm], skin_ramp, 0.50, 0.85)
            out_rgba[eye_glow] = magic_glow
        else:
            out_rgba[m_skin] = pick_ramp_step(v[m_skin], skin_ramp, 0.50, 0.85)
        assigned |= m_skin

    # 4. Dark espresso leather / boots / staff / belt / book cover
    m_leather = (~assigned) & (h >= 5.0) & (h <= 45.0) & (s >= 0.50) & (v <= 0.42)
    if np.any(m_leather):
        if tier >= 2:
            # Lv.2+ ornate gilded belt/staff accents on mid-bright leather
            hi_leather = m_leather & (v >= 0.22)
            dk_leather = m_leather & (~hi_leather)
            out_rgba[dk_leather] = pick_ramp_step(v[dk_leather], espresso_ramp, 0.08, 0.22)
            out_rgba[hi_leather] = espresso_ramp[2] if tier == 2 else gold_ramp[1]
        else:
            out_rgba[m_leather] = pick_ramp_step(v[m_leather], espresso_ramp, 0.08, 0.30)
        assigned |= m_leather

    # 5. Beard / hair / neutral greys -> Ñat's espresso hair, stubble & book pages
    m_neutral = (~assigned) & (s < 0.22)
    if np.any(m_neutral):
        m_paper = m_neutral & (v >= 0.80)
        m_hair = m_neutral & (~m_paper)
        out_rgba[m_paper] = white_ramp[2]
        out_rgba[m_hair] = pick_ramp_step(v[m_hair], [outline_dark, hair_dark, hair_hi, skin_ramp[0]], 0.20, 0.78)
        assigned |= m_neutral

    # 6. Primary outer hood & robe (blues/indigos H ~ 220..275) -> Pure White 4-tone ramp
    m_robe = (~assigned) & (h >= 210.0) & (h <= 275.0)
    if np.any(m_robe):
        if tier == 0:
            ramp = [white_ramp[0], white_ramp[1], white_ramp[2], white_ramp[2]]
        elif tier == 1:
            ramp = white_ramp
        elif tier == 2:
            ramp = [white_ramp[1], white_ramp[2], white_ramp[3], white_ramp[3]]
        else:
            ramp = [white_ramp[1], white_ramp[2], white_ramp[3], magic_core]
        out_rgba[m_robe] = pick_ramp_step(v[m_robe], ramp, 0.25, 0.88)
        assigned |= m_robe

    # 7. Inner tunic / mantle (magentas/reds H ~ 275..360 or < 15) -> Evolves Lv.0 -> Lv.3!
    m_tunic = ~assigned
    if np.any(m_tunic):
        if tier == 0:
            # Lv.0: Espresso-brown traveler tunic
            out_rgba[m_tunic] = pick_ramp_step(v[m_tunic], [espresso_ramp[0], espresso_ramp[1], espresso_ramp[2], gold_ramp[0]], 0.32, 0.72)
        elif tier == 1:
            # Lv.1: Crisp white acolyte tunic with gold edge trim
            out_rgba[m_tunic] = pick_ramp_step(v[m_tunic], [white_ramp[0], white_ramp[1], white_ramp[2], gold_ramp[2]], 0.32, 0.72)
        elif tier == 2:
            # Lv.2: High White Mage gilded vestments
            out_rgba[m_tunic] = pick_ramp_step(v[m_tunic], gold_ramp, 0.35, 0.72)
        else:
            # Lv.3: Radiant Arch-Mage blazing gold-white regalia
            out_rgba[m_tunic] = pick_ramp_step(v[m_tunic], [gold_ramp[1], gold_ramp[2], gold_ramp[3], magic_core], 0.35, 0.72)

    arr[mask] = out_rgba
    return Image.fromarray(arr, mode="RGBA")


def add_pixel_outline(arr: np.ndarray, outline_rgba: Tuple[int, int, int, int]) -> np.ndarray:
    """Adds a crisp 1 px dark tinted outline around opaque pixels."""
    opaque = arr[:, :, 3] >= 128
    h, w = opaque.shape
    dilated = np.zeros_like(opaque)
    dilated[1:, :] |= opaque[:-1, :]
    dilated[:-1, :] |= opaque[1:, :]
    dilated[:, 1:] |= opaque[:, :-1]
    dilated[:, :-1] |= opaque[:, 1:]
    border = dilated & (~opaque)
    out = arr.copy()
    out[border] = outline_rgba
    return out


def add_tier_accents_and_halo(
    cell_arr: np.ndarray,
    tier: int,
    groups: Dict[str, List[Tuple[int, int, int, int]]],
) -> np.ndarray:
    """Applies armor tier highlights (Lv.1-3) and Lv.3 Triforce halo behind shoulders."""
    if tier == 0:
        return cell_arr

    out = cell_arr.copy()
    opaque = out[:, :, 3] >= 128
    ys, xs = np.where(opaque)
    if len(ys) == 0:
        return out

    gold_hi = groups["radiant_gold"][0]
    gold_base = groups["radiant_gold"][1]
    gold_mid = groups["radiant_gold"][2]
    outline_dark = groups["outlines"][0]
    magic_glow = groups["magic_steam"][1]

    if tier >= 1:
        # Crisp golden shoulder/collar trim on top-edge interior pixels
        top_edge = opaque.copy()
        top_edge[1:, :] &= ~opaque[:-1, :]
        top_band = top_edge & (np.arange(out.shape[0])[:, None] <= ys.min() + 58)
        # Only tint bright robe top edges, avoiding face/outline
        bright = (out[:, :, 0].astype(np.int32) + out[:, :, 1].astype(np.int32) + out[:, :, 2].astype(np.int32)) >= 620
        trim_mask = top_band & bright
        out[trim_mask] = gold_base if tier == 1 else gold_hi

    if tier >= 3:
        # Radiant gold Overcharge rim shimmer around outer border
        dilated = np.zeros_like(opaque)
        dilated[1:, :] |= opaque[:-1, :]
        dilated[:-1, :] |= opaque[1:, :]
        dilated[:, 1:] |= opaque[:, :-1]
        dilated[:, :-1] |= opaque[:, 1:]
        aura_ring = dilated & (~opaque)
        out[aura_ring] = magic_glow

        # Draw crisp pixel-art Triforce halo behind Ñat's upper shoulders/back
        cx = (out.shape[1] // 2) - 26
        cy = max(20, int(ys.max()) - 118)
        _stamp_triforce_halo(out, cx, cy, gold_hi, gold_base, gold_mid, outline_dark)

    return out


def _stamp_triforce_halo(
    canvas: np.ndarray,
    cx: int,
    cy: int,
    gold_hi: Tuple[int, int, int, int],
    gold_base: Tuple[int, int, int, int],
    gold_mid: Tuple[int, int, int, int],
    outline_dark: Tuple[int, int, int, int],
) -> None:
    """Stamps a crisp 19x17 pixel-grid Triforce halo behind transparent background pixels."""
    h, w, _ = canvas.shape
    halo_pixels: List[Tuple[int, int, Tuple[int, int, int, int]]] = []
    # 3 crisp triangles forming a 18x16 Triforce emblem
    tris = [(0, -8), (-5, 0), (5, 0)]
    for tx, ty in tris:
        for row in range(8):
            half_w = row // 2 + 1
            for dx in range(-half_w, half_w + 1):
                px = cx + tx + dx
                py = cy + ty + row
                col = gold_hi if row < 3 else (gold_base if row < 6 else gold_mid)
                halo_pixels.append((px, py, col))

    # Draw halo ONLY on transparent pixels so it sits cleanly behind Ñat
    halo_mask = np.zeros((h, w), dtype=bool)
    for px, py, col in halo_pixels:
        if 1 <= px < w - 1 and 1 <= py < h - 1 and canvas[py, px, 3] == 0:
            canvas[py, px] = col
            halo_mask[py, px] = True

    # 1 px dark tinted outline around halo where canvas is still transparent
    for py in range(1, h - 1):
        for px in range(1, w - 1):
            if canvas[py, px, 3] == 0:
                if halo_mask[py - 1, px] or halo_mask[py + 1, px] or halo_mask[py, px - 1] or halo_mask[py, px + 1]:
                    canvas[py, px] = outline_dark


def place_in_uniform_cell(
    scaled_frame: Image.Image,
    anchor_x_scaled: float,
    cell_w: int,
    cell_h: int,
    outline_rgba: Tuple[int, int, int, int],
    tier: int,
    groups: Dict[str, List[Tuple[int, int, int, int]]],
) -> Image.Image:
    """Anchors a scaled frame to bottom-center (cell_w/2, cell_h-2) and adds 1px outline."""
    arr = np.array(scaled_frame)
    ys, xs = np.where(arr[:, :, 3] >= 128)
    cell = np.zeros((cell_h, cell_w, 4), dtype=np.uint8)
    if len(ys) == 0:
        return Image.fromarray(cell, mode="RGBA")

    y_bot = int(ys.max())
    # Keep 1 px padding at top/bottom for 1 px dark outline
    dst_bot = cell_h - 2
    dy = dst_bot - y_bot
    dx = (cell_w // 2) - int(round(anchor_x_scaled))

    src_y0 = max(0, 1 - dy)
    src_y1 = min(arr.shape[0], (cell_h - 1) - dy)
    src_x0 = max(0, 1 - dx)
    src_x1 = min(arr.shape[1], (cell_w - 1) - dx)

    if src_y1 > src_y0 and src_x1 > src_x0:
        cell[src_y0 + dy : src_y1 + dy, src_x0 + dx : src_x1 + dx] = arr[src_y0:src_y1, src_x0:src_x1]

    cell = add_pixel_outline(cell, outline_rgba)
    cell = add_tier_accents_and_halo(cell, tier, groups)
    return Image.fromarray(cell, mode="RGBA")


def build_nat_cell_mapping(strips: Dict[str, List[Image.Image]]) -> List[Tuple[str, int, bool]]:
    """Maps the 56 cells (8x7) of nat.tscn AnimationPlayer onto LuizMelo Wizard Pack frames.
    Tuple: (strip_name, frame_index, is_magic_frame)
    """
    return [
        # 0..3: idle
        ("Idle", 0, False), ("Idle", 1, False), ("Idle", 2, False), ("Idle", 3, False),
        # 4..7: idle_personality (inspecting floating tome / watch)
        ("Idle", 4, False), ("Idle", 5, False), ("Idle", 4, False), ("Idle", 2, False),
        # 8..13: walk
        ("Run", 0, False), ("Run", 1, False), ("Run", 2, False),
        ("Run", 4, False), ("Run", 5, False), ("Run", 6, False),
        # 14..15: dash
        ("Run", 3, False), ("Run", 7, False),
        # 16..17: jump_rise
        ("Jump", 0, False), ("Jump", 1, False),
        # 18..19: jump_fall
        ("Fall", 0, False), ("Fall", 1, False),
        # 20: land
        ("Hit", 1, False),
        # 21..23: attack_1 (Staff Poke)
        ("Attack2", 0, False), ("Attack2", 1, False), ("Attack2", 2, False),
        # 24..26: attack_2 (Golden Sweep)
        ("Attack1", 1, False), ("Attack1", 4, True), ("Attack1", 5, True),
        # 27..29: attack_3 (Triforce Pulse)
        ("Attack1", 2, False), ("Attack1", 5, True), ("Attack1", 6, True),
        # 30..31: attack_hold_charge
        ("Attack2", 3, True), ("Attack2", 4, True),
        # 32..34: attack_hold_release (Sacred Light Beam)
        ("Attack2", 5, True), ("Attack2", 6, True), ("Attack2", 7, True),
        # 35..36: attack_dash
        ("Run", 3, False), ("Attack2", 2, False),
        # 37..39: attack_air
        ("Jump", 1, False), ("Attack2", 4, True), ("Fall", 0, False),
        # 40..42: attack_anti_air
        ("Jump", 0, False), ("Attack1", 0, False), ("Attack1", 2, False),
        # 43..45: special_35 (Sanctuary Nova)
        ("Attack1", 0, False), ("Attack1", 6, True), ("Attack1", 7, True),
        # 46..47: duo_callout
        ("Idle", 5, False), ("Attack2", 4, True),
        # 48..50: ultimate_solo (Fashionably Late)
        ("Idle", 4, False), ("Attack1", 1, False), ("Attack1", 7, True),
        # 51: hurt
        ("Hit", 2, False),
        # 52: knockdown
        ("Death", 4, False),
        # 53: getup
        ("Death", 3, False),
        # 54: intro
        ("Run", 4, False),
        # 55: victory
        ("Attack1", 0, False),
    ]


def export_arcade_portrait(portrait_path: Path, out_path: Path, size: int = 128, colors: int = 16) -> None:
    """Exports a crisp 128x128 px 16-color arcade portrait using Image.NEAREST."""
    im = Image.open(portrait_path).convert("RGBA")
    small = im.resize((size, size), Image.NEAREST)
    rgb = small.convert("RGB")
    quantized = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    final_rgba = quantized.convert("RGBA")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    final_rgba.save(out_path)


def process_hero(args: argparse.Namespace) -> None:
    input_dir = Path(args.input_dir)
    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)
    groups = load_palette_groups(Path(args.palette))
    outline_rgba = groups["outlines"][0]

    strip_files = sorted(input_dir.glob("*.png"))
    if not strip_files:
        raise FileNotFoundError(f"No PNG strips found in {input_dir}")

    widths = [Image.open(p).width for p in strip_files]
    frame_w = args.frame_width if args.frame_width > 0 else math.gcd(*widths)
    strips: Dict[str, List[Image.Image]] = {p.stem: slice_strip(p, frame_w) for p in strip_files}

    if "Idle" not in strips:
        raise KeyError(f"Expected Idle.png in {input_dir}")
    idle_h, idle_cx = measure_idle_reference(strips["Idle"])
    scale = float(args.target_height) / idle_h
    scaled_cx = idle_cx * scale

    print(f"[{args.hero}] frame_w={frame_w}, idle_h={idle_h:.1f}px, scale={scale:.4f} -> target={args.target_height}px")

    # Pre-scale all frames uniformly with Image.NEAREST
    scaled_strips: Dict[str, List[Image.Image]] = {}
    for name, frames in strips.items():
        scaled_list: List[Image.Image] = []
        for f in frames:
            nw = max(1, int(round(f.width * scale)))
            nh = max(1, int(round(f.height * scale)))
            sf = f.resize((nw, nh), Image.NEAREST)
            # Re-verify binary alpha after NEAREST
            sarr = np.array(sf)
            sarr[:, :, 3] = np.where(sarr[:, :, 3] >= 128, 255, 0).astype(np.uint8)
            scaled_list.append(Image.fromarray(sarr, mode="RGBA"))
        scaled_strips[name] = scaled_list

    mapping = build_nat_cell_mapping(scaled_strips)
    cols = max(1, min(6, 4095 // args.cell_w))
    rows = math.ceil(len(mapping) / cols)
    sheet_w = cols * args.cell_w
    sheet_h = rows * args.cell_h
    if sheet_w >= 4096:
        raise ValueError(f"Sheet width {sheet_w}px exceeds safe <4096px OpenGL 3 Compatibility limit")

    for tier in range(4):
        sheet = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
        for cell_idx, (strip_name, f_idx, is_magic) in enumerate(mapping):
            src_list = scaled_strips[strip_name]
            src_frame = src_list[min(f_idx, len(src_list) - 1)]
            recolored = remap_nat_frame_colors(src_frame, tier, groups, is_magic_frame=is_magic)
            cell_img = place_in_uniform_cell(
                recolored,
                scaled_cx,
                args.cell_w,
                args.cell_h,
                outline_rgba,
                tier,
                groups,
            )
            gx = (cell_idx % cols) * args.cell_w
            gy = (cell_idx // cols) * args.cell_h
            sheet.paste(cell_img, (gx, gy))

        out_sheet = output_dir / f"{args.hero}_lv{tier}_sheet.png"
        sheet.save(out_sheet)
        print(f"  wrote {out_sheet} ({sheet.size[0]}x{sheet.size[1]})")

    if args.portrait and Path(args.portrait).exists():
        out_portrait = output_dir / "portrait.png"
        export_arcade_portrait(Path(args.portrait), out_portrait, size=128, colors=16)
        print(f"  wrote {out_portrait} (128x128, 16 colors)")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Tarados Quest CPS-1 Sprite Processor (1920x1080)")
    parser.add_argument("--hero", default="nat")
    parser.add_argument("--input-dir", default=str(ROOT / "assets" / "raw_packs" / "nat_base" / "graded"))
    parser.add_argument("--portrait", default=str(ROOT / "assets" / "raw_packs" / "nat_portrait_graded.png"))
    parser.add_argument("--palette", default=str(ROOT / "tools" / "sprite_pipeline" / "palettes" / "nat_palette.json"))
    parser.add_argument("--output-dir", default=str(ROOT / "assets" / "sprites" / "heroes" / "nat"))
    parser.add_argument("--target-height", type=int, default=415)
    parser.add_argument("--cell-w", type=int, default=640)
    parser.add_argument("--cell-h", type=int, default=480)
    parser.add_argument("--frame-width", type=int, default=0, help="0 = auto-detect via GCD of strip widths")
    return parser.parse_args()


if __name__ == "__main__":
    process_hero(parse_args())
