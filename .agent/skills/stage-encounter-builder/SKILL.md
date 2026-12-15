---
name: stage-encounter-builder
description: Build 2.5D stages, camera lock zones, enemy wave spawners, destructible props, item/relic drops, and enemy AI behaviors. Use when constructing Stage 1 (Timed Tavern Street) or subsequent stages.
---

# Stage & Encounter Builder Skill

## Source of Truth
Read `docs/stages/backlog_ideas.md`, `docs/ITEMS.md`, and `docs/GDD.md` before designing scenes or wave resources.

## Stage Architecture (`src/stages/<stage_id>/`)
* **Parallax & Layers:**
  * Far Background (`ParallaxLayer`, `0.2×` scroll)
  * Midground Buildings / Tavern Facades (`0.6×–1.0×`)
  * Walkable Street (`1.0×`) with explicit `WalkBounds` (`min_y`, `max_y` defining the Z-lane strip, typically bottom `~95–110 px` of the `270 px` screen).
  * `Actors` (`Node2D` with `y_sort_enabled = true`) holding players, enemies, destructibles, and dropped items.
  * Foreground Overlay (`1.15×` subtle silhouettes, never blocking player readability).

## Arcade Camera Lock Zones ("GO!" Loop)
* Divide each stage into discrete `EncounterZone` triggers (`Area2D`).
* When players cross a zone's X threshold:
  1. Lock `StageCamera` horizontal bounds to `[zone_min_x, zone_max_x]`.
  2. Spawn waves sequentially from a `WaveData` `.tres` resource (`enemy_scene`, `spawn_edge`, `delay`, `max_concurrent`).
  3. On clearing all enemies in the zone, unlock camera and flash the classic arcade **`GO! →`** HUD arrow with a chime SFX.

## Destructible Props & Pick-Up Drops
* Props (wooden barrels, pintxo crates, bollards, filing cabinets) share `BreakableProp` (`1–2` hits to break).
* On break, spawn either:
  * A food/drink `Pickup` loaded with an `ItemData` `.tres` from `res://data/items/` (**soft white floor shadow + 2 px bob**, blinks at `8.0s`, despawns at `10.0s` in active combat).
  * An armor `Relic` (**tall golden vertical light beam** so it is unmistakably distinct from snacks).
* Reserve `chuleton.tres` (`+100% HP`) strictly for a guaranteed breakable prop immediately before a Stage Boss.

## Enemy AI Rules (Anti-Stacking)
* Standard Stage 1 grunt baseline = **`100 HP`**.
* **Attack Slot Token System:** Only allow `2` enemies at a time to occupy direct melee flanking slots (`left_slot`, `right_slot`) around a player. Additional enemies circle at medium distance or pace along Z-lanes so crowds never collapse into an unreadable single-pixel blob.
* Implement distinct archetype counterplay per `docs/stages/backlog_ideas.md`:
  * **Shielded Guard:** Blocks frontal light hits; broken by JJ/George Guard Breakers or flanking.
  * **Fleeing Scout:** High Z-lane speed; carries a Relic; countered by Ari's Fan of Knives / mobility.
  * **Bureaucrat Clerk:** Stays near screen edges firing slow projectiles.
