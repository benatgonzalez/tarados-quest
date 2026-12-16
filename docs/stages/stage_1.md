# Stage 1 — Timed Tavern Street (1920 × 1080 Specification)

> **Status:** Active `15,360 px` / 8-Screen Unified `960 × 540` Build (`Screens 1–5` new CPS-1 art + `Screens 6–8` palette-locked & empty-pedestal patched) → `15-Screen` Target  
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

1. **District 1 — Crucifix Monolith Corner (`Photo #5 + Photo #9`, Screens 1–2):** Large, prominent dark-grey granite slab monolith with **sculpted Jesus Christ relief** centered prominently on its stepped stone base (`09_dark_slab_crucifix_monolith.jpg`), flowing smoothly along the avenue into Ranchería.
2. **District 2 — Plaza de la Ranchería (`Photo #4`, Screens 3–4):** Tiered stone walls with obelisk finials, steps, iron fountain, plum/green trees, transitioning seamlessly at right edge directly into Basílica limestone stonework.
3. **District 3 — Basílica de Santa María (`Photo #6`, Screens 5–6):** Zero-gap horizontal continuation of S4's limestone church wall (matching perspective, no arcade gap!), flowing directly into the soaring gothic bell & clock tower and downhill steps.
4. **District 4 — Torre de Salazar (`Photo #7`, Screens 7–8, Mid-Boss Courtyard):** Smooth stone stair transition into the medieval stone keep with heraldic banner and Lope García de Salazar statue courtyard.
5. **District 5 — Santa María Street (`Photo #1`, Screens 9–11):** Long multi-screen downhill Basque street canyon with baked-in tavern names (**Ziaboga**, **Boxer**, **Portu Zaharra**) and non-breakable **background-matched doors** directly below each sign that open to reveal a lively indoor pintxo party as enemies step out, then close cleanly.
6. **District 6 — City Hall Colonnade (`Photo #8`, Screen 12):** Grand arched municipal arcade transitioning seamlessly from Santa María Street toward the waterfront quay.
7. **District 7 — Churruca Kaia Hanging Bridge Promenade (`Photo #3`, Screens 13–14):** Waterfront stone balustrade, **Estropo** baked sign + party door, and the **single vivid red-iron Vizcaya Hanging Bridge** spanning over open estuary sky & water.
8. **District 8 — Plaza del Solar (`Photo #2`, Screen 15 — 2-PHASE BOSS ARENA):** Ornate park **pergola / bandstand centered** with the red Hanging Bridge visible in the background, and the **Víctor Chávarri Monument staged at the far-right foreground edge** with rising dust puffs masking each bronze statue swap:
   * **Phase 1 — Los Ferrones Awaken:** Rising dust hides the swap as the two bronze ironworkers jump off the right-side pedestal onto the plaza (leaving only Víctor Chávarri up top): **El Forjador** & **El Fundidor**.
   * **Phase 2 — Víctor Chávarri Descends:** Triggered cleanly **after both *Forjadores* fall** — dust bursts at the upper pedestal as **Víctor Chávarri** leaps down in **Golden-Bronze Iron Baron** boss form, leaving the pedestal completely bare.

### Active Build (`15,360 px` / 8 Screens, `960 × 540` `2× Nearest` Shared Dusk Palette)
* **Screen 1 (`0..1920`, `v2_s01`):** Monolith Corner (`Photo #5` — warm-up breakables + Escudo Relic crate; Workstream 4 will replace pillar with centered dark granite crucifix slab `Photo #9`)
* **Screen 2 (`1920..3840`, `v2_s02`):** Monolith Avenue (`Zone 1`: staggered wave `4 + 5` enemies)
* **Screen 3 (`3840..5760`, `v2_s03`):** Plaza de la Ranchería West (`Photo #4` — `Zone 2`: `5 + 5` enemies + Relic table)
* **Screen 4 (`5760..7680`, `v2_s04`):** Plaza de la Ranchería Fountain (downhill steps meeting Basílica wall on right edge)
* **Screen 5 (`7680..9600`, `v2_s05`):** Basílica de Santa María West (`Photo #6` — `Zone 3`: `5 + 5 + 4` enemies; Workstream 4 will match S4 right edge with zero gap)
* **Screen 6 (`9600..11520`, `v2_s06`):** Santa María Street (`Photo #1`, palette-locked — **Ziaboga**, **Boxer**, **Portu Zaharra** signs & non-breakable party doors, `Zone 4`: `5 + 5 + 5` enemies + Relic crate)
* **Screen 7 (`11520..13440`, `v2_s07`):** Hanging Bridge Promenade (`Photo #3`, palette-locked + red Vizcaya Hanging Bridge — **Estropo** sign & door, open dusk sky behind river, `Zone 5`: `6 + 5 + 5` enemies + **Chuletón** crate)
* **Screen 8 (`13440..15360`, `v2_s08`):** Plaza del Solar Boss Arena (`Photo #2`, palette-locked + bare stone pedestal — `Zone 6`: **El Forjador & El Fundidor** Phase 1 -> **Víctor Chávarri** Phase 2)

