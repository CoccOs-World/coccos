#!/usr/bin/env python3
"""Vignettes DESSINÉES PAR CODE, à l'aquarelle simulée (essai — DOCS/CDC_classeur.md, § Infographie).

Ce que le code apporte : un personnage rigoureusement LE MÊME d'une vignette à
l'autre (un enfant, décliné en fille et en garçon), pour les actions. Chaque forme
est posée comme un lavis : bords un peu tremblés, pigment plus dense au bord,
grain du papier, et un trait sépia par-dessus.

Les images sortent détourées (fond transparent), en 1024 pixels, dans
classeur/bibliotheque/sources/essais_par_code/ : la chaîne (preparer.py) les traite comme les autres.
(Essai du 05/12/2026, écarté par Freddy : moins fin que le générateur d'images. Gardé pour mémoire.)

Usage :  python3 outils/bibliotheque/dessiner.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

T = 1024           # côté de la toile
SUR = 2            # on dessine deux fois plus grand, puis on réduit : bords doux
SEPIA = (121, 85, 61)
PEAU = (250, 214, 186)
PEAU_OMBRE = (238, 180, 150)
JOUE = (244, 150, 140)

_graine = [7]


def _hasard() -> np.random.Generator:
    _graine[0] += 1
    return np.random.default_rng(_graine[0])


def bruit(echelle: int) -> np.ndarray:
    """Bruit doux entre 0 et 1 : un petit tableau de hasard, agrandi en fondu."""
    petit = (_hasard().random((max(2, T // echelle), max(2, T // echelle))) * 255).astype(np.uint8)
    return np.asarray(Image.fromarray(petit, "L").resize((T, T), Image.BICUBIC)).astype(np.float64) / 255.0


def masque(dessiner) -> np.ndarray:
    """Le masque d'une forme (0 à 1), dessinée par `dessiner(trait, s)` où `s` est l'échelle."""
    image = Image.new("L", (T * SUR, T * SUR), 0)
    dessiner(ImageDraw.Draw(image), SUR)
    return np.asarray(image.resize((T, T), Image.LANCZOS)).astype(np.float64) / 255.0


def trembler(m: np.ndarray, force: float = 5.0, echelle: int = 60) -> np.ndarray:
    """Déplace un peu les bords, comme une main qui peint (jamais une ligne parfaite)."""
    dx = (bruit(echelle) - 0.5) * 2.0 * force
    dy = (bruit(echelle) - 0.5) * 2.0 * force
    ys, xs = np.mgrid[0:T, 0:T]
    xs = np.clip((xs + dx).round().astype(int), 0, T - 1)
    ys = np.clip((ys + dy).round().astype(int), 0, T - 1)
    return m[ys, xs]


def flou(m: np.ndarray, rayon: float) -> np.ndarray:
    image = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8), "L")
    return np.asarray(image.filter(ImageFilter.GaussianBlur(rayon))).astype(np.float64) / 255.0


class Toile:
    def __init__(self) -> None:
        self.couleur = np.zeros((T, T, 3))
        self.alpha = np.zeros((T, T))

    def _poser(self, couleur: np.ndarray, a: np.ndarray) -> None:
        dessous = self.alpha * (1.0 - a)
        total = a + dessous
        sur = np.where(total > 1e-6, total, 1.0)
        self.couleur = (couleur * a[..., None] + self.couleur * dessous[..., None]) / sur[..., None]
        self.alpha = total

    def lavis(self, m: np.ndarray, teinte, densite: float = 0.92, bord: float = 0.22,
              tremble: float = 5.0) -> None:
        """Pose un lavis : bords tremblés, pigment plus dense au bord, nuages dans la masse."""
        if tremble > 0:
            m = trembler(m, tremble)
        m = flou(m, 1.6)
        # le pigment se rassemble au bord d'un lavis qui sèche
        au_bord = np.clip(m - flou(m, 9.0), 0.0, 1.0) * 2.2
        nuages = (bruit(140) - 0.5) * 0.22 + (bruit(40) - 0.5) * 0.08
        grain = (bruit(3) - 0.5) * 0.035                # le grain du papier, à peine
        teinte = np.array(teinte, dtype=np.float64)
        couleur = teinte[None, None, :] * (1.0 - bord * au_bord[..., None] - nuages[..., None] - grain[..., None])
        eau = 1.0 - 0.10 * bruit(120)                   # un lavis n'est jamais tout à fait plein
        self._poser(np.clip(couleur, 0, 255), np.clip(m * densite * eau, 0.0, 1.0))

    def trait(self, points, epaisseur: float = 5.0, teinte=SEPIA, densite: float = 0.85) -> None:
        """Un trait de pinceau fin, qui suit les points."""
        def dessiner(d: ImageDraw.ImageDraw, s: int) -> None:
            d.line([(x * s, y * s) for x, y in points], fill=255, width=int(epaisseur * s), joint="curve")
            r = epaisseur * s / 2.0
            for x, y in (points[0], points[-1]):
                d.ellipse((x * s - r, y * s - r, x * s + r, y * s + r), fill=255)
        m = flou(trembler(masque(dessiner), 2.5, 40), 0.9)
        pression = 0.75 + 0.25 * bruit(30)             # le trait s'allège par endroits
        self._poser(np.broadcast_to(np.array(teinte, dtype=np.float64), (T, T, 3)), np.clip(m * densite * pression, 0, 1))

    def fondre_le_bas(self, depuis: int = 880) -> None:
        """Le bas du dessin s'estompe, comme un lavis qu'on laisse filer."""
        ys = np.mgrid[0:T, 0:T][0]
        self.alpha *= np.clip((T - 40 - ys) / float(T - 40 - depuis), 0.0, 1.0) ** 0.8

    def image(self) -> Image.Image:
        return Image.fromarray(np.dstack([np.clip(self.couleur, 0, 255), np.clip(self.alpha, 0, 1) * 255]).astype(np.uint8), "RGBA")


# --- formes -------------------------------------------------------------------------------------

def ellipse(cx, cy, rx, ry, angle: float = 0.0):
    def dessiner(d: ImageDraw.ImageDraw, s: int) -> None:
        d.polygon([(p[0] * s, p[1] * s) for p in contour_ellipse(cx, cy, rx, ry, angle)], fill=255)
    return masque(dessiner)


def contour_ellipse(cx, cy, rx, ry, angle: float = 0.0, de: float = 0.0, a: float = 360.0, pas: int = 72):
    points = []
    ca, sa = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    for i in range(pas + 1):
        t = math.radians(de + (a - de) * i / pas)
        x, y = rx * math.cos(t), ry * math.sin(t)
        points.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return points


def polygone(points):
    return masque(lambda d, s: d.polygon([(x * s, y * s) for x, y in points], fill=255))


def boudin(points, epaisseur):
    """Une forme allongée et ronde (un bras) qui suit les points."""
    def dessiner(d: ImageDraw.ImageDraw, s: int) -> None:
        d.line([(x * s, y * s) for x, y in points], fill=255, width=int(epaisseur * s), joint="curve")
        r = epaisseur * s / 2.0
        for x, y in points:
            d.ellipse((x * s - r, y * s - r, x * s + r, y * s + r), fill=255)
    return masque(dessiner)


# --- le personnage : toujours le même enfant ------------------------------------------------------

CHEVEUX = {"fille": (133, 94, 66), "garcon": (92, 70, 58)}
HAUTS = {"fille": (247, 196, 108), "garcon": (120, 190, 180)}


def enfant(toile: Toile, qui: str = "fille", bouche: str = "sourire") -> None:
    """Le buste de l'enfant, de face. `bouche` : sourire, ouverte, ou aucune (cachée par un objet)."""
    cx, cy, r = 512, 400, 185
    teinte_cheveux = CHEVEUX[qui]
    # les cheveux de derrière (la fille a un carré qui descend sous les oreilles)
    if qui == "fille":
        toile.lavis(ellipse(cx, cy + 40, r + 42, r + 70), teinte_cheveux, tremble=7)
    # le haut du corps
    toile.lavis(polygone([(250, 1010), (285, 760), (400, 665), (624, 665), (739, 760), (774, 1010)]),
                HAUTS[qui], tremble=7)
    toile.lavis(polygone([(462, 560), (562, 560), (572, 690), (512, 715), (452, 690)]), PEAU_OMBRE, bord=0.1)
    # les oreilles, puis la tête
    for cote in (-1, 1):
        toile.lavis(ellipse(cx + cote * (r - 4), cy + 28, 30, 40), PEAU, bord=0.3)
    toile.lavis(ellipse(cx, cy, r, r + 8), PEAU, bord=0.16)
    # les cheveux du dessus : une calotte et une frange
    calotte = [(cx - r - 14, cy - 10)] + contour_ellipse(cx, cy - 18, r + 16, r + 12, 0, 180, 360, 40) + [(cx + r + 14, cy - 10)]
    if qui == "fille":
        calotte += [(cx + r - 10, cy - 70), (cx + 60, cy - 108), (cx - 30, cy - 86), (cx - 110, cy - 108), (cx - r + 10, cy - 64)]
    else:
        calotte += [(cx + r - 26, cy - 92), (cx + 70, cy - 124), (cx - 10, cy - 104), (cx - 96, cy - 128), (cx - r + 24, cy - 88)]
    toile.lavis(polygone(calotte), teinte_cheveux, tremble=6)
    # le visage
    for cote in (-1, 1):
        toile.lavis(ellipse(cx + cote * 108, cy + 78, 36, 28), JOUE, densite=0.45, bord=0.0, tremble=3)
        toile.lavis(ellipse(cx + cote * 70, cy + 22, 15, 19), (52, 40, 44), densite=0.95, bord=0.0, tremble=1.5)
        toile.lavis(ellipse(cx + cote * 70 - 5, cy + 15, 5, 6), (255, 255, 255), densite=0.95, bord=0.0, tremble=0)
    if bouche == "sourire":
        toile.trait(contour_ellipse(cx, cy + 82, 44, 30, 0, 25, 155, 16), 6)
    elif bouche == "ouverte":
        toile.lavis(ellipse(cx, cy + 104, 30, 34), (150, 62, 66), densite=0.95, bord=0.1, tremble=2)
        toile.lavis(ellipse(cx, cy + 120, 18, 14), (232, 120, 122), densite=0.9, bord=0.0, tremble=1)
    # le contour, au trait sépia
    toile.trait(contour_ellipse(cx, cy, r, r + 8, 0, 8, 172, 36), 4.5, densite=0.62)
    toile.trait([(452, 672), (512, 708), (572, 672)], 4.5, densite=0.5)          # l'encolure
    toile.trait([(292, 770), (402, 670)], 4.5, densite=0.4)                      # les épaules
    toile.trait([(622, 670), (732, 770)], 4.5, densite=0.4)


