#!/usr/bin/env python3
"""La chaîne des images de la bibliothèque de vignettes (DOCS/CDC_classeur.md, § Infographie).

On dépose une image brute dans classeur/bibliotheque/sources/ (dans le sous-dossier
de son choix : besoins/, repas/aliments/…) sous le nom de la vignette ; la chaîne rend,
dans classeur/bibliotheque/images/, le SUJET SEUL : détouré, centré, à 512 pixels, compressé.
Le sous-dossier `originaux/` garde les premiers jets : la chaîne ne le lit pas.
Ni bordure, ni fond, ni filigrane — c'est CoccOs qui dessine la plaque, la bordure
et le mot. Personne ne retouche plus une image à la main.

Trois sortes d'images brutes sont comprises :
  - une image peinte avec sa bordure, son fond clair et son filigrane (générateur) ;
  - la même, déjà retouchée à la main (coins transparents) ;
  - un sujet déjà détouré sur fond transparent (dessin par code).

Le LISERÉ (Freddy, 06/12 puis 07/12, « option B ») : un objet PÂLE (nature « chose », note de
lisibilité sous LISIBILITE_MIN) reçoit, une fois pour toutes à la préparation, un fin contour brun
— le brun des contours d'aquarelle — pour se détacher de la plaque crème. Jamais sur les scènes à
personnages (actions, ressentis…). Les images déjà livrées ne sont pas reprises d'office.

Usage :  python3 outils/bibliotheque/preparer.py [dossier_source] [dossier_sortie]
                 [--seulement nom1,nom2]   ne prépare que ces vignettes (les autres ne bougent pas)
                 [--sans-lisere]           n'ajoute aucun liseré
                 [--avec-lisere nom1,nom2] liseré sur ces images pâles, quelle que soit leur nature
Dépendances : Pillow et numpy, rien d'autre.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

COTE = 512              # côté de l'image livrée
PLACE_DU_SUJET = 0.80   # le sujet occupe cette part du carré
QUALITE_WEBP = 80
POIDS_VISE = 60_000     # octets
SOURCE_MIN = 384        # en dessous, la source est trop petite pour une vignette nette
ECART_FOND = 20.0       # écart de couleur en deçà duquel un point EST le fond
ECART_SUJET = 46.0      # écart au-delà duquel un point est franchement le sujet
PLAQUE = np.array([250.0, 247.0, 235.0])  # la plaque crème que CoccOs dessinera
LISIBILITE_MIN = 30     # note sur 100 en deçà de laquelle la vignette est dite pâle
LISERE = (61, 43, 31)   # #3D2B1F, le brun des contours d'aquarelle
LISERE_EPAISSEUR = 4    # pixels à 512 (environ 1 px sur une vignette de 120)
LISERE_OPACITE = 0.65
NATURES_A_LISERE = {"chose"}  # les objets ; jamais les scènes à personnages
CADRE_DEBUT_MAX = 0.15  # un cadre peint commence avant 15 % du côté (mesuré : 3 à 13 %, faux anneaux : 20 % et plus)


def couleur_du_fond(rvb: np.ndarray, valide: np.ndarray) -> np.ndarray:
    """La couleur la plus fréquente au cœur de l'image : le papier."""
    h, l = valide.shape
    coeur = np.zeros_like(valide)
    coeur[int(h * 0.15):int(h * 0.85), int(l * 0.15):int(l * 0.85)] = True
    points = rvb[coeur & valide].astype(np.int64)
    cles = (points[:, 0] >> 3) * 1024 + (points[:, 1] >> 3) * 32 + (points[:, 2] >> 3)
    gagnante = np.bincount(cles).argmax()
    return points[cles == gagnante].mean(axis=0)


def couleur_dominante(points: np.ndarray) -> np.ndarray:
    points = points.astype(np.int64)
    cles = (points[:, 0] >> 3) * 1024 + (points[:, 1] >> 3) * 32 + (points[:, 2] >> 3)
    gagnante = np.bincount(cles).argmax()
    return points[cles == gagnante].mean(axis=0)


