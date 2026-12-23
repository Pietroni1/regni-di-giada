#!/bin/bash
# Prepara un container nuovo (Ubuntu, senza scheda video) per provare il gioco: Godot 4.4.1 ufficiale, Vulkan software e
# schermo finto, dipendenze di Node, dati e modelli importati. Rilanciarlo non fa danni: salta quello che c'è già.
#   tools/banco/prepara.sh            ·   tools/banco/prepara.sh blender   (anche Blender come modulo Python, ~400 MB)
set -e
RADICE="$(cd "$(dirname "$0")/../.." && pwd)"; CASA="$HOME/.cache/regni"; mkdir -p "$CASA"
IMPRONTA=54215149d52efb1d653a3dec39d0993587bdf5daa2c56e787b5ee88417fb1339
if [ ! -x "$CASA/godot" ]; then
  lavoro="$(mktemp -d)"
  curl -sSfL -o "$lavoro/g.zip" https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip
  unzip -oq "$lavoro/g.zip" -d "$lavoro"
  echo "$IMPRONTA  $lavoro/Godot_v4.4.1-stable_linux.x86_64" | sha256sum -c --quiet
  mv "$lavoro/Godot_v4.4.1-stable_linux.x86_64" "$CASA/godot"; chmod +x "$CASA/godot"; rm -r "$lavoro"
fi
if ! dpkg -s mesa-vulkan-drivers xvfb ffmpeg > /dev/null 2>&1; then apt-get update -qq; apt-get install -y -qq mesa-vulkan-drivers xvfb ffmpeg > /dev/null; fi
python3 -c "import PIL, numpy" 2>/dev/null || pip install -q pillow numpy
[ "$1" = blender ] && { python3 -c "import bpy" 2>/dev/null || pip install -q bpy; }
cd "$RADICE"
[ -d node_modules/ws ] || npm install --silent
npm run --silent godot:dati | tail -1 | cut -c1-80
# due giri: al primo le classi nuove (class_name) non sono ancora nella cache e danno errori
for _ in 1 2; do "$CASA/godot" --headless --path godot --import > /tmp/regni-importa.log 2>&1 || true; done
grep "SCRIPT ERROR\|SHADER ERROR\|Parse Error" -A 3 /tmp/regni-importa.log | head -12 || true
echo "pronto: $("$CASA/godot" --version)"
