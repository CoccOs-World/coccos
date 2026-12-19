#!/usr/bin/env bash
# ============================================================================
#  CoccOs — fabriquer le paquet d'un jeu de la logithèque (DOCS/CDC_logitheque_paquets.md)
#
#  Usage :  GODOT=/chemin/Godot_v4.7.2-stable_linux.x86_64 bash outils/logitheque/fabriquer_paquet.sh <id>
#  Sortie : LOGITHEQUE_SORTIE (défaut : ../logitheque à côté du dépôt), dossier <id>/ :
#             <id>-<version>.pck   le paquet
#             icone.png            sa tuile
#             entree.json          son entrée de catalogue (taille, SHA-256, moteur)
#
#  La fiche du jeu vit dans jeux_integres/<id>/paquet.json (id, version, nom, description, categorie,
#  etiquettes, couleur, scene, icone_source = chemin de sa tuile dans le dépôt).
#
#  1) Un projet minimal, dans un dossier temporaire : project.godot (sans autoload) et les SEULS
#     fichiers de jeux_integres/<id>/, tels qu'enregistrés dans git (l'index : jamais un fichier du
#     poste resté hors de git). Le dossier du jeu ne doit donc pas avoir de modification non ajoutée.
#  2) Import, puis export du paquet par un préréglage dédié (« Paquet logitheque », --export-pack) :
#     le .pck contient les ressources IMPORTÉES (textures, sons) et leurs .import, les scènes, les
#     scripts en texte. Godot y ajoute ses trois fichiers techniques (liste des classes, des UID,
#     project.binary) : ceux du jeu, relus au chargement.
#  3) Vérification sur une copie du bureau SANS le dossier du jeu (verifier_paquet.gd) : contenu du
#     .pck, chaque image / son / vidéo se charge, la scène s'instancie et vit, sans erreur.
#  4) L'icône, la taille, le SHA-256 et l'entrée de catalogue.
# ============================================================================
set -euo pipefail

ID="${1:-}"
[ -n "$ID" ] || { echo "Usage : $0 <id>"; exit 1; }
ICI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
PROJET="$(cd "$ICI/../.." && pwd)"
GODOT="${GODOT:-$(command -v godot || true)}"
SORTIE_RACINE="${LOGITHEQUE_SORTIE:-$PROJET/../logitheque}"
mkdir -p "$SORTIE_RACINE" && SORTIE_RACINE="$(cd "$SORTIE_RACINE" && pwd)"
JEU="jeux_integres/$ID"
FICHE="$PROJET/$JEU/paquet.json"

[ -n "$GODOT" ] && [ -x "$GODOT" ] || { echo "ERREUR : indiquer GODOT=/chemin/godot"; exit 1; }
command -v jq >/dev/null || { echo "ERREUR : jq absent"; exit 1; }
[ -f "$FICHE" ] || { echo "ERREUR : pas de fiche $JEU/paquet.json"; exit 1; }
[ "$(jq -r .id "$FICHE")" = "$ID" ] || { echo "ERREUR : l'id de paquet.json n'est pas « $ID »"; exit 1; }
for cle in version scene icone_source; do
  [ "$(jq -r ".$cle // empty" "$FICHE")" != "" ] || { echo "ERREUR : paquet.json sans « $cle »"; exit 1; }
done
case "$(jq -r .scene "$FICHE")" in
  "res://$JEU/"*) ;;
  *) echo "ERREUR : la scène doit être sous res://$JEU/"; exit 1 ;;
esac
# Le paquet = ce que git a du jeu : rien de modifié hors de l'index, rien d'oublié hors de git.
cd "$PROJET"
if ! git diff --quiet -- "$JEU" || [ -n "$(git ls-files --others --exclude-standard -- "$JEU")" ]; then
  echo "ERREUR : $JEU a des changements pas encore ajoutés à git (git add, ou git status pour voir)."
  exit 1
fi