def couleur_de_la_marge(rvb: np.ndarray, valide: np.ndarray):
    """La couleur du tour de l'image, si c'est bien une marge de papier unie (sinon None :
    la bordure peinte commence au bord même)."""
    h, l = valide.shape
    e = max(3, int(min(h, l) * 0.025))
    tour = np.zeros_like(valide)
    tour[:e], tour[-e:], tour[:, :e], tour[:, -e:] = True, True, True, True
    points = rvb[tour & valide]
    if points.shape[0] < tour.sum() * 0.7:
        return None
    couleur = couleur_dominante(points)
    unie = (np.sqrt(((points - couleur) ** 2).sum(axis=1)) < ECART_FOND).mean()
    return couleur if unie > 0.85 and couleur.mean() > 200 else None


def retirer_les_restes_de_cadre(sujet: np.ndarray) -> np.ndarray:
    """Retire les petits arcs laissés aux quatre coins par un cadre aux angles arrondis :
    ce qui tient tout entier dans un coin n'est pas le sujet."""
    h, l = sujet.shape
    c = int(min(h, l) * 0.16)
    image = Image.fromarray(np.where(sujet, 255, 0).astype(np.uint8), "L").copy()
    acces = image.load()
    marque = 2
    for x0, y0 in [(0, 0), (l - c, 0), (0, h - c), (l - c, h - c)]:
        for y in range(y0, y0 + c, 2):
            for x in range(x0, x0 + c, 2):
                if acces[x, y] != 255 or marque >= 250:
                    continue
                marque += 1
                ImageDraw.floodfill(image, (x, y), marque)
                ys, xs = np.where(np.asarray(image) == marque)
                dans_le_coin = (xs.min() >= x0 - 2 and xs.max() <= x0 + c + 2
                                and ys.min() >= y0 - 2 and ys.max() <= y0 + c + 2)
                if dans_le_coin:
                    ImageDraw.floodfill(image, (x, y), 0)    # un reste de cadre : effacé
                else:
                    ImageDraw.floodfill(image, (x, y), 254)  # le sujet passe par ce coin : gardé
    return np.asarray(image) > 0


def interieur_du_cadre(hors_papier: np.ndarray) -> int:
    """De combien rentrer pour passer À L'INTÉRIEUR du cadre peint (0 s'il n'y en a pas).

    Un cadre, c'est un anneau : à une même distance du bord, au moins trois côtés sur
    quatre sont couverts de peinture. On cherche le premier anneau en partant du bord,
    on le suit jusqu'où il s'arrête, et on rentre juste après. S'il ne s'arrête pas
    (l'image est peinte bord à bord, comme un soleil qui remplit sa carte), on ne
    saute que le filet du cadre."""
    cote = min(hors_papier.shape)
    a, b = int(cote * 0.22), int(cote * 0.78)
    limite = int(cote * 0.24)
    present = np.zeros(limite, dtype=bool)
    for d in range(limite):
        cotes = [hors_papier[d, a:b].mean(), hors_papier[-1 - d, a:b].mean(),
                 hors_papier[a:b, d].mean(), hors_papier[a:b, -1 - d].mean()]
        present[d] = sum(c >= 0.55 for c in cotes) >= 3
    debuts = np.where(present)[0]
    if debuts.size == 0:
        return 0
    debut = int(debuts[0])
    if debut > cote * CADRE_DEBUT_MAX:
        return 0      # un « anneau » loin du bord est le sujet lui-même (une pomme qui remplit l'image)
    trou_tolere = max(2, int(cote * 0.012))   # un cadre de feuillage a des jours
    fin, trou = debut, 0
    for d in range(debut + 1, limite):
        if present[d]:
            fin, trou = d, 0
        else:
            trou += 1
            if trou > trou_tolere:
                break
    if fin - debut > cote * 0.10 or fin >= limite - 2:
        return debut + int(cote * 0.03)       # peinte bord à bord : on ne saute que le filet
    return fin + int(cote * 0.015)


