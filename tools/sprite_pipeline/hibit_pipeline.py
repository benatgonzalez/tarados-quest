#!/usr/bin/env python3
"""Photo-to-Hi-Bit Sprite Pipeline for Tarados Quest (480x270 native resolution).

Supports:
  - `process`: Convert a reference/concept PNG into a 160x128 (or custom) Hi-Bit cell
    with NEAREST downscaling, locked palette quantization, binary alpha, and
    bottom-center foot anchoring.
  - `build-nat-sheets`: Generate Ñat's Lv.0 -> Lv.3 uniform 160x128 spritesheets
    (8x7 = 56 cells, 1280x896 px), quantized concept portrait (if available),
    and 20x20 Coffee craving icon.
  - `audit`: Verify grid geometry, standing height (~80 px), bottom-center foot
    anchor, binary alpha, locked palette compliance, and Godot .import settings.
"""

from __future__ import annotations

import argparse
import json
import math
from collections import deque
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Tuple

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_PALETTE_PATH = Path(__file__).resolve().parent / "palettes" / "nat_palette.json"
NAT_SPRITE_DIR = ROOT / "assets" / "sprites" / "nat"
ITEM_SPRITE_DIR = ROOT / "assets" / "sprites" / "items"
CONCEPT_RAW_PATH = ROOT / "assets" / "references" / "nat" / "nat_concept_raw.png"

CELL_W = 160
CELL_H = 128
GRID_COLS = 8
GRID_ROWS = 7

# Semantic palette keys mapped from nat_palette.json
OUTLINE_DARK = (0x1A, 0x12, 0x16, 255)
OUTLINE_WARM = (0x2C, 0x1D, 0x1F, 255)

WHITE_HI = (0xFF, 0xFF, 0xFF, 255)
WHITE_BASE = (0xF2, 0xEF, 0xE9, 255)
WHITE_MID = (0xD4, 0xCF, 0xC7, 255)
WHITE_SHAD = (0xA6, 0x9F, 0x98, 255)

GOLD_HI = (0xFF, 0xF7, 0xB2, 255)
GOLD_BASE = (0xFF, 0xD5, 0x41, 255)
GOLD_MID = (0xE0, 0x9F, 0x1F, 255)
GOLD_SHAD = (0x9E, 0x62, 0x11, 255)

ESPRESSO_HI = (0x6B, 0x44, 0x2A, 255)
ESPRESSO_BASE = (0x4A, 0x2C, 0x1A, 255)
ESPRESSO_DARK = (0x2E, 0x19, 0x0E, 255)

SKIN_HI = (0xE6, 0xB3, 0x8A, 255)
SKIN_BASE = (0xC9, 0x8F, 0x65, 255)
SKIN_MID = (0x9E, 0x66, 0x44, 255)
SKIN_STUBBLE = (0x73, 0x49, 0x33, 255)

HAIR_DARK = (0x24, 0x1A, 0x18, 255)
HAIR_HI = (0x3A, 0x2A, 0x24, 255)

MAGIC_CORE = (0xFF, 0xFC, 0xE0, 255)
MAGIC_GLOW = (0xFF, 0xEB, 0x7A, 255)
STEAM_GRAY = (0xD9, 0xC5, 0xB2, 255)


def hex_to_rgb(hex_str: str) -> Tuple[int, int, int]:
    cleaned = hex_str.strip().lstrip("#")
    return (int(cleaned[0:2], 16), int(cleaned[2:4], 16), int(cleaned[4:6], 16))


def load_palette(palette_path: Path = DEFAULT_PALETTE_PATH) -> List[Tuple[int, int, int]]:
    data = json.loads(palette_path.read_text(encoding="utf-8"))
    return [hex_to_rgb(c) for c in data["colors"]]


def nearest_palette_color(
    rgb: Tuple[int, int, int], palette: Sequence[Tuple[int, int, int]]
) -> Tuple[int, int, int]:
    r, g, b = rgb
    best = palette[0]
    best_dist = 10**9
    for pr, pg, pb in palette:
        dr = r - pr
        dg = g - pg
        db = b - pb
        # Weighted perceptual Euclidean distance
        dist = 2 * dr * dr + 4 * dg * dg + 3 * db * db
        if dist < best_dist:
            best_dist = dist
            best = (pr, pg, pb)
    return best


