#!/usr/bin/env python3
"""Tire une image brute d'une CAPTURE D'ÉCRAN de la visionneuse du carnet (panneau Studio).

Freddy préfère la capture au téléchargement (05/12/2026). La visionneuse montre l'image
dans un carré toujours placé au même endroit : on le découpe et on le range dans
classeur/bibliotheque/sources/<sous-dossier>/ sous le nom de la vignette. La chaîne
(preparer.py) fait le reste, filigrane compris.

Usage :  python3 outils/bibliotheque/depuis_capture.py capture.jpg id_de_la_vignette [sous-dossier]
         (sous-dossier de sources/ : besoins, emotions, repas/aliments… ; « references » range
          l'image hors des sources, pour une planche de personnage)
"""
import sys
from pathlib import Path

from PIL import Image

CARRE = (109, 241, 668, 800)   # l'image dans la visionneuse (capture de 777 × 855)


def main() -> int:
    capture, nom = Path(sys.argv[1]), sys.argv[2]
    racine = Path(__file__).resolve().parents[2] / "classeur" / "bibliotheque"
    sous_dossier = sys.argv[3] if len(sys.argv) > 3 else ""
    dossier = racine / "references" if sous_dossier == "references" else racine / "sources" / sous_dossier
    image = Image.open(capture).convert("RGB")
    if image.size != (777, 855):
        print("Capture inattendue (%d × %d) : le carré de la visionneuse est peut-être ailleurs." % image.size)
        return 1
    dossier.mkdir(parents=True, exist_ok=True)
    image.crop(CARRE).save(dossier / (nom + ".png"))
    print("rangée :", dossier / (nom + ".png"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