def avant_bras(toile: Toile, coude, main) -> None:
    """L'avant-bras qui monte du bas de l'image jusqu'à la main, et la main au bout."""
    toile.lavis(boudin([coude, main], 66), PEAU, bord=0.22, tremble=4)
    toile.lavis(ellipse(main[0], main[1], 54, 50), PEAU, bord=0.26, tremble=3)
    dx, dy = coude[0] - main[0], coude[1] - main[1]
    n = math.hypot(dx, dy)
    toile.trait([(main[0] + dy / n * 30 + dx / n * 20, main[1] - dx / n * 30 + dy / n * 20),
                 (coude[0] + dy / n * 30, coude[1] - dx / n * 30)], 4, densite=0.4)


def tourner(points, centre, degres):
    c, s = math.cos(math.radians(degres)), math.sin(math.radians(degres))
    return [(centre[0] + x * c - y * s, centre[1] + x * s + y * c) for x, y in points]


# --- les vignettes --------------------------------------------------------------------------------

def boire() -> Image.Image:
    toile = Toile()
    enfant(toile, "fille", bouche="aucune")
    # le verre, penché vers la bouche : son bord arrive aux lèvres
    bord_verre = (548, 492)
    verre = tourner([(-78, 0), (78, 0), (56, 205), (-56, 205)], bord_verre, 24)
    m_verre = polygone(verre)
    ys = np.mgrid[0:T, 0:T][0]
    toile.lavis(m_verre * (ys > 560), (112, 186, 236), densite=0.92, bord=0.15, tremble=2)   # l'eau reste à l'horizontale
    toile.lavis(m_verre, (206, 232, 246), densite=0.38, bord=0.6, tremble=2)
    toile.trait(verre + [verre[0]], 4.5, teinte=(78, 124, 166), densite=0.85)
    toile.trait(tourner([(-48, 40), (-36, 170)], bord_verre, 24), 8, teinte=(255, 255, 255), densite=0.8)   # le reflet
    avant_bras(toile, (800, 1000), (604, 668))
    toile.fondre_le_bas()
    return toile.image()