> **Workstream 4 Seamless 15-Screen Queue (Ready for `~23:43` `generate_image` Reset):** Re-render `S1` (prominent centered dark granite crucifix slab from `09_dark_slab_crucifix_monolith.jpg`), fix `S5` continuous nave wall off `S4`'s right edge, add intermediate edge-anchored connector screens (`Basílica Tower`, `Torre de Salazar` `#7`, long 3-screen `Santa María Street` with baked signs & indoor-party matched doors, `City Hall` `#8`), and re-compose `Plaza del Solar` (`S15`) with centered pergola, red Hanging Bridge behind, and far-right foreground Chávarri Monument with dust-masked statue exits.

---

## 3. Parallax Layers, Props & Enemy Design Roadmap

* **HUD & Attract Slots:** `GreyboxHUD` (`layer = 20`) renders above `ForegroundParallax` (`layer = 5`); unbound P2–P4 slots display a blinking arcade **INSERT COIN** badge.
* **Breakable Props (`src/objects/`):** `wooden_barrel.tscn` (`20 HP`), `pintxo_crate.tscn` (`25 HP`), `tavern_table.tscn` (`30 HP`) scaled proportionally (`1.55×–1.65×`), spawning all 10 `docs/ITEMS.md` snacks/cravings, `mana_orb.tres`, `gold_pouch.tres`, and **4+ `RelicPickup` drops** across Stage 1.
* **Active Phase 3 Enemy Roster (`src/enemies/`):** `AttackSlotManager` (`2` melee slots/hero) + 5 PixelLab CPS-1 enemy archetypes: `jabber_male` (`Qué, qué` jaw taunt & jab dance), `drunk_thrower` (swaying walk, sip telegraph, arching pintxo-glass throw), `jabber_female` (angry gesture, heavy jabber kick/dance), `knife_duelist` (fast dagger dash-slash & scream telegraph), and `local_police` (slow patrol whistle + pistol shot).
* **Completed Phase 1–4 Systems:**
  * **Destructible Ambush Doors (`spawn_door.tscn`):** Ground-level tavern doors scaled to hero height (`~232 px`) that burst open to spawn waves or can be smashed early for bonus pintxo/mana drops while blocking the ambush.
  * **2-Phase Layered Monument Boss Cutscene & AI:** Bare stone pedestal hosts perched bronze sprites; Phase 1 living oxidized-bronze **El Forjador** & **El Fundidor** jump down (leaving Víctor Chávarri's bust perched above); once both fall, Phase 2 triggers **Víctor Chávarri** leaping down as the **Golden-Bronze Iron Baron**, leaving the monument pedestal bare.

---

## 4. Playtest Controls
* **Move / Z-Lane:** `WASD` / Arrow Keys / Arcade Stick (`Double-tap Left/Right` to Dash)
* **Combat:** `J / Z` Attack (`Hold` heavy), `K / X` Jump, `L / C` Power
* **Hero Hot-Swap (`4-Hero Playtest`):** `F5` (or `Tab`) cycles `Ñat → JJ → Ari → Osko` live at current position & facing
* **Debug Keys:** `F1` Armor Lv.0–3, `F2` MP 100%, `F3` MP 0%, `F4` Spawn Grunt + Active Hero Craving, `F6` Skip / Unlock Current Camera Lock
