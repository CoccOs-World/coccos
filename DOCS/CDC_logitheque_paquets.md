# Logithèque : les jeux en paquets — cahier des charges (phase C/D, premier pas)

Décidé avec Freddy le 19/12/2026. Bureau **V2** seulement (`v2/`), branche `bureau-classeur`.
Suite de `DOCS/specs/spec-logitheque.md` (sauvegarde) et de la tâche Odoo #201.

## Thèse

Un gros jeu ne voyage plus dans l'installeur : c'est **un paquet** que l'adulte installe depuis la
logithèque du bureau. « Un jeu s'ajoute sans grossir le bureau » (CDC.md, principe 7).

## Constat

- L'installeur V2 du 09/12 pèse 375 Mo (.deb) et 256 Mo (APK) ; le puzzle en fait 102 Mo.
- Le puzzle vit déjà entier dans `res://jeux_integres/puzzle/` : rien à réécrire dans le jeu.
- Vérifié le 19/12 : `ProjectSettings.load_resource_pack()` charge un `.pck` et ses scripts quand le projet
  tourne en source par `--path` avec le binaire éditeur (c'est ainsi que le .deb lance CoccOs).
- Le patron existe pour les pictos : catalogue public sur coccos.org, sans compte, lu par le bureau.

## Décisions de Freddy (19/12)

1. **Installer / désinstaller un jeu : en mode parent.** Jouer reste libre pour l'enfant.
2. **Le puzzle sort de l'installeur** et devient le premier paquet. Les 7 différences viendront ensuite
   (portage à part, code de Fabrice : hors de ce lot).
3. **Hébergement : un dossier de fichiers sur coccos.org**, `https://coccos.org/logitheque/` (règle nginx posée
   le 19/12 ; dossier `/var/www/logitheque/` sur l'hôte ssh `coccos`, propriétaire `ubuntu`, écriture par rsync/scp
   sans sudo). Pas de compte pour lire ni télécharger.

## Le paquet

- Un jeu = un `.pck` Godot dont **tous** les fichiers vivent sous `res://jeux_integres/<id>/` (rien ailleurs :
  un paquet n'écrase jamais un fichier du bureau), plus une icône PNG, plus sa fiche dans le catalogue.
- Le `.pck` contient les ressources **importées** (textures, sons, vidéos) : il se charge sans réimport, sur un
  bureau lancé en source (.deb) comme sur un bureau exporté (APK Android).

## Le catalogue — `https://coccos.org/logitheque/catalogue.json`

```json
{"version": 1, "jeux": [{
  "id": "puzzle", "version": "1.0.0", "godot": "4.7",
  "nom": {"fr": "Le jeu du puzzle", "en": "Puzzle game", "es": "El puzle"},
  "description": {"fr": "…", "en": "…", "es": "…"},
  "categorie": "souris", "etiquettes": ["souris", "logique", "images"], "couleur": "#d12121",
  "scene": "res://jeux_integres/puzzle/scenes/accueil.tscn",
  "icone": "puzzle/icone.png", "paquet": "puzzle/puzzle-1.0.0.pck",
  "taille": 107000000, "sha256": "…"
}]}
```

Chemins `icone` et `paquet` relatifs au dossier du catalogue. Ajouts futurs : champs en plus, `version` reste 1.

## Sur le poste

- Installé dans `user://jeux/<id>/` : `fiche.json` (l'entrée du catalogue), `paquet.pck`, `icone.png`.
- Au démarrage du bureau V2 : chaque jeu installé dont `godot` correspond au moteur (majeur.mineur) est chargé
  et ajouté au registre des applications ; un paquet incompatible ou abîmé est ignoré sans erreur à l'écran de
  l'enfant, et signalé dans la logithèque (mode parent).
- Un jeu installé se comporte comme un jeu intégré : icône sur le bureau dans son dossier, activable /
  désactivable, noms dans les trois langues, lancement et retour au bureau identiques.
- Le registre garde l'entrée `puzzle` ; une entrée dont la scène n'existe pas (ni en source, ni par paquet)
  **n'apparaît pas**. En développement (dépôt complet) le puzzle reste donc jouable sans paquet ; la V1 de ce
  dépôt ne change pas.
- Hors ligne : les jeux installés marchent ; seule la liste « Obtenir des jeux » dit qu'il faut le réseau.
- Export Web : pas de logithèque de paquets.

## L'écran — Réglages › Logithèque, « Obtenir des jeux »

- Visible en mode parent (hors mode parent : rien de plus qu'aujourd'hui).
- Une carte par jeu du catalogue : icône, nom, description, **poids lisible** (« 102 Mo »), état
  (à installer / installé / mise à jour disponible / incompatible avec cette version de CoccOs).
- **Installer** : téléchargement avec barre de progression et bouton Annuler ; vérification de la taille et du
  SHA-256 ; fichier écrit sous un nom temporaire puis renommé ; en cas d'échec rien n'est installé et le message
  dit pourquoi en mots simples (réseau, place, fichier abîmé). Le jeu apparaît sur le bureau sans redémarrer.
- **Désinstaller** : confirmation, fichiers supprimés, l'icône disparaît du bureau tout de suite (un `.pck` ne se
  décharge pas : le jeu est seulement retiré du registre jusqu'au prochain démarrage).
- **Mettre à jour** quand la version du catalogue est plus récente que l'installée.
- Textes en fr / en / es par `Langues` ; boutons au doigt ; style des autres panneaux V2.

## Confiance

Seuls les paquets du catalogue de coccos.org s'installent, par HTTPS, empreinte vérifiée. Pas de dépôt manuel
d'un fichier dans ce lot.

## Les outils (dans le dépôt)

- `outils/logitheque/fabriquer_paquet.sh <id>` : fabrique `<id>-<version>.pck` (les seuls fichiers de
  `jeux_integres/<id>/`, importés), copie l'icône, calcule taille et SHA-256, écrit l'entrée de catalogue.
  La fiche d'un jeu (id, version, noms, description, catégorie…) vit dans `jeux_integres/<id>/paquet.json`.
- `outils/logitheque/publier.sh <id>` : envoie paquet et icône dans `coccos:/var/www/logitheque/<id>/` et
  met à jour `catalogue.json` (les autres jeux du catalogue sont conservés).
- Les installeurs n'embarquent plus les jeux « en paquet » : `release/build_deb_v2.sh` et le préréglage
  « Android V2 » (`export_presets.cfg` local, non suivi, et `release/export_presets.cfg.exemple`) excluent
  `jeux_integres/puzzle/`.

## Preuves

Une preuve sans réseau (`outils/preuve_v2_logitheque_paquets.gd`, ajoutée à `outils/preuves_v2.sh`) : petit
paquet d'essai fabriqué sur place et catalogue d'essai local ; installation, empreinte fausse refusée, moteur
incompatible refusé, jeu présent au registre et scène instanciable, désinstallation, entrée sans scène absente
du bureau, rien de visible hors mode parent. Une vérification du vrai catalogue si le réseau répond.

## Risques

- Un `.pck` dépend de la version de Godot : champ `godot`, refus propre, et tout paquet est à refabriquer quand
  le moteur du bureau change de version mineure.
- Poids : 100 Mo sur un téléphone — le poids est affiché avant d'installer, l'annulation est possible.
- Les familles déjà installées perdent le puzzle à la mise à jour tant qu'un adulte ne l'a pas réinstallé
  (accepté par Freddy).

## Hors périmètre

Le portage des 7 différences ; Odyssée ; les paquets .deb par jeu sur l'APT ; les jeux de tiers et la charte
d'admission ; la V1.
