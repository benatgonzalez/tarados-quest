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
* `VisualPivot/Sprite2D` (swaps texture/palette or `SpriteFrames` cleanly on `armor_level_changed(new_level)`).
* `AnimationPlayer` driving both frame index AND `Hitbox` enable/disable tracks + `AttackData` assignment so frame data stays visual and tweakable.
* `StateMachine` with hero-specific overrides only where needed (e.g., George's frontal block during `Hold Attack` charge, George's `Lv. 3` Warhorse trample hitbox, Osko's translucent fade during 3s idle).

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

## Verification
Confirm damage output against a `100 HP` test dummy matches the `Lv. 0 / 1 / 2 / 3` table in `docs/characters/<hero_id>.md` within ±5%, and verify Lv. 3 Overcharge reverts cleanly to Lv. 2 after 20–25 seconds.
