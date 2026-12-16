# Stage 1 — Timed Tavern Street (1920 × 1080 Specification)

> **Status:** Phase 1 Playable Build (`9,600 px` / 5 Screens) → Phase 2 Target (`28,800 px` / 15 Screens, 5+ min)  
> **Stage ID:** `stage_1` (`res://src/stages/stage_1/stage_1.tscn`)  
> **Sources of Truth:** `docs/GDD.md`, `docs/ITEMS.md`, `.agent/skills/hibit-sprite-pipeline/SKILL.md`, `src/core/fighter_base.gd`

---

## 1. Stage Overview & Technical Bounds

* **Setting & Vibe:** Our real-world Basque hometown (Portugalete) reimagined as a medieval fantasy pintxo street at dusk in **1991 Capcom CPS-1 (*Knights of the Round*) Hi-Bit pixel art** — unified deep twilight indigo-to-burnt-amber palette, 4–5 tone cel-shading, dark tinted outlines, warm glowing tavern windows, hanging signs (**Ziaboga**, **Boxer**, **Portu Zaharra**, **Estropo**), and wrought-iron street lanterns.
* **Hero & World Scale:** Heroes stand `≤ 25%` of 1080p screen height (`~227–270 px` at `1.42×` scale), matching ground-level medieval tavern doors (`~270–300 px`) and leaving generous Z-lane room on the cobblestone belt (`Y = 600..1008`).
* **Native Resolution & Renderer:** `1920 × 1080` (`canvas_items` stretch, `keep` aspect, `Nearest` texture filter, Mipmaps OFF, Compatibility OpenGL 3 renderer, fixed `60 FPS`, pixel snapping ON).
* **Stage Gimmick ("Timed Tavern Street — Last Call"):**
  * Brisk `420s` (`7:00`) flat arcade countdown timer ticking in the top HUD (`layer = 20`, always above foreground layers), pulsing crimson/gold below `30s`.
  * Clearing Stage 1 awards a **`LAST CALL TIME BONUS`** (`remaining_seconds × 50` gold).
  * Reaching `0` during playtesting triggers a **`HURRY UP! LAST CALL!`** banner and boosts active enemy aggression (`1.35×` move speed) instead of instant Game Over.

---

## 2. Full Downhill Portugalete Flow (Phase 2 Target: ~15 Screens / `28,800 px` / 5+ min)

Every district stretches across 2–3 cohesive screens in real downhill walking order toward Plaza del Solar, with the **Vizcaya Hanging Bridge appearing strictly ONCE**:

