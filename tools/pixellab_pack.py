#!/usr/bin/env python3
"""Download and pack PixelLab MCP creator images and animation strips for Tarados Quest.

Usage:
  python3 tools/pixellab_pack.py master <job_id> <out_png>
  python3 tools/pixellab_pack.py strip <job_id> <out_png> [--raw-dir <dir>] [--max-frames 9]
"""

from __future__ import annotations

import argparse
import io
import urllib.error
import urllib.request
from pathlib import Path
from typing import List, Optional

import numpy as np
from PIL import Image


def _enforce_binary_alpha(arr: np.ndarray) -> np.ndarray:
    opaque = arr[:, :, 3] >= 128
    arr[:, :, 3] = np.where(opaque, 255, 0).astype(np.uint8)
    arr[~opaque, :3] = 0
    return arr


def download_master(job_id: str, out_path: Path) -> None:
    """Download a single PixelLab creator-image, enforce binary alpha, and snap foot to bottom."""
    url = f"https://api.pixellab.ai/mcp/images/{job_id}/download"
    with urllib.request.urlopen(url, timeout=30) as resp:
        data = resp.read()
    im = Image.open(io.BytesIO(data)).convert("RGBA")
    arr = _enforce_binary_alpha(np.array(im))

    opaque = arr[:, :, 3] >= 128
    ys, xs = np.where(opaque)
    if len(ys) > 0:
        h, w = arr.shape[:2]
        y_bot = int(ys.max())
        dy = (h - 1) - y_bot
        if dy != 0:
            shifted = np.zeros_like(arr)
            src_y0 = max(0, -dy)
            src_y1 = min(h, h - dy)
            shifted[src_y0 + dy : src_y1 + dy, :] = arr[src_y0:src_y1, :]
            arr = shifted
        print(
            f"[master] {out_path}: {w}x{h}, raw_y_bot={y_bot}, dy={dy}, "
            f"bbox=({xs.min()},{ys.min()})-({xs.max()},{ys.max()}), h_px={ys.max() - ys.min() + 1}"
        )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(arr, mode="RGBA").save(out_path)


def download_strip(
    job_id: str,
    out_path: Path,
    raw_dir: Optional[Path] = None,
    max_frames: int = 9,
) -> None:
    """Download PixelLab animation frames (?index=0..N-1), enforce binary alpha, and pack horizontally."""
    frames: List[Image.Image] = []
    if raw_dir is not None:
        raw_dir.mkdir(parents=True, exist_ok=True)

    for i in range(max_frames):
        url = f"https://api.pixellab.ai/mcp/images/{job_id}/download?index={i}"
        try:
            with urllib.request.urlopen(url, timeout=30) as resp:
                data = resp.read()
        except urllib.error.HTTPError as exc:
            if exc.code in (400, 404):
                break
            raise

        im = Image.open(io.BytesIO(data)).convert("RGBA")
        arr = _enforce_binary_alpha(np.array(im))
        clean = Image.fromarray(arr, mode="RGBA")
        if raw_dir is not None:
            clean.save(raw_dir / f"f{i:02d}.png")
        frames.append(clean)

    if not frames:
        raise RuntimeError(f"No frames downloaded for job_id={job_id}")

    w, h = frames[0].size
    sheet_w = w * len(frames)
    if sheet_w >= 4096:
        raise ValueError(f"Packed strip width {sheet_w}px exceeds <4096px OpenGL 3 Compatibility limit.")

    sheet = Image.new("RGBA", (sheet_w, h), (0, 0, 0, 0))
    for idx, frame in enumerate(frames):
        sheet.paste(frame, (idx * w, 0))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    print(f"[strip] Packed {len(frames)} frames ({sheet.size[0]}x{sheet.size[1]}) -> {out_path}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Tarados Quest PixelLab MCP Downloader & Strip Packer")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_master = sub.add_parser("master", help="Download single master image and snap bottom foot pixel")
    p_master.add_argument("job_id", help="PixelLab job UUID")
    p_master.add_argument("out_png", type=Path, help="Output PNG path")

    p_strip = sub.add_parser("strip", help="Download animation frames and pack horizontal strip")
    p_strip.add_argument("job_id", help="PixelLab job UUID")
    p_strip.add_argument("out_png", type=Path, help="Output strip PNG path")
    p_strip.add_argument("--raw-dir", type=Path, default=None, help="Optional directory to save f00..f08 PNGs")
    p_strip.add_argument("--max-frames", type=int, default=9, help="Maximum frames to fetch (default 9)")

    args = parser.parse_args()
    if args.cmd == "master":
        download_master(args.job_id, args.out_png)
    elif args.cmd == "strip":
        download_strip(args.job_id, args.out_png, raw_dir=args.raw_dir, max_frames=args.max_frames)


if __name__ == "__main__":
    main()