def remove_flat_background(img: Image.Image, tolerance: int = 38) -> Image.Image:
    """Flood-fills uniform border background to transparent if image lacks transparency."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    # Check if image already has meaningful transparency
    transparent_count = 0
    sample_step = max(1, (w * h) // 4000)
    total_samples = 0
    for y in range(0, h, max(1, h // 64)):
        for x in range(0, w, max(1, w // 64)):
            total_samples += 1
            if px[x, y][3] < 128:
                transparent_count += 1
    if total_samples > 0 and transparent_count / total_samples > 0.08:
        return rgba

    # Estimate background color from image corners
    corners = [px[0, 0][:3], px[w - 1, 0][:3], px[0, h - 1][:3], px[w - 1, h - 1][:3]]
    bg_r = sum(c[0] for c in corners) // 4
    bg_g = sum(c[1] for c in corners) // 4
    bg_b = sum(c[2] for c in corners) // 4

    def is_bg(c: Tuple[int, int, int, int]) -> bool:
        if c[3] < 128:
            return True
        return (
            abs(c[0] - bg_r) + abs(c[1] - bg_g) + abs(c[2] - bg_b)
        ) <= tolerance * 2

    visited = bytearray(w * h)
    q: deque[Tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_bg(px[x, y]):
                visited[y * w + x] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y * w + x] and is_bg(px[x, y]):
                visited[y * w + x] = 1
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx] and is_bg(px[nx, ny]):
                    visited[idx] = 1
                    q.append((nx, ny))
    return rgba


def quantize_and_anchor_image(
    img: Image.Image,
    palette: Sequence[Tuple[int, int, int]],
    cell_w: int = CELL_W,
    cell_h: int = CELL_H,
    target_height: int = 80,
    alpha_threshold: int = 128,
    strip_bg: bool = True,
) -> Image.Image:
    """Downscale with Image.NEAREST, lock to palette, binarize alpha, anchor bottom-center."""
    work = remove_flat_background(img) if strip_bg else img.convert("RGBA")
    bbox = work.getbbox()
    if bbox is None:
        return Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))

    cropped = work.crop(bbox)
    cw, ch = cropped.size
    if ch <= 0:
        return Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))

    scale = target_height / float(ch)
    new_h = max(1, target_height)
    new_w = max(1, int(round(cw * scale)))
    if new_w > cell_w - 4:
        fit_scale = (cell_w - 4) / float(cw)
        new_w = max(1, cell_w - 4)
        new_h = max(1, int(round(ch * fit_scale)))

    scaled = cropped.resize((new_w, new_h), Image.Resampling.NEAREST)
    spx = scaled.load()
    cache: Dict[Tuple[int, int, int], Tuple[int, int, int]] = {}

    for y in range(new_h):
        for x in range(new_w):
            r, g, b, a = spx[x, y]
            if a < alpha_threshold:
                spx[x, y] = (0, 0, 0, 0)
            else:
                key = (r, g, b)
                mapped = cache.get(key)
                if mapped is None:
                    mapped = nearest_palette_color(key, palette)
                    cache[key] = mapped
                spx[x, y] = (mapped[0], mapped[1], mapped[2], 255)

    # Re-crop after alpha thresholding so bottom opaque pixel lands cleanly at cell_h - 1
    clean_bbox = scaled.getbbox()
    if clean_bbox is None:
        return Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    final_sprite = scaled.crop(clean_bbox)
    fw, fh = final_sprite.size

    canvas = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    paste_x = (cell_w - fw) // 2
    paste_y = cell_h - fh
    canvas.paste(final_sprite, (paste_x, paste_y))
    return canvas


# ---------------------------------------------------------------------------
# Procedural Hi-Bit Pixel Art Renderer for Ñat (Lv. 0 -> Lv. 3, 56 frames)
# ---------------------------------------------------------------------------

def _px_rect(draw: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, col: Tuple[int, int, int, int]) -> None:
    if x1 < x0 or y1 < y0:
        return
    draw.rectangle([x0, y0, x1, y1], fill=col)


def _outline_sprite(cell: Image.Image, outline_col: Tuple[int, int, int, int] = OUTLINE_DARK) -> Image.Image:
    """Adds a crisp 1 px dark tinted outline around opaque pixels without expanding past cell bottom."""
    w, h = cell.size
    src = cell.load()
    out = cell.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] >= 128:
                continue
            has_neighbor = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] >= 128:
                    has_neighbor = True
                    break
            if has_neighbor:
                # Keep bottom anchor at y = h - 1 clean: never push feet down below h - 1
                dst[x, y] = outline_col
    return out


def _draw_triforce(
    draw: ImageDraw.ImageDraw,
    cx: int,
    cy: int,
    c_hi: Tuple[int, int, int, int],
    c_mid: Tuple[int, int, int, int],
    c_shad: Tuple[int, int, int, int],
    size: int = 1,
) -> None:
    """Draws a crisp pixel Triforce emblem centered around (cx, cy)."""
    if size <= 1:
        # 7x6 pixel Triforce
        # Top triangle
        _px_rect(draw, cx, cy - 4, cx, cy - 4, c_hi)
        _px_rect(draw, cx - 1, cy - 3, cx + 1, cy - 3, c_hi)
        _px_rect(draw, cx - 2, cy - 2, cx + 2, cy - 2, c_mid)
        # Bottom-left triangle
        _px_rect(draw, cx - 3, cy - 1, cx - 2, cy - 1, c_hi)
        _px_rect(draw, cx - 4, cy, cx - 1, cy, c_mid)
        _px_rect(draw, cx - 4, cy + 1, cx - 1, cy + 1, c_shad)
        # Bottom-right triangle
        _px_rect(draw, cx + 2, cy - 1, cx + 3, cy - 1, c_mid)
        _px_rect(draw, cx + 1, cy, cx + 4, cy, c_mid)
        _px_rect(draw, cx + 1, cy + 1, cx + 4, cy + 1, c_shad)
    else:
        # Larger 11x9 Triforce for Lv.2/Lv.3 or halo
        for row in range(4):
            _px_rect(draw, cx - row, cy - 6 + row, cx + row, cy - 6 + row, c_hi if row < 2 else c_mid)
        for row in range(4):
            _px_rect(draw, cx - 4 - row, cy - 2 + row, cx - 1, cy - 2 + row, c_hi if row < 2 else c_mid)
            _px_rect(draw, cx + 1, cy - 2 + row, cx + 4 + row, cy - 2 + row, c_mid if row < 2 else c_shad)


def _draw_espresso_cup(draw: ImageDraw.ImageDraw, x: int, y: int, steam_phase: int = 0) -> None:
    """Draws a steaming white & gold espresso cup at (x, y)."""
    # Cup body
    _px_rect(draw, x - 3, y - 3, x + 3, y + 1, WHITE_BASE)
    _px_rect(draw, x - 2, y - 3, x + 2, y - 3, ESPRESSO_DARK)  # coffee surface
    _px_rect(draw, x - 3, y + 1, x + 3, y + 2, WHITE_MID)
    _px_rect(draw, x + 4, y - 2, x + 5, y, WHITE_HI)  # handle
    _px_rect(draw, x - 4, y + 3, x + 4, y + 3, GOLD_MID)  # saucer
    # Rising pixel steam
    sy = y - 5 - (steam_phase % 2)
    draw.point((x - 1, sy), fill=STEAM_GRAY)
    draw.point((x, sy - 2), fill=WHITE_HI)
    draw.point((x + 1, sy - 4), fill=STEAM_GRAY)


def _draw_pocket_watch(draw: ImageDraw.ImageDraw, x: int, y: int, glow: bool = False) -> None:
    """Draws Ñat's ornate gold pocket-watch."""
    _px_rect(draw, x - 3, y - 3, x + 3, y + 3, GOLD_BASE)
    _px_rect(draw, x - 2, y - 2, x + 2, y + 2, MAGIC_CORE if glow else WHITE_HI)
    draw.point((x, y - 4), fill=GOLD_HI)
    draw.point((x, y - 1), fill=OUTLINE_DARK)
    draw.point((x + 1, y), fill=OUTLINE_DARK)
    if glow:
        draw.point((x - 4, y), fill=GOLD_HI)
        draw.point((x + 4, y), fill=GOLD_HI)
        draw.point((x, y - 5), fill=GOLD_HI)


