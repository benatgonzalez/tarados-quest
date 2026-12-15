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
* **Outlines & Shading:** 4-tone cel shading ramps per color group and crisp dark tinted outlines (seldom pure `#000000`) for readable silhouettes against busy tavern/citadel backgrounds.

## Strict Rule: No Procedural Python-Drawn Sprites
* **NEVER generate final character sprites using procedural Python shapes** (Pillow/PIL ellipses, rectangles, lines, or polygons).
* **All character and enemy sprites MUST follow the centralized Antigravity pipeline below**, originating from reference-anchored image generation / Nano Banana 3 animation strips, cleaned via **PhotoCraft MCP**, and auto-segmented/packed via `tools/sprite_processor.py`.

---

## Full Sprite Production Pipeline (Steps A–F)

Every future hero and enemy MUST follow this exact workflow automatically:

### Step A — Reference Anchoring
* Every animation strip MUST be generated using the actor's `assets/raw_packs/<hero_id>_strips/<hero_id>_master_idle.png` (and `<hero_id>_portrait.png` when needed for facial/armor details) as strict visual references via the built-in `image-generator` tool.

### Step B — Mandatory Prompt Formula for All Strips
Every strip generation prompt MUST include all three locks:
* **Style lock:** `"Maintaining the exact character likeness, outfit, weapon, proportions, 1991 Capcom CPS-1 Knights of the Round 16-bit pixel art style, 4-tone cel shading, and dark tinted outlines from the reference image(s)"`
* **Layout lock:** `"Horizontal sprite sheet strip of [N] evenly spaced frames arranged left-to-right on a single row, facing right, no overlapping silhouettes, consistent character scale and baseline feet level across all frames"`
* **Background lock:** `"Completely flat solid bright magenta (#FF00FF) chroma-key background, no floor shadow, no ground, no grid lines, no boxes, no text."`

### Step C — The 4-Strip Hero Set
Keep every generated strip at **max 6 frames** (or pack an **8-frame walk cycle** as two 4-frame strips into a `4 × 2` = `2560 × 960 px` grid) so texture width stays `< 4096 px` (safe OpenGL 3 Compatibility limit):
1. **`strip_1_idle.png`** (`4f` breathing idle) & **`strip_1_walk_a.png` + `strip_1_walk_b.png`** (`8f` side-scrolling walk cycle packed `4 × 2`)
2. **`strip_2_combo.png`** (`6f`: `3f` `attack_1` + `3f` `attack_2`)
3. **`strip_3_magic.png`** (`6f`: `2f` `attack_3` finisher + `2f` `attack_hold` + `2f` `special_35`)
4. **`strip_4_utility.png`** (`6f`: `jump_rise`, `jump_fall`, `hurt`, `knockdown`, `getup`, `victory`)

### Step D — Armor Tiers (`Lv. 0 → Lv. 3`)
* **Lv. 1 & Lv. 2:** Generate by running image-to-image edits directly on the approved Lv. 0 strips (upgrading only armor/weapon per `docs/characters/<id>.md` while keeping exact pose positions and silhouette alignment).
* **Lv. 3 (Overcharge):** Implement purely in Godot (additive aura shader, glowing eyes, floating halo/particles over Lv. 2) — **do not** generate a 4th sprite sheet.

### Step E — PhotoCraft MCP + `tools/sprite_processor.py` Post-Processing
1. **PhotoCraft MCP:** Run PhotoCraft MCP on every raw strip to cleanly remove the `#FF00FF` chroma-key background (preserving white robes/highlights) and normalize exposure/contrast.
2. **`tools/sprite_processor.py` (Pillow + NumPy):**
   * Auto-segment frames left-to-right via connected-component bounding boxes.
   * Enforce hard binary alpha (`alpha < 128 -> 0`, `>= 128 -> 255`).
   * Scale each frame with `Image.NEAREST` to the hero's exact target standing height (`docs/GDD.md`: e.g. Ñat = `415 px`) and snap the lowest foot pixel to the exact bottom-center of a `640 × 480 px` cell.
   * Pack into `assets/sprites/heroes/<id>/` with `Filter = Nearest` (`texture_filter = 1` / `0` project default) and `Mipmaps = OFF`.
   * Process `<hero_id>_portrait.png` into a clean `128 × 128 px` HUD portrait.

### Step F — Human Check Gate
* After generating and wiring **Strip 1** (`idle` + `walk` + `128 × 128 px` portrait), **pause and launch Godot** (`/Applications/Godot.app/Contents/MacOS/Godot --path . --rendering-driver opengl3`) so the user can visually approve the character's walk/idle quality before generating Strips 2–4 and Lv. 1 / Lv. 2.

---

## Sprite Sheet & Godot Import Conventions
* **Uniform Cell Size:** `640 × 480 px` uniform cells (`centered = false`, `offset = Vector2(-320, -480)` in `Sprite2D`).
* **OpenGL 3 Texture Width Cap:** Keep every generated strip/sheet texture **under `4096 px` wide** (max `6` columns × `640 px` = `3840 px`).
* **Foot Anchor:** Align every frame's lowest opaque foot pixel to the exact **bottom-center** (`x = 320`, `y = 479`) of its `640 × 480 px` cell so swapping armor tiers (`Lv. 0 → Lv. 2`) never shifts the character on the Z-lane.
* **Ground Shadow:** Separate `GroundShadow` polygon/ellipse beneath `VisualPivot` (`#120e1c` at `45%` alpha) that shrinks slightly as `z_height` increases.
* **Godot Import Settings:** Every `.png` under `assets/sprites/` MUST have `Filter = Nearest`, `Mipmaps = Off`.
