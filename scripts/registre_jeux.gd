## Registre des applications CoccOs — la carte d'identité de chaque activité
## (spec : DOCS/specs/spec-logitheque.md, phase A). Le bureau se construit en
## le lisant : les catégories naissent des jeux présents ET ACTIFS, plus de
## liste en dur. L'adulte active/désactive chaque application dans la
## logithèque (Réglages) — ouverture progressive du bureau à l'enfant.
##
## Activation : user://config.cfg, section [logitheque], clé = id (défaut vrai).
## (19/12/2026, phase C, DOCS/CDC_logitheque_paquets.md) Les jeux en paquets (.pck) : le bureau V2
## les GREFFE ici au démarrage (greffer) ; une entrée dont la scène n'existe pas (ni en source, ni
## par paquet) n'apparaît pas. Ce registre central reste la source des applications intégrées ; la
## V1 ne greffe jamais rien, et dans ce dépôt toutes ses scènes existent : elle ne change pas.
##
## "etiquettes" RANGENT l'application (dossiers, logithèque, mots de la barre du
## bureau) ; "competences" disent ce qu'elle FAIT GRANDIR chez l'enfant — les
## familles de DOCS/specs/spec-competences.md (comprendre, demander, nommer,
## repeter, sons_lettres, lire, ecrire). Une application peut en porter plusieurs.
extends RefCounted

const PinConfig := preload("res://scripts/pin_config.gd")

## Les catégories (dossiers du bureau) — visibles seulement si ≥ 1 jeu actif.
const CATEGORIES := {
	"souris": {"nom_cle": "bureau_categorie_souris", "couleur": Color(0.20, 0.60, 0.90)},
	"clavier": {"nom_cle": "bureau_categorie_clavier", "couleur": Color(0.25, 0.75, 0.50)},
}

## Les applications intégrées. "categorie" = dossier du bureau ("" = icône
## directe). "web" = false : absente de l'export navigateur (icône fantôme interdite).
const APPLIS := [
	{"id": "pointeur", "nom_cle": "bureau_jeu_decouverte", "description_cle": "logitheque_desc_pointeur",
		"couleur": Color(0.20, 0.60, 0.90), "scene": "res://scenes/souris.tscn", "categorie": "souris",
		"etiquettes": ["souris", "découverte"]},
	{"id": "ballons", "nom_cle": "bureau_jeu_ballons", "description_cle": "logitheque_desc_ballons",
		"couleur": Color(0.90, 0.30, 0.40), "scene": "res://scenes/ballons.tscn", "categorie": "souris",
		"etiquettes": ["souris", "compter"]},
	# (03-12) Les ballons-mots — jeu AUTONOME (patron du puzzle) : il vit entier dans
	# res://jeux_integres/ballons_mots/. Icône des Ballons en attendant la sienne.
	{"id": "ballons_mots", "nom_cle": "bureau_jeu_ballons_mots", "description_cle": "logitheque_desc_ballons_mots",
		"couleur": Color(0.95, 0.45, 0.25), "scene": "res://jeux_integres/ballons_mots/scenes/ballons_mots.tscn",
		"categorie": "souris", "picto": "ballons", "etiquettes": ["souris", "lecture", "mots"],
		"competences": ["comprendre", "lire"]},
	{"id": "lettres", "nom_cle": "bureau_jeu_lettres", "description_cle": "logitheque_desc_lettres",
		"couleur": Color(0.25, 0.75, 0.50), "scene": "res://scenes/lettres.tscn", "categorie": "clavier",
		"etiquettes": ["clavier", "lecture"], "competences": ["sons_lettres", "ecrire"]},
	{"id": "mots", "nom_cle": "bureau_jeu_mots", "description_cle": "logitheque_desc_mots",
		"couleur": Color(0.95, 0.55, 0.15), "scene": "res://scenes/mots.tscn", "categorie": "clavier",
		"etiquettes": ["clavier", "lecture", "vocabulaire"], "competences": ["ecrire", "lire"]},
	{"id": "chasse", "nom_cle": "bureau_jeu_chasse", "description_cle": "logitheque_desc_chasse",
		"couleur": Color(0.75, 0.35, 0.75), "scene": "res://scenes/chasse.tscn", "categorie": "clavier",
		"etiquettes": ["clavier", "souris"], "competences": ["sons_lettres"]},
	{"id": "pousse", "nom_cle": "bureau_jeu_pousse", "description_cle": "logitheque_desc_pousse",
		"couleur": Color(0.60, 0.45, 0.25), "scene": "res://scenes/pousse_pollen.tscn", "categorie": "clavier",
		"etiquettes": ["clavier", "logique"]},
	# (LOGITHÈQUE, 01-10) Le jeu des puzzles — sous-projet frère intégré : il vit entier dans
	# res://jeux_integres/puzzle/ (ses propres copies des images, sons, planches et curseurs), et sa
	# couleur est le rouge MESURÉ sur sa plaque livrée (assets/icones/puzzle.png, teinte dominante).
	# (07-10, décision de Fabrice) Il se joue presque uniquement à la souris : rangé par défaut
	# dans le dossier « souris » — l'enfant peut l'en RESSORTIR par glissé (rangement par enfant).
	{"id": "puzzle", "nom_cle": "bureau_jeu_puzzle", "description_cle": "logitheque_desc_puzzle",
		"couleur": Color(0.82, 0.13, 0.13), "scene": "res://jeux_integres/puzzle/scenes/accueil.tscn",
		"categorie": "souris", "etiquettes": ["souris", "logique", "images"]},
	{"id": "tele", "nom_cle": "bureau_app_tele", "description_cle": "logitheque_desc_tele",
		"couleur": Color(0.45, 0.40, 0.85), "scene": "res://scenes/tele.tscn", "categorie": "", "web": false,
		"etiquettes": ["vidéo"]},
]


