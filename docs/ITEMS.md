# Pick-Up Items Specification

## 1. Design Philosophy
* **HP & Mana Only:** Pick-ups strictly restore **HP** and/or **Mana**. No temporary stat buffs or extra HUD icons—power scaling stays tied to the `Lv. 0 → Lv. 3` armor loop and Duo Ultimates.
* **Real-World Hometown Comedy:** Recognizable snacks and drinks pop out of medieval barrels, crates, and office filing cabinets in crisp `16–24 px` Hi-Bit pixel art.
* **Signature Craving Bonus:** Specific heroes receive an instant bonus when grabbing their favorite item (triggering a quick floating pixel emote above their head) to spark playful co-op competition.

---

## 2. Complete Item Roster (10 Items)

| ID | Item | Role | Base Effect | Signature Craving Bonus | Pixel-Art Visual (`16–24 px`) | Rarity |
|---|---|---|---|---|---|---|
| `lays` | **Lay's Chips** | Light Heal | `+15% HP` | — | Crinkled bright-yellow foil bag; crisp crunch SFX | Common |
| `doritos` | **Doritos** | Light-Mid Heal | `+20% HP` | — | Red-orange bag with single bright nacho icon | Common |
| `nubes` | **Spanish "Nubes"** | Light Hybrid | `+15% HP` / `+10% Mana` | **Osko:** `+15% Mana` | Twisted pastel pink-and-white marshmallows | Common |
| `tuna_can` | **Tuna Can** *(Lata de Atún)* | Heavy Heal | `+45% HP` | — | Shiny silver oval tin with peeled lid & pull-tab | Uncommon |
| `herbal_tea` | **Herbal Tea** | Calming Hybrid | `+20% HP` / `+25% Mana` | **JJ:** `+15% HP` & `+15% Mana` | Steaming ceramic mug with dangling green tea-bag tag | Uncommon |
| `coke` | **Coke** | Mana Refresher | `+10% HP` / `+30% Mana` | — | Classic red can with white swoosh; fizz-pop SFX | Uncommon |
| `coffee` | **Coffee** | Pure Mana | `+40% Mana` | **Ñat & George:** `+15% Mana` | Steaming espresso cup with rising pixel aroma | Uncommon |
| `kalimotxo` | **Kalimotxo** | Heavy Hybrid | `+35% HP` / `+35% Mana` | **Ari:** `+15% HP` & `+15% Mana` | Oversized Basque *katxi* cup with red-purple wine & cola | Rare |
| `cocktail` | **Cocktails** | Ultimate Fuel | `+60% Mana` | — | Neon cocktail glass with tiny umbrella & lime wedge | Rare |
| `chuleton` | **Chuletón** | Full Heal Feast | `+100% HP` | — | Sizzling thick bone-in Basque steak on wooden board *(pre-boss)* | Ultra-Rare |

---

## 3. Arcade Drop & Readability Rules
* **Visual Separation from Relics:**
  * Food/Drink pick-ups have a **soft white floor shadow** and a gentle 2 px vertical bob.
  * Armor **Relics** (`Lv. 0 → Lv. 3` upgrades) project a **tall golden vertical light beam** so players never confuse a snack with a level-up.
* **Despawn Timer:** Dropped items blink at `8.0s` and despawn at `10.0s` during active combat waves. Items dropped in post-wave transition areas do not despawn until the camera scrolls past.
* **Walk-Over Pickup:** Players automatically collect items on contact (no button press needed) unless both their HP and Mana are already at `100%`.

---

## 4. Godot Resource Schema (`ItemData.gd`)
All 10 items share a single lightweight `Resource` class stored as `.tres` files under `res://data/items/`:

```gdscript
class_name ItemData
extends Resource

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export var pickup_sfx: AudioStream

@export_range(0.0, 1.0) var hp_restore_pct: float = 0.0
@export_range(0.0, 1.0) var mana_restore_pct: float = 0.0

@export var favorite_heroes: Array[StringName] = []
@export_range(0.0, 1.0) var bonus_hp_pct: float = 0.0
@export_range(0.0, 1.0) var bonus_mana_pct: float = 0.0
```
