# Project Standards — Tarados Quest

These rules are always active across all tasks in this repository. Never contradict `docs/GDD.md`, `docs/characters/*.md`, `docs/DUO_ULTIMATES.md`, or `docs/ITEMS.md`.

## 1. Engine & Rendering Constraints
* **Engine:** Godot 4.x using the **`Compatibility` (OpenGL 3)** renderer exclusively (required for Batocera Linux x86_64 arcade cabinet compatibility). Never enable Forward+ or Vulkan-only shaders/features.
* **Native Viewport:** `1920 × 1080` (16:9 Full HD native for Batocera Linux x86_64 cabinet, preserving a crisp 1991 Capcom CPS-1 / *Knights of the Round* Hi-Bit pixel-art aesthetic with no blurry filtering).
  * Stretch Mode: `canvas_items`.
  * Stretch Aspect: `keep`.
  * Default Texture Filter: `Nearest` (`CanvasItem.TEXTURE_FILTER_NEAREST`). Mipmaps **OFF**.
* **Framerate:** Fixed `60 FPS` physics tick (`physics/common/physics_ticks_per_second = 60`).
* **Pixel Snapping:** Enable `rendering/2d/snap/snap_2d_transforms_to_pixel` and `snap_2d_vertices_to_pixel`. Never use sub-pixel sprite scaling or mixels (mixed pixel sizes).

## 2. 2.5D Belt-Scroller Coordinate Architecture
* **Ground Plane (`X` & `Z`):** Every actor's root `CharacterBody2D` lives strictly on the ground plane (`position.x` = horizontal lane, `position.y` = Z-depth).
* **Simulated Jump Height (`Y`):** Jumping MUST NOT move the root `CharacterBody2D.position.y`. Instead, track a `z_height: float` (height off the ground) and offset the child `VisualPivot` node upward (`visual_pivot.position.y = -z_height`).
* **Depth Sorting:** Enable `y_sort_enabled = true` on the main Stage `Actors` container so sorting is always driven by ground-plane feet (`root.position.y`), never by jump altitude.
* **Combat Depth Check:** Every Hitbox/Hurtbox collision MUST verify Z-depth tolerance (`abs(attacker.global_position.y - defender.global_position.y) <= z_hit_tolerance`, default `56.0 px`) before applying damage.

## 3. Code & GDScript Conventions
* **Strict Static Typing:** Always type variables, function parameters, and return values (`var speed: float = 440.0`, `func take_damage(amount: int) -> void:`).
* **Data-Driven Design:** Store hero stats, moves, items, and waves in `.tres` `Resource` files under `res://data/`. Never hardcode hero numbers inside shared combat scripts.
* **Composition Over Inheritance:** Use modular child components (`HealthComponent`, `ManaComponent`, `Hitbox`, `Hurtbox`, `StateMachine`) instead of monolithic character scripts.
* **Signals:** Communicate upward via typed signals; call methods downward. Never use brittle `get_node("../../..")` paths.

## 4. Arcade 3-Button Input & 4-Player Standards
* Support 1–4 simultaneous local players (`player_index` 0–3) mapped dynamically to joypads/arcade encoders + keyboard fallback for P1/P2.
* Action naming convention: `p{1-4}_left`, `p{1-4}_right`, `p{1-4}_up`, `p{1-4}_down`, `p{1-4}_attack`, `p{1-4}_jump`, `p{1-4}_power`, `p{1-4}_start`.
* Strictly respect the 3-button arcade layout (`Attack`, `Jump`, `Power`). Never add extra buttons (no dedicated Block, Dodge, or Interact buttons).

## 5. Repository Layout
```text
res://
├── .agent/
│   ├── rules/project-standards.md
│   └── skills/<skill-name>/SKILL.md
├── docs/                   # Single source of truth (GDD, characters, duos, items, stages)
├── src/
│   ├── autoload/           # GameManager, InputRouter, HitstopManager, AudioManager
│   ├── core/               # StateMachine, Hitbox, Hurtbox, FighterBase, Components
│   ├── heroes/             # Per-hero scenes & custom scripts (nat, jj, ari, osko, george)
│   ├── enemies/            # Enemy archetypes & AI states
│   ├── items/              # Pickup scene, Relic scene, BreakableProp
│   ├── stages/             # Stage scenes, CameraLockZone, WaveSpawner
│   └── ui/                 # 4-player HUD, Character Select, Title Screen
├── data/                   # .tres resources (heroes/, items/, waves/, duos/)
└── assets/                 # sprites/, audio/, fonts/
```

## 6. Git & Commit Hygiene
* **Automatic Commits & Push:** At the end of every completed milestone or chat session, automatically stage, commit, and push changes to `origin` (`main`) so project progress is cleanly versioned and backed up on GitHub.
* **Conventional Commits:** Write clear, concise Conventional Commit messages using standard prefixes (`feat:`, `fix:`, `docs:`, `refactor:`, `chore:`, `art:`) that describe what was accomplished.
* **Clean Staging:** Always check `git status` before committing and never stage or force-add ignored build/cache files (`.godot/`, `build/`, `*.translation`, `.DS_Store`, `export_credentials.cfg`), private raw reference photos (`assets/references/`), raw sprite packs (`assets/raw_packs/`), or any secrets/credentials.
* **Push Safety:** Never force-push (`git push --force`). If a push is rejected (e.g., remote has newer commits or an auth issue), stop and alert the user instead of rewriting history.

## 7. Headless Import & Verification
* Always run `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import` after adding or modifying `.png` sprite assets so Godot generates `.import` metadata cleanly (`Nearest`, `Mipmaps = Off`).
* Always run verification suites as scenes (`Godot --headless --path . res://tests/verify_<hero>.tscn`) rather than `-s res://tests/verify_<hero>.gd`, because `-s` skips project Autoloads (`HitstopManager`, `InputRouter`).

