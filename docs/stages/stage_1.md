# Stage 1 — Timed Tavern Street (1920 × 1080 Locked Spec)

> **Status:** Active Build Specification *(Pass 1 Foundation)*  
> **Stage ID:** `stage_1` (`res://src/stages/stage_1/stage_1.tscn`)  
> **Sources of Truth:** `docs/GDD.md`, `docs/ITEMS.md`, `.agent/skills/hibit-sprite-pipeline/SKILL.md`, `src/core/fighter_base.gd`

---

## 1. Stage Overview & Technical Bounds

* **Setting & Vibe:** Our real-world Basque hometown (Portugalete) reimagined as a medieval fantasy pintxo street at dusk in **1991 Capcom CPS-1 (*Knights of the Round*) Hi-Bit pixel art** — deep twilight indigo-to-burnt-amber sky, 4–5 tone cel-shading, dark tinted outlines, warm glowing tavern windows, hanging signs, and wrought-iron street lanterns.
* **Exact 5-Screen Progression (`#5 → #4 → #1 → #3 → #2`, `9,600 px` total = 5 × 1920 px):**
  1. **Screen 1 (`X = 0..1920`, Photo `#5`):** **Monolith Corner** — Stepped stone monolith landmark on cobblestone avenue (entry & warm-up breakable props).
  2. **Screen 2 (`X = 1920..3840`, Photo `#4`):** **Plaza de la Ranchería** — Tiered stone plaza walls with obelisk finials, steps, iron fountain, plum/green trees, and tavern archways (`EncounterZone 1`).
  3. **Screen 3 (`X = 3840..5760`, Photo `#1`):** **Old Town Pintxo Alley** — Narrow stone tavern fronts, timber *mirador* bay windows, crooked clock sign (`21:59`), and ivy-clad stone facade (`EncounterZone 2`).
  4. **Screen 4 (`X = 5760..7680`, Photo `#3`):** **Churruca Kaia Hanging Bridge Promenade** — Waterfront stone balustrade, promenade lanterns, full red-iron **Vizcaya Hanging Bridge** span overhead, and pre-boss **Chuletón** crate (`EncounterZone 3`).
  5. **Screen 5 (`X = 7680..9600`, Photo `#2` — BOSS ARENA):** **Plaza del Solar (Ironworker Monument Arena)** — The carved stone pedestal & bronze Basque ironworkers monument framed by ornate dark-blue wrought-iron railings, with the Vizcaya Hanging Bridge rising in the twilight parallax behind (`EncounterZone 4` — Boss Arena).
* **Stage Gimmick ("Timed Tavern Street — Last Call"):**
  * Brisk `180s` classic Capcom arcade countdown timer ticking in the top HUD (pulses crimson/gold below `30s`).
  * Clearing Stage 1 awards a **`LAST CALL TIME BONUS`** (`remaining_seconds × 50` gold).
  * Reaching `0` during playtesting does not hard-fail; instead it triggers a **`HURRY UP! LAST CALL!`** banner and boosts active enemy aggression (`1.35×` move speed).
* **Native Resolution & Renderer:** `1920 × 1080` (`canvas_items` stretch, `keep` aspect, `Nearest` texture filter, Mipmaps OFF, Compatibility OpenGL 3 renderer, fixed `60 FPS`, pixel snapping ON).
* **WalkBounds (Z-Lane Combat Strip):**
  * `min_y = 600.0`, `max_y = 1008.0` (`408 px` walkable cobblestone belt matching `FighterBase` defaults and `360–415 px` tall heroes).
  * Global horizontal limits: `min_x = 64.0`, `max_x = 9536.0`.
  * During an active `EncounterZone` camera lock `[lock_min_x, lock_max_x]`, player and enemy horizontal bounds clamp dynamically to `[lock_min_x + 64.0, lock_max_x - 64.0]`.

---

## 2. Town-Anchored Multi-Layer Parallax Architecture

