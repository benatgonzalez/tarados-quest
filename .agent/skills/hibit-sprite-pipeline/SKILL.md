---
name: hibit-sprite-pipeline
description: Convert custom Nano Banana 3 animation strips or hand-authored pixel-grid PNGs into consistent 1920x1080 Full HD Hi-Bit pixel art spritesheets (1991 Capcom CPS-1 / Knights of the Round aesthetic), palettes, and Godot AnimationPlayer/SpriteFrames setups via PhotoCraft MCP and tools/sprite_processor.py. Use when creating, slicing, importing, or auditing pixel art assets.
---

# Hi-Bit Sprite Pipeline Skill

## Strict Visual Standards
* **Target Canvas:** `1920 × 1080` Full HD native resolution (`canvas_items` stretch, `keep` aspect, `Nearest` texture filter, Mipmaps OFF, OpenGL 3 Compatibility, fixed `60 FPS`, pixel snapping ON) preserving a crisp 1991 Capcom CPS-1 / *Knights of the Round* Hi-Bit pixel-art aesthetic with zero blurry filtering. Never mix pixel densities ("mixels").
* **Proportional Hero Heights (Standing Neutral, ~35–40% of 1080p screen height):**
  * **George:** `~435 px` (193 cm)
  * **Ñat:** `~415 px` (185 cm)
  * **Osko:** `~385 px` (170 cm)
  * **Ari:** `~365 px` (162 cm)
  * **JJ:** `~360 px` (160 cm)
* **Pick-Ups & HUD Portraits:** Pick-ups `64 × 64 px` to `96 × 96 px` crisp icons (`docs/ITEMS.md`); HUD portraits `128 × 128 px` Nearest-filtered arcade frames.
* **Outlines & Shading:** 4–5 tone shading ramps per color group and crisp dark tinted outlines (seldom pure `#000000`) for readable silhouettes against busy tavern/citadel backgrounds.

## Strict Pipeline & Rule: No Procedural Python-Drawn Sprites
* **Enforced Pipeline:** All character animations MUST go through our custom **Nano Banana 3 animation strips → PhotoCraft MCP (cleanup, grading, palette lock) → `tools/sprite_processor.py` (slicing, nearest scaling, uniform cell packing)** pipeline.
* **NEVER generate final character sprites using procedural Python shapes** (Pillow/PIL ellipses, rectangles, lines, or polygons).
* **All sprites MUST originate from Nano Banana 3 animation strips (or hand-authored pixel-grid PNGs)**, cleaned and color-graded via **PhotoCraft MCP**, and quantized/packed via `tools/sprite_processor.py` with **4–5 tone shading ramps** and **crisp dark tinted outlines**.

## Sprite Sheet & Pivot Conventions
* **Uniform Cell Size:** Pack hero animations into fixed-size `640 × 480 px` uniform cells (`offset = Vector2(-320, -480)` in `Sprite2D` with `centered = false`, or explicit bottom-center foot anchor).
* **OpenGL 3 Texture Width Cap:** Keep every generated strip/sheet texture **under `4096 px` wide** (e.g., max `6` columns × `640 px` = `3840 px` wide) for guaranteed OpenGL 3 Compatibility hardware/driver safety on Batocera.
* **Foot Anchor:** Align every frame's ground-contact feet to the exact **bottom-center** of the `640 × 480 px` cell so swapping armor tiers (`Lv. 0 → Lv. 3`) never shifts the character on the Z-lane.
* **Ground Shadow:** Separate `Ellipse` sprite beneath `VisualPivot` (semi-transparent dark indigo `#120e1c` at `45%` alpha) that shrinks slightly as `z_height` increases.

## Required Animation States per Hero
Minimum animation set for vertical slice parity:
1. `idle` (4–6f) + `idle_personality` (triggered after 3s no input)
2. `walk` (6–8f) + `dash` (4f)
3. `jump_rise` / `jump_fall` / `land`
4. `attack_1`, `attack_2`, `attack_3` (plus `attack_4` for Ari)
5. `attack_hold_charge` + `attack_hold_release`
6. `attack_dash`, `attack_air`, `attack_anti_air`
7. `special_35`, `ultimate_solo`, `duo_callout`
8. `hurt`, `knockdown`, `getup`, `intro`, `victory`

## Godot Import & Post-Processing Rules
* Every `.png` under `assets/sprites/` MUST have `Filter = Nearest`, `Mipmaps = Off`, `Fix Alpha Border = Off` (or clean nearest-neighbor quantization).
* When downscaling or processing reference art via Python/Pillow scripts, always use `Image.NEAREST`, quantize strictly to the hero's locked palette from `docs/characters/<id>.md`, and strip stray semi-transparent alpha pixels (`alpha < 128 -> 0`, `alpha >= 128 -> 255`).
* Never rely on runtime Godot shaders to "pixelate" high-res art; author and store true pixel-grid PNGs.