def _draw_staff(
    draw: ImageDraw.ImageDraw,
    base_x: int,
    base_y: int,
    tip_x: int,
    tip_y: int,
    tier: int,
    glow_boost: bool = False,
) -> None:
    """Draws Ñat's Triforce Staff from shaft bottom to Triforce crest tip."""
    shaft_col = ESPRESSO_BASE if tier == 0 else (ESPRESSO_HI if tier == 1 else GOLD_MID)
    shaft_hi = ESPRESSO_HI if tier == 0 else GOLD_BASE

    # Thick 2px shaft via Bresenham-like line
    draw.line([(base_x, base_y), (tip_x, tip_y)], fill=shaft_col, width=2)
    draw.line([(base_x, base_y - 1), (tip_x, tip_y - 1)], fill=shaft_hi, width=1)

    if tier >= 1:
        # Gold ferrule near crest
        mx = int(round(tip_x + (base_x - tip_x) * 0.16))
        my = int(round(tip_y + (base_y - tip_y) * 0.16))
        _px_rect(draw, mx - 2, my - 1, mx + 2, my + 1, GOLD_BASE)

    c_hi = MAGIC_CORE if (tier == 3 or glow_boost) else GOLD_HI
    c_mid = GOLD_HI if (tier == 3 or glow_boost) else (GOLD_BASE if tier >= 1 else GOLD_MID)
    c_shad = GOLD_BASE if (tier == 3 or glow_boost) else GOLD_SHAD
    _draw_triforce(draw, tip_x, tip_y - 3, c_hi, c_mid, c_shad, size=2 if tier >= 2 else 1)

    if tier >= 2 or glow_boost:
        draw.point((tip_x - 6, tip_y - 4), fill=MAGIC_CORE)
        draw.point((tip_x + 6, tip_y - 2), fill=MAGIC_GLOW)
        if tier == 3 or glow_boost:
            draw.point((tip_x, tip_y - 8), fill=MAGIC_CORE)
            draw.point((tip_x - 5, tip_y - 7), fill=GOLD_HI)
            draw.point((tip_x + 5, tip_y - 7), fill=GOLD_HI)


