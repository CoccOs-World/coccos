---
name: cdc-coccos-classeur
description: Cahier des charges du classeur de CoccOs — la bibliothèque de vignettes (images, mots, voix, tags) qui nourrit le bureau, la barre de texte et les jeux.
type: cdc
version: "0.1"
statut: brouillon
diffusion: equipe
tache-odoo: "https://polytalents.fr/odoo/project.task/280"
mis-à-jour: 2026-12-05
changelog: v0.1 — cadrage initial, d'après les décisions de Freddy des 04/12 et 05/12/2026
---

# Le classeur — cahier des charges

> Historique de direction, livré et lots : **DevOo**, onglets Direction, Livré et Roadmap de l'app (#280).

## 1. Thèse

> **2026-12-04 — Freddy Maillard**
>
> **Décision** : redéfinir le bureau en classeur de communication, sur écran tactile comme sur
> ordinateur avec clavier et souris.
>
> **Pourquoi** : le clavier relie les lettres, les mots, les images et les sons. Et un classeur
> qui recopie celui de l'école ne donne pas envie de s'en servir.

**Le classeur est la bibliothèque de vignettes qui donne des mots à tout CoccOs — au bureau, à la
barre de texte, aux jeux — pour qu'un enfant puisse demander, nommer et lire avec les images de sa
propre vie.**

Il n'a plus d'écran à lui : son écran, c'est le bureau.

## 2. Constat

**La première version recopie le classeur papier de l'école** : six planches, une grille de six
cases sur quatre, 74 vignettes. Son premier utilisateur s'en sert peu et lui préfère le clavier.

**Une vignette y est une image collée à un mot.** Or « guimauve » et « chamallow » partagent une
image, et « orange » en demande deux : le fruit et la couleur.

**Les images livrées ne nous appartiennent pas.** Ce sont des pictogrammes ARASAAC, sous licence
non commerciale, dans un style que Freddy n'aime pas.

**Une nouvelle série existe depuis le 04/12/2026** : dix vignettes de besoins et d'émotions, quatre
du repas, à l'aquarelle. Chaque image y porte encore sa propre bordure, son fond et un filigrane,
et pèse environ un mégaoctet.

## 3. Principes de design

1. **Une vignette, c'est une image, un mot écrit et une voix.**
2. **Le mot est écrit par le logiciel, jamais dans l'image.** Il se traduit sans redessiner.
3. **L'image ne porte ni bordure ni fond.** Le logiciel les dessine : ils sont réguliers, et la
   bordure peut dire quelque chose (la nature du mot, la vignette choisie).
4. **Une place ne bouge pas toute seule.** L'ordre est fixe à l'intérieur d'un tag, et les mots
   essentiels restent toujours au même endroit.
5. **Deux étages.** La bibliothèque commune, publique. Et le classeur de l'enfant, sur son
   appareil : ses vignettes, ses favoris, ses photos, son ordre.
6. **Le paquet reste léger.** L'essentiel est livré avec CoccOs ; le reste s'ajoute par paquets.
7. **Les mots de la vraie vie d'abord.** On dessine ce que l'enfant mange et fait réellement avant
   les listes générales.

## 4. Architecture

**Trois objets.** L'**image** ; le **mot** ; et la **vignette**, qui relie une image à un mot et
porte les tags. Une image peut servir plusieurs vignettes, un mot aussi.

**Les tags sont des mots.** Une vignette porte autant de mots qu'on veut : la pomme porte
« repas », « aliments », « fruits » ; la guimauve porte « bonbons » et « chamallow ». Écrire l'un
d'eux la fait venir.

**Une catégorie est un tag que l'on a choisi de montrer.** « Émotions » ou « repas » ne se
dessinent pas en une image : ce sont des étiquettes du bureau, qui ouvrent toutes les vignettes
portant ce mot. La liste des catégories est tenue à part (`categories.csv`) : promouvoir « fruits »
en catégorie ne demande de toucher à aucune vignette.

**Le format — un dossier, un fichier.**

    classeur/bibliotheque/
      vignettes.csv      une ligne par vignette
      categories.csv     les tags montrés comme catégories : leur nom, leur ordre
      sources/           les images brutes, rangées en sous-dossiers libres (jamais livrées)
      images/<id>.webp   les images préparées par la chaîne
      references/        les planches de personnages
      planches/          les planches de contrôle

Les colonnes de `vignettes.csv` : `id` (court, stable, sans accent) · `image` · `mot` (celui qui
s'écrit) · `tags` (tous ses mots) · `nature` (chose, action, ressenti,
personne, lieu, petit mot) · `paquet` (essentiel, repas…) · `auteur` · `licence`.

La colonne `auteur` porte le crédit de la vignette. Celui des images de la maison (Freddy,
05/12/2026) : Gemini (touche artistique) · Claude (orchestration) · Seedfrid (direction).
Leur licence est CC BY 4.0 : libres de droits, à la seule condition de citer ce crédit.

**Les traductions** viendront dans `lang/<code>/vignettes.csv` : un `id`, son mot, ses tags.

