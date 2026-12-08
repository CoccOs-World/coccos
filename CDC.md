---
name: cdc-coccos
description: Cahier des charges de CoccOs — le bureau d'ordinateur où l'enfant développe ses talents en agissant, libre et gratuit pour les familles.
type: cdc
version: "0.2"
statut: brouillon
diffusion: equipe
tache-odoo: "https://polytalents.fr/odoo/project.task/44"
mis-à-jour: 2026-12-03
changelog: v0.2 — Thèse validée par Freddy ; le bureau pensé comme un classeur de communication ; jeux autonomes ; direction d'un système complet (03/12/2026) · v0.1 — cadrage initial, écrit pour répondre à la REQ n° 208
---

# CoccOs — cahier des charges

> Historique de direction, livré et lots : **DevOo**, onglets Direction, Livré et Roadmap de l'app (#44).

## 1. Thèse

> « Né du projet d'un papa pour sa fille autiste, CoccOs prend le contre-pied des écrans qu'on subit : ici
> l'enfant agit. » — Freddy Maillard. Première publication libre le 08/07/2026.
>
> « Libre et gratuit pour les familles. » — Freddy, 09/10/2026.
>
> « Développons nos talents. » — Freddy, 03/12/2026 : le fil conducteur de la maison, dit « nos » parce que
> parent, enfant et logiciel y travaillent ensemble.
>
> « On doit penser le bureau comme un classeur de communication. » — Freddy, 03/12/2026.

**CoccOs est le bureau d'ordinateur où l'enfant développe ses talents en agissant : il y acquiert des
compétences — le geste, les lettres, les mots, la parole — sans jamais être puni, sur la machine de sa
famille et sous la main de ses parents.**

*Thèse validée par Freddy le 03/12/2026.* Trois mots de cette phrase engagent le reste. **Talents** : ce que l'enfant sait faire, jamais ce qui lui
manque. **Compétences** : c'est le mot employé ; CoccOs ne parle ni de soin ni de suivi thérapeutique tant
qu'aucun professionnel de santé n'a validé un jeu. **Sa famille** : rien de l'enfant ne va ailleurs.

## 2. Constat

**Les écrans des jeunes enfants se subissent.** Flux infini, récompenses aléatoires, suggestions : l'enfant
regarde, il ne fait rien. CoccOs lui donne un vrai ordinateur à sa hauteur, avec souris, clavier, fenêtres.

**La lecture est la clé qui ouvre les autres compétences**, et le pictogramme en est une porte : un
pictogramme est un mot associé à une image. Le classeur de communication fonctionne déjà ainsi, chaque
vignette portant son image, son mot écrit et sa voix. Lecture et pictogrammes vont ensemble.

**Deux publics.** L'enfant, jeune ou au profil atypique, qui joue. L'adulte qui règle et qui dose : le
parent d'abord, puis l'équipe éducative, dont les planches TLAb s'importent telles quelles.

**Ce qui manque au regard de la Thèse, au 03/12/2026.** Aucun jeu ne dit quelle compétence il exerce : le
registre ne porte que des étiquettes libres. La progression est gardée jeu par jeu, dans trois fichiers
sans rapport, et n'est montrée à personne. Les mots « compétence », « lecture » et « talent » n'apparaissent
ni sur coccos.fr ni dans le guide des parents.

## 3. Principes de design

1. **Le bureau est un classeur de communication.** Tout ce qui s'y trouve est une vignette : une image,
   son mot écrit, sa voix. La toucher ou l'écrire, c'est demander, et l'ordinateur donne.
2. **Aucun geste n'est puni.** Une erreur ne produit rien ; seule la réussite fait avancer.
3. **L'enfant agit, il ne consomme pas.** Ni flux infini, ni chrono, ni récompense aléatoire.
4. **Chaque stimulation se dose ou se coupe**, par l'adulte, derrière son code.
5. **Rien de l'enfant ne quitte la machine de la famille** sans un geste de ses parents. Aucune donnée
   d'enfant n'entre dans le projet, ses dépôts ou ses tâches.
6. **Libre et gratuit pour les familles.** Rien n'est payé par les enfants.
7. **Un jeu s'ajoute sans grossir le bureau** : c'est la raison d'être de la logithèque.
8. **On montre ce qui est acquis, jamais ce qui manque, et jamais le temps passé.** *Proposé le 03/12, à
   trancher : question 1.*

Le détail des trois premiers chantiers est dans `DOCS/specs/` : `spec-barre-du-bureau`,
`spec-ballons-mots`, `spec-competences`.

## 4. Architecture

Un seul code Godot 4.7.2 (GDScript) pour quatre cibles : Linux (paquet Debian), Windows (installeur),
Android (APK, mode kiosque) et le navigateur. Le kiosque Ubuntu est envisagé.