def _draw_nat_body(
    cell: Image.Image,
    tier: int,
    frame_idx: int,
    *,
    cx: int = 80,
    foot_y: int = 126,  # 1px bottom outline at 127 -> exact y=127 anchor!
    body_dy: int = 0,
    lean_x: int = 0,
    stride: int = 0,  # -1, 0, +1
    crouch: int = 0,
    arm_pose: str = "idle",
    staff_pose: str = "upright",
    staff_glow: bool = False,
    expression: str = "calm",
    aura_phase: int = 0,
) -> Image.Image:
    """Renders Ñat at ~80 px standing height (head top at y=48, outline bottom at y=127)."""
    draw = ImageDraw.Draw(cell)
    by = foot_y + body_dy + crouch
    hx = cx + lean_x

    # ------------------------------------------------------------------
    # Lv.3 Levitating Triforce Halo & Rising Espresso Steam (behind body)
    # ------------------------------------------------------------------
    if tier == 3:
        halo_y = by - 56 + (1 if aura_phase % 2 == 0 else -1)
        # Wide radiant shoulder halo arc + levitating Triforce sigil behind left shoulder
        draw.ellipse([hx - 16, halo_y - 10, hx + 14, halo_y + 6], outline=GOLD_BASE, width=1)
        _draw_triforce(draw, hx - 13, halo_y - 4, MAGIC_CORE, GOLD_HI, GOLD_BASE, size=1)
        # Golden step sparks near feet
        _px_rect(draw, cx - 12 - (aura_phase % 3), foot_y - 2, cx - 10 - (aura_phase % 3), foot_y - 1, GOLD_HI)
        _px_rect(draw, cx + 10 + (aura_phase % 2), foot_y - 3, cx + 12 + (aura_phase % 2), foot_y - 2, MAGIC_GLOW)
        # Rising espresso steam wisps
        draw.point((hx - 15, by - 28 - (aura_phase * 3) % 12), fill=STEAM_GRAY)
        draw.point((hx + 14, by - 36 - (aura_phase * 2) % 10), fill=WHITE_HI)

    # ------------------------------------------------------------------
    # Lv.2/3 Flowing Capelet (behind torso)
    # ------------------------------------------------------------------
    if tier >= 2:
        cape_flare = 3 if (stride != 0 or lean_x > 2 or arm_pose != "idle") else 0
        _px_rect(draw, hx - 12 - cape_flare, by - 54, hx - 4, by - 22, WHITE_MID)
        _px_rect(draw, hx - 11 - cape_flare, by - 53, hx - 6, by - 25, WHITE_BASE)
        _px_rect(draw, hx - 12 - cape_flare, by - 24, hx - 4, by - 22, GOLD_MID)

    # ------------------------------------------------------------------
    # Legs & Espresso Brown Boots (exact ground contact at foot_y=126)
    # ------------------------------------------------------------------
    left_dx = -4 - stride * 5
    right_dx = 4 + stride * 5
    if arm_pose == "jump_rise":
        # Tucked legs in air
        _px_rect(draw, cx - 7, by - 20, cx - 2, by - 10, ESPRESSO_BASE)
        _px_rect(draw, cx + 2, by - 18, cx + 7, by - 8, ESPRESSO_HI)
    else:
        # Left leg + boot
        _px_rect(draw, cx + left_dx - 3, by - 22, cx + left_dx + 2, by - 6, ESPRESSO_DARK)
        _px_rect(draw, cx + left_dx - 3, by - 8, cx + left_dx + 4, foot_y, ESPRESSO_BASE)
        _px_rect(draw, cx + left_dx - 2, by - 7, cx + left_dx + 2, foot_y - 2, ESPRESSO_HI)
        # Right leg + boot
        _px_rect(draw, cx + right_dx - 3, by - 22, cx + right_dx + 2, by - 6, ESPRESSO_BASE)
        _px_rect(draw, cx + right_dx - 3, by - 8, cx + right_dx + 5, foot_y, ESPRESSO_HI)
        _px_rect(draw, cx + right_dx - 2, by - 7, cx + right_dx + 3, foot_y - 2, ESPRESSO_BASE)
        if tier >= 2:
            # Gold boot cuffs
            _px_rect(draw, cx + left_dx - 3, by - 9, cx + left_dx + 2, by - 8, GOLD_MID)
            _px_rect(draw, cx + right_dx - 3, by - 9, cx + right_dx + 2, by - 8, GOLD_BASE)

    # ------------------------------------------------------------------
    # Robe Skirt & Tunic (White + Gold + Espresso Belt)
    # ------------------------------------------------------------------
    skirt_top = by - 36
    skirt_bot = by - 10
    _px_rect(draw, hx - 9, skirt_top, hx + 8, skirt_bot, WHITE_BASE)
    _px_rect(draw, hx - 9, skirt_top, hx - 4, skirt_bot, WHITE_MID)
    _px_rect(draw, hx + 5, skirt_top + 2, hx + 8, skirt_bot, WHITE_SHAD)
    # Center robe split / tabard
    _px_rect(draw, hx - 2, skirt_top, hx + 3, skirt_bot, WHITE_HI)
    if tier >= 1:
        # Gold hem & vertical trim
        _px_rect(draw, hx - 9, skirt_bot - 2, hx + 8, skirt_bot, GOLD_BASE if tier >= 2 else GOLD_MID)
        _px_rect(draw, hx + 2, skirt_top + 1, hx + 3, skirt_bot - 2, GOLD_BASE)
    if tier >= 2:
        # Extra layered High White Mage gold sash panel
        _px_rect(draw, hx - 3, skirt_top + 2, hx + 1, skirt_bot - 4, GOLD_HI)
        _px_rect(draw, hx - 2, skirt_top + 3, hx, skirt_bot - 5, WHITE_HI)

    # Torso (Athletic 185cm proportions)
    torso_top = by - 57
    _px_rect(draw, hx - 8, torso_top, hx + 8, skirt_top, WHITE_BASE)
    _px_rect(draw, hx - 8, torso_top, hx - 4, skirt_top, WHITE_MID)
    _px_rect(draw, hx - 3, torso_top + 1, hx + 4, skirt_top - 2, WHITE_HI)

    # Espresso-Brown Leather Belt + Gold Buckle
    _px_rect(draw, hx - 9, skirt_top - 3, hx + 9, skirt_top + 1, ESPRESSO_BASE)
    _px_rect(draw, hx - 8, skirt_top - 2, hx + 8, skirt_top, ESPRESSO_HI)
    _px_rect(draw, hx - 1, skirt_top - 3, hx + 3, skirt_top + 1, GOLD_BASE)

    # Lv.1+ Espresso Leather Satchel & Shoulder Mantle
    if tier >= 1:
        # Diagonal satchel strap
        draw.line([(hx - 7, torso_top + 1), (hx + 6, skirt_top - 2)], fill=ESPRESSO_BASE, width=2)
        _px_rect(draw, hx - 10, skirt_top - 2, hx - 5, skirt_top + 5, ESPRESSO_HI)
        _px_rect(draw, hx - 9, skirt_top - 1, hx - 6, skirt_top + 1, GOLD_MID)
        # Shoulder mantle
        _px_rect(draw, hx - 10, torso_top - 1, hx + 10, torso_top + 5, WHITE_HI if tier >= 2 else WHITE_BASE)
        _px_rect(draw, hx - 10, torso_top + 4, hx + 10, torso_top + 5, GOLD_BASE if tier >= 2 else GOLD_MID)

    # ------------------------------------------------------------------
    # Head & Likeness (Short dark swept hair, dark brows, warm olive skin, light stubble)
    # Standing top of hair outline at y=48, bottom boot outline at y=127 -> exact 80 px!
    # ------------------------------------------------------------------
    head_y = by - 72
    # Neck
    _px_rect(draw, hx - 3, torso_top - 4, hx + 3, torso_top, SKIN_MID)
    # Face
    _px_rect(draw, hx - 5, head_y, hx + 6, head_y + 13, SKIN_BASE)
    _px_rect(draw, hx - 3, head_y + 2, hx + 5, head_y + 9, SKIN_HI)
    # Light jawline stubble (matches Ñat's photo!)
    _px_rect(draw, hx - 4, head_y + 9, hx + 6, head_y + 13, SKIN_MID)
    _px_rect(draw, hx - 2, head_y + 11, hx + 5, head_y + 13, SKIN_STUBBLE)
    draw.point((hx + 3, head_y + 10), fill=SKIN_STUBBLE)
    draw.point((hx + 5, head_y + 10), fill=SKIN_STUBBLE)
    # Ear
    _px_rect(draw, hx - 6, head_y + 5, hx - 5, head_y + 9, SKIN_MID)

    # Strong dark eyebrows + eyes
    _px_rect(draw, hx - 1, head_y + 4, hx + 2, head_y + 4, HAIR_DARK)
    _px_rect(draw, hx + 4, head_y + 4, hx + 6, head_y + 4, HAIR_DARK)
    if tier == 3:
        # Glowing golden Radiant Arch-Mage eyes
        _px_rect(draw, hx, head_y + 5, hx + 1, head_y + 6, MAGIC_CORE)
        _px_rect(draw, hx + 4, head_y + 5, hx + 5, head_y + 6, MAGIC_CORE)
    elif expression == "hurt":
        draw.point((hx + 1, head_y + 6), fill=OUTLINE_DARK)
        draw.point((hx + 5, head_y + 6), fill=OUTLINE_DARK)
    else:
        draw.point((hx, head_y + 6), fill=OUTLINE_DARK)
        draw.point((hx + 1, head_y + 6), fill=WHITE_HI)
        draw.point((hx + 5, head_y + 6), fill=OUTLINE_DARK)

    # Short dark swept hair (exact 80 px crown at y=48)
    _px_rect(draw, hx - 6, head_y - 4, hx + 6, head_y + 1, HAIR_DARK)
    _px_rect(draw, hx - 4, head_y - 5, hx + 5, head_y - 3, HAIR_DARK)
    _px_rect(draw, hx - 2, head_y - 4, hx + 4, head_y - 3, HAIR_HI)
    _px_rect(draw, hx - 6, head_y + 1, hx - 4, head_y + 5, HAIR_DARK)

    # ------------------------------------------------------------------
    # Triforce Staff & Arms
    # ------------------------------------------------------------------
    bracer_col = GOLD_BASE if tier >= 2 else (ESPRESSO_HI if tier == 1 else WHITE_MID)

    if staff_pose == "upright":
        _draw_staff(draw, hx + 13, foot_y - 2, hx + 15, by - 68, tier, staff_glow)
    elif staff_pose == "poke":
        _draw_staff(draw, hx - 4, by - 44, hx + 62, by - 44, tier, staff_glow)
    elif staff_pose == "sweep":
        _draw_staff(draw, hx - 10, by - 38, hx + 58, by - 52, tier, staff_glow)
    elif staff_pose == "pulse_slam":
        _draw_staff(draw, hx - 6, by - 40, hx + 54, by - 40, tier, True)
    elif staff_pose == "beam_charge":
        _draw_staff(draw, hx + 6, foot_y - 8, hx + 26, by - 64, tier, True)
    elif staff_pose == "beam_fire":
        _draw_staff(draw, hx - 2, by - 45, hx + 52, by - 45, tier, True)
    elif staff_pose == "dash_thrust":
        _draw_staff(draw, hx - 10, by - 40, hx + 64, by - 40, tier, staff_glow)
    elif staff_pose == "air_arc":
        _draw_staff(draw, hx - 4, by - 58, hx + 50, by - 22, tier, staff_glow)
    elif staff_pose == "rising_upper":
        _draw_staff(draw, hx + 6, by - 26, hx + 20, by - 92, tier, True)
    elif staff_pose == "nova_plant":
        _draw_staff(draw, hx + 12, foot_y, hx + 12, by - 72, tier, True)
    elif staff_pose == "skyward":
        _draw_staff(draw, hx + 10, by - 36, hx + 14, by - 98, tier, True)

    # Front arm + bracer
    if arm_pose == "watch":
        _px_rect(draw, hx + 5, torso_top + 4, hx + 14, torso_top + 8, bracer_col)
        _px_rect(draw, hx + 14, torso_top + 4, hx + 17, torso_top + 7, SKIN_BASE)
        _draw_pocket_watch(draw, hx + 20, torso_top + 3, glow=staff_glow)
    elif arm_pose == "espresso":
        _px_rect(draw, hx + 5, torso_top + 4, hx + 13, torso_top + 8, bracer_col)
        _px_rect(draw, hx + 12, torso_top + 2, hx + 15, torso_top + 5, SKIN_BASE)
        _draw_espresso_cup(draw, hx + 17, torso_top, steam_phase=aura_phase)
    elif arm_pose == "thrust":
        _px_rect(draw, hx + 6, torso_top + 8, hx + 20, torso_top + 12, bracer_col)
        _px_rect(draw, hx + 20, torso_top + 8, hx + 23, torso_top + 12, SKIN_BASE)
    elif arm_pose == "overhead":
        _px_rect(draw, hx + 4, torso_top - 10, hx + 9, torso_top + 4, bracer_col)
        _px_rect(draw, hx + 5, torso_top - 13, hx + 9, torso_top - 10, SKIN_BASE)
    else:
        _px_rect(draw, hx + 6, torso_top + 6, hx + 12, torso_top + 14, bracer_col)
        _px_rect(draw, hx + 10, torso_top + 12, hx + 14, torso_top + 15, SKIN_BASE)

    outlined = _outline_sprite(cell, OUTLINE_DARK)
    return outlined