**Qui lit la bibliothèque.** Le bureau, la barre de texte (elle sait déjà chercher par nom et par
autres mots) et les jeux. Un seul service la charge.

**Où elle vit d'abord.** Sur l'ordinateur de Freddy. L'outil en ligne viendra plus tard.

**Ce qui reste sur l'appareil de l'enfant** : ses favoris, son ordre, ses vignettes personnelles
et ses photos. Rien de cela n'entre dans la bibliothèque commune.

## 5. Cœur du produit

**La chaîne des images.** On dépose une image brute ; la chaîne la recadre, détoure le sujet, le
centre, le réduit et le compresse. Freddy ne touche ni aux bordures ni aux tailles.

**La vignette affichée.** CoccOs dessine la plaque, la bordure et le mot. Toucher la vignette, ou
écrire son mot, c'est la demander : la voix la dit, ou l'ordinateur donne la chose.

**Les paquets.** « Essentiel » est livré avec CoccOs. Les autres s'ajoutent comme les jeux.

**Ce que le classeur ne fait pas.** Il n'évalue pas l'enfant. Il ne publie rien de personnel. Il
n'impose pas un vocabulaire : l'adulte choisit ce qui est sur le bureau.

## Infographie

**Le style.** Aquarelle douce, couleurs pastel, formes rondes. Un seul sujet par image, sans texte,
sans décor.

**Ce que l'image contient.** Le sujet seul, centré, qui occupe les trois quarts du carré. Ni
bordure, ni fond, ni filigrane : la chaîne les retire.

**La lisibilité se juge à 100 pixels.** C'est la taille d'une vignette à l'écran. Un sujet pâle
sur fond clair ne passe pas ; un contour ou un contraste franc, si.

**Les émotions suivent la météo** : le soleil pour la joie, l'orage pour la colère, la pluie pour
la tristesse, la brise pour le calme, la nuit pour le repos. Avec un visage.

**Les tailles.** La source est gardée à 1024 pixels, hors du paquet. L'image livrée fait 512
pixels et vise moins de 60 kilo-octets : trois cents vignettes tiennent alors en 15 à 20 Mo.

**Les noms de fichiers** sont neutres : l'`id` de l'image, sans nom de studio ni de style.

**Qui dessine.** Un générateur d'images peint tout, sur une demande toujours écrite de la même
façon : le sujet seul, centré, sur fond crème uni, sans bordure, sans texte, contours marqués.
La chaîne fait le reste.

## 6. Arbitrages

**La décision irréversible.** L'image, le mot et la vignette sont trois objets, et le mot n'est
jamais dans l'image. Tout le reste du format peut bouger ; pas cela.

**Tranché.**

- Le bureau est le classeur ; le classeur devient la bibliothèque (Freddy, 04/12 et 05/12/2026).
- Le format passe avant les nouveaux dessins (Freddy, 05/12/2026).
- Les tags sont des mots ; une catégorie est un tag que l'on montre sur le bureau (Freddy, 05/12/2026).
- Les émotions suivent la météo, « calme » compris (Freddy, 05/12/2026).
- Un générateur d'images peint tout, personnages compris : le dessin par code, essayé le 05/12, est
  moins fin (Freddy, 05/12/2026).
- Bordure, cadrage, taille et poids sont automatisés (Freddy, 05/12/2026).
- La bibliothèque vit d'abord sur l'ordinateur de Freddy (05/12/2026).

**Questions ouvertes.**

1. **Le personnage des actions** (manger, boire, se laver). Un enfant, fille ou garçon, peint par
   le générateur. Reste à obtenir qu'il soit le même d'une vignette à l'autre.
2. **La taille du paquet « essentiel ».** Proposition : 120 vignettes, moins de 8 Mo.
3. **La liste des natures.** Proposition : chose, action, ressenti, personne, lieu, petit mot.
4. ~~**Où range-t-on la bibliothèque ?**~~ Dans le dossier `classeur/` du projet, en sous-dossiers
   (Freddy, 05/12/2026).
5. **Les conditions d'usage du générateur d'images**, filigrane compris. À lire avant de publier.
6. **L'outil en ligne.** Proposition : l'Odoo dédié à CoccOs, au-delà d'une centaine de vignettes.

## 7. Risques

**Le style ne tient pas sur trois cents images.** Un générateur change d'une image à l'autre.
Parade : la charte d'infographie, la chaîne qui uniformise, et le jugement à 100 pixels.

**Le paquet grossit avec les mots.** Parade : les paquets, et la limite de poids par image.

**Une donnée d'enfant entre dans la bibliothèque commune.** Le premier vocabulaire vient d'une
vraie vie. Parade : les deux étages, et des noms de fichiers et de tags sans rien de personnel.

**Le générateur change ses conditions ou disparaît.** Parade : les sources sont gardées, et le
format ne dépend d'aucun outil.

**Un seul dessinateur.** Parade : le format ouvert et la charte, pour qu'un autre puisse dessiner.
