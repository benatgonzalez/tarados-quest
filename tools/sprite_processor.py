#!/usr/bin/env python3
"""Hi-Bit CPS-1 Sprite Processor for Tarados Quest (1920x1080 Full HD native).

Implements Step E of `.agent/skills/hibit-sprite-pipeline/SKILL.md`:
  - Removes residual #FF00FF magenta chroma-key pixels (preserving white/neutral robes)
  - Enforces hard binary alpha (alpha < 128 -> 0, >= 128 -> 255)
  - Auto-segments frames left-to-right via 8-connected component pixel masks (zero neighbor bleed)
  - Supports multi-strip grid packing (--strips ... --cols 4 -> e.g. 8-frame 4x2 = 2560x960 px)
  - Scales frames uniformly with Image.NEAREST to the hero's target standing height
  - Anchors horizontally by torso center-of-mass (y in 15%..60%) so heads stay steady,
    and snaps the lowest opaque foot pixel to bottom (y = cell_h - 1) of 640x480 cells
  - Keeps sheet width < 4096 px for OpenGL 3 Compatibility
  - Processes hero portraits into crisp 128x128 px Nearest-filtered HUD icons
"""

from __future__ import annotations

import argparse
import math
from collections import deque
from dataclasses import dataclass
from pathlib import Path
from typing import List, Sequence, Tuple

import numpy as np
from PIL import Image


@dataclass
class Component:
    label_id: int
    x0: int
    y0: int
    x1: int
    y1: int
    area: int
    cx: float


@dataclass
class SegmentedFrame:
    arr: np.ndarray
    mask: np.ndarray
    bbox: Tuple[int, int, int, int]
    src_name: str
    frame_idx: int


def remove_magenta_chroma_key(arr: np.ndarray) -> np.ndarray:
    """Removes #FF00FF magenta chroma-key background & 1px edge fringe without eating white."""
    out = arr.copy()
    r = out[:, :, 0].astype(np.int32)
    g = out[:, :, 1].astype(np.int32)
    b = out[:, :, 2].astype(np.int32)
    a = out[:, :, 3]

    rb_min = np.minimum(r, b)
    magenta_excess = rb_min - g
    rb_diff = np.abs(r - b)

    is_bg_magenta = (a > 0) & (magenta_excess >= 42) & (rb_min >= 110) & (rb_diff <= 75)
    out[is_bg_magenta] = (0, 0, 0, 0)

    transparent = out[:, :, 3] < 128
    dilated_trans = np.zeros_like(transparent)
    dilated_trans[1:, :] |= transparent[:-1, :]
    dilated_trans[:-1, :] |= transparent[1:, :]
    dilated_trans[:, 1:] |= transparent[:, :-1]
    dilated_trans[:, :-1] |= transparent[:, 1:]

    edge_fringe = (~transparent) & dilated_trans & (magenta_excess >= 20) & (rb_min >= 95) & (rb_diff <= 80)
    out[edge_fringe] = (0, 0, 0, 0)
    return out


def enforce_binary_alpha(arr: np.ndarray) -> np.ndarray:
    out = arr.copy()
    opaque = out[:, :, 3] >= 128
    out[:, :, 3] = np.where(opaque, 255, 0).astype(np.uint8)
    out[~opaque, :3] = 0
    return out