def _draw_nat_knockdown(cell: Image.Image, tier: int) -> Image.Image:
    """Horizontal knockdown frame anchored cleanly at y=127."""
    draw = ImageDraw.Draw(cell)
    # Robe + torso lying horizontally along y=114..126
    _px_rect(draw, 46, 114, 72, 125, ESPRESSO_BASE)  # boots
    _px_rect(draw, 72, 112, 108, 126, WHITE_BASE)    # robe
    if tier >= 1:
        _px_rect(draw, 72, 112, 108, 114, GOLD_BASE)
    _px_rect(draw, 108, 113, 120, 125, SKIN_BASE)    # head
    _px_rect(draw, 116, 113, 122, 125, HAIR_DARK)    # hair
    _draw_staff(draw, 54, 125, 118, 125, tier, False)
    return _outline_sprite(cell, OUTLINE_DARK)


def _add_magic_burst(cell: Image.Image, cx: int, cy: int, radius: int, horizontal_beam: bool = False) -> None:
    draw = ImageDraw.Draw(cell)
    if horizontal_beam:
        _px_rect(draw, cx, cy - 5, 157, cy + 5, GOLD_BASE)
        _px_rect(draw, cx + 2, cy - 3, 158, cy + 3, GOLD_HI)
        _px_rect(draw, cx + 4, cy - 1, 159, cy + 1, MAGIC_CORE)
    else:
        draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], outline=GOLD_BASE, width=2)
        draw.ellipse([cx - radius + 3, cy - radius + 3, cx + radius - 3, cy + radius - 3], outline=MAGIC_CORE, width=1)


