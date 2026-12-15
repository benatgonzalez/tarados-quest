# Hero Spec: Ñat (White Mage)

## 1. Identity & Core Stats
* **ID:** `nat`
* **Role:** White Mage (Long-Reach Control, Time-Stop & Party Healer)
* **Sprite Height:** `~80 px` (real-life reference: 185 cm)
* **Palette:** **Pure White**, **Radiant Gold**, and **Espresso Brown**
* **Weapon:** **Triforce Staff** (long melee reach + golden light projectiles)
* **Signature Craving (`docs/ITEMS.md`):** **Coffee** (`+15%` bonus Mana)

| Stat | Lv. 0 | Lv. 1 | Lv. 2 | Lv. 3 (Overcharge) |
|---|---|---|---|---|
| **Might** | 2 | 3 | 3 | 4 |
| **Agility** | 2 | 2 | 3 | 3 |
| **Arcana** | 4 | 5 | 6 | 8 |
| **Vigor** | 2 | 2 | 2 | 3 |
| **Total** | **10** | **12** | **14** | **18** |

---

## 2. Armor Evolution (`Lv. 0 → Lv. 3`)

| Tier | Visual Progression | Weapon Evolution |
|---|---|---|
| **Lv. 0 (Base)** | Simple white-and-brown traveler robe, espresso-brown leather belt, bareheaded. | Carved wooden staff topped with a modest brass Triforce crest. |
| **Lv. 1 (Permanent)** | Crisp white acolyte vestments with gold trim, espresso-brown leather satchel, light shoulder mantle. | Reinforced oak-and-gold Triforce staff with a faint golden sheen. |
| **Lv. 2 (Permanent)** | Full High White Mage regalia—layered white-and-gold robe, flowing capelet, ornate golden bracers. | Gleaming gilded Triforce staff radiating steady light sparks. |
| **Lv. 3 (Overcharge — 20–25s)** | **Radiant Arch-Mage:** Glowing golden eyes, levitating Triforce halo behind his shoulders, golden light trail on every step, and rising espresso-steam aura. Reverts cleanly to Lv. 2 when timer ends. | Triforce head blazes with blinding golden-white light. |

---

## 3. Complete Moveset & Damage Scaling
*(Baseline: Stage 1 grunt = **100 HP**. Heavy Arcana finishers spend tiny Mana slivers and automatically fall back to 0-Mana physical staff strikes when empty.)*

| Input | Attack Name | Type & Cost | Est. Damage (`Lv.0/1/2/3`) | Animation Description |
|---|---|---|---|---|
| **Attack (1st)** | **Staff Poke** | Physical (**Might**) — `0% Mana` | `12 / 14 / 14 / 16` | Long-reach forward jab with the butt/shaft of the Triforce staff. |
| **Attack (2nd)** | **Golden Sweep** | Physical (**Might**) — `0% Mana` | `15 / 17 / 17 / 20` | Wide horizontal staff swing keeping approaching grunts at bay. |
| **Attack (3rd)** | **Triforce Pulse** | Magic (**Arcana**) — `5% Mana` *(0% fallback: Heavy Staff Whack)* | `30 / 33 / 36 / 42` | Slams the Triforce crest forward, popping a crisp golden light burst that knocks enemies back. |
| **Hold Attack** *(0.5s → release)* | **Sacred Light Beam** | Magic Ranged (**Arcana**) — `10% Mana` *(0% fallback: Staff Thrust)* | `38 / 42 / 46 / 54` | Channels golden energy into the Triforce and fires a piercing horizontal beam down the Z-lane. |
| **Forward, Forward + Attack** | **Espresso Dash-Thrust** | Physical (**Might**) — `0% Mana` | `18 / 21 / 21 / 24` | Slides forward on one foot extending the staff straight ahead to skewer a lined-up foe. |
| **Jump → Attack** | **Aerial Staff Arc** | Physical (**Might**) — `0% Mana` | `16 / 19 / 19 / 22` | Downward diagonal staff swing with generous hitbox reach. |
| **Jump + Attack** *(simultaneous)* | **Rising Triforce Upper** | Magic (**Arcana**) — `6% Mana` *(0% fallback: Staff Upper)* | `20 / 22 / 24 / 28` | Short vertical hop raising the glowing staff overhead to swat airborne foes. |
| **Power** *(35%–99% Mana)* | **Sanctuary Nova** | Magic (**Arcana**) — `35% Mana` (360° knockback + i-frames) | `34 / 37 / 40 / 47` | Drives the Triforce staff into the ground, detonating a golden ring of light that blasts surrounding enemies outward. |
| **Tap Power** *(100% Mana)* | **Fashionably Late (Time-Stop)** | Magic (**Arcana**) — `100% Mana` (Screen-clearer + **50% Party Heal**) | `110 / 118 / 126 / 142` | Pulls out an ornate pocket-watch to freeze all enemies in golden time, calmly takes a sip of steaming espresso, and shatters time in a radiant Triforce blast while **healing every player on screen for 50% HP**. |
| **Hold Power** *(100% Mana)* | **Duo Call-Out** | Co-op Trigger — Projects golden Triforce rune circle | *(Per-pair combo)* | Plants his staff upright inside a spinning golden Triforce ring, glancing at his pocket-watch while waiting for a teammate. |

---

## 4. Signature Personality Loops
* **Stage Intro:** Arrives half a second late—sprints onto the screen holding a steaming espresso cup, gulps it down, and snaps his Triforce staff into combat stance.
* **Idle (3s no input):** Checks his pocket-watch with a slight shrug or takes a calm sip from a conjured espresso cup.
* **Victory Pose:** Raises his Triforce staff skyward as a golden beam hits him, then immediately pulls out his watch realizing he's late for the next stage.

## 5. Duo Ultimates (`docs/DUO_ULTIMATES.md`)
* **+ JJ:** *Right On Time!*
* **+ Ari:** *Chariot of Anboto*
* **+ Osko:** *Twilight Dividend*
* **+ George:** *Cathedral of Europa*
