#!/usr/bin/env bash
# ============================================================================
#  CoccOs V2 — installeur .deb d'essai (Linux / Debian・Ubuntu), 08/12/2026
#
#  Paquet SÉPARÉ « coccos-v2 » : il s'installe À CÔTÉ de « coccos » (la V1)
#  sans la remplacer. Même recette que build_deb.sh (moteur embarqué + source
#  du projet lancée en --path), avec trois différences :
#    - la source vient de git (git archive HEAD) : seulement ce qui est
#      enregistré, jamais les originaux de la bibliothèque restés sur le poste ;
#    - le lanceur ouvre le bureau V2 (--scene res://v2/scenes/bureau_v2.tscn) ;
#    - pas de source APT (pas de mises à jour automatiques pour un essai, et
#      /etc/apt/sources.list.d/coccos.list appartient déjà au paquet coccos).
#  (19/12/2026) Les jeux « en paquet » (jeux_integres/<id>/paquet.json, le puzzle)
#  ne voyagent plus dans l'installeur : l'adulte les installe depuis la logithèque
#  (DOCS/CDC_logitheque_paquets.md).
#  Les réglages (user://) sont partagés avec la V1 : même nom de projet.
#
#  Usage :  COCCOS_GODOT=/chemin/Godot_v4.7.2-stable_linux.x86_64 bash release/build_deb_v2.sh
#  INSTALL : « sudo apt install ./coccos-v2_<version>_amd64.deb » — par l'humain.
# ============================================================================
set -euo pipefail

ICI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
PROJET_SRC="$(dirname "$ICI")"
ICONE="$ICI/coccos.png"
SORTIE_DIR="${COCCOS_SORTIE:-$PROJET_SRC/../installeur}"
GODOT="${COCCOS_GODOT:-$(command -v godot || true)}"
PKG="coccos-v2"
ARCH="amd64"

[ -n "$GODOT" ] && [ -x "$GODOT" ] || { echo "ERREUR : indiquer COCCOS_GODOT=/chemin/godot"; exit 1; }
command -v dpkg-deb >/dev/null || { echo "ERREUR : dpkg-deb absent"; exit 1; }
[ -f "$PROJET_SRC/v2/scenes/bureau_v2.tscn" ] || { echo "ERREUR : pas de V2 dans $PROJET_SRC"; exit 1; }

BASE="$(grep -E '^config/version=' "$PROJET_SRC/project.godot" | head -1 | cut -d'"' -f2)"
COMMIT="$(git -C "$PROJET_SRC" rev-parse --short HEAD)"
VERSION="${BASE}+v2.$(date +%Y%m%d).${COMMIT}"
echo "▶ Construction de $PKG $VERSION ($ARCH)"

BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT
RACINE="$BUILD/${PKG}_${ARCH}"
OPT="$RACINE/opt/$PKG"
mkdir -p "$RACINE/DEBIAN" "$OPT/projet" "$RACINE/usr/bin" \
         "$RACINE/usr/share/applications" "$RACINE/usr/share/icons/hicolor/256x256/apps"

# 1) Moteur
cp "$GODOT" "$OPT/godot"; chmod 755 "$OPT/godot"

# 2) Source : ce qui est enregistré dans git, sans l'outillage de build
git -C "$PROJET_SRC" archive HEAD | tar -x -C "$OPT/projet"
rm -rf "$OPT/projet/android" "$OPT/projet/release"
# Les jeux en paquet (une fiche paquet.json) restent hors de l'installeur : la logithèque les apporte
for fiche in "$OPT"/projet/jeux_integres/*/paquet.json; do
  [ -f "$fiche" ] || continue
  echo "  (jeu en paquet, hors installeur : $(basename "$(dirname "$fiche")"))"
  rm -rf "$(dirname "$fiche")"
done
# La voix Piper (GDExtension) n'est pas dans git : on prend celle du poste si elle existe
cp "$PROJET_SRC"/bin/*.so "$OPT/projet/bin/" 2>/dev/null || echo "  (pas de bibliothèque Piper : voix du système)"

# 3) Cache d'import
echo "▶ Génération du cache d'import…"
"$GODOT" --headless --path "$OPT/projet" --import >/dev/null 2>&1 || true
rm -rf "$OPT/projet/.godot/shader_cache" "$OPT/projet/.godot/editor"

# 4) Lanceur : le bureau V2
cat > "$RACINE/usr/bin/$PKG" <<EOF
#!/bin/sh
exec /opt/$PKG/godot --path /opt/$PKG/projet --scene res://v2/scenes/bureau_v2.tscn -- "\$@"
EOF
chmod 755 "$RACINE/usr/bin/$PKG"

# 5) Entrée de menu
cat > "$RACINE/usr/share/applications/$PKG.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=CoccOs V2
GenericName=Bureau enfant (version 2, essai)
Comment=Le nouveau bureau CoccOs — fenêtres, Pictos, réglages, trois langues
Exec=$PKG
Icon=$PKG
Terminal=false
Categories=Education;Game;KidsGame;
EOF
cp "$ICONE" "$RACINE/usr/share/icons/hicolor/256x256/apps/$PKG.png"

# 6) Métadonnées + postinst
INSTALLED_KB="$(du -sk "$RACINE/opt" "$RACINE/usr" | awk '{s+=$1} END {print s}')"
cat > "$RACINE/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: education
Priority: optional
Architecture: $ARCH
Installed-Size: $INSTALLED_KB
Recommends: speech-dispatcher
Maintainer: Freddy Maillard - NET&TIC <seedfrid@gmail.com>
Description: CoccOs V2 — bureau educatif pour l'enfant (version d'essai)
 Le bureau CoccOs version 2, installe a cote de la version 1.
EOF
cat > "$RACINE/DEBIAN/postinst" <<EOF
#!/bin/sh
set -e
/opt/$PKG/godot --headless --path /opt/$PKG/projet --import > /dev/null 2>&1 || true
exit 0
EOF
chmod 755 "$RACINE/DEBIAN/postinst"

# 7) Assemblage
mkdir -p "$SORTIE_DIR"
SORTIE="$(cd "$SORTIE_DIR" && pwd)/${PKG}_${VERSION}_${ARCH}.deb"
dpkg-deb --root-owner-group --build "$RACINE" "$SORTIE" >/dev/null
echo "✔ Paquet construit : $SORTIE ($(du -h "$SORTIE" | cut -f1))"
echo "Installation (par l'humain) :  sudo apt install \"$SORTIE\""