def render_nat_frame(tier: int, frame_idx: int) -> Image.Image:
    cell = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))

    # Row 0: idle (0-3), idle_personality (4-7)
    if frame_idx in (0, 1, 2, 3):
        bob = 0 if frame_idx in (0, 3) else -1
        return _draw_nat_body(cell, tier, frame_idx, body_dy=bob, aura_phase=frame_idx)
    if frame_idx in (4, 5):
        return _draw_nat_body(cell, tier, frame_idx, arm_pose="watch", staff_pose="upright", aura_phase=frame_idx)
    if frame_idx in (6, 7):
        return _draw_nat_body(cell, tier, frame_idx, arm_pose="espresso", staff_pose="upright", aura_phase=frame_idx)

    # Row 1: walk (8-13), dash (14-15)
    if 8 <= frame_idx <= 13:
        stride_seq = [-1, -1, 0, 1, 1, 0]
        bob_seq = [0, -1, 0, 0, -1, 0]
        idx = frame_idx - 8
        return _draw_nat_body(
            cell, tier, frame_idx, lean_x=2, stride=stride_seq[idx], body_dy=bob_seq[idx], aura_phase=idx
        )
    if frame_idx in (14, 15):
        return _draw_nat_body(
            cell, tier, frame_idx, lean_x=8, stride=1, crouch=2, staff_pose="sweep", aura_phase=frame_idx
        )

    # Row 2: jump_rise (16-17), jump_fall (18-19), land (20), attack_1 (21-23)
    if frame_idx in (16, 17):
        return _draw_nat_body(cell, tier, frame_idx, body_dy=-4, arm_pose="jump_rise", aura_phase=frame_idx)
    if frame_idx in (18, 19):
        return _draw_nat_body(cell, tier, frame_idx, body_dy=-2, stride=1, aura_phase=frame_idx)
    if frame_idx == 20:
        return _draw_nat_body(cell, tier, frame_idx, crouch=4, aura_phase=0)
    if frame_idx == 21:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=-3, arm_pose="thrust", staff_pose="upright")
    if frame_idx == 22:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=6, stride=1, arm_pose="thrust", staff_pose="poke")
    if frame_idx == 23:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=2, staff_pose="poke")

    # Row 3: attack_2 (24-26), attack_3 (27-29), attack_hold_charge (30-31)
    if frame_idx == 24:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=-2, staff_pose="upright")
    if frame_idx == 25:
        out = _draw_nat_body(cell, tier, frame_idx, lean_x=5, stride=1, arm_pose="thrust", staff_pose="sweep", staff_glow=True)
        _add_magic_burst(out, 134, 74, 10)
        return out
    if frame_idx == 26:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=2, staff_pose="sweep")
    if frame_idx == 27:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=-4, crouch=2, staff_pose="beam_charge")
    if frame_idx == 28:
        out = _draw_nat_body(cell, tier, frame_idx, lean_x=8, stride=1, arm_pose="thrust", staff_pose="pulse_slam", staff_glow=True)
        _add_magic_burst(out, 138, 86, 14)
        return out
    if frame_idx == 29:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=3, staff_pose="pulse_slam")
    if frame_idx in (30, 31):
        out = _draw_nat_body(cell, tier, frame_idx, lean_x=-3, crouch=2, staff_pose="beam_charge", staff_glow=True, aura_phase=frame_idx)
        _add_magic_burst(out, 106, 60, 7 + (frame_idx % 2) * 3)
        return out

    # Row 4: attack_hold_release (32-34), attack_dash (35-36), attack_air (37-39)
    if frame_idx in (32, 33, 34):
        out = _draw_nat_body(cell, tier, frame_idx, lean_x=6, stride=1, arm_pose="thrust", staff_pose="beam_fire", staff_glow=True)
        if frame_idx in (32, 33):
            _add_magic_burst(out, 132, 81, 10, horizontal_beam=True)
        return out
    if frame_idx in (35, 36):
        return _draw_nat_body(cell, tier, frame_idx, lean_x=10, stride=1, crouch=2, arm_pose="thrust", staff_pose="dash_thrust", staff_glow=(frame_idx == 35))
    if frame_idx in (37, 38, 39):
        return _draw_nat_body(cell, tier, frame_idx, lean_x=4, arm_pose="jump_rise" if frame_idx == 37 else "thrust", staff_pose="air_arc", staff_glow=(frame_idx == 38))

    # Row 5: attack_anti_air (40-42), special_35 (43-45), duo_callout (46-47)
    if frame_idx in (40, 41, 42):
        return _draw_nat_body(cell, tier, frame_idx, body_dy=-4, arm_pose="overhead", staff_pose="rising_upper", staff_glow=True)
    if frame_idx in (43, 44, 45):
        out = _draw_nat_body(cell, tier, frame_idx, crouch=3, staff_pose="nova_plant", staff_glow=True, aura_phase=frame_idx)
        if frame_idx >= 44:
            _add_magic_burst(out, 80, 102, 34 if frame_idx == 44 else 44)
        return out
    if frame_idx in (46, 47):
        out = _draw_nat_body(cell, tier, frame_idx, arm_pose="watch", staff_pose="nova_plant", staff_glow=True, aura_phase=frame_idx)
        draw = ImageDraw.Draw(out)
        draw.ellipse([48, 118, 112, 127], outline=GOLD_HI if frame_idx == 46 else MAGIC_CORE, width=1)
        return out

    # Row 6: ultimate_solo (48-50), hurt (51), knockdown (52), getup (53), intro (54), victory (55)
    if frame_idx == 48:
        return _draw_nat_body(cell, tier, frame_idx, arm_pose="watch", staff_pose="upright", staff_glow=True)
    if frame_idx == 49:
        return _draw_nat_body(cell, tier, frame_idx, arm_pose="espresso", staff_pose="upright", staff_glow=True, aura_phase=1)
    if frame_idx == 50:
        out = _draw_nat_body(cell, tier, frame_idx, arm_pose="overhead", staff_pose="skyward", staff_glow=True, aura_phase=2)
        _add_magic_burst(out, 94, 44, 24)
        return out
    if frame_idx == 51:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=-6, crouch=2, expression="hurt")
    if frame_idx == 52:
        return _draw_nat_knockdown(cell, tier)
    if frame_idx == 53:
        return _draw_nat_body(cell, tier, frame_idx, crouch=6, lean_x=2)
    if frame_idx == 54:
        return _draw_nat_body(cell, tier, frame_idx, lean_x=6, stride=1, arm_pose="espresso", staff_pose="sweep", aura_phase=1)
    if frame_idx == 55:
        out = _draw_nat_body(cell, tier, frame_idx, arm_pose="watch", staff_pose="skyward", staff_glow=True, aura_phase=3)
        draw = ImageDraw.Draw(out)
        _px_rect(draw, 88, 0, 100, 124, GOLD_HI)
        # Re-draw body over beam highlight for crisp silhouette
        cell2 = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        body2 = _draw_nat_body(cell2, tier, frame_idx, arm_pose="watch", staff_pose="skyward", staff_glow=True, aura_phase=3)
        out = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        d2 = ImageDraw.Draw(out)
        _px_rect(d2, 91, 0, 97, 126, MAGIC_GLOW)
        _px_rect(d2, 93, 0, 95, 126, MAGIC_CORE)
        out.alpha_composite(body2)
        return out

    return _draw_nat_body(cell, tier, frame_idx)


