# Stage 1 — Timed Tavern Street (Locked Design Spec)

> **Status:** Locked Specification *(Pending User Approval before Phase 2 scene & resource build)*  
> **Stage ID:** `stage_1` (`res://src/stages/stage_1/stage_1.tscn`)  
> **Sources of Truth:** `docs/GDD.md`, `docs/ITEMS.md`, `docs/stages/backlog_ideas.md`, `src/core/fighter_base.gd`

---

## 1. Stage Overview & Technical Bounds

* **Setting & Vibe:** Cobblestone Basque/hometown pintxo street reimagined as a medieval tavern quarter at dusk — indigo-to-amber sunset sky, glowing wrought-iron lanterns, half-timbered stone facades, hanging tavern signs, and overflowing wine casks.
* **Stage Gimmick ("Last Call / Running Late"):** Brisk arcade pacing nodding to JJ's punctuality obsession and Ñat's perpetual lateness. An optional arcade clear-time bonus ticks cleanly in the HUD without hard-failing players.
* **Native Resolution & Frame Rate:** `480 × 270` (16:9 Hi-Bit pixel art), `60 FPS` deterministic combat logic.
* **Total Stage Length:** `2400 px` (`5` full screen widths).
* **WalkBounds (Z-Lane Combat Strip):**
  * `min_y = 148.0`, `max_y = 252.0` (`104 px` walkable cobblestone strip matching `FighterBase` defaults).
  * Global horizontal limits: `min_x = 16.0`, `max_x = 2384.0`.
  * During an active `EncounterZone` camera lock `[zone_min_x, zone_max_x]`, player horizontal bounds clamp dynamically to `[zone_min_x + 16.0, zone_max_x - 16.0]`.
* **Target Clear Time:** `3.5–4.5 min` (Solo) | `2.5–3.5 min` (2–4P Co-op).

---

## 2. Parallax & Layer Architecture

| Layer / Node | Scroll Factor | Y Band (`270 px`) | Visual Elements & Landmarks |
|---|---|---|---|
| **Far Background (`ParallaxLayer`)** | `0.2×` | `Y = 0..148` | Dusk gradient sky (deep indigo → burnt amber), distant Basque mountain silhouettes, crescent moon, drifting twilight clouds, and the silhouette of the **Bureaucracy Citadel** spire (foreshadowing Stage 2). |
| **Midground Facades (`ParallaxLayer`)** | `0.6×` | `Y = 0..148` | Upper medieval slate rooftops, stone chimneys, timber gables, archway bridges, swaying tavern pennants, and warm amber upper-story windows. |
| **Street Facades (`Node2D`, `1.0×`)** | `1.0×` | `Y = 0..148` | Five continuous street districts across `X = 0..2400` (see landmarks below). |
| **Walkable Street (`1.0×`)** | `1.0×` | `Y = 148..252` | Weathered cobblestone belt with raised stone curb lip at `Y = 148`, gutter drainage stones at `Y = 252`, chalk pintxo scuffs, and warm lantern light pools. |
| **`Actors` (`Node2D`, `y_sort_enabled = true`)** | `1.0×` | `Y = 148..252` | Heroes, enemies, `BreakableProp` props, `ItemPickup` / `RelicPickup` drops, and projectiles, all Z-sorted by ground Y. |
| **Foreground Overlay (`ParallaxLayer`)** | `1.15×` | `Y = 0..24` & `Y = 258..270` | Subtle dark silhouettes (upper lamppost caps, hanging wrought-iron bracket tips, low-opacity bottom cobble trim) — strictly kept outside `Y = 148..252` so player/enemy readability is never blocked. |

### Street Landmarks (`X = 0..2400`)

| X Range | District Name | Visual Hooks & Props |
|---|---|---|
| `0..560` | **El Reloj Roto** *("The Broken Clock")* | Opening tavern frontage with a crooked medieval clock stuck at `21:59`, wooden pintxo chalkboard, lantern posts, and wine barrels. |
| `560..1120` | **Callejón de los Pintxos** | Narrower stone alleyway with overhead amber lantern garlands, recessed keg alcoves, stacked crates, and iron street bollards. |
| `1120..1680` | **La Terraza VIP** | Widened stone terrace with crimson velvet-rope awning, gilded bouncer podium, and VIP barrel stacks (Mid-Boss arena). |
| `1680..2000` | **Paseo del Asador** | Basque grill-house awning with animated chimney smoke, glowing charcoal window, and hanging garlic/pepper braids leading to the plaza gate. |
| `2000..2400` | **Plaza del Barón** | Grand tavern plaza flanked by twin lit braziers, massive oak double doors, and the wrought-iron exit archway leading toward Stage 2. |

---

## 3. Destructible Props & Item / Relic Placement

