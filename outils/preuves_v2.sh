#!/bin/bash
# Lance les preuves de la V2 (headless) et résume. Usage : outils/preuves_v2.sh [preuve ...]
# GODOT = chemin du binaire Godot 4.7.2 (défaut : « godot » dans le PATH).
# Journaux dans PREUVES_LOGS (défaut : un dossier temporaire, affiché à la fin).
G="${GODOT:-godot}"
cd "$(dirname "$0")/.." || exit 1
L="${PREUVES_LOGS:-$(mktemp -d)}"
mkdir -p "$L"
T=0
for p in ${@:-preuve_v2_theme preuve_v2_relief preuve_v2_fenetres preuve_v2_explorateur preuve_parole_v2 preuve_v2_bureau preuve_bibliotheque preuve_v2_panneau_souris preuve_v2_panneau_clavier preuve_v2_panneau_langue preuve_v2_panneau_code preuve_v2_panneau_bureau preuve_v2_panneau_applis preuve_v2_panneau_tele preuve_v2_panneau_espace preuve_v2_langue preuve_v2_curseur preuve_pictos_sources preuve_v2_mode_parent preuve_v2_barre_texte preuve_v2_sections preuve_v2_logitheque_paquets}; do
  XDG_DATA_HOME=$(mktemp -d) timeout 300 "$G" --headless --path . --script res://outils/$p.gd > "$L/$p.log" 2>&1
  ok=$(grep -c "^  ok\|  ok " "$L/$p.log"); v=$(grep -c "TOUT VERT" "$L/$p.log"); e=$(grep -c "SCRIPT ERROR\|Parse Error\|ERROR:" "$L/$p.log")
  echo "$p: $ok ok, $v vert, $e err"; T=$((T+ok))
  grep -m5 "ÉCHEC\|SCRIPT ERROR\|Parse Error" "$L/$p.log" | sed 's/^/    /'
done
echo "TOTAL $T — journaux : $L"