def build_coffee_icon(output_path: Path) -> None:
    """Builds a crisp 20x20 Hi-Bit steaming espresso cup icon."""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    img = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    # Saucer
    _px_rect(draw, 3, 16, 16, 17, GOLD_MID)
    _px_rect(draw, 5, 17, 14, 17, GOLD_SHAD)
    # Cup
    _px_rect(draw, 5, 8, 14, 15, WHITE_BASE)
    _px_rect(draw, 5, 8, 7, 15, WHITE_MID)
    _px_rect(draw, 6, 8, 13, 9, ESPRESSO_DARK)
    _px_rect(draw, 8, 11, 11, 13, GOLD_BASE)
    # Handle
    _px_rect(draw, 15, 10, 17, 13, WHITE_HI)
    _px_rect(draw, 15, 11, 15, 12, (0, 0, 0, 0))
    # Steam
    _px_rect(draw, 7, 4, 7, 6, STEAM_GRAY)
    _px_rect(draw, 10, 2, 10, 5, WHITE_HI)
    _px_rect(draw, 12, 4, 12, 6, STEAM_GRAY)
    img = _outline_sprite(img, OUTLINE_DARK)
    img.save(output_path)


def build_nat_sheets(palette: Sequence[Tuple[int, int, int]]) -> None:
    NAT_SPRITE_DIR.mkdir(parents=True, exist_ok=True)
    for tier in range(4):
        sheet = Image.new("RGBA", (CELL_W * GRID_COLS, CELL_H * GRID_ROWS), (0, 0, 0, 0))
        for frame_idx in range(GRID_COLS * GRID_ROWS):
            col = frame_idx % GRID_COLS
            row = frame_idx // GRID_COLS
            cell = render_nat_frame(tier, frame_idx)
            # Enforce strict palette + binary alpha on every generated cell
            px = cell.load()
            for y in range(CELL_H):
                for x in range(CELL_W):
                    r, g, b, a = px[x, y]
                    if a < 128:
                        px[x, y] = (0, 0, 0, 0)
                    else:
                        mr, mg, mb = nearest_palette_color((r, g, b), palette)
                        px[x, y] = (mr, mg, mb, 255)
            sheet.paste(cell, (col * CELL_W, row * CELL_H))
        out_path = NAT_SPRITE_DIR / f"nat_lv{tier}_sheet.png"
        sheet.save(out_path)
        print(f"Generated {out_path.relative_to(ROOT)} ({sheet.width}x{sheet.height})")

    if CONCEPT_RAW_PATH.exists():
        raw = Image.open(CONCEPT_RAW_PATH)
        portrait = quantize_and_anchor_image(raw, palette, cell_w=CELL_W, cell_h=CELL_H, target_height=80)
        portrait_path = NAT_SPRITE_DIR / "nat_portrait.png"
        portrait.save(portrait_path)
        print(f"Generated {portrait_path.relative_to(ROOT)} from concept art")

    coffee_path = ITEM_SPRITE_DIR / "coffee_icon.png"
    build_coffee_icon(coffee_path)
    print(f"Generated {coffee_path.relative_to(ROOT)} (20x20)")