### Shared `BreakableProp` Behavior
* **Variants:**
  * **Wooden Wine Barrel:** `20 HP` (`1–2` light hits), wood-splinter flash + horizontal shake.
  * **Stacked Pintxo Crate:** `25 HP` (`2` light hits or `1` heavy), crate-shatter flash.
  * **Iron Street Bollard / Cask Stand:** `30 HP` (`2–3` light hits or `1` heavy/guard break), metallic spark flash.
* **Drop Visuals & Timers (`docs/ITEMS.md`):**
  * **Food/Drink Pickups (`ItemPickup`):** Soft white floor shadow + gentle `2 px` vertical bob. Walk-over auto-collect (skipped if both HP and Mana are at `100%`). Blinks at `8.0s` and despawns at `10.0s` during active combat waves; transition-area drops persist until the camera scrolls past.
  * **Armor Relics (`RelicPickup`):** Tall golden vertical light beam so players never confuse an armor upgrade (`Lv. 0 → Lv. 3`) with a snack.

### Stage 1 Prop & Guaranteed Drop Map (All 10 `ItemData` `.tres` Files)

| X | Y | Zone / Area | Prop Type | Guaranteed Drop (`.tres`) | Effect & Signature Craving |
|---|---|---|---|---|---|
| `220` | `172` | Zone 1 (`0..480`) | Wooden Wine Barrel | `lays.tres` | `+15% HP` |
| `430` | `232` | Zone 1 (`0..480`) | Stacked Pintxo Crate | `coffee.tres` | `+40% Mana` *(Ñat & George: `+15% Mana`)* |
| `640` | `168` | Transition `1→2` | Wooden Wine Barrel | `nubes.tres` | `+15% HP / +10% Mana` *(Osko: `+15% Mana`)* |
| `880` | `236` | Zone 2 (`560..1040`) | Stacked Pintxo Crate | `doritos.tres` | `+20% HP` |
| `1040` | `170` | Zone 2 (`560..1040`) | Iron Street Bollard | `herbal_tea.tres` | `+20% HP / +25% Mana` *(JJ: `+15% HP & +15% Mana`)* |
| `1220` | `168` | Zone 3 (`1120..1600`) | Stacked Pintxo Crate | `coke.tres` | `+10% HP / +30% Mana` |
| `1520` | `200` | Zone 3 Mid-Boss KO | *Boss Drop (No Prop)* | **Armor Relic (`RelicPickup`)** | Guaranteed `Lv. 0 → Lv. 3` armor upgrade |
| `1780` | `172` | Zone 4 Pre-Boss (`1600..1980`) | Stacked Pintxo Crate | `kalimotxo.tres` | `+35% HP / +35% Mana` *(Ari: `+15% HP & +15% Mana`)* |
| `1860` | `232` | Zone 4 Pre-Boss (`1600..1980`) | Wooden Wine Barrel | `cocktail.tres` | `+60% Mana` *(Ultimate Fuel)* |
| `1940` | `196` | Zone 4 Pre-Boss (`1600..1980`) | Asador Pintxo Crate | **`chuleton.tres`** | **`+100% HP` Full Heal Feast** *(strictly pre-boss)* |
| `2320` | `174` | Zone 5 Boss (`1920..2400`) | Emergency Wine Barrel | `tuna_can.tres` | `+45% HP` *(mid-fight safety heal)* |

---

## 4. 2-Slot Anti-Stacking Enemy AI System (`AttackSlotManager`)

To prevent belt-scroller crowds from collapsing into an unreadable single-pixel blob:

1. **Two Flanking Slots per Hero:** Each active player registers `2` melee slots in `AttackSlotManager`:
   * `left_slot`: `(target.x - 32.0, target.y)`
   * `right_slot`: `(target.x + 32.0, target.y)`
2. **Slot Reservation & Rotation:**
   * Only melee enemies holding a valid slot token (`left_slot` or `right_slot`) may enter `APPROACH_SLOT → WINDUP → ATTACK`.
   * An enemy automatically releases its slot on entering `RECOVER`, `HITSTUN`, `KNOCKDOWN`, `DEAD`, or if displaced outside `96 px` for `> 1.5s`, letting waiting enemies rotate in smoothly.
3. **Overflow Behavior (`CIRCLE / PACE`):**
   * Any melee enemy without a slot stays at a medium orbit radius (`72–110 px` horizontally) and offsets its Z-lane by `±24–36 px` (clamped inside `WalkBounds` `148..252`), pacing horizontally until a slot opens or another hero becomes available in co-op.
4. **Archetype Exemptions:**
   * **Municipal Clerk (Ranged):** Never claims melee slots; steers to screen-edge anchor zones (`40–70 px` inside active camera bounds).
   * **Pintxo Courier (Fleeing Scout):** Never claims melee slots; runs Z-lane evasion vectors toward the opposite screen edge.

---

