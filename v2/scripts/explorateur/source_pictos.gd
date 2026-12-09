## CoccOs V2 — la source de l'explorateur des pictos (v2/PLAN_V2.md, marche 2).
##
## « L'écran affiche, la source répond » (ClOod, RES du 07/12) : l'écran de l'explorateur ne
## lit jamais un fichier. Il pose ses questions ici — lister un dossier, son parent, son
## chemin, son image, chercher — et la source répond depuis la bibliothèque :
##   res://classeur/bibliotheque/arbre.csv      les dossiers de pictOthèque (exporter_arbre.py)
##   res://classeur/bibliotheque/vignettes.csv  les fiches et leurs tags (via Bibliotheque)
##
## Un dossier est désigné par son tag ; la racine (« Pictos ») par "".
## Une fiche est désignée par l'id de sa vignette.
## Une fiche est dans un dossier quand elle en porte le tag — c'est la règle de pictOthèque.
##
## Tri et recherche comparent PAREIL (DesktOop, piège n° 10) : une seule fonction,
## LanguesV2.plat (minuscules, sans accents), et le tri naturel (« 2 » avant « 10 »).
extends RefCounted

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")

const ARBRE := "res://classeur/bibliotheque/arbre.csv"
const RACINE := ""
## Les dossiers dont l'ordre des fiches ne bouge jamais, quelle que soit la langue :
## les mots essentiels gardent l'ordre des planches de l'école (on les retrouve au même endroit).
const ORDRE_FIXE := {
	"essentiels": ["je", "tu", "veux", "veux-pas", "oui", "non", "encore", "fini", "attendre", "aide",
		"assis", "pas-disponible", "apres", "tres-bien"],
}
## Recherche dans tout l'arbre : on plafonne, et on le dit.
const PLAFOND := 100

var _dossiers := {}   # tag → {tag, parent, ordre, couverture, fr, en, es}
var _enfants := {}    # tag → [tags des sous-dossiers]


## `chemin` : un autre arbre (les preuves en posent un avec des sous-dossiers).
## Sans chemin : les arbres des trois sources de la bibliothèque (paquet de départ, pictos
## téléchargés, fiches de la famille), le premier dossier d'un tag gagne (09/12/2026).
func _init(chemin := ARBRE) -> void:
	if chemin != ARBRE:
		_charger(chemin)
		return
	for racine: String in Bibliotheque.sources:
		var arbre := racine + "/arbre.csv"
		if racine == Bibliotheque.RACINE or FileAccess.file_exists(arbre):
			_charger(arbre if racine != Bibliotheque.RACINE else ARBRE)


func existe(tag: String) -> bool:
	return tag == RACINE or _dossiers.has(tag)


## Le nom d'un dossier dans la langue affichée (le français quand il manque).
func nom(tag: String) -> String:
	if tag == RACINE:
		return Langues.t("pictos")
	var d: Dictionary = _dossiers.get(tag, {})
	var traduit: String = d.get(Langues.langue, "")
	return traduit if traduit != "" else String(d.get("fr", tag))


## Le dossier du dessus ; la racine n'en a pas (elle rend elle-même).
func parent(tag: String) -> String:
	if tag == RACINE:
		return RACINE
	var p: String = _dossiers.get(tag, {}).get("parent", "")
	return p if _dossiers.has(p) else RACINE


## Du haut vers le bas : ["", "repas", "fruits"]. La racine est toujours le premier maillon.
func chemin(tag: String) -> Array:
	var maillons := []
	var ici := tag
	var garde := 0
	while ici != RACINE and garde < 32:
		maillons.push_front(ici)
		ici = parent(ici)
		garde += 1
	maillons.push_front(RACINE)
	return maillons


## Les sous-dossiers, dans l'ordre de pictOthèque (puis le nom dans la langue affichée).
func dossiers_de(tag: String) -> Array:
	var liste: Array = _enfants.get(tag, []).duplicate()
	liste.sort_custom(func(a: String, b: String) -> bool:
		var oa: int = _dossiers[a]["ordre"]
		var ob: int = _dossiers[b]["ordre"]
		if oa != ob:
			return oa < ob
		return avant(nom(a), nom(b)))
	return liste


## Les fiches d'un dossier : celles qui en portent le tag. À la racine : celles qui ne sont
## rangées dans aucun dossier (rien ne se perd faute d'être rangé — comme pictOthèque).
func fiches_de(tag: String) -> Array:
	var ids := []
	for v in Bibliotheque.vignettes():
		var tags: Array = v["tags"]
		if tag == RACINE:
			if not tags.any(func(t: String) -> bool: return _dossiers.has(t)):
				ids.append(v["id"])
		elif tags.has(tag):
			ids.append(v["id"])
	return trier_fiches(ids, tag)


func trier_fiches(ids: Array, tag := "") -> Array:
	var fixe: Array = ORDRE_FIXE.get(tag, [])
	var copie := ids.duplicate()
	copie.sort_custom(func(a: String, b: String) -> bool:
		var ia := fixe.find(a)
		var ib := fixe.find(b)
		if ia >= 0 or ib >= 0:
			if ia < 0:
				return false
			if ib < 0:
				return true
			return ia < ib
		return avant(Langues.mot(a), Langues.mot(b)))
	return copie