## (19/12/2026) Les jeux installés en paquets, greffés par le bureau V2 (v2/scripts/logitheque_paquets.gd),
## et ceux désinstallés pendant la session : un .pck ne se décharge pas, le jeu quitte seulement le
## registre jusqu'au prochain démarrage.
static var _greffes: Array = []
static var _retires := {}


## Les applications présentes : celles du manifeste et les greffées, sauf celles dont la scène
## n'existe pas (un jeu en paquet pas installé) et celles retirées pendant la session. Pour un même id,
## l'entrée du manifeste prime (le puzzle garde la sienne, le paquet n'apporte que ses fichiers).
static func applis() -> Array:
	var liste := []
	var vus := {}
	for a: Dictionary in APPLIS + _greffes:
		if vus.has(a["id"]) or _retires.has(a["id"]):
			continue
		vus[a["id"]] = true
		if ResourceLoader.exists(a["scene"]):
			liste.append(a)
	return liste


## Greffe un jeu en paquet (ou le remplace : mise à jour) ; il revient s'il avait été retiré.
static func greffer(entree: Dictionary) -> void:
	_greffes = _greffes.filter(func(a: Dictionary) -> bool: return a["id"] != entree["id"])
	_greffes.append(entree)
	_retires.erase(entree["id"])


## Retire un jeu jusqu'au prochain démarrage (il vient d'être désinstallé).
static func retirer(id: String) -> void:
	_retires[id] = true


## L'application est-elle activée par l'adulte ? (activée par défaut)
static func est_active(id: String) -> bool:
	return bool(PinConfig.lire_option("logitheque", id, true))


static func activer(id: String, actif: bool) -> void:
	PinConfig.ecrire_option("logitheque", id, actif)


## Existe-t-elle sur CETTE plateforme ? (la télé n'existe pas sur le web)
static func existe_ici(appli: Dictionary) -> bool:
	if OS.has_feature("web") and not appli.get("web", true):
		return false
	return true


# --- Rangement par l'enfant (glisser un jeu DANS un dossier / l'en RESSORTIR) ---
# Le manifeste donne le dossier par défaut ; l'enfant peut le changer par glissé
# sur le bureau. Son choix vit dans user://config.cfg, section [bureau_rangement],
# clé = id, valeur = id de catégorie ("" = icône directe). Pas de choix = manifeste.

## Le dossier où se trouve VRAIMENT l'application (choix de l'enfant, sinon manifeste).
static func categorie_de(appli: Dictionary) -> String:
	var choix: Variant = PinConfig.lire_option("bureau_rangement", appli["id"], null)
	if choix is String and (choix == "" or CATEGORIES.has(choix)):
		return choix
	return appli["categorie"]


## Range l'application dans un dossier ("" = la ressortir sur le bureau).
static func ranger(id: String, categorie: String) -> void:
	PinConfig.ecrire_option("bureau_rangement", id, categorie)


## Les applications à icône directe sur le bureau (actives, de cette plateforme).
static func actives_directes() -> Array:
	return applis().filter(func(appli: Dictionary) -> bool:
		return categorie_de(appli) == "" and existe_ici(appli) and est_active(appli["id"]))