## 5. Stage 1 Enemy Archetypes

*(Standard Stage 1 basic grunt baseline = **`100 HP`**.)*

| Archetype | HP | Speed | Role & Attack Pattern | Counterplay & Special Rules |
|---|---|---|---|---|
| **Tavern Thug** *(`Basic Grunt`)* | `100` | `64 px/s` | Bread-and-butter melee brawler. Uses 2-slot flanking (`left_slot`/`right_slot`), telegraph `0.35s` → punch (`12 dmg`, `0.15s` active) → `0.45s` recover. | Anyone; clean 3-hit combo + knockdown training fodder. |
| **Velvet-Rope Bouncer** *(`Shielded Guard`)* | `140` | `52 px/s` | Carries heavy oak/brass barricade shield. **Blocks frontal light hits** (`0 dmg`, metallic clink + slight attacker pushback). Attack: *Shield Bash* (`0.48s` windup, `18 dmg`, knockdown). | Broken by **JJ / George** Guard Breakers, heavy Hold Attacks, magic finishers, or flanking from behind (`1.4s` guard-broken stagger). |
| **Pintxo Courier** *(`Fleeing Scout`)* | `75` | `108 px/s` | Fast runner carrying a glowing golden **Armor Relic** pack. Weaves across Z-lanes and attempts to escape off-screen within `8.5s`. | Countered by **Ari** (Fan of Knives / dash), **Osko / Ñat** ranged, or Ñat Time-Stop. **Drops a guaranteed `RelicPickup` if KO'd before escaping.** |
| **Municipal Clerk** *(`Bureaucrat Clerk`)* | `85` | `58 px/s` | Holds `40–70 px` from camera edges (retreats if a hero closes within `60 px`). Throws slow glowing red **"DENIED" wax-seal projectile** (`14 dmg`, `115 px/s`, applies `2.0s` `-35%` move slow). | Projectile is jumpable or destructible with light attacks. Best interrupted by **Ari** dash or **Ñat / Osko** ranged attacks. |

---

## 6. Encounter Zones, Camera Locks & Wave Pacing

### Arcade "GO! →" Loop
1. Players cross an `EncounterZone` (`Area2D`) trigger X threshold.
2. `StageCamera` locks horizontal bounds to `[zone_min_x, zone_max_x]`, and `WalkBounds` horizontal clamp updates to `[zone_min_x + 16.0, zone_max_x - 16.0]`.
3. `WaveData` `.tres` spawns enemy sub-waves sequentially respecting `spawn_edge`, `delay`, and `max_concurrent`.
4. **Co-op Scaling:** Add `+1` to `max_concurrent` per additional active player beyond P1 (capped at `6` concurrent enemies) and `+1` extra Tavern Thug in sub-waves for 3–4P.
5. Once all sub-waves and active enemies in the zone are cleared, `StageCamera` unlocks to `2400 px` and the HUD flashes **`GO! →`** with a chime SFX.

### Zone-by-Zone Breakdown

| Zone | Name | Trigger X | Camera Lock `[min, max]` | Wave Resource | Waves & Enemy Composition |
|---|---|---|---|---|---|
| **Zone 1** | **Last Call Warm-Up** | `260` | `[0, 480]` | `res://data/waves/stage1_zone1.tres` | **Wave 1A (`delay: 0.3s`, `max: 3`):** `3× Tavern Thug` (`2` right, `1` left).<br>**Wave 1B (`delay: 0.8s`, `max: 3`):** `2× Tavern Thug` (left/right) + `1× Velvet-Rope Bouncer` (right). |
| **Zone 2** | **Alleyway Rush** | `820` | `[560, 1040]` | `res://data/waves/stage1_zone2.tres` | **Wave 2A (`delay: 0.3s`, `max: 3`):** `2× Tavern Thug` (left/right) + `1× Municipal Clerk` (right edge).<br>**Wave 2B (`delay: 0.8s`, `max: 4`):** `1× Pintxo Courier` (left → right Relic runner) + `2× Tavern Thug` + `1× Velvet-Rope Bouncer`. |
| **Zone 3** | **La Terraza VIP *(Mid-Boss)*** | `1360` | `[1120, 1600]` | `res://data/waves/stage1_zone3_midboss.tres` | **Wave 3A (`delay: 0.4s`, `max: 4`):** **Don Braulio** (`320 HP`) + `2× Tavern Thug`.<br>**Reinforcement (at Don Braulio `≤50% HP`):** `1× Municipal Clerk` (left edge). Drops **Armor Relic** on KO. |
| **Zone 4** | **Paseo del Asador *(Breather)*** | *None* | *Unlocked* (`1600..1980`) | *None* | Combat-free pre-boss recovery strip containing `kalimotxo.tres`, `cocktail.tres`, and guaranteed **`chuleton.tres`** (`+100% HP`) crate at `X = 1940`. |
| **Zone 5** | **Plaza del Barón *(Stage 1 Boss)*** | `2040` | `[1920, 2400]` | `res://data/waves/stage1_zone5_boss.tres` | **Boss Encounter (`delay: 0.6s`, `max: 3`):** **El Barón de la Barra** (`550 HP`) + Phase 2 summon (`2× Tavern Thug` once at `60% HP`). |

