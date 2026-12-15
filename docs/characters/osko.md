# Hero Spec: Osko (Black Mage)

## 1. Identity & Core Stats
* **ID:** `osko`
* **Role:** Black Mage (Highest Arcana Glass-Cannon Nuker & Fastest Mana Charge)
* **Sprite Height:** `~73–74 px` (real-life reference: 170 cm)
* **Palette:** **Midnight Black**, **Royal Violet**, and **Gold** (with bright neon candy pops on spells)
* **Weapon:** **Pure Dark-Smoke Hands + Floating "Manifesto" Grimoire**
* **Signature Craving (`docs/ITEMS.md`):** **Spanish "Nubes"** (`+15%` bonus Mana)

| Stat | Lv. 0 | Lv. 1 | Lv. 2 | Lv. 3 (Overcharge) |
|---|---|---|---|---|
| **Might** | 1 | 1 | 2 | 2 |
| **Agility** | 3 | 4 | 4 | 5 |
| **Arcana** | 5 | 6 | 7 | 9 |
| **Vigor** | 1 | 1 | 1 | 2 |
| **Total** | **10** | **12** | **14** | **18** |

---

## 2. Armor Evolution (`Lv. 0 → Lv. 3`)

| Tier | Outfit & Proletariat-to-Luxury Progression | Grimoire & Smoke Evolution |
|---|---|---|
| **Lv. 0 (Base)** | Humble dark-violet mage cloak, plain belt, curls of black smoke drifting off his cuffs—looks like a scrappy "man of the people." | Worn red cloth-bound Manifesto hovering at his shoulder. |
| **Lv. 1 (Permanent)** | Suspiciously high-end velvet trim, shiny gold cufflinks/pauldron, and a sleek luxury cloak clasp (quietly using "private services"). | Manifesto gains gold corner plates and emits tiny glowing green ticker lines. |
| **Lv. 2 (Permanent)** | Full opulent Dark Archmage—midnight-black silk coat with heavy gold filigree, plush royal-purple cape, and orbiting candy-colored runes. | Hardcover gilded Manifesto surrounded by floating gold coins and dark smoke wisps. |
| **Lv. 3 (Overcharge — 20–25s)** | **VIP Stonks Archmage:** **Glowing emerald-green eyes**, a floating golden stock-arrow aura rising behind him, gold coins trailing behind every step, and thick black smoke billowing from his coat. Reverts cleanly to Lv. 2 when timer ends. | Manifesto blazes gold with a skyrocketing neon-green chart hovering over its pages. |

---

## 3. Complete Moveset & Damage Scaling
*(Baseline: Stage 1 grunt = **100 HP**. Heavy Arcana attacks spend small Mana slivers and fall back cleanly to 0-Mana physical/smoke strikes when empty.)*

| Input | Attack Name | Type & Cost | Est. Damage (`Lv.0/1/2/3`) | Animation Description |
|---|---|---|---|---|
| **Attack (1st)** | **Smoke Flick** | Physical (**Might**) — `0% Mana` | `9 / 9 / 11 / 11` | Quick backhand flick of black smoke from his cuff; fast startup, low raw damage. |
| **Attack (2nd)** | **Manifesto Smack** | Physical (**Might**) — `0% Mana` | `12 / 12 / 14 / 14` | The floating red grimoire snaps forward in a tight arc, popping a burst of dark smoke on contact. |
| **Attack (3rd)** | **Striped Candy Blast** | Magic (**Arcana**) — `5% Mana` *(0% fallback: Smoke Shove)* | `34 / 37 / 40 / 47` | Conjures a spinning striped candy orb that detonates in a crisp horizontal beam, knocking enemies back. |
| **Hold Attack** *(0.5s → release)* | **Wrapped Candy Mortar** | Magic (**Arcana**) — `12% Mana` *(0% fallback: Dark Bolt)* | `46 / 50 / 54 / 63` | Manifesto flips open to a glowing green chart; Osko lobs a heavy wrapped-candy bomb that explodes twice in a tight AoE (highest non-Ultimate burst in the game). |
| **Forward, Forward + Attack** | **Smoke-Step Palm** | Physical (**Might** + **Agility**) — `0% Mana` | `16 / 16 / 19 / 19` | Briefly turns semi-transparent in a streak of black smoke to dart forward and shove with an open palm. |
| **Jump → Attack** | **Aerial Candy Drop** | Physical (**Might**) — `0% Mana` | `15 / 15 / 17 / 17` | Tosses a small dark-smoke orb diagonally downward while hovering for a split second. |
| **Jump + Attack** *(simultaneous)* | **Sugar Pop Upper** | Magic (**Arcana**) — `8% Mana` *(0% fallback: Smoke Puff)* | `22 / 24 / 26 / 30` | Quick upward hop popping a bright neon jelly burst overhead to juggle airborne foes. |
| **Power** *(35%–99% Mana)* | **Color Bomb!** | Magic (**Arcana**) — `35% Mana` (360° knockback + i-frames) | `38 / 41 / 45 / 52` | Drops a swirling chocolate-sprinkle **Color Bomb** at his feet that zaps every surrounding enemy with rainbow candy beams and blasts them away. |
| **Tap Power** *(100% Mana)* | **The Smoke Monster Arrives** | Magic (**Arcana**) — `100% Mana` (Screen-clearer) | `135 / 146 / 158 / 180` | Screen darkens with ominous mechanical ticking; Osko dissolves completely into a massive, roaring ***Lost* Black Smoke cloud with his pixel face looming inside it**, sweeping across the entire screen and slamming every enemy into the ground (highest raw Solo Ultimate damage). |
| **Hold Power** *(100% Mana)* | **Duo Call-Out** | Co-op Trigger — Projects violet-and-smoke rune circle | *(Per-pair combo)* | Floats slightly off the ground with his Manifesto open inside a swirling black-smoke and gold-coin ring waiting for a teammate. |

---

## 4. Signature Personality Loops
* **Stage Intro:** Materializes at the last second out of a puff of **Black Smoke**, looking like he almost stayed home, while tucking a glowing green stock scroll behind his red Manifesto.
* **Idle (3s no input):** Alternates between slowly **fading translucent into Black Smoke** (until you touch the joystick) and opening his red Manifesto to reveal a hidden glowing **green stock ticker** that he smiles at while flipping a gold coin.
* **Victory Pose:** Raises his red Manifesto in a solemn "for the people" fist, immediately glances at a floating green stock arrow going up, pockets a shower of gold coins, and vanishes into a puff of **Black Smoke** to head straight back home.

## 5. Duo Ultimates (`docs/DUO_ULTIMATES.md`)
* **+ Ñat:** *Twilight Dividend*
* **+ JJ:** *No Microtransactions!*
* **+ Ari:** *Red Curtain Pyro-Show*
* **+ George:** *See You Next Year*
