---
name: godot-core-architect
description: Build and maintain the core 2.5D beat 'em up engine systems in Godot 4.x (movement, Z-depth jumping, hitbox/hurtbox, hitstop, Mana/Overcharge, Duo Call-Out, and 4-player input). Use when creating or refactoring shared gameplay architecture.
---

# Godot Core Architect Skill

## Source of Truth
Always read `docs/GDD.md` and `.agent/rules/project-standards.md` before modifying core engine scripts.

## Core Systems to Implement & Maintain

### 1. `FighterBase` (`src/core/fighter_base.gd`)
Base `CharacterBody2D` shared by all heroes and enemies:
* **Ground Movement:** `velocity.x` (full speed) and `velocity.y` (Z-depth speed, typically `0.65×` X speed for classic arcade perspective).
* **Jump Physics:** `z_height: float`, `z_velocity: float`, `gravity: float`. Offset `VisualPivot.position.y = -round(z_height)`. Keep `GroundShadow` locked at `VisualPivot` X and ground `Y = 0`.
* **Facing:** Flip `VisualPivot.scale.x` (`1` or `-1`) cleanly without inverting root physics collisions.

### 2. Combat & Hitbox/Hurtbox (`src/core/hitbox.gd`, `src/core/hurtbox.gd`)
* `Hitbox` (`Area2D`) carries an `AttackData` resource: `damage: int`, `knockback: Vector2`, `hitstun: float`, `hitstop_frames: int`, `z_tolerance: float`, `is_guard_break: bool`, `causes_knockdown: bool`, `mana_gain: float`.
* On overlap, verify:
  1. Different teams (`player` vs `enemy`).
  2. `abs(attacker.global_position.y - defender.global_position.y) <= attack_data.z_tolerance`.
  3. Vertical height overlap (`z_height` ranges intersect).
  4. Target not already hit by the current swing instance ID.

### 3. Game Feel (`src/autoload/hitstop_manager.gd`)
* **Hitstop:** Pause affected actors (or brief `Engine.time_scale` / per-actor freeze timer) for `3–4` frames on light hits, `6–8` frames on heavy finishers/guard breaks, and `15` frames (`0.25s`) on Solo/Duo Ultimate freeze-frames.
* **Micro Screen Shake:** Pixel-snapped camera trauma damped quickly (`0.1s–0.2s`).

### 4. Armor Level (`Lv. 0 → Lv. 3`) & Mana Economy
* Track `armor_level: int` (`0..3`) and `overcharge_timer: float` (`20.0–25.0s` at Lv. 3).
* Picking up a `Relic` increments `armor_level` (`0→1→2→3`). At Lv. 3, picking up another Relic refreshes the `overcharge_timer`. When timer hits `0`, revert cleanly to `Lv. 2`.
* Losing a life resets `armor_level = 0`.
* **Mana (`0.0–100.0`):** Gained on hit (scaled by `Arcana`), on taking damage, and via `ItemData` pick-ups.
* **Duo Call-Out Manager:** When Player A (`mana == 100.0`) holds `Power`, emit `duo_callout_started(player_a)` and spawn their rune circle. If Player B (`mana == 100.0`) presses/holds `Power` within range, consume `100.0` Mana from both and dispatch to `DuoUltimateManager` using sorted hero IDs (`"ari_jj"`, etc.).

### 5. Greybox-First Verification
Before adding pixel art, verify all core mechanics with flat colored `ColorRect` / `Polygon2D` placeholders:
* 2.5D walkbox clamping, Z-sorting between two actors, jump arc with static ground shadow, 3-hit combo with hitstop/knockdown, 35% Special with i-frames, and walk-over `lays.tres` pickup.
