# Tarados Quest — Photo-to-Hi-Bit Sprite Pipeline

> [!NOTE]
> **Legacy `480 × 270` Docs:** The `480 × 270` (`160 × 128`) pipeline documented below is **archived/legacy**. All current `1920 × 1080` hero & enemy sprites use **PhotoCraft MCP + PixelLab MCP** (`192 × 192` cells @ `2.25×`, `1728 × 192` 9-frame strips) via [`tools/pixellab_pack.py`](../pixellab_pack.py) and [`tools/sprite_processor.py`](../sprite_processor.py) as specified in `.agent/skills/hibit-sprite-pipeline/SKILL.md`.

Repeatable pipeline for turning real-life hero reference photos/concept renders into `480 × 270` Hi-Bit pixel art spritesheets with locked palettes, uniform cell grids, exact bottom-center foot anchors, and Nearest/no-mipmap Godot imports.

## Standards
* **Target Canvas:** `480 × 270` native resolution (`default_texture_filter = Nearest`).
* **Ñat Uniform Grid:** `160 × 128 px` per cell (`8 × 7 = 56` cells = `1280 × 896 px`).
* **Standing Height:** `~80 px` (185 cm proportional scale).
* **Foot Anchor:** Bottom-center of each cell (`x = 80, y = 128`, lowest opaque pixel at `y = 127`) so `Lv. 0 → Lv. 3` armor swaps never shift the character on the Z-lane.
* **Locked Palette (`palettes/nat_palette.json`):** Pure White, Radiant Gold, Espresso Brown, Warm Olive skin + stubble, dark tinted outlines (never `#000000`), binary alpha (`0` or `255`).

## Usage

Run commands from the project root using `uv`:

### 1. Convert a concept/photo PNG to a `160×128` Hi-Bit cell
```bash
uv run --with pillow python3 tools/sprite_pipeline/hibit_pipeline.py process \
  --input assets/references/nat/nat_concept_raw.png \
  --output assets/sprites/nat/nat_portrait.png \
  --target-height 80
```

### 2. Build Ñat's `Lv. 0 → Lv. 3` sheets + Coffee icon
```bash
uv run --with pillow python3 tools/sprite_pipeline/hibit_pipeline.py build-nat-sheets
```

### 3. Audit all sprites & Godot `.import` settings
```bash
uv run --with pillow python3 tools/sprite_pipeline/hibit_pipeline.py audit --check-imports
```
