## Index de la barre du bureau (spec : DOCS/specs/spec-barre-du-bureau.md) —
## ce que l'enfant peut DEMANDER en l'écrivant. Tout y est une vignette : une
## image, son mot écrit, sa voix. Trois familles pour commencer :
##   "appli"  une application du bureau (ou un dossier de jeux)
##   "mot"    une vignette du classeur de communication
##   "video"  une vidéo de Ma télé
## Une vignette répond à PLUSIEURS mots (ses « clés ») : les mots de son nom,
## ses étiquettes, et les mots de plus donnés par la langue (clé de texte
## « barre_mots_<id> », séparés par des virgules) — Les lettres arrive ainsi
## par « lettre », « lettres », « jeu », « jeux », « clavier ».
##
## La recherche est tolérante sans jamais corriger : majuscules, accents et
## pluriel ne comptent pas ; rien d'autre n'est deviné.
extends RefCounted

## Deux rangées de vignettes au plus dans la barre (elle passe à la ligne toute seule).
const MAX_PROPOSITIONS := 12
const ARTICLES := ["le", "la", "les", "un", "une", "des", "du", "de", "mon", "ma", "mes", "l", "d"]
const ACCENTS := {"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a",
	"ä": "a", "î": "i", "ï": "i", "ô": "o", "ö": "o", "ù": "u", "û": "u",
	"ü": "u", "ç": "c", "œ": "oe", "æ": "ae", "’": "'"}
const ORDRE_TYPES := {"appli": 0, "mot": 1, "video": 2}


## Minuscules, accents aplanis, espaces resserrés : la forme comparée.
static func normaliser(texte: String) -> String:
	var bas := texte.to_lower().strip_edges()
	for accent in ACCENTS:
		bas = bas.replace(accent, ACCENTS[accent])
	while bas.contains("  "):
		bas = bas.replace("  ", " ")
	return bas


## Le mot sans sa marque de pluriel (jeux → jeu, lettres → lettre). Les mots
## courts sont laissés tels quels (« les », « bus »).
static func singulier(mot: String) -> String:
	if mot.length() > 3 and (mot.ends_with("s") or mot.ends_with("x")):
		return mot.substr(0, mot.length() - 1)
	return mot


## Les clés d'un nom : le nom entier, et chacun de ses mots hors articles.
static func cles_du_nom(nom: String) -> Array:
	var entier := normaliser(nom)
	var cles := []
	if entier != "":
		cles.append(entier)
	for mot in entier.replace("'", " ").replace("-", " ").split(" ", false):
		if not (mot in ARTICLES) and not cles.has(mot):
			cles.append(mot)
	return cles


## Fabrique une vignette de l'index. `cles_de_plus` : étiquettes et mots de la langue.
## Les clés du NOM sont gardées à part : écrire le nom d'une chose la fait
## passer devant celles qui ne répondent que par une étiquette.
static func vignette(type: String, id: String, nom: String, cles_de_plus: Array = [],
		donnees: Dictionary = {}) -> Dictionary:
	var cles_nom := cles_du_nom(nom)
	var cles := cles_nom.duplicate()
	for cle in cles_de_plus:
		var propre := normaliser(String(cle))
		if propre != "" and not cles.has(propre):
			cles.append(propre)
	var fiche := {"type": type, "id": id, "nom": nom, "cles": cles, "cles_nom": cles_nom}
	fiche.merge(donnees)
	return fiche


static func _commence(texte_normalise: String, cles: Array) -> bool:
	var au_singulier := singulier(texte_normalise)
	for cle in cles:
		if String(cle).begins_with(texte_normalise) \
				or singulier(String(cle)).begins_with(au_singulier):
			return true
	return false


static func _egale(texte_normalise: String, cles: Array) -> bool:
	var au_singulier := singulier(texte_normalise)
	for cle in cles:
		if String(cle) == texte_normalise or singulier(String(cle)) == au_singulier:
			return true
	return false


## Ce qui est écrit commence-t-il l'une des clés de la vignette ?
static func correspond(texte_normalise: String, fiche: Dictionary) -> bool:
	return texte_normalise != "" and _commence(texte_normalise, fiche["cles"])


## Ce qui est écrit est-il EXACTEMENT l'une des clés (au pluriel près) ?
static func est_exact(texte_normalise: String, fiche: Dictionary) -> bool:
	return texte_normalise != "" and _egale(texte_normalise, fiche["cles"])


## Le rang d'une vignette pour ce qui est écrit (plus petit = plus haut) :
## 0 son nom, écrit en entier · 1 le début de son nom · 2 l'un de ses autres
## mots, en entier · 3 le début de l'un d'eux.
static func rang(texte_normalise: String, fiche: Dictionary) -> int:
	if _egale(texte_normalise, fiche["cles_nom"]):
		return 0
	if _commence(texte_normalise, fiche["cles_nom"]):
		return 1
	return 2 if _egale(texte_normalise, fiche["cles"]) else 3


## Clé de tri d'un nom affiché : sans majuscules, sans accents, sans l'article
## du début (sinon La/Le/Les regrouperaient tout).
static func cle_tri(nom: String) -> String:
	var bas := normaliser(nom)
	if bas.begins_with("l'"):
		return bas.substr(2)
	var premier := bas.get_slice(" ", 0)
	if bas.contains(" ") and premier in ARTICLES:
		return bas.substr(premier.length() + 1)
	return bas


## Les vignettes à proposer pour ce qui est écrit : d'abord celles dont c'est le
## NOM, puis celles qui y répondent par un autre mot ; à rang égal les
## applications, les mots du classeur, les vidéos — par ordre alphabétique.
static func chercher(texte: String, vignettes: Array, maximum: int = MAX_PROPOSITIONS) -> Array:
	var ecrit := normaliser(texte)
	var trouvees := vignettes.filter(func(fiche: Dictionary) -> bool:
		return correspond(ecrit, fiche))
	trouvees.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var rang_a := rang(ecrit, a)
		var rang_b := rang(ecrit, b)
		if rang_a != rang_b:
			return rang_a < rang_b
		var type_a: int = ORDRE_TYPES.get(a["type"], 9)
		var type_b: int = ORDRE_TYPES.get(b["type"], 9)
		if type_a != type_b:
			return type_a < type_b
		return cle_tri(a["nom"]) < cle_tri(b["nom"]))
	if trouvees.size() > maximum:
		trouvees.resize(maximum)
	return trouvees
