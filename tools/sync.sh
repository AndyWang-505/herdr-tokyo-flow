#!/usr/bin/env bash
# Copies the layout, its mods and tools from a working Herdr home into this repo.
# The layout's background is swapped for the generated image, so a personal wallpaper never ships,
# and the optional tokyo-git buttons (a separate mod, herdr-tokyo-git) are left out.
set -euo pipefail
home=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
repo=$(cd "$(dirname "$0")/.." && pwd)
mods=(tokyo-sidebar tokyo-queue tokyo-next-step tokyo-picker tokyo-toast)

mkdir -p "$repo/layouts" "$repo/mods" "$repo/tests"
jq '.background = {"image": "layouts/tokyo-glass.jpg", "fit": "cover"}
  | walk(if type == "object" and has("children") then .children |= map(select(.content.mod? != "tokyo-git")) else . end)' \
  "$home/layouts/tokyo-glass.json" >"$repo/layouts/tokyo-glass.json"
cp "$home/backgrounds/tokyo-glass.jpg" "$repo/layouts/tokyo-glass.jpg"
cp "$home/layouts/tokyo-glass.svg" "$repo/layouts/tokyo-glass.svg"
for m in "${mods[@]}"; do
  rm -rf "${repo:?}/mods/$m"
  cp -R "$home/mods/$m" "$repo/mods/$m"
  rm -f "$repo/mods/$m"/*.d.ts "$repo/mods/$m/jsconfig.json"
done
cp "$home/tools/claude-hook.sh" "$home/tools/install-claude-hook.sh" "$home/tools/tokyo-glass-bg.swift" "$home/tools/blur-wallpaper.swift" "$repo/tools/"
for t in "$home"/tools/tests/*.mjs; do
  sed 's|\.\./\.\./mods/|../mods/|' "$t" >"$repo/tests/$(basename "$t")"
done
echo "synced from $home"
