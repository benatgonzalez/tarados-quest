#!/usr/bin/env python3
"""Process raw 16:9 Stage 1 environment art into crisp 960x540 CPS-1 PNGs with shared dusk palette & clean keying."""

from __future__ import annotations

import argparse
from pathlib import Path
from typing import Optional

import numpy as np
from PIL import Image


TARGET_W = 960
TARGET_H = 540


def _chroma_mask_magenta(arr: np.ndarray, tol: float = 95.0) -> np.ndarray:
    """Return boolean mask of magenta chroma-key pixels (handles mild JPEG ringing)."""
    r = arr[:, :, 0].astype(np.float32)
    g = arr[:, :, 1].astype(np.float32)
    b = arr[:, :, 2].astype(np.float32)
    # High R & B, low G, close to (255, 0, 255)
    dist = np.sqrt((255.0 - r) ** 2 + (g * 1.45) ** 2 + (255.0 - b) ** 2)
    chroma_bias = (r > 135.0) & (b > 135.0) & ((r + b) * 0.5 - g > 85.0)
    return (dist < tol) | chroma_bias


def _strip_magenta_fringe(arr: np.ndarray, key_mask: np.ndarray) -> np.ndarray:
    """Clean leftover purple/pink JPEG fringe pixels adjacent to transparent sky."""
    out = arr.copy()
    out[key_mask] = [0, 0, 0, 0]
    opaque = out[:, :, 3] >= 128

    # Erode 1px edge check: darken/despill pixels touching transparency that lean strongly magenta
    padded = np.pad(opaque, 1, mode="constant", constant_values=False)
    border = opaque & ~(
        padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:]
    )
    r = out[:, :, 0].astype(np.float32)
    g = out[:, :, 1].astype(np.float32)
    b = out[:, :, 2].astype(np.float32)
    pink_edge = border & (r > 110.0) & (b > 110.0) & (g < np.minimum(r, b) * 0.72)
    # Convert accidental pink edge pixels into dark dusk outline instead of deleting silhouette
    out[pink_edge, 0] = np.clip((r[pink_edge] * 0.25), 14, 65).astype(np.uint8)
    out[pink_edge, 1] = np.clip((g[pink_edge] * 0.35 + 14), 14, 55).astype(np.uint8)
    out[pink_edge, 2] = np.clip((b[pink_edge] * 0.35 + 18), 24, 82).astype(np.uint8)
    return out


def process_layer(
    in_path: Path,
    out_path: Path,
    key_magenta: bool = False,
    palette_ref: Optional[Path] = None,
    colors: int = 48,
    alpha_cutoff_y: Optional[int] = None,
    transparent_top_y: Optional[int] = None,
) -> None:
    """Resize raw backdrop cleanly to 960x540, apply binary alpha, optional magenta key & palette lock."""
    im = Image.open(in_path).convert("RGBA")
    arr = np.array(im)

    # First strip magenta at full resolution before crisp downsampling so edges stay clean
    if key_magenta:
        key_mask = _chroma_mask_magenta(arr)
        arr = _strip_magenta_fringe(arr, key_mask)
    cleaned_full = Image.fromarray(arr, mode="RGBA")

    # Resample with NEAREST to preserve crisp pixel blocks without muddy bilinear haze
    scaled = cleaned_full.resize((TARGET_W, TARGET_H), resample=Image.Resampling.NEAREST)
    s_arr = np.array(scaled)

    # Enforce strict binary alpha (0 or 255)
    opaque = s_arr[:, :, 3] >= 128
    s_arr[:, :, 3] = np.where(opaque, 255, 0).astype(np.uint8)
    s_arr[~opaque, :3] = 0

    if transparent_top_y is not None and transparent_top_y > 0:
        s_arr[:transparent_top_y, :, :] = 0
    if alpha_cutoff_y is not None and alpha_cutoff_y < TARGET_H:
        s_arr[alpha_cutoff_y:, :, :] = 0

    opaque = s_arr[:, :, 3] == 255

    # Palette quantization for uniform CPS-1 dusk cel-shading & zero JPEG ringing
    if colors > 0:
        rgb_img = Image.fromarray(s_arr[:, :, :3], mode="RGB")
        if palette_ref is not None and palette_ref.exists():
            ref_im = Image.open(palette_ref).convert("RGB").resize((TARGET_W, TARGET_H), Image.Resampling.NEAREST)
            pal_im = ref_im.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
            q_rgb = rgb_img.quantize(palette=pal_im, dither=Image.Dither.NONE).convert("RGB")
        else:
            q_rgb = rgb_img.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        q_arr = np.array(q_rgb)
        s_arr[opaque, :3] = q_arr[opaque]

    out_path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(s_arr, mode="RGBA").save(out_path)
    opaque_pct = 100.0 * float(np.count_nonzero(opaque)) / float(TARGET_W * TARGET_H)
    print(f"[stage_art] {out_path.name}: {TARGET_W}x{TARGET_H}, opaque={opaque_pct:.1f}%, key={key_magenta}, colors={colors}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Process 16:9 Stage 1 art into crisp 960x540 CPS-1 PNG layers.")
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--key-magenta", action="store_true", help="Strip #FF00FF magenta sky key cleanly")
    parser.add_argument("--palette-ref", type=Path, default=None, help="Lock RGB colors to shared reference PNG palette")
    parser.add_argument("--colors", type=int, default=48, help="Target CPS-1 palette color count (0 disables)")
    parser.add_argument("--cutoff-y", type=int, default=None, help="Clear pixels below this Y row (540 grid)")
    parser.add_argument("--top-y", type=int, default=None, help="Clear pixels above this Y row (540 grid)")
    args = parser.parse_args()
    process_layer(
        args.input,
        args.output,
        key_magenta=args.key_magenta,
        palette_ref=args.palette_ref,
        colors=args.colors,
        alpha_cutoff_y=args.cutoff_y,
        transparent_top_y=args.top_y,
    )


if __name__ == "__main__":
    main()