def manger() -> Image.Image:
    toile = Toile()
    enfant(toile, "garcon", bouche="ouverte")
    # la cuillère qui monte vers la bouche, avec sa bouchée
    toile.trait([(676, 652), (566, 548)], 13, teinte=(170, 177, 186), densite=0.95)
    toile.lavis(ellipse(548, 528, 42, 28, 40), (186, 192, 200), bord=0.35, tremble=2)
    toile.lavis(ellipse(546, 524, 27, 16, 40), (238, 166, 86), densite=0.95, bord=0.1, tremble=2)
    avant_bras(toile, (830, 1000), (690, 662))
    # le bol, devant
    toile.lavis(polygone([(232, 838)] + contour_ellipse(388, 838, 156, 128, 0, 0, 180, 30) + [(544, 838)]),
                (204, 122, 96), tremble=5)
    toile.lavis(ellipse(388, 838, 156, 32), (240, 178, 100), bord=0.1, tremble=3)
    toile.trait(contour_ellipse(388, 838, 156, 32), 4.5, densite=0.6)
    toile.trait(contour_ellipse(388, 838, 156, 128, 0, 0, 180, 30), 4.5, densite=0.5)
    toile.fondre_le_bas(930)
    return toile.image()


def main() -> None:
    sortie = Path(__file__).resolve().parents[2] / "classeur" / "bibliotheque" / "sources" / "essais_par_code"
    sortie.mkdir(parents=True, exist_ok=True)
    for nom, dessin in (("boire", boire), ("manger", manger)):
        dessin().save(sortie / (nom + ".png"))
        print("dessinée :", nom)


if __name__ == "__main__":
    main()