def connected_components_8(opaque: np.ndarray) -> Tuple[np.ndarray, List[Component]]:
    """Returns (label_map, components) for 8-connected opaque regions."""
    h, w = opaque.shape
    label_map = np.zeros((h, w), dtype=np.int32)
    comps: List[Component] = []
    cur_label = 0

    ys, xs = np.where(opaque)
    for sy, sx in zip(ys.tolist(), xs.tolist()):
        if label_map[sy, sx] != 0:
            continue
        cur_label += 1
        q: deque[Tuple[int, int]] = deque([(sy, sx)])
        label_map[sy, sx] = cur_label
        min_x = max_x = sx
        min_y = max_y = sy
        sum_x = 0
        area = 0

        while q:
            cy, cx = q.popleft()
            area += 1
            sum_x += cx
            if cx < min_x:
                min_x = cx
            if cx > max_x:
                max_x = cx
            if cy < min_y:
                min_y = cy
            if cy > max_y:
                max_y = cy

            y0 = max(0, cy - 1)
            y1 = min(h, cy + 2)
            x0 = max(0, cx - 1)
            x1 = min(w, cx + 2)
            for ny in range(y0, y1):
                for nx in range(x0, x1):
                    if opaque[ny, nx] and label_map[ny, nx] == 0:
                        label_map[ny, nx] = cur_label
                        q.append((ny, nx))

        comps.append(
            Component(
                label_id=cur_label,
                x0=min_x,
                y0=min_y,
                x1=max_x + 1,
                y1=max_y + 1,
                area=area,
                cx=float(sum_x) / float(area),
            )
        )
    return label_map, comps