1. **District 1 — Monolith Corner (`Photo #5`, Screens 1–2):** Stepped stone monolith on cobblestone avenue; entry warm-up & Relic crate.
2. **District 2 — Plaza de la Ranchería (`Photo #4`, Screens 3–4):** Tiered stone walls with obelisk finials, steps, iron fountain, and plum/green trees.
3. **District 3 — Basílica de Santa María (`Photo #6`, Screens 5–6):** Monumental gothic bell & clock tower looming over the stone portico and downhill steps.
4. **District 4 — Torre de Salazar (`Photo #7`, Screens 7–8, Mid-Boss Courtyard):** Medieval stone keep with heraldic banner and Lope García de Salazar statue courtyard.
5. **District 5 — Old Town Pintxo Alley (`Photo #1`, Screens 9–11):** Narrow timber *mirador* canyon featuring clear tavern signboards for **Ziaboga**, **Boxer**, **Portu Zaharra**, and **Estropo**, plus **hero-tall destructible ambush doors** (`spawn_door.tscn`): doors burst open to pour wave enemies onto the street, OR players can smash doors open early for bonus pintxo/mana drops.
6. **District 6 — City Hall Colonnade (`Photo #8`, Screen 12):** Grand arched municipal arcade and wrought-iron balconies leading toward the estuary.
7. **District 7 — Churruca Kaia Hanging Bridge Promenade (`Photo #3`, Screens 13–14):** Waterfront stone balustrade, promenade lanterns, **the single iconic red-iron Vizcaya Hanging Bridge**, and the pre-boss **Chuletón** crate.
8. **District 8 — Plaza del Solar (`Photo #2`, Screen 15 — 2-PHASE BOSS ARENA):** The Víctor Chávarri bronze ironworkers monument behind ornate dark-blue wrought-iron railings, animated as an **in-engine layered CPS-1 pixel cutscene** in two phases:
   * **Phase 1 — Los Ferrones Awaken:** The bronze base figures peel off the stone pedestal (leaving Víctor Chávarri's bust intact up top) and leap slowly onto the cobblestones as **living oxidized bronze statues** with glowing amber eyes/cracks: **El Forjador** (bearded smith tank: giant forge-tongs grab/slam + ember shockwaves) and **El Fundidor** (beret iron-lancer: agile polearm lunges + vaults).
   * **Phase 2 — Víctor Chávarri Descends:** Triggered cleanly **after both *Forjadores* are defeated** — the upper pedestal cracks open, **Víctor Chávarri** leaps down from the top bust spot into full **Golden-Bronze Iron Baron** boss form (tall coat-and-cane duelist with pince-nez glint, cane shockwaves, rapid dash-slashes, and overhead molten ingot/beam drops), leaving the stone monument completely empty.

### Active Phase 1 Playable Build (`9,600 px` / 5 Screens)
* **Screen 1 (`0..1920`, `#5`):** Monolith Corner (warm-up breakables + Relic crate)
* **Screen 2 (`1920..3840`, `#4`):** Plaza de la Ranchería (`Zone 1`: `4 + 4 + 3` enemies + Relic table)
* **Screen 3 (`3840..5760`, `#1`):** Old Town Pintxo Alley with **Ziaboga**, **Boxer**, **Portu Zaharra** signs (`Zone 2`: `5 + 5 + 4` enemies + Relic crate)
* **Screen 4 (`5760..7680`, `#3`):** Hanging Bridge Promenade with **Estropo** sign, single Vizcaya Hanging Bridge, Relic barrel & pre-boss **Chuletón** (`Zone 3`: `5 + 6 + 5` enemies)
* **Screen 5 (`7680..9600`, `#2`):** Plaza del Solar Boss Arena (`Zone 4`: **Los Ferrones** Duo `260 HP` each + `2` escort grunts)

---

## 3. Parallax Layers, Props & Enemy Design Roadmap

* **HUD & Attract Slots:** `GreyboxHUD` (`layer = 20`) renders above `ForegroundParallax` (`layer = 5`); unbound P2–P4 slots display a blinking arcade **INSERT COIN** badge.
* **Breakable Props (`src/objects/`):** `wooden_barrel.tscn` (`20 HP`), `pintxo_crate.tscn` (`25 HP`), `tavern_table.tscn` (`30 HP`) scaled proportionally (`1.55×–1.65×`), spawning all 10 `docs/ITEMS.md` snacks/cravings, `mana_orb.tres`, `gold_pouch.tres`, and **4+ `RelicPickup` drops** across Stage 1.
* **Active Phase 3 Enemy Roster (`src/enemies/`):** `AttackSlotManager` (`2` melee slots/hero) + 5 PixelLab CPS-1 enemy archetypes: `jabber_male` (`Qué, qué` jaw taunt & jab dance), `drunk_thrower` (swaying walk, sip telegraph, arching pintxo-glass throw), `jabber_female` (angry gesture, heavy jabber kick/dance), `knife_duelist` (fast dagger dash-slash & scream telegraph), and `local_police` (slow patrol whistle + pistol shot).
* **Upcoming Phase 2 & Phase 4 Systems:**
  * **Destructible Ambush Doors (`spawn_door.tscn`):** Ground-level tavern doors scaled to hero height (`~230–270 px`) that burst open to spawn waves or can be smashed early for bonus pintxo/mana drops.
  * **2-Phase Layered Monument Boss Cutscene & AI:** Phase 1 living oxidized-bronze **El Forjador** & **El Fundidor** jump off the pedestal (leaving Víctor Chávarri's bust intact); once both fall, Phase 2 triggers **Víctor Chávarri** leaping down as the **Golden-Bronze Iron Baron**, leaving the monument stone pedestal empty.

---

## 4. Playtest Controls
* **Move / Z-Lane:** `WASD` / Arrow Keys / Arcade Stick (`Double-tap Left/Right` to Dash)
* **Combat:** `J / Z` Attack (`Hold` heavy), `K / X` Jump, `L / C` Power
* **Hero Hot-Swap (`4-Hero Playtest`):** `F5` (or `Tab`) cycles `Ñat → JJ → Ari → Osko` live at current position & facing
* **Debug Keys:** `F1` Armor Lv.0–3, `F2` MP 100%, `F3` MP 0%, `F4` Spawn Grunt + Active Hero Craving, `F6` Skip / Unlock Current Camera Lock
