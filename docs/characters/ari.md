# Hero Spec: Ari (Rogue)

## 1. Identity & Core Stats
* **ID:** `ari`
* **Role:** Rogue (Highest Agility, Fast Interrupts & Ranged Anti-Scout)
* **Sprite Height:** `~69–70 px` (real-life reference: 162 cm; lean, crouched, constantly bouncing with energy; bright blue eyes)
* **Palette:** **Basque Forest Green**, **Charcoal Black**, and **Crimson Red / White** (*ikurriña* trim)
* **Weapon:** **Twin Daggers** + belt of **Throwing Knives**
* **Signature Craving (`docs/ITEMS.md`):** **Kalimotxo** (`+15%` bonus HP & `+15%` bonus Mana)

| Stat | Lv. 0 | Lv. 1 | Lv. 2 | Lv. 3 (Overcharge) |
|---|---|---|---|---|
| **Might** | 2 | 3 | 3 | 4 |
| **Agility** | 5 | 6 | 7 | 9 |
| **Arcana** | 2 | 2 | 2 | 3 |
| **Vigor** | 1 | 1 | 2 | 2 |
| **Total** | **10** | **12** | **14** | **18** |

---

## 2. Armor Evolution (`Lv. 0 → Lv. 3`)

| Tier | Outfit & Basque Progression | Weapon Evolution |
|---|---|---|
| **Lv. 0 (Base)** | Bareheaded (face and bright blue eyes clearly visible), forest-green scout tunic, fingerless black leather gloves, agile dark boots. | Twin iron daggers. |
| **Lv. 1 (Permanent)** | Adds a tilted **black Basque beret (*txapela*)**, a black studded leather shoulder guard, a throwing-knife utility belt, and a glossy orange **4-Star Dragon Ball** clipped to his belt pouch. | Forged steel daggers with green leather wraps. |
| **Lv. 2 (Permanent)** | Adds a flowing ***ikurriña*-patterned cloak/scarf** (red with green diagonal cross and white upright cross, pinned with a silver *lauburu* clasp), dark armored leather with crimson-and-white trim, spiked bracers, and the **4-Star Dragon Ball** on his belt. | Serrated runic twin blades with red/green hilts. |
| **Lv. 3 (Overcharge — 20–25s)** | **Rammstein Stage Mode:** Builds on Lv. 2 with spiked metal shoulder-pads erupting with **live stage pyrotechnic flames**, **glowing electric-blue eyes**, a blazing **4-Star Dragon Ball**, fluttering *ikurriña* cloak, fiery afterimages on dashes, and sparks on every slash. Reverts cleanly to Lv. 2 when timer ends. | Blades ignite with bright orange-white stage fire. |

---

## 3. Complete Moveset & Damage Scaling
*(Baseline: Stage 1 grunt = **100 HP**. Fastest 4-hit combo in the roster, built to lock down ranged casters and stop fleeing scouts before they escape.)*

| Input | Attack Name | Type & Cost | Est. Damage (`Lv.0/1/2/3`) | Animation Description |
|---|---|---|---|---|
| **Attack (1st)** | **Quick Slash** | Physical (**Might**) — `0% Mana` | `11 / 13 / 13 / 15` | Ultra-fast lead-hand dagger swipe; near-instant startup. |
| **Attack (2nd)** | **Twin Cross-Cut** | Physical (**Might**) — `0% Mana` | `14 / 16 / 16 / 19` | Rapid X-shaped double slash with both blades (2 quick hits). |
| **Attack (3rd)** | **Spinning Heel-Slash** | Physical (**Might**) — `0% Mana` | `17 / 19 / 19 / 23` | Low acrobatic pivot kick followed by a reverse-grip blade cut. |
| **Attack (4th)** | **Ripper Finisher** | Physical (**Might**) — `0% Mana` (Knockdown) | `22 / 25 / 25 / 30` | Leaps slightly forward and drives both blades down in a crisp X-burst, sending the enemy skidding back. |
| **Hold Attack** *(0.4s → release)* | **Fan of Knives** | Physical Ranged (**Might** + **Agility**) — `0% Mana` | `24 / 28 / 28 / 34` | Drops low and flicks 3 throwing knives in a tight forward spread—ideal for interrupting distant clerks or sniping fleeing scouts. |
| **Forward, Forward + Attack** | **Slide-Tackle Slash** | Physical (**Might**) — `0% Mana` | `20 / 23 / 23 / 27` | Low-profile baseball slide under high projectiles, slashing ankles to trip enemies. |
| **Jump → Attack** | **Dive-Kick Slash** | Physical (**Might**) — `0% Mana` | `18 / 21 / 21 / 25` | Fast diagonal flying dive with blades angled down. |
| **Jump + Attack** *(simultaneous)* | **Somersault Arc** | Physical (**Might**) — `0% Mana` (Anti-air) | `19 / 22 / 22 / 26` | Tight vertical backflip creating a spinning circle of blades to catch jumping foes. |
| **Power** *(35%–99% Mana)* | **Stray Pack Scatter** | Special (**Arcana** + **Agility**) — `35% Mana` (360° knockback + i-frames) | `32 / 34 / 36 / 42` | Lets out a sharp two-finger whistle; a chaotic blur of rescued stray cats and dogs darts in a tight ring around him, tripping and blasting surrounding enemies away. |
| **Tap Power** *(100% Mana)* | ***Du Hast* Pyro Concert** | Ultimate (**Arcana**) — `100% Mana` (Screen-clearer) | `115 / 122 / 128 / 145` | Screen snaps pitch-black with stage spotlights; Ari crosses his twin daggers, throws his head back roaring furiously with blazing electric-blue eyes, and thrusts both blades apart as massive vertical columns of Rammstein stage fire erupt across the entire lane. |
| **Hold Power** *(100% Mana)* | **Duo Call-Out** | Co-op Trigger — Projects emerald & flame *lauburu* rune circle | *(Per-pair combo)* | Drops into a coiled sprinter stance, spinning his daggers inside a pulsing green-and-fire *lauburu* ring waiting for a teammate. |

---

## 4. Signature Personality Loops
* **Stage Intro:** Flips/sprints onto the screen bursting with energy, bouncing on the balls of his feet like a boxer ready to go.
* **Idle (3s no input):** Kneels down to pet a stray pixel cat that wanders up and purrs next to his boots.
* **Victory Pose:** Throws up the metal horns—*txapela* tilted, *ikurriña* cloak fluttering—while the stray cat sits proudly beside him.

## 5. Duo Ultimates (`docs/DUO_ULTIMATES.md`)
* **+ Ñat:** *Chariot of Anboto*
* **+ JJ:** *Strict Schedule, Heavy Metal*
* **+ Osko:** *Red Curtain Pyro-Show*
* **+ George:** *Border Dispute*
