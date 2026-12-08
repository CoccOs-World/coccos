#!/usr/bin/env python3
"""Planche d'essai : les vignettes de la bibliothèque telles que CoccOs les affichera.

Pour chaque ligne de classeur/bibliotheque/vignettes.csv : la plaque crème, la bordure à la
couleur de la NATURE du mot, l'image préparée, et le mot écrit dessous — tout cela
dessiné par le logiciel, rien n'est dans l'image. En bas, les mêmes à 100 pixels :
la taille réelle d'une vignette, celle où la lisibilité se juge.

Usage :  python3 outils/bibliotheque/planche.py [sortie.png]
"""
import csv
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RACINE = Path(__file__).resolve().parents[2] / "classeur" / "bibliotheque"
POLICE = "/usr/share/fonts/truetype/andika/Andika-Bold.ttf"
PLAQUE = (250, 247, 235, 255)
FOND = (124, 172, 110)          # un vert de prairie, comme le bureau
ENCRE = (33, 43, 71)
# Couleur de la bordure selon la nature du mot (code couleur courant en communication assistée)
NATURES = {
    "chose": (240, 160, 80), "action": (110, 185, 120), "ressenti": (105, 160, 225),
    "personne": (240, 205, 85), "lieu": (170, 140, 215), "petit mot": (235, 135, 165),
}


def police(taille: int) -> ImageFont.FreeTypeFont:
    for chemin in (POLICE, "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        if Path(chemin).exists():
            return ImageFont.truetype(chemin, taille)
    return ImageFont.load_default()


def carte(ligne: dict, cote: int) -> Image.Image:
    """Une vignette : plaque, bordure, image, mot. `cote` = largeur de la carte."""
    hauteur = int(cote * 1.24)
    echelle = 3  # dessinée en grand puis réduite : bords nets
    grand = Image.new("RGBA", (cote * echelle, hauteur * echelle), (0, 0, 0, 0))
    trait = ImageDraw.Draw(grand)
    bordure = max(2, int(cote * 0.045)) * echelle
    rayon = int(cote * 0.14) * echelle
    couleur = NATURES.get(ligne["nature"].strip(), (150, 150, 150)) + (255,)
    trait.rounded_rectangle((0, 0, grand.width - 1, grand.height - 1), rayon, fill=couleur)
    trait.rounded_rectangle((bordure, bordure, grand.width - 1 - bordure, grand.height - 1 - bordure),
                            rayon - bordure, fill=PLAQUE)
    image = Image.open(RACINE / "images" / (ligne["image"] + ".webp")).convert("RGBA")
    place = cote * echelle - 2 * bordure - int(cote * 0.06) * echelle
    image = image.resize((place, place), Image.LANCZOS)
    grand.alpha_composite(image, ((grand.width - place) // 2, bordure + int(cote * 0.02) * echelle))
    # Le mot, écrit par le logiciel : à la plus grande taille qui tient sur une ligne
    taille = int(cote * 0.17) * echelle
    while taille > 8 * echelle:
        fonte = police(taille)
        if trait.textlength(ligne["mot"], font=fonte) <= cote * echelle - 2 * bordure - 6 * echelle:
            break
        taille -= echelle
    bas_image = bordure + int(cote * 0.02) * echelle + place
    centre_y = (bas_image + grand.height - bordure) // 2 - int(cote * 0.012) * echelle
    trait.text((grand.width // 2, centre_y), ligne["mot"], font=fonte, fill=ENCRE, anchor="mm")
    return grand.resize((cote, hauteur), Image.LANCZOS)


def main() -> int:
    sortie = Path(sys.argv[1]) if len(sys.argv) > 1 else RACINE / "planches" / "planche.png"
    with open(RACINE / "vignettes.csv", encoding="utf-8") as fichier:
        lignes = [l for l in csv.DictReader(fichier, delimiter=";")
                  if (RACINE / "images" / (l["image"] + ".webp")).exists()]
    par_rangee, grand, petit, marge = 7, 200, 100, 18
    rangees = (len(lignes) + par_rangee - 1) // par_rangee
    largeur = marge + par_rangee * (grand + marge)
    h_grand, h_petit = int(grand * 1.24), int(petit * 1.24)
    hauteur = marge + rangees * (h_grand + marge) + 30 + rangees * (h_petit + marge) + marge
    planche = Image.new("RGBA", (largeur, hauteur), FOND + (255,))
    for i, ligne in enumerate(lignes):
        x = marge + (i % par_rangee) * (grand + marge)
        y = marge + (i // par_rangee) * (h_grand + marge)
        planche.alpha_composite(carte(ligne, grand), (x, y))
    base = marge + rangees * (h_grand + marge) + 30
    ImageDraw.Draw(planche).text((marge, base - 26), "Les mêmes à 100 pixels, la taille d'une vignette à l'écran :",
                                 font=police(18), fill=(255, 255, 255))
    for i, ligne in enumerate(lignes):
        x = marge + (i % par_rangee) * (grand + marge)
        y = base + (i // par_rangee) * (h_petit + marge)
        planche.alpha_composite(carte(ligne, petit), (x, y))
    planche.convert("RGB").save(sortie)
    print("planche :", sortie, planche.size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
