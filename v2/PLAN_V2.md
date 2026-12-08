# CoccOs V2 — plan de marche (07/12/2026)

Plan écrit sur Fable après discussion avec Freddy, à exécuter sur Opus. Il se lit seul.

## Le but

1. Remplacer le classeur de communication par un **explorateur de la pictOthèque** : une fenêtre du bureau,
   sur le modèle d'un explorateur de fichiers (flèches, chemin, recherche, dossiers, fiches ouvrables).
2. **Rafraîchir le bureau** en profitant de l'expérience de DesktOop : fenêtres, thème par rôles, relief, barre,
   lanceur.

## Les règles qui ne se discutent pas

- **La V1 ne casse pas.** Tout le code neuf vit dans `v2/`. On ne modifie aucun fichier de `scripts/`, `scenes/`,
  `jeux_integres/`. La V2 **lit** le code V1 qu'elle réutilise (`scripts/voix.gd`, `scripts/commun/bibliotheque.gd`,
  `scripts/registre_jeux.gd`, `scripts/pin_config.gd`, `scripts/lang.gd`) sans le changer. S'il manque quelque chose
  à un fichier V1, on l'écrit côté `v2/` (enveloppe, copie adaptée) et on le signale à Freddy.
- **La scène principale reste celle de la V1** (`project.godot` inchangé). La V2 se lance par
  `--scene res://v2/scenes/bureau_v2.tscn` (voir « Lancer » plus bas).
- **Rien n'est commité** dans ce dépôt tant que Freddy ne le dit pas. Branche `bureau-classeur`.
- **Aucune donnée d'enfant**, nulle part.
- **Le mot n'est jamais dans l'image** : c'est le logiciel qui l'écrit, dans la langue choisie (fr, en, es).
- **Chaque marche a sa preuve** (`outils/preuve_v2_<marche>.gd`, sur le modèle de `outils/preuve_bureau_v2.gd`) et
  se termine par une capture envoyée à Freddy. Une surface se juge à l'œil : regarder chaque écran dans les trois
  langues avant de dire « fait ». Dire ce qui n'a pas été vérifié.
- **Rien d'important au survol** (le doigt n'en a pas) ; cibles grandes ; clic simple partout.
- **Chaque stimulation se dose ou se coupe** par l'adulte (ombres, soulèvements, transitions).

## Les sources à lire avant de coder

| Quoi | Où |
|---|---|
| Le cœur du bureau DesktOop (fenêtres, thème, relief, pièges) | `boite_aux_lettres/RES_2026-12-07_coeur-du-bureau-desktoop-pour-coccos.md` |
| L'explorateur selon ClOod (contrat source / surface, règles) | `boite_aux_lettres/RES_2026-12-07_explorateur-ce-que-clood-a-appris.md` |
| Le premier jet V2 (palette, carte, langues, fiche) | `v2/scripts/style_v2.gd`, `carte_v2.gd`, `langues_v2.gd`, `bureau_v2.gd` |
| La fenêtre V1 (à ne pas modifier, à dépasser) | `scripts/fenetre.gd` |
| La bibliothèque de vignettes | `scripts/commun/bibliotheque.gd`, `classeur/bibliotheque/` |
| Le cahier des charges | `CDC.md`, `DOCS/CDC_classeur.md` |
| La structure Odoo à refléter | `/home/seedfrid/Documents/DEV/pictOtheque/pictotheque/models/pictotheque_categorie.py` |

## Ce qui est décidé

- Explorateur = **une fenêtre**, pas un plein écran, pas un jeu. Icône « Pictos » sur le bureau.
- **Clic simple** pour ouvrir un dossier ou une fiche. Appui sur une fiche : elle s'ouvre en grand (image, mot,
  voix, autres langues, ses dossiers) — l'aperçu de fiche du premier jet est validé.
- **Trois flèches, trois sens** : ← et → suivent l'historique, ↑ la hiérarchie. ↑ est grisée à la racine.
- **Chemin en boutons**, racine « Pictos » toujours en premier. Pas de chemin à taper.
- **Recherche en deux temps** dans un seul champ : taper filtre le dossier ouvert dès la première lettre ; Entrée
  cherche dans tout l'arbre ; Échap ou une croix efface. Si le filtre ne garde rien, le dire et proposer Entrée.