## L'image d'un dossier : sa couverture choisie dans pictOthèque, sinon sa première fiche
## (par le titre français, comme pictOthèque), sinon celle de ses sous-dossiers. "" : aucune.
func couverture(tag: String) -> String:
	if tag == RACINE:
		return ""
	var choisie: String = _dossiers.get(tag, {}).get("couverture", "")
	if choisie != "" and not Bibliotheque.vignette(choisie).is_empty():
		return choisie
	var ids := []
	for v in Bibliotheque.vignettes():
		if (v["tags"] as Array).has(tag):
			ids.append(v["id"])
	if not ids.is_empty():
		ids.sort_custom(func(a: String, b: String) -> bool: return avant(Langues.mot(a, "fr"), Langues.mot(b, "fr")))
		return ids[0]
	for enfant in dossiers_de(tag):
		var image := couverture(enfant)
		if image != "":
			return image
	return ""


## Les dossiers où une fiche est rangée.
func dossiers_de_la_fiche(id: String) -> Array:
	var tags: Array = Bibliotheque.vignette(id).get("tags", [])
	var liste := tags.filter(func(t: String) -> bool: return _dossiers.has(t))
	liste.sort_custom(func(a: String, b: String) -> bool: return _dossiers[a]["ordre"] < _dossiers[b]["ordre"])
	return liste


## (09/12/2026) Les mots-clés de la fiche : ses tags qui ne sont pas des dossiers (« famille », le tag
## technique des fiches de la famille, non plus).
func motscles_de_la_fiche(id: String) -> Array:
	var tags: Array = Bibliotheque.vignette(id).get("tags", [])
	return tags.filter(func(t: String) -> bool: return t != "" and not _dossiers.has(t) and t != "famille")


## Le filtre « en tapant » : dans le dossier ouvert seulement, dès la première lettre.
## Le texte se compare dans les trois langues (« gato » trouve le chat en français).
func filtrer(tag: String, texte: String) -> Dictionary:
	var q := Langues.plat(texte)
	return {
		"dossiers": dossiers_de(tag).filter(func(d: String) -> bool: return _dossier_repond(d, q)),
		"fiches": fiches_de(tag).filter(func(id: String) -> bool: return _fiche_repond(id, q)),
	}


## Entrée : tout le sous-arbre du dossier ouvert (à la racine : toute la bibliothèque).
## Les fiches dont le mot COMMENCE par le texte d'abord, puis celles qui le contiennent.
## « plafond » vrai quand on a coupé.
func chercher_partout(tag: String, texte: String) -> Dictionary:
	var q := Langues.plat(texte)
	var sous_arbre := _sous_arbre(tag)
	var dossiers := sous_arbre.filter(func(d: String) -> bool: return d != tag and _dossier_repond(d, q))
	var debut := []
	var dedans := []
	var vues := {}
	for v in Bibliotheque.vignettes():
		var id: String = v["id"]
		if vues.has(id):
			continue
		if tag != RACINE and not (v["tags"] as Array).any(func(t: String) -> bool: return sous_arbre.has(t)):
			continue
		var noms := _noms(id)
		if noms.any(func(n: String) -> bool: return n.begins_with(q)):
			debut.append(id)
			vues[id] = true
		elif noms.any(func(n: String) -> bool: return n.contains(q)):
			dedans.append(id)
			vues[id] = true
	var fiches := trier_fiches(debut) + trier_fiches(dedans)
	return {"dossiers": dossiers, "fiches": fiches.slice(0, PLAFOND), "plafond": fiches.size() > PLAFOND}


## Le tri naturel, sans majuscules ni accents.
static func avant(a: String, b: String) -> bool:
	return Langues.plat(a).naturalnocasecmp_to(Langues.plat(b)) < 0


func _noms(id: String) -> Array:
	return Langues.LANGUES.map(func(code: String) -> String: return Langues.plat(Langues.mot(id, code)))


func _fiche_repond(id: String, q: String) -> bool:
	return _noms(id).any(func(n: String) -> bool: return n.contains(q))


func _dossier_repond(tag: String, q: String) -> bool:
	var d: Dictionary = _dossiers.get(tag, {})
	for cle in ["fr", "en", "es"]:
		if Langues.plat(String(d.get(cle, ""))).contains(q):
			return true
	return false


func _sous_arbre(tag: String) -> Array:
	var tous := [tag] if tag != RACINE else []
	var a_voir: Array = _enfants.get(tag, []).duplicate()
	while not a_voir.is_empty():
		var d: String = a_voir.pop_front()
		tous.append(d)
		a_voir.append_array(_enfants.get(d, []))
	return tous


func _charger(chemin: String) -> void:
	var f := FileAccess.open(chemin, FileAccess.READ)
	if f == null:
		push_warning("Explorateur V2 : l'arbre des dossiers est illisible — " + chemin
			+ " (outils/bibliotheque/exporter_arbre.py le crée)")
		return
	var colonnes := f.get_csv_line(";")
	while not f.eof_reached():
		var valeurs := f.get_csv_line(";")
		if valeurs.size() < 2:
			continue
		var d := {}
		for i in mini(colonnes.size(), valeurs.size()):
			d[colonnes[i].strip_edges()] = valeurs[i].strip_edges()
		var tag: String = d.get("tag", "")
		if tag == "" or _dossiers.has(tag):
			continue
		d["ordre"] = String(d.get("ordre", "10")).to_int()
		_dossiers[tag] = d
	_enfants = {}  # recalculé après chaque arbre lu (plusieurs sources)
	for tag in _dossiers:
		var p: String = _dossiers[tag].get("parent", "")
		if p != "" and not _dossiers.has(p):
			push_warning("Explorateur V2 : le dossier « %s » a un parent inconnu (« %s ») : il va à la racine." % [tag, p])
			p = ""
		if not _enfants.has(p):
			_enfants[p] = []
		_enfants[p].append(tag)