**La direction : un système complet.** Le bureau est l'environnement ; chaque jeu est une application
autonome, ajoutée par une logithèque intégrée (spec-logitheque, phase C). À terme, CoccOs se pose sur
un Linux sans autre interface graphique. Le moteur reste Godot ; ce qui doit rester stable est le
contrat d'un jeu, pas le moteur.

**Les applications** sont déclarées dans un registre unique (`scripts/registre_jeux.gd`) que le bureau lit
pour se construire. Sept jeux, le classeur et la télé y sont inscrits au 03/12/2026.

**Les données** vivent toutes sur l'appareil : réglages (`config.cfg`), classeur, langues et voix, vidéos,
progression de chaque jeu. Les réglages sont sous le code de l'adulte.

**L'Espace famille** fait voyager réglages, classeur et voix entre les appareils d'une famille, par un code
famille dont le serveur ne voit que l'empreinte. N'importe quel serveur WebDAV convient ; aucun n'est
obligatoire.

**Hors de ce cahier des charges** : les modules Odoo `coccos_competences` et `coccos_cotation` (tâche #92)
préfigurent schOol, app distincte de la gamme Oo.

## 5. Cœur du produit

Un bureau à hauteur d'enfant : icônes, fenêtres, barre des tâches. Des jeux calmes et parlants pour la
souris et le clavier, dont la difficulté suit le succès. Un classeur de communication. Une télé à liste
fermée. Des logiciels libres invités sur le bureau. Des réglages d'adulte qui dosent tout.

**Ce que CoccOs ne fait pas.** Il ne soigne pas. Il n'évalue pas un enfant : c'est le métier de schOol. Il
ne collecte rien, n'affiche aucune publicité, ne demande aucun compte. Il ne vend rien à un enfant.

## 6. Arbitrages

**La décision irréversible.** CoccOs est libre (GPL v3) et gratuit pour les familles (Freddy, 09/10/2026).
Ce choix précède les autres et les contraint.

**Tranché.**

- schOol est une app distincte, au modèle de diffusion différent (Freddy, 09/10/2026).
- Une seule clé de signature Android, celle de Polytalents, partagée entre Freddy et Fabrice (05/11/2026).
- Le bureau et les jeux resteront toujours libres et gratuits pour tous. Ce que la société proposera,
  c'est le suivi des compétences par les professionnels (Freddy, 03/12/2026).
- Les pictogrammes seront redessinés par nous ; ceux d'ARASAAC sortiront du projet (Freddy, 03/12/2026).
- Chaque jeu est une application autonome ; le bureau et son environnement ont leur propre suivi
  (Freddy, 03/12/2026).
- L'enfant a un profil sur l'appareil, pour que ses parents suivent ses progrès (Freddy, 03/12/2026).
- Le fil conducteur est « Développons vos talents » ; on dit « acquérir des compétences » ; ni soin ni
  thérapie sans validation d'un professionnel de santé (Freddy, 03/12/2026).

**Questions ouvertes.**

1. **Un système d'expérience.** Proposition : le principe 8, et quatre règles. L'expérience mesure une
   compétence acquise, jamais une durée ni une assiduité. Elle ne baisse jamais. Elle se coupe comme toute
   stimulation. Les parents la voient avant l'enfant.
2. **Quel référentiel de compétences ?** Proposition : un référentiel propre à CoccOs, court et ouvert. Le
   curriculum UEMA reste à schOol : il est l'œuvre de son éditeur.
3. **La progression voyage-t-elle par l'Espace famille ?** Proposition : oui, dans la même archive, puisque
   elle reste dans la famille ; jamais vers un serveur que la famille n'a pas choisi.
4. **Un suivi par l'interaction de l'enfant.** Proposition : rien avant d'avoir écrit ce qui est relevé,
   où, et comment les parents l'effacent.
5. **Qui édite CoccOs ?** Le site dit à la fois « projet personnel, sans activité commerciale » et
   « © Polytalents SAS ». Proposition : une seule phrase, la même partout.
6. **CoccOs garde-t-il sa propre distribution** ou rejoint-il celle de Polytalents ? Rien pour l'instant.

## 7. Risques

**L'expérience devient une boucle d'engagement.** Points au temps passé, séries quotidiennes, butin : tout
ce que la page d'accueil promet de ne pas faire. Parade : le principe 8, écrit avant la première ligne.

**Une donnée d'enfant entre dans le projet.** Le suivi et l'expérience décrivent un enfant. Parade : le
principe 5, et un relevé qui ne sort pas de l'appareil.

**Les pictogrammes ARASAAC interdisent l'usage commercial** (CC BY-NC-SA). Parade décidée le 03/12 :
nous redessinons les nôtres. Le risque tient jusqu'à ce que les planches livrées soient refaites.

**Une promesse de santé non tenue.** Parade : le vocabulaire de la Thèse, et aucun mot de soin sans
validation.

**Un seul développeur actif à la fois.** Parade : la chaîne de publication est dans le dépôt, et deux
personnes peuvent publier.
