# Hero Spec: George (Knight)

## 1. Identity & Core Stats
* **ID:** `george`
* **Role:** Knight (Highest Vigor Tank, Frontal Shield Defense & Lv. 3 Warhorse)
* **Sprite Height:** `~84–86 px` (real-life reference: 193 cm; tallest hero in the roster)
* **Palette:** **Polished Silver**, **Royal Blue**, and **Bold Templar Red Cross**
* **Weapon:** **Crusader Broadsword & Tower Shield**
* **Signature Craving (`docs/ITEMS.md`):** **Coffee** (`+15%` bonus Mana)

| Stat | Lv. 0 | Lv. 1 | Lv. 2 | Lv. 3 (Overcharge) |
|---|---|---|---|---|
| **Might** | 3 | 4 | 4 | 5 |
| **Agility** | 2 | 2 | 2 | 3 |
| **Arcana** | 1 | 1 | 2 | 2 |
| **Vigor** | 4 | 5 | 6 | 8 |
| **Total** | **10** | **12** | **14** | **18** |

---

## 2. Armor Evolution (`Lv. 0 → Lv. 3`)

| Tier | Outfit & Templar Progression | Weapon & Shield Evolution |
|---|---|---|
| **Lv. 0 (Base — Reluctant Squire)** | Bareheaded (face clearly visible), simple chainmail hauberk over a royal-blue tunic, leather belt and boots. | Plain steel broadsword + battered iron kite shield. |
| **Lv. 1 (Permanent — Templar Knight)** | Adds polished silver breastplate, shoulder pauldrons, and a crisp white-and-blue **Templar tabard with a bold red cross**. | Forged knightly broadsword + emblazoned steel shield. |
| **Lv. 2 (Permanent — Grand Master Templar)** | Full gleaming heavy plate armor, flowing royal-blue cape, and a **Templar great helm** (raised/open visor so his face stays readable). | Ornate Crusader broadsword + towering silver-and-red-cross tower shield. |
| **Lv. 3 (Overcharge — 20–25s)** | **Templar Warhorse:** Mounts an armored **silver-and-blue warhorse** draped in red-cross barding, with glowing eyes through his visor. Towers over the lane, tramples grunts on contact, and swaps swings for wide mounted sweeps. Dismounts cleanly back to Lv. 2 when timer ends. | Glowing silver Crusader blade; tower shield gleams with a radiant cross. |

---

## 3. Complete Moveset & Damage Scaling
*(Baseline: Stage 1 grunt = **100 HP**. All basic attacks cost **0% Mana**, with frontal shield-block frames baked into his heavy moves.)*

| Input | Attack Name | Type & Cost | Est. Damage (`Lv.0/1/2/3`) | Animation Description |
|---|---|---|---|---|
| **Attack (1st)** | **Templar Slash** | Physical (**Might**) — `0% Mana` | `16 / 18 / 18 / 20` | Disciplined horizontal broadsword cut; clean reach and steady recovery. |
| **Attack (2nd)** | **Tower Shield Bash** | Physical (**Might**) — `0% Mana` (High Stun / Guard Break) | `19 / 21 / 21 / 24` | Drives the flat face of his shield straight forward, staggering enemies and cracking enemy guards. |
| **Attack (3rd)** | **Crusader Cleave** | Physical (**Might**) — `0% Mana` (Knockdown) | `28 / 31 / 31 / 35` | Heavy diagonal downward broadsword finish that sends grunts skidding back. |
| **Hold Attack** *(0.5s → release)* | **Aegis Thrust** | Physical (**Might**) — `0% Mana` (Frontal Block during charge + Guard Break) | `36 / 40 / 40 / 45` | Braces behind his tower shield (blocking frontal hits while charging), then lunges forward with a piercing sword thrust. |
| **Forward, Forward + Attack** | **Shield Wall Ram** | Physical (**Might**) — `0% Mana` | `23 / 26 / 26 / 29` | Raises his tower shield and bulldozes forward, deflecting projectiles and knocking lined-up enemies aside. |
| **Jump → Attack** | **Plunging Blade** | Physical (**Might**) — `0% Mana` | `22 / 25 / 25 / 28` | Drops diagonally with his broadsword angled downward, shield tucked tight. |
| **Jump + Attack** *(simultaneous)* | **Shield Sky-Upper** | Physical (**Might**) — `0% Mana` (Anti-air) | `21 / 24 / 24 / 27` | Short armored hop driving the top rim of his tower shield upward to swat airborne foes. |
| **Power** *(35%–99% Mana)* | **"Personal Space!"** | Physical/Crusade (**Might**) — `35% Mana` (360° knockback + i-frames) | `34 / 38 / 40 / 45` | Grumbles in irritation and executes a heavy 360° armored spin with both tower shield and broadsword, flinging surrounding enemies away. |
| **Tap Power** *(100% Mana)* | **"This Town is a Lost Cause!"** | Crusade (**Might** + **Arcana**) — `100% Mana` (Screen-clearer) | `115 / 124 / 132 / 148` | Freeze-frame: George plants his broadsword into the ground, declares the hometown irredeemable, and rains giant Templar banners and iron lances down across the entire lane. |
| **Hold Power** *(100% Mana)* | **Duo Call-Out** | Co-op Trigger — Projects silver-and-blue Templar cross rune | *(Per-pair combo)* | Plants his tower shield upright inside a glowing royal-blue cross circle, tapping his gauntleted fingers impatiently while waiting for a teammate. |

---

## 4. Signature Personality Loops
* **Stage Intro:** Clearly didn't want to come—walks in reluctantly from the far edge looking disgusted at the ground, shaking dirt off his boot before drawing his broadsword.
* **Idle (3s no input):** Crosses his arms and shakes his head in disapproval at the hometown scenery (tiny grumble icon above his head), or unfolds a travel map looking for the fastest road out of town.
* **Victory Pose:** Sheathes his broadsword, sighs dramatically at the background, and immediately turns around to march away from the rest of the group before the screen fades.

## 5. Duo Ultimates (`docs/DUO_ULTIMATES.md`)
* **+ Ñat:** *Cathedral of Europa*
* **+ JJ:** *Express Departure*
* **+ Ari:** *Border Dispute*
* **+ Osko:** *See You Next Year*
