# Stage 1 — Timed Tavern Street (1920 × 1080 Specification)

> **Status:** Active **`24,972 px` / 13-Tile Seamless 15-Screen Chain** (`v2_pano_01..v2_pano_13`, unified 96-color CPS-1 dusk palette)  
> **Stage ID:** `stage_1` (`res://src/stages/stage_1/stage_1.tscn`)  
> **Sources of Truth:** `docs/GDD.md`, `docs/ITEMS.md`, `.agent/skills/hibit-sprite-pipeline/SKILL.md`, `src/core/fighter_base.gd`

---

## 1. Stage Overview & Technical Bounds

* **Setting & Vibe:** Our real-world Basque hometown (Portugalete) reimagined as a medieval fantasy pintxo street at dusk in **1991 Capcom CPS-1 (*Knights of the Round*) Hi-Bit pixel art** — unified deep twilight indigo-to-burnt-amber palette, 4–5 tone cel-shading, dark tinted outlines, warm glowing tavern windows, baked-in pixel signs (**ZIABOGA**, **BOXER**, **PORTU ZAHARRA**, **ESTROPO**), and wrought-iron street lanterns.
* **Hero & World Scale:** Heroes stand `≤ 25%` of 1080p screen height (`~227–270 px` at `1.42×` scale), matching ground-level medieval tavern doors and leaving generous Z-lane room on the cobblestone belt (`WALKBOX_MIN_Y = 735.0`, `WALKBOX_MAX_Y = 1008.0`).
* **Native Resolution & Renderer:** `1920 × 1080` (`canvas_items` stretch, `keep` aspect, `Nearest` texture filter, Mipmaps OFF, Compatibility OpenGL 3 renderer, fixed `60 FPS`, pixel snapping ON).
* **Stage Gimmick ("Timed Tavern Street — Last Call"):**
  * Brisk `480s` (`8:00`) flat arcade countdown timer ticking in the top HUD (`layer = 20`, always above foreground layers), pulsing crimson/gold below `30s`.
  * Clearing Stage 1 awards a **`LAST CALL TIME BONUS`** (`remaining_seconds × 50` gold).
  * Reaching `0` during playtesting triggers a **`HURRY UP! LAST CALL!`** banner and boosts active enemy aggression (`1.35×` move speed) instead of instant Game Over.

---

## 2. Seamless Downhill Portugalete Flow (`24,972 px`, 9 Zones)

Every landmark connects through overlap-spliced `960 × 540` tiles (`v2_pano_01..v2_pano_13`, `<= 966 px` wide per tile, rendered `2× Nearest`) in real downhill walking order toward Plaza del Solar, with the **Vizcaya Hanging Bridge appearing strictly ONCE**:

1. **District 1 — Crucifix Monolith Corner (`Photo #5 + #9`, `Pano 01–02`):** Large prominent dark-grey granite slab monolith centered on its stepped stone base with carved bronze Jesus Christ relief (`09_dark_slab_crucifix_monolith.jpg`), flowing smoothly along the avenue (`Zone 1`: `4 + 5` enemies).
2. **District 2 — Plaza de la Ranchería (`Photo #4`, `Pano 03–04`):** Tiered stone terrace walls, stone steps, single merged iron fountain courtyard (`Zone 2`: `5 + 5` enemies + Relic table), transitioning with zero gap directly onto Basílica limestone masonry.
3. **District 3 — Basílica de Santa María (`Photo #6`, `Pano 04–05`):** Continuous Gothic nave buttresses & flying archways flowing into the towering **Basílica Clock & Bell Tower** (`Zone 3`: `5 + 5` enemies).
4. **District 4 — Torre de Salazar (`Photo #7`, `Pano 06–07`):** Courtyard lawn with **Lope García de Salazar** statue, medieval keep flying the crimson Maltese Cross banner (`Zone 4`: `5 + 6` enemies + Escudo Relic crate), and arched stone Old Town gateway.
5. **District 5 — Santa María Street (`Photo #1`, `Pano 07–09`):** Long Basque mirador canyon with baked-in signs and backdrop-exact hinged double doors (`Door_Ziaboga` in `Zone 5`, `Door_Boxer` & `Door_PortuZaharra` in `Zone 6`) swinging open to reveal a 5-frame candlelit indoor pintxo party as waves pour out (`5+6` & `6+6` enemies + Relic crate).
6. **District 6 — City Hall Colonnade (`Photo #8`, `Pano 10`):** Neoclassical arched limestone Town Hall facade with continuous wrought-iron balcony & ikurriña/civic flags (`Zone 7`: `6 + 6` enemies).
7. **District 7 — Churruca Kaia Hanging Bridge Promenade (`Photo #3`, `Pano 11–12`):** Waterfront balustrade, **`ESTROPO`** boathouse tavern & party door (`Zone 8`: `6 + 6` enemies + Chuletón crate), and the **single vivid crimson-red Vizcaya Hanging Bridge (`Puente Colgante`)** with gondola spanning over open estuary sky (`MidgroundLayer` ends before waterfront!).
8. **District 8 — Plaza del Solar (`Photo #2`, `Pano 13` — `Zone 9` 2-PHASE BOSS ARENA):** Centered glowing octagonal park pergola (`quiosco`), Gran Hotel & park mansions behind, and the bare granite **Víctor Chávarri Monument Pedestal (`x = 24,592`)** staged on the far-right foreground with rising dust bursts masking each bronze statue exit:
   * **Phase 1 — Los Ferrones Awaken:** Rising dust hides `ForjadorStatue` & `FundidorStatue` vanishing off the pedestal ledges as **El Forjador** & **El Fundidor** leap down into the arena.
   * **Phase 2 — Víctor Chávarri Descends:** Triggered after both Forjadores fall — dense golden dust erupts at the upper granite plinth (`y = 536`) as **Víctor Chávarri** leaps down in Golden-Bronze Iron Baron boss form, leaving the pedestal completely bare.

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