## Les jeux actifs d'une catégorie (le contenu de sa fenêtre).
static func jeux_de(categorie: String) -> Array:
	return applis().filter(func(appli: Dictionary) -> bool:
		return categorie_de(appli) == categorie and existe_ici(appli) and est_active(appli["id"]))


## Remet chaque jeu dans son dossier par défaut (le manifeste) : geste adulte
## de la logithèque — efface tous les choix de l'enfant, et seulement eux.
static func reinitialiser_rangement() -> void:
	PinConfig.effacer_section("bureau_rangement")


## (09/12/2026, mode parent) Remet UN dossier comme au départ : ses jeux d'origine y reviennent,
## ceux que l'enfant y avait glissés retournent à leur place d'origine. Les autres dossiers ne bougent pas.
static func reinitialiser_dossier(categorie: String) -> void:
	for appli in APPLIS + _greffes:
		if appli["categorie"] == categorie or categorie_de(appli) == categorie:
			PinConfig.effacer_option("bureau_rangement", appli["id"])


## (09/12/2026, mode parent) Un dossier verrouillé (ou le bureau : "bureau") : l'enfant ne peut plus
## en faire glisser les icônes ; elles se lancent toujours.
static func est_verrouille(endroit: String) -> bool:
	return bool(PinConfig.lire_option("bureau_verrou", endroit, false))


static func verrouiller(endroit: String, oui: bool) -> void:
	if oui:
		PinConfig.ecrire_option("bureau_verrou", endroit, true)
	else:
		PinConfig.effacer_option("bureau_verrou", endroit)


## Un jeu actif appartient-il à ce dossier par DÉFAUT (manifeste) ?
static func a_jeux_par_defaut(categorie: String) -> bool:
	return applis().any(func(appli: Dictionary) -> bool:
		return appli["categorie"] == categorie and existe_ici(appli) and est_active(appli["id"]))


## Les catégories du bureau : celles qui ont au moins un jeu actif, ou dont un
## jeu actif leur revient par défaut — un dossier vidé par l'enfant reste donc
## là (cible pour y reglisser un jeu). Sans aucun des deux : caché (pas de fantôme).
static func categories_visibles() -> Array:
	var liste := []
	for id in CATEGORIES:
		if not jeux_de(id).is_empty() or a_jeux_par_defaut(id):
			var categorie: Dictionary = CATEGORIES[id].duplicate()
			categorie["id"] = id
			liste.append(categorie)
	return liste


## L'application portant cet id (vide si inconnue, ou absente : scène introuvable, jeu retiré).
static func appli(id: String) -> Dictionary:
	for entree in applis():
		if entree["id"] == id:
			return entree
	return {}


# --- Étiquettes (logithèque v2) ----------------------------------------------
# Les étiquettes par défaut vivent dans le manifeste ("etiquettes" ci-dessus,
# "externes"/"téléphone" pour les autres familles) ; l'adulte peut en AJOUTER
# depuis la fiche — ses ajouts vivent dans user://config.cfg (section
# [logitheque_etiquettes], clé = id, valeur = liste) et survivent aux mises à
# jour. Il ne retire que les siennes : le manifeste reste la référence.

## Toutes les étiquettes d'une appli : défauts du manifeste + ajouts de l'adulte.
static func etiquettes_de(id: String, defauts: Array = []) -> Array:
	var liste := defauts.duplicate()
	if defauts.is_empty():
		var fiche := appli(id)
		liste = (fiche.get("etiquettes", []) as Array).duplicate()
	for ajout in etiquettes_ajoutees(id):
		if not liste.has(ajout):
			liste.append(ajout)
	return liste


## Les étiquettes ajoutées par l'adulte (les seules qu'il peut retirer).
static func etiquettes_ajoutees(id: String) -> Array:
	var brut: Variant = PinConfig.lire_option("logitheque_etiquettes", id, [])
	return brut if brut is Array else []


static func ajouter_etiquette(id: String, etiquette: String) -> void:
	etiquette = etiquette.strip_edges().to_lower()
	if etiquette == "":
		return
	var ajouts := etiquettes_ajoutees(id)
	if not ajouts.has(etiquette):
		ajouts.append(etiquette)
		PinConfig.ecrire_option("logitheque_etiquettes", id, ajouts)


static func retirer_etiquette(id: String, etiquette: String) -> void:
	var ajouts := etiquettes_ajoutees(id)
	ajouts.erase(etiquette)
	PinConfig.ecrire_option("logitheque_etiquettes", id, ajouts)
