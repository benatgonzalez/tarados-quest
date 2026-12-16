# Game Design Document (GDD) — Tarados Quest

## 1. High Concept
**Tarados Quest** is a 1–4 player local co-op 2.5D retro belt-scroller beat 'em up inspired by Capcom's *Knights of the Round*, built specifically to run natively on a friend's **Batocera Linux arcade cabinet** (plus PC). Five real-life friends are reimagined as medieval-fantasy heroes fighting through a stylized, comedic fantasy version of their hometown.

## 2. Technical & Visual Targets
* **Engine:** Godot 4.x (`Compatibility` / OpenGL 3 renderer) for rock-solid native Linux x86_64 exports on Batocera hardware.
* **Native Resolution:** `1920 × 1080` (16:9 Full HD native for the Batocera cabinet, `canvas_items` stretch mode, `keep` aspect, `Nearest` texture filter with Mipmaps OFF, Compatibility OpenGL 3 renderer, fixed `60 FPS`, pixel snapping ON) while keeping a crisp 1991 Capcom CPS-1 / *Knights of the Round* Hi-Bit pixel-art aesthetic.
* **Sprite Scale:** Standing hero heights are capped at `≤ 25%` of 1080p screen height (`227 px` to `270 px`, proportional to their real-life heights), built on `192 × 192 px` PixelLab cells scaled `1.42×` in-engine (`1728 × 192 px` 9-frame horizontal strips, bottom-center foot anchor at `(96, 191)`, organized under `assets/sprites/heroes/<id>/lv0..lv3/`; keep every texture strictly under `4096 px` wide for safe OpenGL 3 compatibility).
* **Perspective:** Classic 2.5D arcade belt-scroller with X (horizontal), Y (vertical jump height), and Z (lane depth sorting via `y_sort_enabled`).
* **Framerate:** Locked `60 FPS` gameplay logic with crisp pixel snapping and hitstop frames on heavy impacts.

## 3. Arcade 3-Button Control Scheme
Designed for standard 8-way arcade joysticks + 3 action buttons (`Attack`, `Jump`, `Power`) plus `Start` / `Coin`.

| Input | Action | Notes |
|---|---|---|
| **8-Way Stick** | Move / Z-Lane Depth | Double-tap Left/Right to Dash. |
| **Attack** *(tap chain)* | 3- or 4-Hit Basic Combo | Fast hitstun; final hit knocks enemies down. |
| **Hold Attack** *(0.4–0.5s → release)* | Heavy / Ranged / Guard Break | Hero-specific tactical move. |
| **Forward, Forward + Attack** | Dash Attack | Gap closer / lane control. |
| **Jump → Attack** | Aerial Attack | Dive kick, slash, or projectile drop. |
| **Jump + Attack** *(simultaneous)* | Rising Anti-Air | Catches airborne foes; slight upward hop. |
| **Power** *(35%–99% Mana)* | Special ("Get Off Me") | Costs **35% Mana**. 360° knockback + brief i-frames. |
| **Tap Power** *(100% Mana)* | Solo Ultimate | Costs **100% Mana**. Freeze-frame screen-clearer. |
| **Hold Power** *(100% Mana)* | Duo Ultimate Call-Out | Projects hero's rune circle. Second hero at 100% Mana holds Power inside/near circle to trigger Duo Ultimate (burns **200% total Mana**). |

## 4. 4-Skill Stat System & Armor Progression
Every hero scales across four core stats:
* **Might:** Physical combo damage, guard break, knockback.
* **Agility:** Walk/dash speed, combo startup/recovery speed, ranged/interrupt utility.
* **Arcana:** Magic damage, Mana generation rate, Special & Ultimate scaling.
* **Vigor:** Max HP pool and survivability.

### Stat Budget & Level-Up Loop (`Lv. 0 → Lv. 3`)
All heroes follow a strict **10 → 12 → 14 → 18** total stat-point curve:
* **Lv. 0 (Base):** Starting gear (10 stat points).
* **Lv. 1 (Permanent):** First walk-over Relic armor upgrade (12 stat points).
* **Lv. 2 (Permanent):** Full signature armor tier (14 stat points).
* **Lv. 3 (Temporary Overcharge — 20–25s):** Peak transformation (18 stat points) triggered by picking up a Relic while at Lv. 2. Reverts cleanly to Lv. 2 when the timer expires.
* **Death Penalty:** Losing a life resets the player to **Lv. 0** on respawn (classic arcade stakes).

| Hero | Role | Height | Might | Agility | Arcana | Vigor |
|---|---|---|---|---|---|---|
| **Ñat** | White Mage | ~261 px | `2→3→3→4` | `2→2→3→3` | `4→5→6→8` | `2→2→2→3` |
| **JJ** | Barbarian | ~227 px | `5→6→7→9` | `1→1→2→2` | `1→1→1→2` | `3→4→4→5` |
| **Ari** | Rogue | ~230 px | `2→3→3→4` | `5→6→7→9` | `2→2→2→3` | `1→1→2→2` |
| **Osko** | Black Mage | ~243 px | `1→1→2→2` | `3→4→4→5` | `5→6→7→9` | `1→1→1→2` |
| **George** | Knight | ~270 px | `3→4→4→5` | `2→2→2→3` | `1→1→2→2` | `4→5→6→8` |

## 5. Combat Baseline & Mana Economy
* **Grunt HP Baseline:** Standard Stage 1 grunt = **100 HP**.
* **Mana Generation:** Earned by landing melee hits, taking damage, and picking up Mana food/drinks. Higher **Arcana** increases Mana gained per hit.
* **Magic Basic Attacks:** Mages (Ñat, Osko) spend tiny Mana slivers (5–12%) on heavy spell finishers and automatically fall back to 0-Mana physical strikes when empty.
* **Pick-Ups:** Floor drops restore **HP and/or Mana only**—no temporary stat buff icons on the HUD. See `docs/ITEMS.md`.

## 6. Playable Roster (5 Heroes, Up to 4-Player Co-op)
Detailed movesets, palettes, armor tiers, and personality loops live in `docs/characters/`:
1. **Ñat (`nat.md`)** — White Mage | Triforce Staff | Time-Stop + 50% Party Heal Ultimate.
2. **JJ (`jj.md`)** — Barbarian | Two-Handed Nordic Axe | Guard Breaker + Lv. 3 Hair Transplant.
3. **Ari (`ari.md`)** — Rogue | Twin Daggers + Knives | Basque/Rammstein Pyro + *Du Hast* Concert.
4. **Osko (`osko.md`)** — Black Mage | Dark Smoke + Manifesto Tome | Candy Crush + *Lost* Smoke Monster.
5. **George (`george.md`)** — Knight | Broadsword + Tower Shield | Templar Tank + Lv. 3 Warhorse.

## 7. Repository Documentation Map
* `docs/GDD.md` — Core rules, controls, and architecture (this file).
* `docs/characters/*.md` — Individual hero specs (`nat`, `jj`, `ari`, `osko`, `george`).
* `docs/DUO_ULTIMATES.md` — All 10 unique 2-player co-op Ultimate attacks.
* `docs/ITEMS.md` — Pick-up roster, Signature Craving bonuses, and Godot resource schema.
* `docs/stages/backlog_ideas.md` — Enemy archetypes, stage themes, and vertical slice scope.