VERSION="$(jq -r .version "$FICHE")"
MOTEUR="$("$GODOT" --version | cut -d. -f1-2)"
ICONE_SOURCE="$PROJET/$(jq -r .icone_source "$FICHE")"
[ -f "$ICONE_SOURCE" ] && file -b "$ICONE_SOURCE" | grep -q "^PNG" || { echo "ERREUR : icône PNG introuvable : $ICONE_SOURCE"; exit 1; }
SORTIE="$SORTIE_RACINE/$ID"
NOM_PCK="$ID-$VERSION.pck"
echo "▶ Paquet « $ID » $VERSION pour Godot $MOTEUR"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export XDG_DATA_HOME="$TMP/donnees"   # jamais le user:// du poste
mkdir -p "$XDG_DATA_HOME"

# 1) Le projet minimal : project.godot sans autoload, et le jeu tel que git l'a (index)
FAB="$TMP/fabrique"
mkdir -p "$FAB"
git ls-files -z -- "$JEU" | xargs -0 git checkout-index --prefix="$FAB/" --
git show :project.godot | sed '/^\[autoload\]/,/^$/d' > "$FAB/project.godot"
cat > "$FAB/export_presets.cfg" <<EOF
[preset.0]

name="Paquet logitheque"
platform="Linux"
runnable=false
dedicated_server=false
custom_features=""
export_filter="resources"
export_files=PackedStringArray()
include_filter="$JEU/*"
exclude_filter=""
export_path=""
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=0

[preset.0.options]

binary_format/embed_pck=false
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
binary_format/architecture="x86_64"
EOF

# 2) Import, puis export du paquet
echo "▶ Import…"
"$GODOT" --headless --path "$FAB" --import > "$TMP/import.log" 2>&1 || true
echo "▶ Export du paquet…"
mkdir -p "$SORTIE"
"$GODOT" --headless --path "$FAB" --export-pack "Paquet logitheque" "$TMP/$NOM_PCK" > "$TMP/export.log" 2>&1 || true
[ -s "$TMP/$NOM_PCK" ] || { echo "ERREUR : l'export n'a pas produit de paquet"; tail -20 "$TMP/export.log"; exit 1; }

# 3) Vérification sur une copie du bureau sans le jeu
echo "▶ Vérification sur un bureau sans $JEU…"
BUREAU="$TMP/bureau"
mkdir -p "$BUREAU"
git checkout-index --all --prefix="$BUREAU/"
rm -rf "$BUREAU/$JEU" "$BUREAU/android" "$BUREAU/release"
mkdir -p "$BUREAU/outils/logitheque"
cp "$ICI/verifier_paquet.gd" "$ICI/controle_paquet.gd" "$BUREAU/outils/logitheque/"
"$GODOT" --headless --path "$BUREAU" --import > "$TMP/import_bureau.log" 2>&1 || true
if ! timeout 300 "$GODOT" --headless --path "$BUREAU" --script res://outils/logitheque/verifier_paquet.gd \
    -- "$TMP/$NOM_PCK" "$ID" "$(jq -r .scene "$FICHE")" > "$TMP/verification.log" 2>&1; then
  grep "  ok\|ÉCHEC\|SCRIPT ERROR" "$TMP/verification.log" || tail -30 "$TMP/verification.log"
  echo "ERREUR : le paquet ne passe pas la vérification (rien n'est écrit dans $SORTIE)"
  exit 1
fi
grep "  ok" "$TMP/verification.log"

# 4) Le paquet, l'icône, l'entrée de catalogue
mv "$TMP/$NOM_PCK" "$SORTIE/$NOM_PCK"
cp "$ICONE_SOURCE" "$SORTIE/icone.png"
TAILLE="$(stat -c %s "$SORTIE/$NOM_PCK")"
SHA="$(sha256sum "$SORTIE/$NOM_PCK" | cut -d' ' -f1)"
jq --arg godot "$MOTEUR" --arg icone "$ID/icone.png" --arg paquet "$ID/$NOM_PCK" \
   --argjson taille "$TAILLE" --arg sha "$SHA" \
   '{id, version, godot: $godot, nom, description, categorie, etiquettes, couleur, scene,
     icone: $icone, paquet: $paquet, taille: $taille, sha256: $sha}' "$FICHE" > "$SORTIE/entree.json"
echo "✔ $SORTIE/$NOM_PCK ($TAILLE octets, $(du -h "$SORTIE/$NOM_PCK" | cut -f1))"
echo "  SHA-256 $SHA"
echo "  Entrée de catalogue : $SORTIE/entree.json — publier : bash outils/logitheque/publier.sh $ID"
