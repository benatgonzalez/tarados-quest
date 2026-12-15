# Hero Spec: JJ (Barbarian)

## 1. Identity & Core Stats
* **ID:** `jj`
* **Role:** Barbarian (Highest Might, Guard Breaker & Heavy Frontline Bruiser)
* **Sprite Height:** `~68 px` (real-life reference: ~160 cm; stocky, wide-stanced, planted silhouette)
* **Palette:** **Steel Grey**, **Deep Crimson**, and **Nordic Fur Brown**
* **Weapon:** **Two-Handed Nordic Greataxe**
* **Signature Craving (`docs/ITEMS.md`):** **Herbal Tea** (`+15%` bonus HP & `+15%` bonus Mana)

| Stat | Lv. 0 | Lv. 1 | Lv. 2 | Lv. 3 (Overcharge) |
|---|---|---|---|---|
| **Might** | 5 | 6 | 7 | 9 |
| **Agility** | 1 | 1 | 2 | 2 |
| **Arcana** | 1 | 1 | 1 | 2 |
| **Vigor** | 3 | 4 | 4 | 5 |
| **Total** | **10** | **12** | **14** | **18** |

---

## 2. Armor Evolution (`Lv. 0 → Lv. 3`)

| Tier | Visual Progression | Weapon Evolution |
|---|---|---|
| **Lv. 0 (Base)** | Stocky Nordic tunic, fur-lined bracers, iron belt buckle, shaved/bald head. | Weathered iron two-handed Nordic axe. |
| **Lv. 1 (Permanent)** | Adds studded steel-and-leather Nordic chestplate, fur shoulder mantle, and a crimson waist sash. | Forged steel Nordic greataxe with crimson leather grip. |
| **Lv. 2 (Permanent)** | Full Skyrim-inspired Nordic Warlord armor—heavy horned/fur-trimmed pauldrons, crimson war-cape, steel greaves. | Massive runic steel greataxe with double-beveled edges. |
| **Lv. 3 (Overcharge — 20–25s)** | **The Hair Transplant:** Erupts with a glorious, impossibly lush, wind-blown mane of flowing hair, glowing rage-red eyes, and a crackling crimson battle aura. Reverts cleanly to Lv. 2 (bald again) when timer ends. | Greataxe glows molten crimson along the blade edges. |

---

## 3. Complete Moveset & Damage Scaling
*(Baseline: Stage 1 grunt = **100 HP**. All basic attacks cost **0% Mana** and specialize in high single-hit stagger and breaking enemy shields.)*

| Input | Attack Name | Type & Cost | Est. Damage (`Lv.0/1/2/3`) | Animation Description |
|---|---|---|---|---|
| **Attack (1st)** | **Nordic Hack** | Physical (**Might**) — `0% Mana` | `18 / 20 / 22 / 26` | Heavy horizontal axe chop with loud metallic crunch and strong hitstop. |
| **Attack (2nd)** | **Pommel Smash** | Physical (**Might**) — `0% Mana` (High Stun) | `22 / 25 / 27 / 32` | Drives the iron axe haft straight into the enemy's midsection, staggering heavy foes. |
| **Attack (3rd)** | **Jarl's Execution** | Physical (**Might**) — `0% Mana` (Knockdown) | `32 / 36 / 40 / 48` | Massive two-handed overhead slam that flattens grunts and bounces them off the cobblestones. |
| **Hold Attack** *(0.5s → release)* | **Schedule Breaker** | Physical (**Might**) — `0% Mana` (**Guard Break**) | `44 / 49 / 54 / 64` | Winds up roaring about being behind schedule, then unleashes a crushing downward cleave that shatters any shield or guard stance instantly. |
| **Forward, Forward + Attack** | **Shoulder-Check Cleave** | Physical (**Might**) — `0% Mana` | `26 / 29 / 32 / 38` | Lowers his armored shoulder to plow forward, finishing with a wide upward axe sweep. |
| **Jump → Attack** | **Diving Axe Slam** | Physical (**Might**) — `0% Mana` | `24 / 27 / 30 / 35` | Drops straight down with both hands on the axe, creating a small dust shockwave on landing. |
| **Jump + Attack** *(simultaneous)* | **Skyrim Uppercut** | Physical (**Might**) — `0% Mana` (Anti-air) | `22 / 25 / 27 / 32` | Short heavy hop swinging the axe upward in a fierce crescent arc. |
| **Power** *(35%–99% Mana)* | **Dragon Shout Whirlwind** | Physical/Shout (**Might**) — `35% Mana` (360° knockback + i-frames) | `38 / 42 / 46 / 54` | Lets out a thunderous *FUS RO!* battle-cry while spinning his greataxe 360°, flinging every surrounding enemy outward. |
| **Tap Power** *(100% Mana)* | **Nordic Rage Rampage** | Physical (**Might**) — `100% Mana` (Screen-clearer) | `130 / 142 / 154 / 172` | Freeze-frame: JJ checks a pocket sundial, snaps in pure rage at the delay, and tears back and forth across the entire screen in a seismic whirlwind of crimson axe shockwaves. |
| **Hold Power** *(100% Mana)* | **Duo Call-Out** | Co-op Trigger — Projects crimson Nordic rune circle | *(Per-pair combo)* | Slams his axe head into the ground inside a pulsing crimson rune ring, tapping his foot impatiently at his sundial while waiting for a teammate. |

---

## 4. Signature Personality Loops
* **Stage Intro:** Stomps onto the screen first, immediately checks a wrist sundial, and glares off-screen at whoever is running late.
* **Idle (3s no input):** Taps his boot impatiently while checking his sundial, or takes a deep calming breath to keep his rage meter down.
* **Victory Pose:** Slams his greataxe into the ground, roars triumphantly, and immediately gestures forward yelling to hurry up to the next stage.

## 5. Duo Ultimates (`docs/DUO_ULTIMATES.md`)
* **+ Ñat:** *Right On Time!*
* **+ Ari:** *Strict Schedule, Heavy Metal*
* **+ Osko:** *No Microtransactions!*
* **+ George:** *Express Departure*