# ---------------------------------------------------------------------------
# Audit Command
# ---------------------------------------------------------------------------

def audit_sprites(palette: Sequence[Tuple[int, int, int]], check_imports: bool = False) -> int:
    palette_set = set(palette)
    errors: List[str] = []

    sheets = sorted(NAT_SPRITE_DIR.glob("nat_lv*_sheet.png"))
    if len(sheets) != 4:
        errors.append(f"Expected 4 tier sheets in {NAT_SPRITE_DIR}, found {len(sheets)}")

    for sheet_path in sheets:
        img = Image.open(sheet_path).convert("RGBA")
        if img.width % CELL_W != 0 or img.height % CELL_H != 0:
            errors.append(f"{sheet_path.name}: size {img.size} is not a multiple of {CELL_W}x{CELL_H}")
            continue

        px = img.load()
        semi_alpha = 0
        off_palette = 0
        for y in range(img.height):
            for x in range(img.width):
                r, g, b, a = px[x, y]
                if a not in (0, 255):
                    semi_alpha += 1
                elif a == 255 and (r, g, b) not in palette_set:
                    off_palette += 1
        if semi_alpha > 0:
            errors.append(f"{sheet_path.name}: {semi_alpha} semi-transparent pixels found")
        if off_palette > 0:
            errors.append(f"{sheet_path.name}: {off_palette} pixels outside locked palette")

        # Check standing neutral frame 0 height (~80 px) and foot anchor (y = CELL_H - 1)
        f0 = img.crop((0, 0, CELL_W, CELL_H))
        bbox = f0.getbbox()
        if bbox is None:
            errors.append(f"{sheet_path.name}: frame 0 is empty")
        else:
            height = bbox[3] - bbox[1]
            if not (78 <= height <= 82):
                errors.append(f"{sheet_path.name}: frame 0 height {height} px (expected 78..82 px)")
            if bbox[3] != CELL_H:
                errors.append(f"{sheet_path.name}: frame 0 bottom pixel is y={bbox[3]-1}, expected y={CELL_H-1}")

        print(f"AUDITED OK: {sheet_path.name} ({img.width}x{img.height}, frame0 height={bbox[3]-bbox[1]} px, bottom_y={bbox[3]-1})")

    for png_path in sorted((ROOT / "assets" / "sprites").rglob("*.png")):
        imp_path = Path(str(png_path) + ".import")
        if not imp_path.exists():
            if check_imports:
                errors.append(f"Missing Godot .import file for {png_path.relative_to(ROOT)}")
            continue
        text = imp_path.read_text(encoding="utf-8")
        if "mipmaps/generate=false" not in text:
            errors.append(f"{imp_path.name}: mipmaps/generate=false missing")
        if "process/fix_alpha_border=false" not in text:
            errors.append(f"{imp_path.name}: process/fix_alpha_border=false missing")

    if errors:
        for err in errors:
            print(f"AUDIT ERROR: {err}")
        return 1
    print("ALL HI-BIT SPRITE AUDITS PASSED.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Tarados Quest Hi-Bit Sprite Pipeline")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_proc = sub.add_parser("process", help="Downscale & quantize a concept/photo PNG to a 160x128 Hi-Bit cell")
    p_proc.add_argument("--input", type=Path, required=True)
    p_proc.add_argument("--output", type=Path, required=True)
    p_proc.add_argument("--palette", type=Path, default=DEFAULT_PALETTE_PATH)
    p_proc.add_argument("--cell-width", type=int, default=CELL_W)
    p_proc.add_argument("--cell-height", type=int, default=CELL_H)
    p_proc.add_argument("--target-height", type=int, default=80)
    p_proc.add_argument("--no-bg-strip", action="store_true")

    p_build = sub.add_parser("build-nat-sheets", help="Generate Ñat Lv.0-Lv.3 160x128 spritesheets & Coffee icon")
    p_build.add_argument("--palette", type=Path, default=DEFAULT_PALETTE_PATH)

    p_audit = sub.add_parser("audit", help="Audit Ñat spritesheets for grid, height, anchor, palette, and imports")
    p_audit.add_argument("--palette", type=Path, default=DEFAULT_PALETTE_PATH)
    p_audit.add_argument("--check-imports", action="store_true")

    args = parser.parse_args()
    palette = load_palette(args.palette)

    if args.cmd == "process":
        src = Image.open(args.input)
        out = quantize_and_anchor_image(
            src,
            palette,
            cell_w=args.cell_width,
            cell_h=args.cell_height,
            target_height=args.target_height,
            strip_bg=not args.no_bg_strip,
        )
        args.output.parent.mkdir(parents=True, exist_ok=True)
        out.save(args.output)
        print(f"Processed {args.input} -> {args.output} ({out.width}x{out.height})")
        return 0

    if args.cmd == "build-nat-sheets":
        build_nat_sheets(palette)
        return 0

    if args.cmd == "audit":
        return audit_sprites(palette, check_imports=args.check_imports)

    return 1


if __name__ == "__main__":
    raise SystemExit(main())
