---
name: hibit-sprite-pipeline
description: Convert reference photos or concept sheets into consistent 480x270 Hi-Bit pixel art spritesheets, palettes, and Godot AnimationPlayer/SpriteFrames setups. Use when creating, slicing, importing, or auditing pixel art assets.
---

# Hi-Bit Sprite Pipeline Skill

## Strict Visual Standards
* **Target Canvas:** `480 × 270` native resolution. Never mix pixel densities ("mixels").
* **Proportional Hero Heights (Standing Neutral):**
  * **George:** `84–86 px` (193 cm)
  * **Ñat:** `~80 px` (185 cm)
  * **Osko:** `73–74 px` (170 cm)
  * **Ari:** `69–70 px` (162 cm)
  * **JJ:** `~68 px` (160 cm)
* **Pick-Ups:** `16 × 16 px` to `24 × 24 px` crisp icons (`docs/ITEMS.md`).
* **Outlines & Shading:** Dark tinted outlines (seldom pure `#000000`), 3–4 value ramps per color group, crisp 1 px readable silhouettes against busy tavern/citadel backgrounds.

## Sprite Sheet & Pivot Conventions
* **Uniform Cell Size:** Pack hero animations into fixed-size grids (`128 × 128 px` per cell, or `160 × 128 px` for wide weapons like Ñat's staff, JJ's axe, and George's Lv. 3 Warhorse).
* **Foot Anchor:** Align every frame's ground-contact feet to the exact **bottom-center** of the cell (`offset.y = -cell_height / 2` in `Sprite2D`, or explicit bottom-center anchor) so swapping armor tiers (`Lv. 0 → Lv. 3`) never shifts the character on the Z-lane.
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
