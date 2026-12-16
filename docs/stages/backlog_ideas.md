# Stage & Enemy Backlog Ideas

> **Status:** Concept backlog. Detailed wave scripts and boss patterns will be designed per-stage once the Core Engine Greybox and Stage 1 Vertical Slice are playable in Godot 4.

---

## 1. Stage Themes (Medieval-Fantasy Hometown)
1. **Stage 1 — Timed Tavern Street *(Vertical Slice Target)***
   * **Vibe:** Cobblestone Basque/hometown pintxo street reimagined as a medieval tavern quarter at dusk.
   * **Gimmick:** Brisk arcade pace (nodding to JJ's time obsession & Ñat's lateness) with breakable wooden wine barrels, stacked pintxo crates, and street bollards.
   * **Boss Concept:** *TBD* (e.g., an oversized Tavern Bouncer / Bar Baron blocking the plaza exit).
2. **Stage 2 — The Bureaucracy Citadel**
   * **Vibe:** Towering stone town-hall fortress choked with parchment scrolls, velvet ropes, and endless queues.
   * **Props:** Breakable office filing cabinets, stamp desks, and numbered ticket dispensers.
3. **Stage 3 — Underground Techno-Rave Catacombs**
   * **Vibe:** Torch-lit medieval sewers hijacked by glowing runes, bass speakers, and strobe crystals.

---

## 2. Enemy Archetype Backlog
*(Baseline: Stage 1 basic grunt = **100 HP**.)*

| Archetype | Role in Combat | Visual & Comedy Hook | Countered Best By |
|---|---|---|---|
| **Basic Grunt** | Bread-and-butter melee brawler (100 HP) | Rowdy tavern thug / low-tier foot soldier. | Anyone |
| **Fleeing Scout / Courier** | Fast runner carrying Relics or calling reinforcements | Sprints across Z-lanes trying to escape off-screen. | **Ari** (Agility / Fan of Knives), **Osko** (ranged) |
| **Shielded Guard / Bouncer** | Blocks frontal light combos | Heavy wooden/iron tower shield or velvet-rope barricade. | **JJ** (Guard Breaker), **George** (Shield Bash / Aegis Thrust) |
| **Bureaucrat Clerk** | Ranged caster throwing red-tape/stamp projectiles | Stays at screen edges tossing glowing "DENIED" seals that slow players. | **Ari** (dash/interrupt), **Ñat/Osko** (long range) |
| **Techno-Raver** | Rhythmic erratic mover / AoE bass pulse | Glowing medieval rave hood, dual glowstick-flails, pulsing bass shockwaves on beat. | **George** (shield tank), **Ñat** (control/heal) |

---

## 3. Vertical Slice Scope (First Playable Milestone)
Before building all 5 heroes and multiple stages, lock the architecture with:
* **1 Greybox Lane:** Flat 2.5D walkbox (`480×270`), Z-sorting, 3-button combo + hitstop, Mana bar, 1 breakable barrel dropping `lays.tres`, and Batocera Linux export test.
* **1 Full Hero:** **Ñat** (photo-to-Hi-Bit sprite pipeline proven end-to-end).
* **1 Stage Segment:** Opening 2–3 waves of **Timed Tavern Street** with Basic Grunts + 1 Shielded Guard + 1 Ranged Clerk.

## Hero Animation Follow-Ups
- **Dedicated Running Animations (`run.png`):** Continuous forward dash-run (`Double-Tap + Hold Forward`) currently accelerates the hero cleanly using `dash`/`walk`; add dedicated 9-frame PixelLab `run.png` sprint strips for Ñat, JJ, Ari, Osko, and George in a future sprite polish pass.