def papier_depuis_les_bords(comme_le_fond: np.ndarray) -> np.ndarray:
    """Le papier qui entoure le sujet : tout ce qui a la couleur du fond ET tient aux bords.
    Le clair enfermé DANS le sujet (l'eau d'un verre, le blanc d'un œil) n'en fait pas partie."""
    h, l = comme_le_fond.shape
    image = Image.fromarray(np.where(comme_le_fond, 255, 0).astype(np.uint8), "L").copy()  # copie : modifiable
    acces = image.load()
    bords = [(x, y) for x in range(0, l, 3) for y in (0, h - 1)] + [(x, y) for y in range(0, h, 3) for x in (0, l - 1)]
    for x, y in bords:
        if acces[x, y] == 255:
            ImageDraw.floodfill(image, (x, y), 2)
    return np.asarray(image) == 2


def detourer(image: Image.Image) -> Image.Image:
    """Rend le sujet seul, sur fond transparent, bords fondus et sans frange de papier."""
    rvba = np.asarray(image.convert("RGBA")).astype(np.float64)
    rvb, alpha_source = rvba[..., :3], rvba[..., 3]
    h, l = alpha_source.shape
    bords = np.concatenate([alpha_source[0], alpha_source[-1], alpha_source[:, 0], alpha_source[:, -1]])
    if float((alpha_source < 16).mean()) > 0.25 and (bords < 16).mean() > 0.9:
        return image.convert("RGBA")  # déjà détouré : rien à retirer

    valide = alpha_source >= 128
    # Le papier vu du dehors : la marge qui entoure le cadre peint, sinon la couleur du cœur
    marge = couleur_de_la_marge(rvb, valide)
    fond = marge if marge is not None else couleur_du_fond(rvb, valide)
    ecart = np.sqrt(((rvb - fond) ** 2).sum(axis=2))

    # 1. Passer à l'intérieur du cadre peint (bordure, marge et filigrane restent dehors)
    rentre = interieur_du_cadre((ecart >= ECART_FOND) | ~valide)
    if rentre == 0:
        # Pas de cadre : le filigrane du générateur est dans le coin bas droit — on le recouvre de papier
        rvb[int(h * 0.94):, int(l * 0.76):] = fond
    rvb_c = rvb[rentre:h - rentre, rentre:l - rentre]
    valide_c = valide[rentre:h - rentre, rentre:l - rentre]
    # Le papier vu du dedans : la couleur du pourtour de la carte (elle peut différer de la marge,
    # et une image peinte bord à bord a pour « papier » son propre lavis)
    hc, lc = valide_c.shape
    e = max(3, int(min(hc, lc) * 0.05))
    pourtour = np.zeros_like(valide_c)
    pourtour[:e], pourtour[-e:], pourtour[:, :e], pourtour[:, -e:] = True, True, True, True
    if (pourtour & valide_c).sum() > 100:
        fond = couleur_dominante(rvb_c[pourtour & valide_c])
    ecart_c = np.sqrt(((rvb_c - fond) ** 2).sum(axis=2))

    # 2. Séparer le papier du sujet
    papier = papier_depuis_les_bords((ecart_c < ECART_FOND) | ~valide_c)
    sujet = retirer_les_restes_de_cadre(~papier)
    papier = ~sujet
    if not sujet.any():
        raise ValueError("sujet introuvable")

    # 3. Bord fondu : près du papier, l'opacité suit l'écart de couleur (l'aquarelle s'estompe)
    proche = np.asarray(Image.fromarray(np.where(papier, 255, 0).astype(np.uint8), "L")
                        .filter(ImageFilter.MaxFilter(9))) > 0
    fondu = np.clip((ecart_c - ECART_FOND * 0.6) / (ECART_SUJET - ECART_FOND * 0.6), 0.0, 1.0)
    alpha = np.where(sujet, np.where(proche, fondu, 1.0), 0.0)
    alpha = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8), "L")
                       .filter(ImageFilter.GaussianBlur(0.7))).astype(np.float64) / 255.0
    alpha = np.where(sujet, alpha, 0.0)

    # 4. Une peinture qui touche le bord de la carte s'y fond, au lieu de s'arrêter net
    ys, xs = np.mgrid[0:hc, 0:lc]
    au_bord = np.minimum(np.minimum(xs, lc - 1 - xs), np.minimum(ys, hc - 1 - ys)) / (min(hc, lc) * 0.07)
    au_bord = np.clip(au_bord, 0.0, 1.0)
    alpha *= au_bord * au_bord * (3.0 - 2.0 * au_bord)

    # 5. Retirer la part de papier mêlée aux bords (sinon une frange crème suit le sujet partout)
    a = np.clip(alpha, 0.04, 1.0)[..., None]
    couleur = np.clip((rvb_c - (1.0 - a) * fond) / a, 0.0, 255.0)
    return Image.fromarray(np.dstack([couleur, alpha * 255.0]).astype(np.uint8), "RGBA")


