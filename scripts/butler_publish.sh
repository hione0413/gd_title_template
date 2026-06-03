#!/usr/bin/env bash
# Sample itch.io upload script using butler. Run after exporting your
# build directories with Godot. Requires:
#   - butler installed (https://itch.io/docs/butler/)
#   - BUTLER_API_KEY environment variable set
#
# Adjust the project slug, channel names, and build directories to match
# your setup before running.
set -euo pipefail

ITCH_USER="your-itch-username"
ITCH_PROJECT="your-game-slug"
TARGET="${ITCH_USER}/${ITCH_PROJECT}"

# Read version from env.cfg [meta] version key.
VERSION=$(grep -E '^version=' env.cfg | head -1 | sed -E 's/^version="?([^"]+)"?$/\1/')
echo "Publishing ${TARGET} version ${VERSION}"

# Each channel maps to one exported build directory.
declare -A CHANNELS=(
  ["windows"]="build/windows"
  ["linux"]="build/linux"
  ["html5"]="build/web"
)

for channel in "${!CHANNELS[@]}"; do
  dir="${CHANNELS[$channel]}"
  if [[ ! -d "$dir" ]]; then
    echo "Skipping ${channel}: ${dir} not found"
    continue
  fi
  echo "Pushing ${dir} to ${TARGET}:${channel}"
  butler push "$dir" "${TARGET}:${channel}" --userversion "$VERSION"
done

echo "Done. Check status with: butler status ${TARGET}"
