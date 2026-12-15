#!/bin/bash
GAME_DIR="/userdata/roms/ports/tarados-quest"
cd "$GAME_DIR" || exit 1

# Pass Batocera's SDL controller mappings through to Godot
export SDL_GAMECONTROLLERCONFIG="${SDL_GAMECONTROLLERCONFIG}"

# Launch fullscreen with OpenGL 3 Compatibility renderer
./tarados-quest.x86_64 --rendering-driver opengl3 --fullscreen