- **Un résultat de recherche ouvre la fiche directement** (choix pris pour l'enfant ; chez ClOod il ouvre le dossier).
- **Dossiers d'abord, puis fiches.** Tri naturel par nom **dans la langue affichée**, sans casse ni accents ; l'ordre
  d'Odoo (`sequence`) passe avant le nom pour les dossiers.
- **Une seule fonction de comparaison** pour le tri et la recherche (`LanguesV2.plat`), qui cherche dans la langue
  affichée et dans les deux autres.
- **Un dossier vide le dit.** Une donnée manquante s'écrit dans le journal, on ne dessine pas un vide.
- Chaque dossier a **sa propre image** (pas une icône générique). En attendant qu'elle existe : sa première vignette.
- **Laissé de côté** pour l'instant : panneau de gauche (arbre, favoris), cases à cocher, barre d'outils, clic droit,
  vue liste, moitié gauche / droite, composeur de phrases (le premier jet le garde au chaud).
- Le classeur V1 reste en place jusqu'à la validation de Freddy.

## Les marches

### Marche 0 — Les données (courte)

Côté pictOthèque (dépôt `/home/seedfrid/Documents/DEV/pictOtheque`, branche 20.0, commits permis, déploiement par
`./deployer.sh --cible coccos --installer --oui`) :
- ajouter à `pictotheque.categorie` une **vignette de couverture** (`couverture_id`, Many2one vers
  `pictotheque.vignette`) : l'image propre du dossier. Vue, traduction fr/es, test, version du module.

Côté CoccOs :
- `classeur/bibliotheque/categories.csv` gagne deux colonnes : `parent` (tag du dossier parent, vide = racine) et
  `image` (id de la vignette de couverture, vide = première vignette). Vérifier que `bibliotheque.gd` (V1) ignore
  les colonnes en trop : lancer `outils/preuve_bibliotheque.gd`. Sinon, mettre ces colonnes dans un fichier à part
  `classeur/bibliotheque/arbre.csv` lu par la V2 seule.
- Un petit outil `outils/bibliotheque/exporter_arbre.py` (ou un script odoo shell documenté) qui régénère ces
  colonnes depuis coccos.org, pour que « ce qui est rangé dans Odoo se retrouve à l'identique ».

Preuve : l'arbre lu par la V2 a les mêmes dossiers, parents et ordre que coccos.org.

### Marche 1 — La couche de fenêtres V2 (le minimum)

Fichiers : `v2/scripts/fenetres/couche_fenetres.gd`, `v2/scripts/fenetres/fenetre_v2.gd`.

- **Une seule couche** tient toutes les fenêtres : état `{id, x, y, l, h, z, agrandie, avant}`, et une fonction
  `scene()` qui mesure la zone de bureau (écran moins la barre). Tout se calcule contre la scène.
- **Une fenêtre par app** : rouvrir une app ouverte la remet devant et la recale sur sa cible.
- **Mettre devant** : tout appui dans la fenêtre. **La fenêtre active se reconnaît** (bordure d'accent, barre teintée).
- **Agrandir avec retour** (la géométrie d'avant est gardée). **Fermer.** Pas encore de réduire.
- **Déplacer** par la barre si le réglage adulte le permet ; la fenêtre reste entière dans la scène (règle V1,
  stricte, gardée pour l'enfant). Traiter le doigt levé hors de la barre et le geste annulé.
- **Redimensionner** par une poignée au coin, plancher et plafond ; sur Android, poignée plus grande.
- **Géométrie retenue par identifiant**, fusionnée (jamais le tableau réécrit), dans la config (section `v2`), et
  **ajustée à chaque lecture** : « une préférence, pas un ordre ». Un changement de taille d'écran n'enregistre rien.
- L'app **livre un contenu** ; barre, boutons, place et taille sont à la couche. Tailles de la V1 : barre 60,
  croix 44, × 1,15 sur Android.
- Sous une largeur de téléphone : la fenêtre devient une carte plein écran.

Preuve : ouvrir deux fenêtres, empilement, active visible, agrandir puis retour à l'identique, géométrie retenue
puis relue dans un écran plus petit, une fenêtre par app.

### Marche 2 — L'explorateur Pictos

Fichiers : `v2/scripts/explorateur/source_pictos.gd` (la source), `navigation.gd` (historique, parent, chemin —
dans le socle, pas dans l'écran), `explorateur.gd` (l'écran), `fiche_v2.gd` (la fiche, extraite de `bureau_v2.gd`).

- **La source** répond à : lister un dossier (sous-dossiers + fiches), parent d'un dossier, chemin, chercher
  (dans un dossier / dans tout l'arbre), image d'un dossier. **L'écran ne lit jamais les CSV lui-même.**
- **L'écran** : barre (← → ↑, chemin en boutons, champ de recherche, FR | EN | ES), puis la grille de cartes
  (`carte_v2.gd` réutilisée ; bordure de la couleur de nature pour une fiche, jaune dossier pour un dossier), puis
  l'état vide.
- **La fiche** s'ouvre dans la fenêtre, par-dessus la grille, avec un retour ; elle dit le mot à l'ouverture
  (réglable), montre les deux autres langues, ses dossiers (cliquables : ils naviguent), précédent / suivant dans
  le dossier.
- **Changer de langue à la volée** : les mots, le chemin, le tri et la recherche suivent ; les images et leur place
  dans un dossier trié par `sequence` ne bougent pas.
- **L'explorateur accepte une cible** : `ouvrir_sur(tag)` et `ouvrir_fiche(id)` — la barre de texte du bureau et
  les autres apps pourront l'appeler.
- **Il dit au bureau ce qu'il montre** (dossier ouvert) pour y revenir après un jeu ou un redémarrage.

Preuve : racine = dossiers d'Odoo dans l'ordre ; ouvrir, ← → ↑ avec leurs trois sens après un saut par le chemin
et par une recherche ; filtre dès la première lettre ; Entrée cherche partout ; « elephant » trouve « éléphant » ;
« gato » trouve le chat en français ; dossier vide ; fiche dans les trois langues.

**À la fin de cette marche, montrer à Freddy et attendre sa validation** avant de toucher au reste.

### Marche 3 — Le thème par rôles

> **Faite le 07/12** (à valider par Freddy). 21 rôles (les 13 de DesktOop et 8 propres à CoccOs) dans
> `v2/scripts/style_v2.gd`, deux thèmes (clair, soir). Le thème se choisit dans une fenêtre « Réglages »
> ouverte par l'engrenage, derrière le code PIN de la V1. Le choix est appliqué sur-le-champ : le bureau se
> reconstruit et rouvre ses fenêtres telles quelles. Preuve : `outils/preuve_v2_theme.gd` (27 vérifications).
> Captures : `DOCS/maquettes/v2_theme_*.png`.

- `v2/scripts/style_v2.gd` devient une **table de rôles** (les treize de DesktOop §5.1 : chrome, chrome-hi,
  surface, surface-2, line, line-soft, ink, ink-2, ink-3, accent, accent-ink, ok, warn) avec **les valeurs de
  CoccOs** (papier crème, brun, rouge coccinelle, jaune dossier). Aucune couleur écrite ailleurs dans `v2/`.
- Un second jeu de valeurs (« soir », plus sombre) pour prouver que le mécanisme tient. Thème choisi dans les
  réglages adulte, appliqué sur-le-champ.
- **Un seul accent**, réservé à « c'est ici que ça se passe ». Le focus jaune épais de la V1 est gardé.
- L'encre des libellés d'icônes dépend **du fond d'écran**, pas du thème.

### Marche 4 — Le relief

> **Faite le 07/12** (à valider par Freddy).
> - **Ombres** : trois ombres (tuile, flottant, fenêtre) en deux couches, teintées par le thème ; le halo
>   d'accent a été resserré après l'avoir vu à l'œil.
> - **Fenêtre active** : trois signes, la bordure, le halo et un voile de barre dessiné par un shader
>   (`v2/shaders/degrade.gdshader`).
> - **Tuiles d'icônes** : dégradé à 150°, avec un reflet ; elles se soulèvent de 4 px en 0,15 s, à la vraie
>   souris seulement.
> - **Réglage adulte** « Complet / Doux / Coupé », appliqué sur-le-champ. En coupé, la bordure et le voile
>   restent.
> - **Preuve** : `outils/preuve_v2_relief.gd` (24 vérifications). **Captures** : `DOCS/maquettes/v2_relief_*.png`.
> - **Liseré des vignettes pâles** : Freddy a choisi l'option B (07/12) : ajouté **une fois, à la création**,
>   dans la chaîne d'images (`outils/bibliotheque/preparer.py`, objets pâles seulement). Les images déjà
>   faites ne sont pas retouchées : « on verra ».

- Trois ombres (tuile, flottant, fenêtre), teintées par le thème. Fenêtre active à trois signes.
- **Tuile d'icône** : carré arrondi en dégradé dans la couleur de l'app, bas franchement foncé, reflet d'un pixel.
- Soulèvement au survol **à la souris seulement** ; 0,15 s, rien qui rebondisse.
- **Un réglage adulte** : relief et mouvements « complets / doux / coupés ».
- Le liseré brun des vignettes pâles (objets seulement, pas les scènes à personnages) trouve sa place ici ou dans
  la chaîne d'images — à décider avec Freddy.

### Marche 5 — Le bureau V2

> **Faite le 07/12** (à valider par Freddy).
> - **Trois thèmes** : Jour, Nuit, CoccOs (ids internes `clair`, `sombre`, `coccos` ; un ancien « soir »
>   devient `sombre`). Ils se choisissent dans les réglages. **CoccOs** garde l'allure de la V1 : la prairie,
>   des barres de fenêtre dans la couleur de l'app avec un titre blanc, la barre des tâches bleu nuit.
> - **Icônes** (`v2/scripts/bureau/icone_v2.gd`) : Pictos, les dossiers et les apps directes, lus dans
>   `registre_jeux.gd` (le classeur est remplacé par Pictos). Elles se déplacent et leur place est retenue
>   (`[v2_bureau] places`).
>   - Un jeu lâché sur un dossier s'y range ; un jeu glissé hors de la fenêtre de son dossier ressort sur
>     le bureau.
>   - C'est la même préférence que la V1 (`Registre.ranger`).
> - **Barre des tâches** (`barre_taches_v2.gd`), de gauche à droite :
>   - le lanceur ⠿ ;
>   - un bouton par fenêtre, dans l'ordre d'ouverture, avec la règle des trois cas ;
>   - le volume, si l'adulte l'a voulu ;
>   - l'heure, le drapeau de la langue (07/12 : l'engrenage est devenu une icône) et le bouton éteindre (sous le code si la V1 le demande).
>   Chaque fenêtre a son bouton « réduire ».
> - **Lanceur** (`lanceur_v2.gd`) : « Par familles » (seules les familles présentes) ou « De A à Z ».
>   Échap ou un appui ailleurs le ferme.
> - **Jeux V1** : ils prennent l'écran puis **reviennent à la V2**, fenêtres retrouvées. Un gardien sous la
>   racine (`retour_v2.gd`) remplace le bureau V1 dès qu'un jeu y rentre. Aucun fichier V1 n'est touché.
> - **Panneau de configuration** (retours de Freddy, 07/12) : après le code, une icône par réglage, et
>   chaque réglage a sa petite fenêtre sur le modèle de la fenêtre Thème. Elles remplacent l'ancien
>   écran de réglages de la V1.
>   - Les dix fenêtres : Thème, Souris, Clavier, Bureau, Logithèque, Classeur, Télé, Espace famille,
>     Langue, Code adulte (`v2/scripts/reglages/panneau_*_v2.gd`, base commune `panneau_base_v2.gd`).
>   - Les réglages sont enregistrés aux mêmes clés que la V1 : les deux versions les partagent.
>   - Fermer le panneau ferme aussi ses fenêtres.
> - **Retours de Freddy du 07/12, faits** :
>   - Pictos a un bouton maison, et rouvert après la croix il repart de l'accueil.
>   - Une icône sortie d'un dossier n'est plus coupée par le bord de la fenêtre.
>   - Un jeu lâché sur la fenêtre ouverte d'un dossier s'y range.
> - **Seconds retours de Freddy du 07/12, faits** :
>   - La barre se pose en bas, en haut, à gauche ou à droite (fenêtre Bureau, `[v2_bureau] barre`, propre
>     à la V2). Sur un côté, les fenêtres ouvertes n'y montrent que leur icône, le nom au survol. Le
>     lanceur s'ouvre contre la barre ; icônes et fenêtres évitent la barre et suivent quand elle change de
>     côté.
>   - Pictos et Ma télé portent l'onglet des dossiers (on n'y range pas de jeu).
>   - Dans Pictos, les catégories perdent leur onglet : bord coloré et petite icône de dossier dans le
>     coin en haut à droite (`Carte.marque_dossier`, pour pouvoir la couper).
>   - Pas fait : la voix qui dit le nom au survol d'un bouton de la barre en colonne (attend la voix en
>     trois langues).
>   - **Grille invisible** : les icônes du bureau se posent dans des cases de 160 × 152 px. Lâchée, une
>     icône va dans la case la plus proche, ou la case libre la plus proche si elle est prise (personne
>     d'autre ne bouge). Pendant le glissé, le contour de la case d'arrivée est montré. On retient la
>     case (`[v2_bureau] cases`), pas le pixel ; les anciennes places (`places`) sont converties une fois.
> - **Lot A, la langue dans la barre et les réglages en icône (07/12, fait)** :
>   - L'engrenage quitte la barre. À sa place, un bouton rond montre le drapeau de la langue en cours.
>     Un appui ouvre une bulle avec les deux autres drapeaux, du côté du bureau, quelle que soit la place de
>     la barre. Le nom de chaque langue s'affiche dans sa langue au survol.
>   - Le choix est enregistré (`[v2] langue`) et relu au lancement. Le défaut est le français, et une valeur
>     inconnue donne aussi le français. `[langue] code` (V1) n'est pas touché.
>   - Au changement, le bureau se reconstruit, et tout suit : icônes, barre, lanceur ouvert (sur sa vue),
>     titres, fenêtres de réglage. Pictos garde son dossier, son historique, sa recherche en cours et sa fiche.
>   - Pictos perd ses trois drapeaux, et son champ de recherche s'élargit. `suivre_langue()` redessine Pictos ;
>     `choisir_langue(code)` le fait et prévient le bureau.
>   - L'icône **Réglages** (engrenage dessiné sur une tuile, `Apps.REGLAGES`) est sur la grille du bureau et
>     dans le lanceur, famille « Pour l'adulte ». On ne la range pas dans un dossier.
>   - Fenêtre « Bureau » : un oui/non « Icône Réglages sur le bureau » (`[v2_bureau] icone_reglages`).
>     Retirée du bureau, l'icône reste dans le lanceur.
>   - Les bulles (langue, volume) ne sont plus des `PopupPanel` : ce sont des panneaux du bureau, fermés par
>     Échap ou un appui ailleurs.
> - **Lot B, le curseur CoccOs (07/12, fait)** : le curseur de la V1 (`scripts/effets/curseur.gd`, tel quel)
>   est dans un calque au-dessus de tout, et le pointeur système est masqué. Il suit la souris et pulse au
>   clic. La fenêtre « Souris » le refait sur-le-champ (`souris_changee`), sans reconstruire le bureau.
>   - Au doigt, il se cache, et la vraie souris le ramène. Il se cache aussi quand la souris sort de la fenêtre.
>   - Pas de visée à la pointe.
>   - Un jeu lancé reçoit le pointeur système ; au retour, le curseur revient.
>   - Pas repris : la traînée, les fleurs et étoiles, les sons des clics, le zoom à la molette.
> - **Pas vérifié (lots A et B)** :
>   - sur Android (curseur caché au doigt : seulement prouvé par des événements simulés) ;
>   - la vitesse du curseur (warp) sous Wayland ;
>   - le pointeur système dans les bulles d'aide (tooltips), qui restent des fenêtres surgissantes ;
>   - en headless, `Input.mouse_mode` n'est pas retenu : la preuve lit ce que le bureau a demandé. La
>     capture en fenêtre réelle affiche le mode « masqué ».
> - **Preuves** : `outils/preuve_v2_bureau.gd` (88 vérifications, de vrais gestes de souris, la barre sur
>   les quatre côtés) et une preuve par fenêtre de réglage, `outils/preuve_v2_panneau_*.gd`, `outils/preuve_v2_langue.gd`, `outils/preuve_v2_curseur.gd`. **Captures** :
>   `DOCS/maquettes/v2_bureau_*.png`, `DOCS/maquettes/v2_reglages_*.png`, `DOCS/maquettes/v2_barre_*.png`, `DOCS/maquettes/v2_langue_*.png`, `DOCS/maquettes/v2_curseur_*.png`.
> - **Pas encore fait** :
>   - la barre de texte à vignettes de la V1 ;
>   - la visée à la pointe (la coccinelle est faite, lot B) ;
>   - l'échelle par cible (seule la hauteur de barre Android est reprise).
> - **Pas vérifié** :
>   - sur Android ;
>   - le retour réel depuis chaque jeu : seul le mécanisme est prouvé.

- Le bureau V2 (`v2/scripts/bureau_v2.gd` refondu) : fond, icônes des apps (depuis `registre_jeux.gd`), barre.
- **Réduire**, un bouton par fenêtre dans la barre, règle des trois cas (réduite → montrer ; devant → réduire ;
  derrière → ramener), ordre d'ouverture stable.
- **Lanceur par catégories** à côté de la grille alphabétique ; catégories nées des apps présentes.
- Garder ce que la V1 a en propre : icônes déplaçables et dossiers, barre de texte à vignettes, échelle par cible,
  visée à la pointe.
- Les jeux V1 s'ouvrent depuis la V2 et **reviennent à la V2**.

### Plus tard

Composeur de phrases (je, tu, veux…), panneau de gauche et favoris, export PDF, paquet « pâte à modeler »,
`picto.coccos.org` (REQ 220 chez InfraTOols).

**La voix en trois langues** (Freddy, 07/12 : « ajoute ça à la feuille de route pour plus tard ») :
- **Constat** : en français, la V2 parle déjà avec le moteur de Fabrice : les clips validés d'abord, puis Piper
  siwis à la volée (`scripts/voix.gd`, `scripts/voix_piper.gd`). En anglais et en espagnol, il n'y a pas de voix
  Piper. C'est donc espeak-ng (la voix du système) qui parle, et elle est robotique.
- **Piste retenue, à confirmer avant de coder** :
  1. Des **sons pré-générés par fiche**, comme les images avec Gemini. Le mot est produit en fr, en et es avec la
     meilleure voix gratuite disponible (IA de voix ou Piper), puis écouté et validé. Il est rangé dans pictOthèque
     sur la fiche (un champ son par langue), et exporté vers CoccOs comme les images.
  2. En **secours**, un **paquet « voix » par langue**, à installer à part (logithèque) : Piper en_GB ou en_US et
     es_ES, environ 60 Mo chacun. Il sert pour tout mot sans son enregistré, par exemple un mot tapé par l'enfant.
- **Ordre de lecture** : son de la fiche, puis clip de Fabrice, puis Piper de la langue, puis la voix du système.
- **Avant de coder** : télécharger les modèles demande l'accord de Freddy. Le champ son se crée dans pictOthèque.
  Android passe par sherpa-onnx, comme la voix française.

## Lancer et prouver

```bash
G="/home/seedfrid/Documents/Administratif/BAK Claude/CoccOs/dev/outils/Godot_v4.7.2-stable_linux.x86_64"
"$G" --path . --scene res://v2/scenes/bureau_v2.tscn                      # voir la V2
"$G" --headless --import --path .                                          # après tout ajout d'image
XDG_DATA_HOME=$(mktemp -d) "$G" --headless --path . --script res://outils/preuve_v2_<marche>.gd
XDG_DATA_HOME=$(mktemp -d) "$G" --headless --path . --script res://outils/preuve_bibliotheque.gd   # la V1 tient
```

`trait` est un mot réservé de Godot 4.7 : ne pas nommer une variable ainsi.

## Suivi

DevOo, app #280 (polytalents.fr), prise 677 ouverte ; activités 548 (Explorateur) et 549 (Parole). MAJ à la fin de
chaque marche. Les questions aux autres chantiers passent par leur boîte aux lettres
(`/home/seedfrid/Documents/DEV/Gamme Oo/<app>/boite_aux_lettres/`).