def cadrer(sujet: Image.Image) -> Image.Image:
    """Recadre sur le sujet, le centre dans un carré et le ramène à 512 pixels."""
    alpha = np.asarray(sujet)[..., 3]
    ys, xs = np.where(alpha > 12)
    if ys.size == 0:
        raise ValueError("sujet vide")
    decoupe = sujet.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    cote = int(round(max(decoupe.size) / PLACE_DU_SUJET))
    carre = Image.new("RGBA", (cote, cote), (0, 0, 0, 0))
    carre.alpha_composite(decoupe, ((cote - decoupe.width) // 2, (cote - decoupe.height) // 2))
    return carre.resize((COTE, COTE), Image.LANCZOS)


def lisibilite(vignette: Image.Image) -> int:
    """Note sur 100 : le sujet se détache-t-il de la plaque à 100 pixels, la taille d'une vignette ?"""
    petit = np.asarray(vignette.resize((100, 100), Image.LANCZOS)).astype(np.float64)
    alpha = petit[..., 3] / 255.0
    if alpha.sum() < 1:
        return 0
    ecart = np.sqrt(((petit[..., :3] - PLAQUE) ** 2).sum(axis=2))
    return int(min(100, round(float((ecart * alpha).sum() / alpha.sum()) / 1.6)))


def ajouter_lisere(vignette: Image.Image) -> Image.Image:
    """Un fin contour brun AUTOUR du sujet (dessous, pas par-dessus : le dessin reste intact)."""
    masque = vignette.getchannel("A").point(lambda x: 255 if x > 40 else 0)
    # Ouverture : les poussières du détourage (quelques pixels isolés) ne reçoivent pas de contour.
    masque = masque.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.MaxFilter(7))
    gros = masque.filter(ImageFilter.MaxFilter(2 * LISERE_EPAISSEUR + 1)).filter(ImageFilter.GaussianBlur(1.0))
    trait = Image.new("RGBA", vignette.size, LISERE + (0,))
    trait.putalpha(gros.point(lambda x: int(x * LISERE_OPACITE)))
    trait.alpha_composite(vignette)
    return trait


def natures_des_vignettes(racine: Path) -> dict:
    """image (sans extension) → nature, d'après vignettes.csv."""
    fichier = racine / "vignettes.csv"
    natures = {}
    if fichier.exists():
        lignes = fichier.read_text(encoding="utf-8").splitlines()
        entete = lignes[0].split(";")
        for ligne in lignes[1:]:
            valeurs = dict(zip(entete, ligne.split(";")))
            natures[valeurs.get("image") or valeurs.get("id", "")] = valeurs.get("nature", "")
    return natures


def preparer(source: Path, sortie: Path, nature: str = "", lisere: bool = True) -> dict:
    image = Image.open(source)
    remarques = []
    if min(image.size) < SOURCE_MIN:
        remarques.append("source trop petite (%d px)" % min(image.size))
    vignette = cadrer(detourer(image))
    note = lisibilite(vignette)
    if lisere and note < LISIBILITE_MIN and nature in NATURES_A_LISERE:
        vignette = ajouter_lisere(vignette)
        remarques.append("liseré ajouté (%d → %d/100)" % (note, lisibilite(vignette)))
        note = lisibilite(vignette)
    sortie.parent.mkdir(parents=True, exist_ok=True)
    vignette.save(sortie, "WEBP", quality=QUALITE_WEBP, method=6)
    poids = sortie.stat().st_size
    if poids > POIDS_VISE:
        remarques.append("trop lourde")
    if note < LISIBILITE_MIN:
        remarques.append("pâle à 100 px")
    return {"nom": sortie.stem, "avant": source.stat().st_size, "apres": poids,
            "lisibilite": note, "remarques": remarques}


def main() -> int:
    racine = Path(__file__).resolve().parents[2] / "classeur" / "bibliotheque"
    args = sys.argv[1:]
    seulement = set()
    lisere = "--sans-lisere" not in args
    if "--seulement" in args:
        i = args.index("--seulement")
        seulement = {n.strip() for n in args[i + 1].split(",") if n.strip()} if i + 1 < len(args) else set()
        del args[i:i + 2]
    # (09/12) --avec-lisere nom1,nom2 : ces images reçoivent le liseré si elles sont pâles, quelle
    # que soit leur nature (ex. « faire pipi » : une action, mais dessinée comme un objet).
    avec_lisere = set()
    if "--avec-lisere" in args:
        i = args.index("--avec-lisere")
        avec_lisere = {n.strip() for n in args[i + 1].split(",") if n.strip()} if i + 1 < len(args) else set()
        del args[i:i + 2]
    positionnels = [a for a in args if not a.startswith("--")]
    source = Path(positionnels[0]) if len(positionnels) > 0 else racine / "sources"
    sortie = Path(positionnels[1]) if len(positionnels) > 1 else racine / "images"
    natures = natures_des_vignettes(racine)
    fichiers = sorted((p for p in source.rglob("*") if p.is_file()
                       and p.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp")
                       and "originaux" not in p.relative_to(source).parts
                       and (not seulement or p.stem in seulement)), key=lambda p: p.stem)
    noms = [p.stem for p in fichiers]
    doublons = sorted({n for n in noms if noms.count(n) > 1})
    if doublons:
        print("Deux images portent le même nom de vignette :", ", ".join(doublons))
        return 1
    if not fichiers:
        print("Rien à préparer dans", source)
        return 0
    avant = apres = 0
    print("%-22s %9s %9s  %s" % ("vignette", "avant", "après", "lisibilité"))
    for fichier in fichiers:
        try:
            r = preparer(fichier, sortie / (fichier.stem + ".webp"), "chose" if fichier.stem in avec_lisere else natures.get(fichier.stem, ""), lisere)
        except Exception as erreur:  # une image illisible n'arrête pas les autres
            print("%-22s ÉCHEC : %s" % (fichier.stem, erreur))
            continue
        avant += r["avant"]
        apres += r["apres"]
        print("%-22s %7d Ko %6d Ko  %3d/100  %s" % (r["nom"], r["avant"] // 1000, r["apres"] // 1000,
                                                    r["lisibilite"], " · ".join(r["remarques"])))
    print("%-22s %7d Ko %6d Ko" % ("TOTAL", avant // 1000, apres // 1000))
    return 0


if __name__ == "__main__":
    sys.exit(main())