def _split_widest_mask(masks: List[np.ndarray]) -> List[np.ndarray]:
    widths = []
    for m in masks:
        _, xs = np.where(m)
        widths.append(int(xs.max() - xs.min() + 1) if len(xs) > 0 else 0)
    widest_idx = max(range(len(masks)), key=lambda i: widths[i])
    m = masks[widest_idx]
    _, xs = np.where(m)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    w = x1 - x0
    if w < 12:
        return masks
    col_counts = m[:, x0:x1].sum(axis=0)
    margin = max(2, w // 4)
    split_x = x0 + margin + int(np.argmin(col_counts[margin : w - margin]))

    left_mask = m.copy()
    left_mask[:, split_x:] = False
    right_mask = m.copy()
    right_mask[:, :split_x] = False
    if not np.any(left_mask) or not np.any(right_mask):
        return masks
    return masks[:widest_idx] + [left_mask, right_mask] + masks[widest_idx + 1 :]


def segment_frame_masks(opaque: np.ndarray, expected_frames: int) -> List[np.ndarray]:
    """Segments exactly expected_frames isolated boolean pixel masks sorted left-to-right."""
    label_map, raw_comps = connected_components_8(opaque)
    if not raw_comps:
        raise ValueError("No opaque pixels found in strip after background removal.")

    max_area = max(c.area for c in raw_comps)
    min_noise_area = max(16, int(max_area * 0.004))
    valid = [c for c in raw_comps if c.area >= min_noise_area]
    if not valid:
        valid = raw_comps

    if len(valid) >= expected_frames:
        anchors = sorted(sorted(valid, key=lambda c: c.area, reverse=True)[:expected_frames], key=lambda c: c.cx)
        anchor_masks = [label_map == a.label_id for a in anchors]
        anchor_ids = {a.label_id for a in anchors}

        for c in valid:
            if c.label_id in anchor_ids:
                continue
            nearest_idx = min(range(len(anchors)), key=lambda i: abs(c.cx - anchors[i].cx))
            anchor_masks[nearest_idx] |= (label_map == c.label_id)
        return anchor_masks

    masks = [label_map == c.label_id for c in sorted(valid, key=lambda c: c.cx)]
    while len(masks) < expected_frames:
        prev_len = len(masks)
        masks = _split_widest_mask(masks)
        if len(masks) == prev_len:
            break
    return masks


def _compute_torso_center_x(opaque_frame: np.ndarray) -> int:
    """Computes mean X of opaque pixels in upper-middle torso band (y in 15%..60% height)."""
    ys, xs = np.where(opaque_frame)
    if len(ys) == 0:
        return opaque_frame.shape[1] // 2
    y_min, y_max = int(ys.min()), int(ys.max())
    h = max(1, y_max - y_min + 1)
    band_top = y_min + int(round(h * 0.15))
    band_bot = y_min + int(round(h * 0.60))
    torso_mask = (ys >= band_top) & (ys <= band_bot)
    if np.any(torso_mask):
        return int(round(float(np.mean(xs[torso_mask]))))
    return int(round((int(xs.min()) + int(xs.max())) * 0.5))


def process_strips(
    strip_paths: Sequence[Path],
    out_path: Path,
    frames_per_strip: Sequence[int],
    cols: int,
    target_height: int,
    cell_w: int,
    cell_h: int,
    chroma_key: bool,
) -> None:
    if len(frames_per_strip) == 1 and len(strip_paths) > 1:
        counts = [frames_per_strip[0]] * len(strip_paths)
    elif len(frames_per_strip) == len(strip_paths):
        counts = list(frames_per_strip)
    else:
        raise ValueError("--frames-per-strip must provide 1 count or 1 count per strip.")

    all_frames: List[SegmentedFrame] = []
    for sp, expected_n in zip(strip_paths, counts):
        im = Image.open(sp).convert("RGBA")
        arr = np.array(im)
        corner = arr[0, 0]
        if chroma_key or (int(corner[3]) >= 128 and int(corner[0]) > 180 and int(corner[2]) > 180 and int(corner[1]) < 80):
            arr = remove_magenta_chroma_key(arr)
        arr = enforce_binary_alpha(arr)
        opaque = arr[:, :, 3] >= 128

        masks = segment_frame_masks(opaque, expected_n)
        if len(masks) != expected_n:
            raise RuntimeError(f"Expected {expected_n} frames in {sp}, segmented {len(masks)}.")

        for idx, m in enumerate(masks):
            ys, xs = np.where(m)
            bbox = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
            all_frames.append(SegmentedFrame(arr=arr, mask=m, bbox=bbox, src_name=sp.name, frame_idx=idx))

    total_frames = len(all_frames)
    max_cols_safe = max(1, 4095 // cell_w)
    grid_cols = cols if cols > 0 else min(total_frames, max_cols_safe)
    grid_rows = math.ceil(total_frames / grid_cols)
    sheet_w = grid_cols * cell_w
    sheet_h = grid_rows * cell_h
    if sheet_w >= 4096:
        raise ValueError(f"Output sheet width {sheet_w}px exceeds <4096px OpenGL 3 Compatibility limit.")

    heights = [f.bbox[3] - f.bbox[1] for f in all_frames]
    ref_height = float(np.median(heights))
    scale = float(target_height) / ref_height

    print(f"[strips] {[p.name for p in strip_paths]} -> {out_path.name}")
    print(f"  {total_frames} frames -> {grid_cols}x{grid_rows} ({sheet_w}x{sheet_h}), median_h={ref_height:.1f}px, scale={scale:.4f} -> target={target_height}px")

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
    for out_idx, sf in enumerate(all_frames):
        x0, y0, x1, y1 = sf.bbox
        fw, fh = x1 - x0, y1 - y0
        isolated = np.zeros((fh, fw, 4), dtype=np.uint8)
        sub_mask = sf.mask[y0:y1, x0:x1]
        isolated[sub_mask] = sf.arr[y0:y1, x0:x1][sub_mask]

        crop = Image.fromarray(isolated, mode="RGBA")
        nw = max(1, int(round(fw * scale)))
        nh = max(1, int(round(fh * scale)))
        scaled = crop.resize((nw, nh), Image.NEAREST)
        sarr = enforce_binary_alpha(np.array(scaled))

        opaque_scaled = sarr[:, :, 3] >= 128
        ys, xs = np.where(opaque_scaled)
        if len(ys) == 0:
            continue

        # Anchor horizontally by torso center-of-mass and snap feet to exact bottom (y = cell_h - 1)
        y_bot = int(ys.max())
        cx_torso = _compute_torso_center_x(opaque_scaled)
        dx = (cell_w // 2) - cx_torso
        dy = (cell_h - 1) - y_bot

        cell = np.zeros((cell_h, cell_w, 4), dtype=np.uint8)
        src_y0 = max(0, -dy)
        src_y1 = min(nh, cell_h - dy)
        src_x0 = max(0, -dx)
        src_x1 = min(nw, cell_w - dx)
        if src_y1 > src_y0 and src_x1 > src_x0:
            cell[src_y0 + dy : src_y1 + dy, src_x0 + dx : src_x1 + dx] = sarr[src_y0:src_y1, src_x0:src_x1]

        gx = (out_idx % grid_cols) * cell_w
        gy = (out_idx // grid_cols) * cell_h
        sheet.paste(Image.fromarray(cell, mode="RGBA"), (gx, gy))
        print(f"    [{out_idx}] {sf.src_name}#f{sf.frame_idx}: src=[{fw}x{fh}] -> scaled=[{nw}x{nh}], torso_cx={cx_torso}")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    print(f"  wrote {out_path} ({sheet.size[0]}x{sheet.size[1]})")


def process_portrait(portrait_path: Path, out_path: Path, size: int = 128, colors: int = 16) -> None:
    """Exports a crisp Nearest-filtered arcade HUD portrait (128x128 px)."""
    im = Image.open(portrait_path).convert("RGBA")
    w, h = im.size
    if w != h:
        side = min(w, h)
        left = (w - side) // 2
        top = (h - side) // 2
        im = im.crop((left, top, left + side, top + side))
    resized = im.resize((size, size), Image.NEAREST)
    if colors > 0:
        rgb = resized.convert("RGB")
        quantized = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        resized = quantized.convert("RGBA")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    resized.save(out_path)
    print(f"[portrait] wrote {out_path} ({size}x{size}, {colors} colors)")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Tarados Quest Hi-Bit CPS-1 Sprite Processor (1920x1080)")
    parser.add_argument("--strip", type=Path, help="Single input raw/cleaned horizontal strip PNG")
    parser.add_argument("--strips", nargs="+", type=Path, help="One or more input strips to pack left-to-right into grid")
    parser.add_argument("--out", type=Path, help="Output Godot-ready sheet PNG")
    parser.add_argument("--expected-frames", type=int, default=4, help="Expected frame count for --strip (back-compat)")
    parser.add_argument("--frames-per-strip", nargs="+", type=int, help="Frame count(s) per input strip in --strips")
    parser.add_argument("--cols", type=int, default=0, help="Grid columns (0 = auto <= 4095px width)")
    parser.add_argument("--target-height", type=int, default=415, help="Target standing height in 1080p px")
    parser.add_argument("--cell-w", type=int, default=640, help="Uniform cell width (default 640)")
    parser.add_argument("--cell-h", type=int, default=480, help="Uniform cell height (default 480)")
    parser.add_argument("--chroma-key", action="store_true", help="Strip #FF00FF magenta background & fringe")
    parser.add_argument("--portrait", type=Path, help="Input portrait PNG")
    parser.add_argument("--portrait-out", type=Path, help="Output HUD portrait PNG")
    parser.add_argument("--portrait-size", type=int, default=128, help="Output portrait square size (default 128)")
    parser.add_argument("--portrait-colors", type=int, default=16, help="Palette size for portrait (0 = keep full)")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    ran = False
    strip_inputs: List[Path] = []
    if args.strips:
        strip_inputs = list(args.strips)
    elif args.strip:
        strip_inputs = [args.strip]

    if strip_inputs:
        if not args.out:
            raise ValueError("--out is required when --strip or --strips is provided.")
        fps_list = list(args.frames_per_strip) if args.frames_per_strip else [args.expected_frames]
        process_strips(
            strip_inputs,
            args.out,
            frames_per_strip=fps_list,
            cols=args.cols,
            target_height=args.target_height,
            cell_w=args.cell_w,
            cell_h=args.cell_h,
            chroma_key=args.chroma_key,
        )
        ran = True
    if args.portrait:
        if not args.portrait_out:
            raise ValueError("--portrait-out is required when --portrait is provided.")
        process_portrait(
            args.portrait,
            args.portrait_out,
            size=args.portrait_size,
            colors=args.portrait_colors,
        )
        ran = True
    if not ran:
        raise SystemExit("Specify --strip/--strips + --out and/or --portrait/--portrait-out.")


if __name__ == "__main__":
    main()
