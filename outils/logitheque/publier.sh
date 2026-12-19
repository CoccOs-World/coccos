#!/usr/bin/env bash
# ============================================================================
#  CoccOs — publier un paquet de la logithèque sur coccos.org (DOCS/CDC_logitheque_paquets.md)
#
#  Usage :  bash outils/logitheque/publier.sh <id>
#  Prend ce que fabriquer_paquet.sh a laissé dans LOGITHEQUE_SORTIE/<id>/ (défaut : ../logitheque),
#  l'envoie dans coccos:/var/www/logitheque/<id>/ (hôte ssh « coccos », sans sudo), puis met à jour
#  catalogue.json : l'entrée de ce jeu est remplacée, les autres jeux sont conservés. Rien d'autre sur
#  le serveur n'est touché. Les anciennes versions du paquet restent (un poste peut être en train de
#  les télécharger).
#  Pour finir, relit en HTTPS ce que le bureau lira : le catalogue, l'icône, et le paquet (sa taille
#  et son SHA-256 ; VERIFIER_PAQUET=0 pour ne pas retélécharger le paquet).
# ============================================================================
set -euo pipefail

ID="${1:-}"
[ -n "$ID" ] || { echo "Usage : $0 <id>"; exit 1; }
ICI="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
PROJET="$(cd "$ICI/../.." && pwd)"
SORTIE="$(cd "${LOGITHEQUE_SORTIE:-$PROJET/../logitheque}" 2>/dev/null && pwd)/$ID"
HOTE="${LOGITHEQUE_HOTE:-coccos}"
DISTANT="/var/www/logitheque"
URL="https://coccos.org/logitheque"
ENTREE="$SORTIE/entree.json"

command -v jq >/dev/null || { echo "ERREUR : jq absent"; exit 1; }
[ -f "$ENTREE" ] || { echo "ERREUR : pas d'entrée $ENTREE (lancer fabriquer_paquet.sh $ID)"; exit 1; }
[ "$(jq -r .id "$ENTREE")" = "$ID" ] || { echo "ERREUR : l'entrée n'est pas celle de « $ID »"; exit 1; }
PAQUET_REL="$(jq -r .paquet "$ENTREE")"
PCK="$SORTIE/$(basename "$PAQUET_REL")"
[ -f "$PCK" ] && [ -f "$SORTIE/icone.png" ] || { echo "ERREUR : paquet ou icône absent dans $SORTIE"; exit 1; }
[ "$(sha256sum "$PCK" | cut -d' ' -f1)" = "$(jq -r .sha256 "$ENTREE")" ] || { echo "ERREUR : le paquet ne correspond pas à son entrée"; exit 1; }
[ "$(stat -c %s "$PCK")" = "$(jq -r .taille "$ENTREE")" ] || { echo "ERREUR : la taille ne correspond pas"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1) Le paquet et l'icône (rsync écrit sous un nom temporaire puis renomme : jamais de fichier à moitié)
echo "▶ Envoi de $(basename "$PCK") et de l'icône vers $HOTE:$DISTANT/$ID/"
ssh "$HOTE" "mkdir -p '$DISTANT/$ID' && chmod 755 '$DISTANT/$ID'"
rsync -t --chmod=F644 --progress "$PCK" "$SORTIE/icone.png" "$HOTE:$DISTANT/$ID/"

# 2) Le catalogue : l'entrée de ce jeu remplacée, les autres conservées, triées par id
echo "▶ Mise à jour de catalogue.json"
ssh "$HOTE" "cat '$DISTANT/catalogue.json' 2>/dev/null || echo '{\"version\": 1, \"jeux\": []}'" > "$TMP/actuel.json"
jq -e '.jeux | type == "array"' "$TMP/actuel.json" >/dev/null || { echo "ERREUR : le catalogue du serveur ne se lit pas"; exit 1; }
jq --slurpfile e "$ENTREE" '.version = 1 | .jeux = ([.jeux[] | select(.id != $e[0].id)] + $e | sort_by(.id))' \
   "$TMP/actuel.json" > "$TMP/catalogue.json"
rsync -t --chmod=F664 "$TMP/catalogue.json" "$HOTE:$DISTANT/catalogue.json"

# 3) Relire ce que le bureau lira, en HTTPS
echo "▶ Relecture par $URL/"
curl -fsS "$URL/catalogue.json" > "$TMP/relu.json"
jq -e --arg id "$ID" --arg sha "$(jq -r .sha256 "$ENTREE")" '.jeux[] | select(.id == $id and .sha256 == $sha)' "$TMP/relu.json" >/dev/null \
  || { echo "ERREUR : le catalogue servi n'a pas la bonne entrée"; exit 1; }
curl -fsS "$URL/$(jq -r .icone "$ENTREE")" -o "$TMP/icone.png" && cmp -s "$TMP/icone.png" "$SORTIE/icone.png" \
  || { echo "ERREUR : l'icône servie n'est pas la bonne"; exit 1; }
if [ "${VERIFIER_PAQUET:-1}" = "1" ]; then
  [ "$(curl -fsS "$URL/$PAQUET_REL" | sha256sum | cut -d' ' -f1)" = "$(jq -r .sha256 "$ENTREE")" ] \
    || { echo "ERREUR : le paquet servi n'a pas la bonne empreinte"; exit 1; }
  echo "  paquet servi : empreinte vérifiée"
fi
echo "✔ Publié : $URL/$PAQUET_REL ($(jq -r .taille "$ENTREE") octets, SHA-256 $(jq -r .sha256 "$ENTREE"))"
jq -c '.jeux[] | {id, version, godot, taille}' "$TMP/relu.json"