Every environment chunk is authored `<= 2048 px` wide (well beneath OpenGL 3's `4096 px` cap), with `Nearest` filtering (Mipmaps OFF).

| Layer / Node | Scroll Factor | Screen Y Band (`1080 px`) | Chunks & Visual Elements |
|---|---|---|---|
| **Far Dusk Sky (`ParallaxLayer`)** | `0.2×` | `Y = 0..600` | `sky_01.png`, `sky_02.png` (`256×144` scaled `7.5×`) — Deep twilight indigo-to-amber sunset gradient, pixel clouds, distant Basque hills, and Vizcaya Hanging Bridge silhouette. |
| **Midground Town (`ParallaxLayer`)** | `0.5×` | `Y = 0..600` | `mid_03.png`, `mid_01.png`, `mid_02.png` (`640×360` scaled `3×`) — Medievalized upper *mirador* stories, bell tower, terracotta roofs, Town Hall clock pediment, red-domed bandstand, and red lattice Hanging Bridge rising behind Screens 4–5. |
| **Playable Pintxo Street (`Node2D`, `1.0×`)** | `1.0×` | `Y = 0..1080` | `street_s1_monolith.png` (`0..1920`), `street_s2_rancheria.png` (`1920..3840`), `street_01.png` (`3840..5760`), `street_03.png` (`5760..7680`), `street_02.png` (`7680..9600`). Building bases/curbs lock cleanly to `Y = 600`; flat cobblestone combat belt spans `Y = 600..1008`; lower gutter spans `Y = 1008..1080`. |
| **`Actors` (`Node2D`, `y_sort_enabled = true`)** | `1.0×` | `Y = 600..1008` | Heroes, enemies, `BreakableProp` tavern props, `ItemPickup` / `RelicPickup` drops, and projectiles, all Z-sorted by ground Y with grounded `#120e1c` drop shadows. |
| **Foreground Framing (`ParallaxLayer`)** | `1.2×` | `Y = 0..230` & `Y = 1014..1080` | `fg_01.png`, `fg_02_clean.png` (`640×360` scaled `3×`) — Wrought-iron lantern silhouettes, hanging wooden tavern signs, archway brackets, and subtle bottom gutter silhouette; center gameplay band stays 100% transparent. |

---

## 3. Breakable Tavern Props & `docs/ITEMS.md` Pickups (`src/objects/`)

All destructible props share `BreakableProp` (`res://src/objects/breakable_prop.gd`) with intact + shattered pixel-art sprites, hit-sparks, pixel wood-splinter bursts, and damped arc-bounce drop physics:

* **`wooden_barrel.tscn`** (`20 HP`) — Wooden Wine Barrel
* **`pintxo_crate.tscn`** (`25 HP`) — Stacked Pintxo Crate
* **`tavern_table.tscn`** (`30 HP`) — Heavy Oak Tavern Table

### Drop Roster (`res://data/items/`)
* All 10 `docs/ITEMS.md` items: `lays.tres`, `doritos.tres`, `nubes.tres` (Osko craving), `tuna_can.tres`, `herbal_tea.tres` (JJ craving), `coke.tres`, `coffee.tres` (Ñat & George craving), `kalimotxo.tres` (Ari craving), `cocktail.tres`, and `chuleton.tres` (`+100% HP`, placed in Screen 4 right before the Boss Arena).
* **Arcade Currency & Mana Drops:** `mana_orb.tres` (`+25% Mana`) and `gold_pouch.tres` (`+250 Gold / XP`, always collects on walk-over even at full HP/MP and increments the HUD Gold/Score counter).
* **Armor Upgrades:** `RelicPickup` (`Lv. 0 → Lv. 3`) with tall golden vertical light beam (`docs/GDD.md`).

---

## 4. Encounter Zones, Camera-Lock & Stage 1 Boss (`src/core/encounter_zone.gd`)

1. Crossing an `EncounterZone` `trigger_x` smoothly locks `Camera2D` limits and actor `WalkBounds` horizontal limits to `[lock_min_x, lock_max_x]`.
2. Sub-waves spawn from alternating screen edges (`GreyboxGrunt` Pass 1 test dummies).
3. Clearing all sub-waves unlocks `Camera2D`, flashes the blinking Capcom **`GO! →`** HUD arrow with chime SFX (`go_chime.wav`), and restores forward scrolling.

| Zone | Screen / Landmark | Trigger X | Camera Lock `[min, max]` | Waves (Pass 1) |
|---|---|---|---|---|
| **Zone 1** | **Screen 2 — Plaza de la Ranchería** | `2760` | `[1920, 3840]` | `2` grunts → `2` grunts |
| **Zone 2** | **Screen 3 — Old Town Pintxo Alley** | `4680` | `[3840, 5760]` | `3` grunts → `2` grunts |
| **Zone 3** | **Screen 4 — Hanging Bridge Promenade** | `6600` | `[5760, 7680]` | `3` grunts → `3` grunts |
| **Zone 4** | **Screen 5 — Plaza del Solar *(Boss Arena)*** | `8420` | `[7680, 9600]` | **Los Ferrones** (`2` bronze Boss test dummies, `240 HP` each) |

### Stage 1 Boss: Los Ferrones (Twin Bronze Ironworkers Statue Duo)
* **Concept:** The Víctor Chávarri monument's two bronze Basque ironworkers come to life off the pedestal together:
  * **El Forjador (Bearded Smith):** Heavy forge-tongs cleave and shockwave slam.
  * **El Fundidor (Iron Lancer):** Long iron rod thrusts and sweeping Z-lane charges.
* **Pass 1 Implementation:** Entering Zone 4 triggers a statue-awakening camera shake, bronze flash, `statue_awaken.wav` gong rumble, `"LOS FERRONES AWAKEN!"` banner, and spawns 2 oversized metallic-bronze Boss test dummies (`240 HP` each, `1.3×` scale) right in front of the monument pedestal.

---

## 5. Playtest Controls
* **Move / Z-Lane:** `WASD` / Arrow Keys / Arcade Stick (`Double-tap Left/Right` to Dash)
* **Combat:** `J / Z` Attack (`Hold` heavy), `K / X` Jump, `L / C` Power
* **Hero Hot-Swap (`4-Hero Playtest`):** `F5` (or `Tab`) cycles `Ñat → JJ → Ari → Osko` live at current position & facing
* **Debug Keys:** `F1` Armor Lv.0–3, `F2` MP 100%, `F3` MP 0%, `F4` Spawn Grunt + Active Hero Craving, `F6` Skip / Unlock Current Camera Lock
