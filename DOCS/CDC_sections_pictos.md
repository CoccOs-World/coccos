# Sections dans un dossier de pictos — cahier des charges

Décidé avec Freddy le 19/12/2026. Concerne deux dépôts : CoccOs (`DEV/Coccos`, branche `bureau-classeur`,
bureau V2) et pictOthèque (`DEV/pictOtheque`, branche `20.0`, serveur coccos.org / picto.coccos.org).

## Thèse

Un dossier comme « Le repas » se découpe en **sections** (Fruits, Plats, Ustensiles…). Une section n'est pas
un nouveau rangement à tenir : c'est **un mot-clé que les pictos portent déjà**. « Ça se range tout seul en
gardant les mêmes réglages qu'avant » (Freddy).

## Constat

- 18 pictos dans Le repas, 20 dans La toilette : à plat, on cherche.
- Les pictos portent déjà `fruits`, `ustensiles`, `actions`…
- Sur le serveur un tag de catégorie est unique : « Ustensiles » ne peut pas être une sous-catégorie à la fois
  du repas et de la toilette. Donc pas de sous-catégories : une liste de sections portée par le dossier.

## Règles

1. Un dossier porte une liste **ordonnée** de tags de section, ex. repas : `fruits, plats, gourmandises,
   ustensiles, actions`. Liste vide = dossier sans sections, rien ne change pour lui.
2. Le contenu d'une section = les pictos **du dossier** qui portent ce tag (tag de catégorie ou mot-clé).
3. Un picto n'apparaît qu'une fois : dans la **première** section de la liste qui lui correspond.
4. Les pictos du dossier sans aucune section s'affichent **en premier, sans sous-titre**.
5. Une section vide ne s'affiche pas (ni sous-titre, ni sous-dossier).
6. Titre d'une section, dans la langue affichée (fr, en, es) : le mot-clé traduit, première lettre en
   capitale (« Fruits », « Ustensiles », « Actions »). Si le tag est celui d'une catégorie, le nom de la
   catégorie (« Les habits »).
7. Un seul niveau : une section n'a pas de sections.

## Deux vues, un bouton

- **Vue sections** (par défaut) : tout le dossier sur une page, un sous-titre par section.
- **Vue dossiers** : les sections sont des sous-dossiers (couverture = premier picto de la section), suivis des
  pictos sans section. On entre dans une section, on en revient par le chemin / le bouton retour habituel.
- Un **bouton de bascule** (comme liste / icônes d'un explorateur), **accessible à l'enfant** — pas réservé au
  mode parent : « l'enfant doit pouvoir interagir seul avec son bureau au maximum » (Freddy). Le bouton
  n'apparaît que dans un dossier qui a des sections non vides.
- Le choix est retenu (bureau : réglage du poste, option `v2/vue_sections` ; site : paramètre d'URL `vue=`
  qui suit les liens de la page).

## Le contrat entre serveur et bureau

`/pictotheque/catalogue.json` : chaque entrée de `dossiers` gagne
`"sections": [{"tag": "fruits", "fr": "Fruits", "en": "Fruits", "es": "Frutas"}, …]` (liste vide possible).
Ajout pur : `version` reste 1, un bureau ancien l'ignore. Le bureau applique lui-même les règles 2 à 5 avec
les `tags` des vignettes (qui contiennent déjà tags de catégorie et mots-clés).

En local (pictos livrés avec CoccOs) : colonne `sections` ajoutée à `classeur/bibliotheque/arbre.csv`
(tags séparés par des virgules).

## Premier rangement (validé par Freddy le 19/12)

**Le repas** — `fruits, plats, gourmandises, ustensiles, actions`
- Fruits : pomme, banane, clémentine, fraise, framboise
- Plats : frites, pâte d'igname → mot-clé `plats` à ajouter aux deux
- Gourmandises : guimauve → mot-clé `gourmandises` à ajouter
- Ustensiles : verre, cuillère, fourchette, couteau, assiette, biberon, casserole
- Actions : manger, boire, faim → mot-clé `actions` à ajouter à « faim »

**La toilette** — `actions, ustensiles, produits, lieux, habits`
- Actions : se laver les mains, se brosser les dents, se coiffer, s'habiller, se moucher, faire pipi,
  faire caca, s'essuyer
- Ustensiles : brosse à dents, serviette, éponge, poubelle → mot-clé `ustensiles` à ajouter
- Produits : savon, dentifrice, papier toilette → mot-clé `produits` à ajouter
- Lieux : toilettes, bain, douche → mot-clé `lieux` à ajouter
- Habits : couche, culotte (déjà dans la catégorie `habits`)

Traductions des titres : Fruits / Fruits / Frutas · Plats / Dishes / Platos · Gourmandises / Treats / Dulces ·
Ustensiles / Utensils / Utensilios · Actions / Actions / Acciones · Produits / Products / Productos ·
Lieux / Places / Lugares.

## Hors périmètre

Pas de sections à plusieurs niveaux, pas d'édition des sections depuis le bureau (elles se règlent sur
coccos.org, sur la fiche de la catégorie), rien de changé à la V1.
