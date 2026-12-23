#!/usr/bin/env bash
# Construit les versions Windows, Linux et macOS dans build/.
# Prérequis : Godot 4.7.2 (commande « godot » ou variable GODOT) et ses modèles d'export.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
mkdir -p build/windows build/linux build/macos
"$godot" --headless --import
for target in Windows Linux macOS; do
	"$godot" --headless --export-release "$target"
done
ls -lh build/*
