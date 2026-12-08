---
type: spec
role: Les compétences dans CoccOs — la trame du référentiel, ce qu'un jeu déclare, le journal des réussites
auteur: Freddy Maillard & Claude
créé: 2026-12-03
statut: brouillon — à relire par Freddy, rien n'est codé
prolonge: spec-logitheque.md (le manifeste d'un jeu, phase C)
---

# Spec — Les compétences dans CoccOs

## Pourquoi

Thèse du cahier des charges (validée le 03/12/2026) : l'enfant acquiert des compétences. Il faut donc
pouvoir dire quelle compétence un jeu exerce, et garder la trace de ce qui est acquis. Ce texte ne pose
que le socle dont les jeux de Noël ont besoin ; les jauges affichées et le profil viennent après.

## La trame — sept familles (langage et communication)

Écrites avec nos mots. Le curriculum UEMA sert de lecture, pas de source recopiée.

- `comprendre` — montrer l'image d'un mot entendu.
- `demander` — obtenir quelque chose par une vignette, un mot, puis une phrase.
- `nommer` — dire ou désigner ce qu'on voit.
- `repeter` — redire un son, une syllabe, un mot.
- `sons_lettres` — relier une lettre à son son, assembler une syllabe.
- `lire` — relier un mot écrit à son image.
- `ecrire` — taper une lettre voulue, copier un mot, composer un mot.

Les autres domaines (geste, nombres, logique) auront leurs familles ; elles ne sont pas écrites ici.

## Ce qu'un jeu déclare

Le manifeste d'un jeu (spec-logitheque : id, nom, description, icône, étiquettes, version, auteur)
gagne un champ :

    "competences": ["lire", "comprendre"]

Un jeu peut en déclarer plusieurs. Les étiquettes rangent le jeu sur le bureau ; les compétences
disent ce qu'il fait grandir. Ce sont deux champs distincts.

## Le journal des réussites

Un service commun, appelé par tous les jeux et par le bureau :

    Reussites.noter(id_du_jeu, competence, palier)

- **Il note une réussite, jamais une erreur ni une durée.**
- **Il ne note jamais ce que l'enfant a écrit ou dit** : seulement « un mot composé », pas le mot.
- Une ligne : le jour, le jeu, la compétence, le palier atteint dans ce jeu.
- Il vit sur l'appareil (`user://`), se lit et s'efface derrière le code de l'adulte.
- Il ne voyage pas par l'Espace famille tant que la question n'est pas tranchée.

Il n'affiche rien à Noël. Il accumule, pour que les jauges aient de quoi se remplir en janvier.

## Hors périmètre

Les jauges et leur affichage, le profil de l'enfant, la vue des parents, le suivi par des
professionnels (c'est l'affaire de schOol).
