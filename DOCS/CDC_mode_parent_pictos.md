# CoccOs V2 — Mode parent, et pictos venus de la pictOthèque

*Cahier des charges — 09/12/2026. Décisions de Freddy dans la session du jour ; choix de Claude là où
Freddy a laissé la main (marqués « choix »).*

## Thèse

L'adulte administre CoccOs **sur les écrans de l'enfant**, avec des boutons en plus : pas de second
logiciel caché dans les réglages. Et les pictos ne sont plus figés dans l'installation : CoccOs
embarque un paquet de départ, la **pictOthèque** (coccos.org) est le magasin commun, libre, gratuit et
sans compte, où chaque poste va chercher ce qu'il veut.

## Constat

- Les réglages de l'ancien classeur ont disparu (09/12) : il n'y a plus d'endroit pour créer une fiche.
- Ranger, réinitialiser, verrouiller : ces gestes existent par morceaux dans les réglages, loin de
  l'endroit où l'adulte voit le problème.
- Toutes les vignettes sont embarquées ; en ajouter une demande une nouvelle version de CoccOs.

## Principes (décisions de Freddy)

1. **On entre par les réglages, section « Sécurité »** : « Passer en mode parent » et « Changer le
   code PIN ». Les réglages demandent déjà le code : pas de second code.
2. **La pictOthèque est sans compte.** Lire, télécharger : libre et anonyme. Les fiches sont libres,
   gratuites et accessibles à tous. (Les comptes de contributeurs, pour proposer des thèmes et des
   fiches validés par la communauté ou un administrateur, sont un autre chantier.)
3. **Un poste ne supprime jamais une picto de la bibliothèque commune.** Il la **retire du jeu**
   (masquée) ; on peut la faire revenir, ou la retélécharger.
4. **On télécharge par mot, par dossier (collection) ou par mot-clé** d'un coup.
5. **Les fiches créées par une famille n'appartiennent qu'à l'espace famille.** Elles voyagent avec
   le code famille. Elles ne partent pas vers la pictOthèque avant le site participatif.
6. **CoccOs marche sans réseau.** Le paquet de départ suffit pour jouer ; le serveur sert à en avoir plus.
7. **Aucune donnée d'enfant ne sort.** Le poste lit la pictOthèque ; il n'y écrit rien et n'envoie rien
   d'autre que la demande d'un fichier.

## Architecture

### Trois sources de pictos, une seule bibliothèque

| Source | Où | Rempli par | Retirer |
|---|---|---|---|
| **Embarquée** (paquet de départ) | `res://classeur/bibliotheque/` | l'installation | masquer |
| **Téléchargée** | `user://pictotheque/` | « Obtenir des pictos » (mode parent) | masquer, ou retirer du poste |
| **Famille** | `user://famille/fiches/` | « Créer une fiche » (mode parent) | supprimer pour de bon (confirmation) |

Les trois dossiers ont **la même forme** : `vignettes.csv`, `images/<id>.webp`, `arbre.csv`,
`langues/mots.csv`, `langues/categories.csv`, `langues/motscles.csv`. `Bibliotheque`, `Langues` et la
source de l'explorateur lisent les trois, dans cet ordre ; un même id n'est pris qu'une fois (le
premier gagne : une picto embarquée n'est pas remplacée par un téléchargement).

**Les masquées** : `user://famille/masquees.txt`, un id par ligne. Elles sortent de tout ce que
voit l'enfant (Pictos, jeux, barre de texte) ; l'adulte les retrouve dans « Pictos retirées ».
Le fichier est dans l'espace famille : la sélection voyage avec le code famille.

**Les fiches de la famille** vont dans le dossier **« Nos pictos »** (tag `famille`, à la racine), et
dans un autre dossier si l'adulte le choisit. Leur id commence par `famille-` (jamais de collision
avec la pictOthèque).

### La porte de la pictOthèque (coccos.org, module `pictotheque`)

- `GET /pictotheque/catalogue.json` — public, sans compte, mis en cache court : les vignettes
  validées `{id, mot:{fr,en,es}, tags, nature, paquet, auteur, licence, maj}`, les dossiers (comme
  `arbre.csv`) et les mots-clés `{fr,en,es}`.
- `GET /pictotheque/image/<id>/512.webp` — existe déjà.

CoccOs ne garde du catalogue que ce qu'il télécharge : il écrit, dans `user://pictotheque/`, les
lignes des vignettes choisies, leurs images, et l'arbre et les mots du catalogue entier (pour nommer
les dossiers dans les trois langues).

### Le mode parent

- Un seul état central (`v2/scripts/mode_parent.gd`) : ouvert ou non, depuis quand. Chaque écran
  l'écoute et montre ou cache ses boutons.
