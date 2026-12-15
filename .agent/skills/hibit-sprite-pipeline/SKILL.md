---
name: hibit-sprite-pipeline
description: Convert free arcade/fantasy sprite packs or hand-authored pixel-grid PNGs into consistent 640x360 Hi-Bit pixel art spritesheets (1991 Capcom CPS-1 / TMNT Shredder's Revenge density), palettes, and Godot AnimationPlayer/SpriteFrames setups via PhotoCraft MCP. Use when creating, slicing, importing, or auditing pixel art assets.
---

# Hi-Bit Sprite Pipeline Skill

## Strict Visual Standards
* **Target Canvas:** `640 × 360` native resolution (TMNT: Shredder's Revenge pixel density with 1991 Capcom CPS-1 / *Knights of the Round* art direction; exact `3×` integer scale to `1920×1080`). Never mix pixel densities ("mixels").
* **Proportional Hero Heights (Standing Neutral, ~36–40% of screen height):**
  * **George:** `~144 px` (193 cm)
  * **Ñat:** `~136 px` (185 cm)
  * **Osko:** `~126 px` (170 cm)
  * **Ari:** `~120 px` (162 cm)
  * **JJ:** `~118 px` (160 cm)
* **Pick-Ups:** `24 × 24 px` to `32 × 32 px` crisp icons (`docs/ITEMS.md`).
* **Outlines & Shading:** 4–5 tone shading ramps per color group and crisp 1 px dark tinted outlines (seldom pure `#000000`) for readable silhouettes against busy tavern/citadel backgrounds.

## Strict Rule: No Procedural Python-Drawn Sprites
* **NEVER draw final sprites using procedural Python shapes** (Pillow/PIL ellipses, rectangles, lines, or polygons).
* **All sprites MUST be sourced from free arcade/fantasy sprite packs (or hand-authored pixel-grid PNGs)**, cleaned and color-graded via **PhotoCraft MCP**, and quantized/packed with **4–5 tone shading ramps** and **crisp 1 px dark tinted outlines**.

## Sprite Sheet & Pivot Conventions
* **Uniform Cell Size:** Pack hero animations into fixed-size `256 × 192 px` uniform cells (`offset = Vector2(-128, -192)` in `Sprite2D` with `centered = false`, or explicit bottom-center foot anchor).
* **Foot Anchor:** Align every frame's ground-contact feet to the exact **bottom-center** of the `256 × 192 px` cell so swapping armor tiers (`Lv. 0 → Lv. 3`) never shifts the character on the Z-lane.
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
