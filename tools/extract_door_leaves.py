#!/usr/bin/env python3
"""Extract exact arched doorway wood leaves and masked 5-frame tavern party strips from Stage 1 backdrops."""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


DEFAULT_PARTY_STRIP = Path("assets/sprites/objects/tavern_party_interior_strip.png")


def extract_door_assets(
    backdrop_path: Path,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    arch_h: int,
    out_prefix: Path,
    party_strip_path: Path = DEFAULT_PARTY_STRIP,
) -> tuple[Path, Path]:
    """Crop the exact doorway arch leaves and mask a warm 5-frame tavern party interior inside it."""
    w, h = x1 - x0, y1 - y0
    if w <= 8 or h <= 16:
        raise ValueError(f"Invalid door rect: {(x0, y0, x1, y1)}")

    bd = Image.open(backdrop_path).convert("RGBA").crop((x0, y0, x1, y1))

    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    if arch_h > 0:
        md.rectangle([0, arch_h, w - 1, h - 1], fill=255)
        md.pieslice([0, 0, w - 1, arch_h * 2], 180, 360, fill=255)
    else:
        md.rectangle([0, 0, w - 1, h - 1], fill=255)

    leaf_path = Path(f"{out_prefix}_leaf.png")
    leaf_path.parent.mkdir(parents=True, exist_ok=True)
    leaf = bd.copy()
    leaf.putalpha(mask)
    leaf.save(leaf_path)

    strip = Image.open(party_strip_path).convert("RGBA")
    n_frames = max(1, strip.width // 128)
    out_strip = Image.new("RGBA", (w * n_frames, h), (0, 0, 0, 0))
    m_arr = np.array(mask) > 128
    pad = np.pad(m_arr, 2, mode="constant", constant_values=False)
    inner_border = m_arr & ~(pad[:-4, 2:-2] & pad[4:, 2:-2] & pad[2:-2, :-4] & pad[2:-2, 4:])

    for i in range(n_frames):
        fr = strip.crop((i * 128, 0, (i + 1) * 128, 128))
        target_scale = max(float(w) / 128.0, float(h) / 128.0)
        rw, rh = int(round(128 * target_scale)), int(round(128 * target_scale))
        fr_r = fr.resize((rw, rh), Image.Resampling.NEAREST)
        cx = max(0, (rw - w) // 2)
        cy = max(0, (rh - h) // 2 - 4)
        fr_c = fr_r.crop((cx, cy, cx + w, cy + h))
        arr = np.array(fr_c)
        arr[inner_border, :3] = (arr[inner_border, :3].astype(np.float32) * 0.42).astype(np.uint8)
        fr_out = Image.fromarray(arr, mode="RGBA")
        fr_out.putalpha(mask)
        out_strip.paste(fr_out, (i * w, 0))

    party_path = Path(f"{out_prefix}_party_strip.png")
    out_strip.save(party_path)
    print(f"[door_extract] {leaf_path.name} ({w}x{h}) + {party_path.name} ({out_strip.size})")
    return leaf_path, party_path


def main() -> None:
    parser = argparse.ArgumentParser(description="Extract matched arched tavern door leaves + party strip.")
    parser.add_argument("backdrop", type=Path)
    parser.add_argument("x0", type=int)
    parser.add_argument("y0", type=int)
    parser.add_argument("x1", type=int)
    parser.add_argument("y1", type=int)
    parser.add_argument("out_prefix", type=Path)
    parser.add_argument("--arch-h", type=int, default=24)
    parser.add_argument("--party-strip", type=Path, default=DEFAULT_PARTY_STRIP)
    args = parser.parse_args()
    extract_door_assets(
        args.backdrop,
        args.x0,
        args.y0,
        args.x1,
        args.y1,
        args.arch_h,
        args.out_prefix,
        args.party_strip,
    )


if __name__ == "__main__":
    main()