---

## 7. Mid-Boss & Final Boss Specifications

### Mid-Boss: Don Braulio, The Head Bouncer (`320 HP`)
* **Visual & Role:** Broad-shouldered VIP bouncer in dented iron pauldrons wielding a velvet-rope brass mace and iron-bound wine keg.
* **Moveset:**
  * **Velvet-Rope Lariat:** `0.50s` amber telegraph → advancing clothesline (`22 dmg`, knockdown, `0.45s` recover).
  * **Keg Toss:** Rolls a heavy wine keg across the current Z-lane (`16 dmg`, `135 px/s`, jumpable).
  * **Bouncer Stomp *(Phase 2 `<50% HP`)*:** Heavy boot slam creating a short ground shockwave (`20 dmg`, `1.2×` Z-radius, `0.65s` punish recovery) and triggers `1× Municipal Clerk` reinforcement.
* **Reward:** Guaranteed **Armor Relic** (`RelicPickup`) drop on defeat + **`GO! →`** unlock.

### Final Boss: El Barón de la Barra (The Bar Baron) (`550 HP`)
* **Visual & Role:** Towering medieval tavern magnate (`~88 px` sprite height) wearing gilded brewer plate, carrying a brass beer-tap halberd and a heavy "CLOSING TIME" brass bell.
* **Phase 1 (`100%–60% HP` — "Tab's Open"):**
  * **Brass Halberd Cleave:** 2-hit horizontal sweep (`0.55s` telegraph, `16 dmg` + `20 dmg` knockdown finisher, `0.60s` recover).
  * **Cask Roll:** Kicks `2` staggered oak casks down adjacent Z-lanes (`15 dmg`, jumpable).
  * **Brass Guard Stance:** Holds halberd across chest for `1.0s`; blocks light attacks unless broken by a Guard Breaker / heavy attack (`1.5s` staggered punish window).
* **Phase 2 (`60%–25% HP` — "Last Call!"):**
  * **Closing Bell Summon (once on phase entry):** Brief invulnerability chime that summons `2× Tavern Thug`.
  * **Tap-Slam Charge:** `0.60s` windup → high-speed horizontal rush across the arena (`24 dmg`, knockdown) leaving brief foam-slip trails; crashes into the arena boundary for a `1.2s` dizzy punish window.
  * **Cask Barrage:** Launches `3` rolling casks across `3` Z-lanes, always leaving `1` clear safe lane.
* **Phase 3 (`<25% HP` — "Closing Time Rage"):**
  * Enters heated amber aura (`-20%` recovery time between attacks).
  * **Bell-Toll Shockwave:** Jumps slightly and slams the brass bell (`0.65s` telegraph → `26 dmg` radial shockwave; jump or dash clear to punish during `1.4s` exhausted breath).
* **Victory Sequence:** `12`-frame slow-mo KO hitstop, `"STAGE 1 CLEAR — TAVERN STREET CONQUERED"` banner, clear-time bonus tally, and Stage 2 transition hook.

---

## 8. Phase 2 Implementation File Map *(Upon Approval)*

* **Resources (`res://data/`):**
  * `res://data/items/`: All `10` `ItemData` `.tres` files (`lays`, `doritos`, `nubes`, `tuna_can`, `herbal_tea`, `coke`, `coffee`, `kalimotxo`, `cocktail`, `chuleton`).
  * `res://data/waves/`: `stage1_zone1.tres`, `stage1_zone2.tres`, `stage1_zone3_midboss.tres`, `stage1_zone5_boss.tres`.
* **Stage & Encounter Architecture (`res://src/stages/`):**
  * `stage_camera.gd`, `encounter_zone.gd`, `wave_data.gd`, `wave_entry.gd` (or sub-wave resource), and `src/stages/stage_1/stage_1.tscn` + `stage_1.gd`.
* **Props & UI (`res://src/items/`, `res://src/ui/`):**
  * Generalized `BreakableProp` support (`breakable_barrel.tscn` / variants), `ItemPickup` despawn/blink polish, and HUD **`GO! →`** indicator + Boss HP bar.
* **Enemy AI & Archetypes (`res://src/enemies/`):**
  * `attack_slot_manager.gd`, `enemy_base.gd`, and Stage 1 archetypes (`tavern_thug`, `velvet_bouncer`, `pintxo_courier`, `municipal_clerk`, `don_braulio`, `bar_baron`).
