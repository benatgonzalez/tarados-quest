---
name: hibit-sprite-pipeline
description: Convert attached concept sprites or PhotoCraft-cleaned masters into consistent 1920x1080 Full HD Hi-Bit pixel art spritesheets (1991 Capcom CPS-1 / Knights of the Round aesthetic) via PhotoCraft MCP, PixelLab MCP, tools/pixellab_pack.py, and tools/sprite_processor.py. Use when creating, slicing, importing, or auditing hero/enemy pixel art assets.
---

# Hi-Bit Sprite Pipeline Skill

## Strict Visual Standards
* **Target Canvas:** `1920 × 1080` Full HD native resolution (`canvas_items` stretch, `keep` aspect, `Nearest` texture filter, Mipmaps OFF, OpenGL 3 Compatibility, fixed `60 FPS`, pixel snapping ON) preserving a crisp 1991 Capcom CPS-1 / *Knights of the Round* Hi-Bit pixel-art aesthetic with zero blurry filtering. Never mix pixel densities ("mixels").
* **Proportional Hero Heights (Standing Neutral on 1080p Viewport, `2.25×` Scale from `192 × 192` Cells):**
  * **George:** `~435 px` viewport (`~193 px` in-cell, 193 cm)
  * **Ñat:** `~415 px` viewport (`~184 px` in-cell, 185 cm)
  * **Osko:** `~385 px` viewport (`~171 px` in-cell, 170 cm)
  * **Ari:** `~365 px` viewport (`~162 px` in-cell, 162 cm)
  * **JJ:** `~360 px` viewport (`~160 px` in-cell, 160 cm)
* **Pick-Ups & HUD Portraits:** Pick-ups `64 × 64 px` to `96 × 96 px` crisp icons (`docs/ITEMS.md`); HUD portraits `128 × 128 px` Nearest-filtered arcade frames (`tools/sprite_processor.py --portrait ... --portrait-size 128 --portrait-colors 0`).
* **Outlines & Shading:** 4-tone cel shading ramps per color group and crisp dark tinted outlines (seldom pure `#000000`) with hard binary alpha (`alpha < 128 -> 0`, `>= 128 -> 255`).

## Strict Rule: No Procedural Python-Drawn Sprites
* **NEVER generate final character sprites using procedural Python shapes** (Pillow/PIL ellipses, rectangles, lines, or polygons) and **NEVER bolt floating `Polygon2D`/`ColorRect` geometry onto a sprite** for physical transformations (like hair, capes, or mounts).
* **All character and enemy sprites MUST follow the centralized PhotoCraft MCP + PixelLab MCP pipeline below**, packed with `tools/pixellab_pack.py` / `tools/sprite_processor.py`.

---

## Canvas, Folder & Strip Standards
* **Uniform Cell & Strip Size:** `192 × 192 px` transparent cells (`centered = false`, `offset = Vector2(-96, -192)`, `scale = Vector2(2.25, 2.25)` in `Sprite2D`).
* **9-Frame Horizontal Strips:** PixelLab `animate_image_pixminimax(..., frame_count=8)` returns `frame_count + 1 = 9` frames (`index 0` = input master unchanged + `8` generated frames), packed horizontally into **`1728 × 192 px`** (`hframes = 9, vframes = 1`), well under the `4096 px` OpenGL 3 Compatibility texture width cap.
* **Foot Anchor:** Align every master's lowest opaque foot pixel to the exact **bottom-center** (`x = 96, y = 191`) of its `192 × 192 px` cell so swapping armor tiers (`Lv. 0 → Lv. 3`) never shifts the character on the Z-lane.
* **Standard 12-Animation Tier Folder Layout (`assets/sprites/heroes/<id>/lv{0,1,2[,3]}/`):**
  * `master_idle.png` (`192 × 192`)
  * `idle.png`, `walk.png`, `attack_1.png`, `attack_2.png`, `attack_3.png`, `attack_hold.png`, `special_35.png`, `ultimate_solo.png`, `jump.png`, `hurt.png`, `knockdown.png`, `victory.png` (all `1728 × 192`)
* **Ground Shadow & Godot Imports:** Separate `GroundShadow` polygon beneath `VisualPivot` (`#120e1c` at `45%` alpha). Every `.png` under `assets/sprites/` MUST have `Filter = Nearest`, `Mipmaps = Off` (always run `Godot --headless --path . --import` after generating assets).

---

## Production Pipeline (Steps A–E, Token-Optimized)