- **Bandeau** coloré en haut du bureau : « Mode parent » et **Terminer**.
- **Il se referme tout seul** après **10 minutes sans geste** (choix) et à chaque démarrage (il n'est
  jamais enregistré).

## Cœur du produit — ce que le mode parent ajoute

| Où | Boutons en plus |
|---|---|
| **Réglages › Sécurité** | Passer en mode parent · Changer le code PIN |
| **Pictos** | **Choisir** (cases à cocher sur les fiches) puis **Retirer du jeu** · **Créer une fiche** · **Obtenir des pictos** · **Pictos retirées** (les faire revenir) |
| **Fiche ouverte** | *(pas encore : Retirer du jeu · fiche famille : Supprimer — aujourd'hui depuis « Choisir » dans Pictos)* |
| **Dossiers du bureau** (Clavier, Souris…) | **Réinitialiser le dossier** · **Verrouiller / Déverrouiller** les icônes |

**Créer une fiche** (revu le 09/12 au soir, sur le modèle de la pictOthèque — Freddy : « titre,
catégorie, mots-clés, nature, le reste je m'en fiche ») : une image (fichier de l'appareil), le
**titre** (le mot tel que la famille le dit ; il vaut dans les trois langues), la **catégorie** (un
dossier de Pictos, celui qui est ouvert par défaut, ou « Nos pictos seulement »), des **mots-clés**
(séparés par des virgules, ils font trouver la fiche), la **nature**. CoccOs prépare l'image (carré,
512 px) et l'écrit dans l'espace famille.

**Obtenir des pictos** · **Pictos retirées** (les faire revenir) |
| **Fiche ouverte** | *(pas encore : Retirer du jeu · fiche famille : Supprimer — aujourd'hui depuis « Choisir » dans Pictos)* |
| **Dossiers du bureau** (Clavier, Souris…) | **Réinitialiser le dossier** · **Verrouiller / Déverrouiller** les icônes |

**Créer une fiche** : une image (fichier de l'appareil), le mot en français (anglais et espagnol si
l'adulte les connaît), la nature (chose, action, ressenti…), le dossier. CoccOs prépare l'image
(carré, 512 px) et l'écrit dans l'espace famille.

**Obtenir des pictos** : CoccOs lit le catalogue, montre les dossiers et les mots-clés avec le nombre
de pictos qu'il n'a pas encore ; un appui télécharge tout le dossier ou tout le mot-clé.

## Retours de Freddy après le premier essai (09/12 au soir)

- **Une fiche est un document** : elle s'ouvre dans **sa propre fenêtre** du bureau (« fiche:<id> »,
  titrée du mot), depuis la barre de texte, une carte de Pictos ou une fiche créée — plus jamais par
  Pictos. Une fenêtre par fiche ; précédente / suivante feuillettent le dossier d'où l'on vient, dans
  la même fenêtre. « Ses dossiers » ouvre Pictos.
- **La barre de texte** (reprise de la V1) est **intégrée à la barre des tâches** : un champ discret
  « ⌨ Écrire… » après ⠿ ; une bulle s'ouvre côté bureau dès une lettre (le texte, 🔊, ✕, les
  vignettes). La bande en haut du bureau « faisait un bloc trop massif ». Son réglage oui / non reste.
- **Deux tailles d'interface**, réglage seulement (Réglages › Bureau › L'écran) : **Grande** (défaut,
  l'enfant) et **Compacte** (×0,8 : plus de place). Le mode parent ne change pas la taille de lui-même.

## Arbitrages

- **Le paquet de départ** (choix, à revoir avec la communauté) : il reste, pour cette version, tout ce
  que la bibliothèque embarque aujourd'hui (118 vignettes, 3,4 Mo : c'est déjà léger). La colonne
  `paquet` de `vignettes.csv` dit à quel paquet appartient chaque picto ; c'est elle qui permettra de
  réduire le départ aux essentiels, sans rien changer au code.
- **Masquer plutôt que retirer** une picto téléchargée : retirer du poste libère de la place, mais
  masquer suffit à la sortir du jeu. Les deux existent ; « Retirer du jeu » masque.
- **Pas de compte** : aucune notion d'utilisateur côté pictOthèque pour CoccOs.

## Risques

- **Mode parent oublié ouvert** → fermeture automatique, bandeau visible, rien d'enregistré.
- **Réseau absent ou lent** → le message le dit, rien n'est cassé ; ce qui est déjà téléchargé reste.
- **Image d'une fiche famille trop lourde** → recadrée et réduite à 512 px à l'enregistrement.
- **Catalogue modifié pendant un téléchargement** → chaque image est écrite à part ; un échec n'efface
  pas les autres ; on peut relancer.
