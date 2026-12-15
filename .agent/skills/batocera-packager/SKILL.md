---
name: batocera-packager
description: Configure Godot 4 Linux x86_64 exports, Batocera Ports launcher scripts, 4-player arcade controller mappings, and gamelist.xml metadata for the Batocera Linux cabinet. Use when testing or releasing builds for Batocera.
---

# Batocera Packager Skill

## Target Environment
* **Platform:** Batocera Linux (`x86_64`) arcade cabinet.
* **Install Path on Cabinet:** `/userdata/roms/ports/tarados-quest/` with launcher script `/userdata/roms/ports/tarados-quest.sh`.
* **Graphics:** Godot 4 `Compatibility` (OpenGL 3) renderer. Do not require Vulkan drivers.

## 1. Godot Export Preset (`export_presets.cfg`)
Configure a `Linux/X11` (`x86_64`) preset:
* `binary_format/architecture = "x86_64"`
* `binary_format/embed_pck = true` (single clean binary `tarados-quest.x86_64` reduces path issues on Batocera) OR keep `.pck` alongside binary in the same subfolder.
* `texture_format/s3tc_bptc = true`
* Ensure headless CLI export works cleanly:
  ```bash
  godot4 --headless --export-release "Linux/X11" "build/batocera/tarados-quest/tarados-quest.x86_64"
  ```

## 2. Batocera Launcher Script (`/userdata/roms/ports/tarados-quest.sh`)
Generate a POSIX-compliant launcher script (`LF` line endings, `chmod +x`):
```bash
#!/bin/bash
GAME_DIR="/userdata/roms/ports/tarados-quest"
cd "$GAME_DIR" || exit 1

# Pass Batocera's SDL controller mappings through to Godot
export SDL_GAMECONTROLLERCONFIG="${SDL_GAMECONTROLLERCONFIG}"

# Launch fullscreen with OpenGL 3 Compatibility renderer
./tarados-quest.x86_64 --rendering-driver opengl3 --fullscreen
```

## 3. Arcade Cabinet Input & Exit Hygiene
* **4-Player Hot-Plug:** Listen to `Input.joy_connection_changed` so USB arcade encoders (Zero Delay, DragonRise, Xin-Mo, XInput, Switch/Xbox pads) bind cleanly to Players 1–4 without restarting the game.
* **Clean Exit:** Support `Start + Coin` (or `Esc` / Pause Menu → *Exit to Batocera*) calling `get_tree().quit()` so players never get trapped on the cabinet without a keyboard.
* **Aspect Ratio & CRT/LCD Scaling:** Lock `480 × 270` viewport with integer scaling and black letterboxing if run on a non-16:9 cabinet display.

## 4. EmulationStation Metadata (`gamelist.xml`)
Provide a ready-to-merge `<game>` snippet for `/userdata/roms/ports/gamelist.xml`:
* `<path>./tarados-quest.sh</path>`
* `<name>Tarados Quest</name>`
* `<players>1-4</players>`
* `<genre>Beat'em Up</genre>`
* `<image>./images/tarados-quest-box.png</image>`

## 5. Pre-Deployment Smoke Checklist
Before shipping a build to the cabinet:
1. Verify `file tarados-quest.x86_64` reports `ELF 64-bit LSB executable, x86-64`.
2. Confirm zero `LF/CRLF` issues on `.sh` (`sed -i 's/\r$//'`).
3. Confirm `480 × 270` renders razor-sharp in fullscreen with 0 shader compilation errors under `--rendering-driver opengl3`.
4. Confirm 2+ gamepads can join, move, attack, and cleanly quit back to EmulationStation.
