---
name: character-builder
description: Implement a playable hero (stats, armor tiers Lv.0-Lv.3, full 3-button moveset, Mana fallbacks, personality loops, and Duo hooks) from docs/characters/<id>.md. Use when creating or tuning Ñat, JJ, Ari, Osko, or George.
---

# Character Builder Skill

## Mandatory Pre-Read
Before writing any hero code or `.tres` file, read:
1. `docs/characters/<hero_id>.md`
2. `docs/GDD.md` (stat budget `10→12→14→18` & 3-button controls)
3. `docs/ITEMS.md` (for `favorite_heroes` craving hooks)
4. `docs/DUO_ULTIMATES.md` (for this hero's 4 Duo pairings)

## Implementation Checklist per Hero

### 1. Data Resource (`data/heroes/<hero_id>_stats.tres`)
Create a `HeroStats` resource containing:
* `hero_id: StringName` (`&"nat"`, `&"jj"`, `&"ari"`, `&"osko"`, `&"george"`)
* Exact 4-tier stat arrays (`might`, `agility`, `arcana`, `vigor`) matching the character Markdown table (`Total = 10, 12, 14, 18`).
* `craving_item_id: StringName` (for floating heart/emote feedback on pickup).
* Derived runtime formulas:
  * `max_hp` scales from `Vigor`.
  * `move_speed` & combo cancel windows scale from `Agility`.
  * `mana_per_hit` & spell multipliers scale from `Arcana`.
  * Physical melee damage & guard break power scale from `Might`.

### 2. Scene Structure (`src/heroes/<hero_id>/<hero_id>.tscn`)
Inherit from `FighterBase`:
* `VisualPivot/Sprite2D` (`texture_filter = 1`, `centered = false`, `offset = Vector2(-96, -192)`, `scale = Vector2(2.25, 2.25)`, `hframes = 9`, `vframes = 1`).
* `AnimationPlayer` driving frame index AND method calls (`spawn_*_vfx`, `trigger_*_impact`), with Capcom CPS-1 variable frame timing.
* `StateMachine` / typed `State` enum with hero-specific overrides only where needed (e.g., George's frontal block during `Hold Attack` charge, Osko's translucent fade during 3s idle).

### 3. Moveset & Mana Fallback Rules
* Wire all 10 move slots from the hero's Markdown table:
  * Basic combo chain (`3` hits for Ñat/JJ/Osko/George; `4` hits for Ari).
  * `Hold Attack` (`0.4–0.5s`), `Dash Attack`, `Jump → Attack`, `Jump + Attack` (rising anti-air).
  * `Power` (`35–99% Mana`) → 360° Special with invulnerability frames.
  * `Tap Power` (`100% Mana`) → Solo Ultimate (freeze-frame + screen-wide effect; Ñat also triggers **50% Party Heal**).
  * `Hold Power` (`100% Mana`) → Duo Call-Out rune circle.
* **Mage 0-Mana Fallback (Ñat & Osko):** If `mana < move.mana_cost` on a magic combo finisher or Hold Attack, automatically branch to the documented 0-Mana physical fallback animation/damage without breaking the combo.

### 4. Personality Loops
* **Intro:** Play once on stage start before unlocking player input.
* **Idle Timer:** Start a `3.0s` timer whenever in `Idle`; trigger the hero's signature gag animation until any directional or button input occurs.
* **Victory:** Play on stage clear after boss defeat.

---

## Proven Godot 4 Implementation Patterns (from Ñat & JJ)
* **`TIER_SHEETS: Array[Dictionary]`:** Map `lv0..lv2` (or `lv0..lv3` when Lv. 3 has distinct physical sprites like JJ's *Hair Transplant* or George's *Warhorse*) across the 12 standard sheets (`idle`, `walk`, `attack_1`, `attack_2`, `attack_3`, `attack_hold`, `special_35`, `ultimate_solo`, `jump`, `hurt`, `knockdown`, `victory`), locking `Vector2(2.25, 2.25)` scale and `Vector2(-96, -192)` offset uniformly.
* **Seamless Mid-Attack Armor Hot-Swaps:** Expose `set_armor_level(new_level: int)` (with `apply_armor_level` forwarding to it) and call `_apply_sprite_sheet_for_anim(active_anim, true)` so F1/Relic swaps preserve `sprite.frame` and `state` without snapping or dropping active hitboxes.
* **Disable Legacy Procedural WeaponSmear:** Set `use_procedural_weapon_smear = false` in `_ready()` and rely on PixelLab's crisp native weapon-slash smears.
* **Shared Hit-Flash & Overcharge Rim Shader:** Apply `res://src/vfx/overcharge_aura.gdshader` to `sprite.material` with the hero's `aura_color` uniform (gold for Ñat, molten crimson `Color(1.0, 0.24, 0.18, 1.0)` for JJ, etc.), and set `_hit_flash_material = _overcharge_material` so white hit-flash and Lv. 3 rim glow coexist in one pass. Add pixel-art `CPUParticles2D` inside `VisualPivot/OverchargeAura` instead of chunky polygons.
* **Playground Wiring:** Register new heroes in `HERO_SCENES` in `src/stages/greybox_stage.gd` (enabling `Tab`/`F5` live hero switching, `F1–F4` debug keys, and clean signal disconnect/rebind via `GreyboxHUD.bind_hero()`).

## Verification
Create `tests/verify_<hero_id>.tscn` wrapping `tests/verify_<hero_id>.gd` (mirroring `tests/verify_nat.tscn` / `tests/verify_jj.tscn`) and run:
```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/verify_<hero_id>.tscn
```
> **IMPORTANT:** Never pass `-s res://tests/verify_<id>.gd` directly — Godot's `-s` flag runs outside the main project tree and skips Autoloads (`HitstopManager`, `InputRouter`). Always run the `.tscn` test scene!

Confirm damage output against a `100 HP` test dummy matches the `Lv. 0 / 1 / 2 / 3` table in `docs/characters/<hero_id>.md` within ±5%, and verify Lv. 3 Overcharge reverts cleanly to Lv. 2 after 20–25 seconds.