### Step A — Ingest & Prep (`assets/raw_packs/` is gitignored)
1. **HUD Portrait (`128 × 128`):**
   ```bash
   python3 tools/sprite_processor.py --portrait assets/raw_packs/<id>_portrait.png \
     --portrait-out assets/sprites/heroes/<id>/portrait.png --portrait-size 128 --portrait-colors 0
   ```
2. **Lv. 0 Master Idle (`192 × 192`):**
   * Use **PhotoCraft MCP** (`doc_open` → `select.magicWand` with `antiAlias=false, contiguous=false` on `#FF00FF` → `edit.clear` → `doc_save`) to strip magenta chroma-key cleanly without eating highlights/tattoos.
   * Run `remove_magenta_chroma_key` + `enforce_binary_alpha` + `Image.NEAREST` scale to the hero's exact in-cell standing height (`~160–193 px`) and snap the lowest opaque pixel to `y = 191`, centered by torso X (`x = 96`), saving to `assets/sprites/heroes/<id>/lv0/master_idle.png`.

### Step B — PixelLab MCP Fast-Path & Token Savers
Follow these rules to avoid wasted tool turns, validation errors, and polling tokens:
1. **Check Balance & Concurrency First:** Call `get_balance` once at session start (Tier 1 = 8 concurrent jobs).
2. **Always Upload Once via `get_upload_url`:**
   * Call `get_upload_url`, upload the `192 × 192` PNG via `curl -sS -F "file=@..." "<upload_url>"` to get `upload:<id>`.
   * Reuse the same upload URL for 15 minutes across tiers; **never** pass inline `*_base64` strings (clients truncate them and waste tokens).
3. **NEVER Poll `get_image` in a Loop:**
   * Fire batches of up to **8 concurrent jobs**, then wait once with `wait_for_jobs(min_finished=N, timeout_seconds=240)`.
   * Download & pack directly via `tools/pixellab_pack.py` (no need to call `get_image` for URLs!).
4. **`subject_description` Cap:** Keep `subject_description` strictly **`<= 300` characters** (target `<= 240` chars) to avoid Pydantic rejection.
5. **Motion Prompting:** Use `animate_image_pixminimax` with `frame_count=8`, `no_background=true`, `view="side"`, `direction="east"`. For `idle`, pass `last_frame_url = first_frame_url` so the loop closes smoothly.

### Step C — Sequential Armor Master Chain (`Lv. 0 → Lv. 3`)
1. Generate each upgraded master sequentially via `edit_image_pro_flash` (`method="text"`, `no_background=true`, 6 gens at `192 × 192`):
   * `lv0/master_idle.png` → **`lv1/master_idle.png`** (Lv. 1 armor/weapon from `docs/characters/<id>.md`, keeping exact face/pose/silhouette).
   * `lv1/master_idle.png` → **`lv2/master_idle.png`** (Lv. 2 signature armor/weapon).
   * **`lv3/master_idle.png` (Seamless Lv. 3 Rule):** If Lv. 3 adds physical character geometry (e.g. JJ's *Hair Transplant* flowing mane, George's *Warhorse*), ALWAYS generate `lv3/master_idle.png` from `lv2/master_idle.png` and bake a full `lv3/` 12-animation set. Pure aura/halo transformations (e.g. Ñat) may reuse `lv2/` sheets + `overcharge_aura.gdshader` + `CPUParticles2D`.
2. Download every master with `tools/pixellab_pack.py master <job_id> assets/sprites/heroes/<id>/lv<N>/master_idle.png`, verify `raw_y_bot=191`, and visually inspect with `read_file` before uploading and animating that tier.

### Step D — Parallel Batch Animation Generation & Packing
For each tier (`lv0..lv2` or `lv0..lv3`), upload its `master_idle.png` and fire the 12 `animate_image_pixminimax` jobs in parallel batches of up to 8, waiting with `wait_for_jobs`, then pack every strip via:
```bash
python3 tools/pixellab_pack.py strip <job_id> assets/sprites/heroes/<id>/lv<N>/<anim>.png \
  --raw-dir assets/raw_packs/<id>_strips/lv<N>_<anim>
```
Spot-check key packed strips (`idle.png`, `walk.png`, `attack_3.png`, `ultimate_solo.png`) with `read_file`.

### Step E — Godot Import & Playtest Gate
Run `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import` and run the hero's verification scene before launching `/Applications/Godot.app/Contents/MacOS/Godot --path . --rendering-driver opengl3`.
