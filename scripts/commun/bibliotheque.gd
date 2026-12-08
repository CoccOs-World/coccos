## La bibliothèque de vignettes (DOCS/CDC_classeur.md) — les images, leurs mots
## et leurs tags, pour TOUT CoccOs : le bureau, la barre de texte, les jeux.
## Un seul service la charge ; personne d'autre ne lit ses fichiers.
##
## Elle vit dans res://classeur/bibliotheque/ :
##   vignettes.csv    une ligne par vignette : id ; image ; mot ; tags ; nature ; paquet ; auteur ; licence
##   categories.csv   les tags MONTRÉS comme catégories sur le bureau : tag ; nom ; ordre
##   images/<image>.webp   le sujet seul, détouré (préparé par outils/bibliotheque/preparer.py)
##
## Trois objets, jamais confondus : l'IMAGE, le MOT, et la VIGNETTE qui les
## relie et porte les tags. Le mot n'est jamais dans l'image : c'est CoccOs qui
## l'écrit. Les tags sont des mots — écrire l'un d'eux fait venir la vignette —
## et une catégorie n'est qu'un tag que l'on a choisi de montrer.
##
## Usage :
##   for v in Bibliotheque.vignettes():   # {id, image, mot, tags, nature, paquet}
##       var image := Bibliotheque.texture(v["id"])
##   Bibliotheque.du_tag("repas")         # les vignettes qui portent ce mot
##   Bibliotheque.categories()            # [{tag, nom, ordre}]
extends RefCounted

const RACINE := "res://classeur/bibliotheque"
const NATURES := ["chose", "action", "ressenti", "personne", "lieu", "petit mot"]
## La couleur de la bordure selon la nature du mot (code couleur courant en
## communication assistée) : on voit d'un coup d'œil une chose, une action, un ressenti.
const COULEURS_NATURE := {
	"chose": Color(0.94, 0.63, 0.31), "action": Color(0.43, 0.73, 0.47),
	"ressenti": Color(0.41, 0.63, 0.88), "personne": Color(0.94, 0.80, 0.33),
	"lieu": Color(0.67, 0.55, 0.84), "petit mot": Color(0.92, 0.53, 0.65),
}
const COULEUR_SANS_NATURE := Color(0.60, 0.60, 0.62)

static var _vignettes: Array = []
static var _par_id := {}
static var _categories: Array = []
static var _textures := {}
static var _chargee := false


## Toutes les vignettes, dans l'ordre du fichier.
static func vignettes() -> Array:
	_charger()
	return _vignettes


## La vignette de cet id ({} si elle n'existe pas).
static func vignette(id: String) -> Dictionary:
	_charger()
	return _par_id.get(id, {})


## Les vignettes qui portent ce tag — dans l'ordre du fichier, qui ne bouge pas
## tout seul (une place ne change pas sans qu'on l'ait décidé).
static func du_tag(tag: String) -> Array:
	_charger()
	var cherche := tag.strip_edges().to_lower()
	return _vignettes.filter(func(v: Dictionary) -> bool:
		return (v["tags"] as Array).any(func(t: String) -> bool: return t.to_lower() == cherche))


## Les tags montrés comme catégories sur le bureau : [{tag, nom, ordre}], triés.
static func categories() -> Array:
	_charger()
	return _categories


## L'image de la vignette (null si son fichier manque).
static func texture(id: String) -> Texture2D:
	_charger()
	if _textures.has(id):
		return _textures[id]
	var fiche: Dictionary = _par_id.get(id, {})
	var image: Texture2D = null
	if not fiche.is_empty():
		image = _lire_image("%s/images/%s.webp" % [RACINE, fiche["image"]])
	_textures[id] = image
	return image


## La couleur de bordure d'une vignette, d'après la nature de son mot.
static func couleur(id: String) -> Color:
	var fiche := vignette(id)
	return COULEURS_NATURE.get(fiche.get("nature", ""), COULEUR_SANS_NATURE)


## Relit les fichiers au prochain appel (après un ajout de vignettes).
static func oublier() -> void:
	_chargee = false
	_vignettes = []
	_par_id = {}
	_categories = []
	_textures = {}


static func _charger() -> void:
	if _chargee:
		return
	_chargee = true
	for ligne in _lire_csv(RACINE + "/vignettes.csv"):
		var id := String(ligne.get("id", "")).strip_edges()
		var mot := String(ligne.get("mot", "")).strip_edges()
		if id == "" or mot == "" or _par_id.has(id):
			continue
		var image := String(ligne.get("image", "")).strip_edges()
		var fiche := {
			"id": id, "image": image if image != "" else id, "mot": mot,
			"tags": _liste(ligne.get("tags", "")),
			"nature": String(ligne.get("nature", "")).strip_edges(),
			"paquet": String(ligne.get("paquet", "")).strip_edges(),
		}
		_vignettes.append(fiche)
		_par_id[id] = fiche
	for ligne in _lire_csv(RACINE + "/categories.csv"):
		var tag := String(ligne.get("tag", "")).strip_edges()
		if tag == "":
			continue
		var nom := String(ligne.get("nom", "")).strip_edges()
		_categories.append({"tag": tag, "nom": nom if nom != "" else tag,
			"ordre": String(ligne.get("ordre", "0")).to_int()})
	_categories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ordre"] < b["ordre"])


## Un fichier CSV à point-virgule, première ligne = noms des colonnes.
static func _lire_csv(chemin: String) -> Array:
	var lignes := []
	var fichier := FileAccess.open(chemin, FileAccess.READ)
	if fichier == null:
		push_warning("Bibliothèque : fichier illisible — " + chemin)
		return lignes
	var colonnes := fichier.get_csv_line(";")
	while not fichier.eof_reached():
		var valeurs := fichier.get_csv_line(";")
		if valeurs.size() == 1 and valeurs[0].strip_edges() == "":
			continue
		var ligne := {}
		for i in mini(colonnes.size(), valeurs.size()):
			ligne[colonnes[i].strip_edges()] = valeurs[i]
		lignes.append(ligne)
	return lignes


static func _liste(texte: Variant) -> Array:
	var mots := []
	for mot in String(texte).split(",", false):
		var propre := mot.strip_edges()
		if propre != "" and not mots.has(propre):
			mots.append(propre)
	return mots


## L'image telle que Godot l'a importée, sinon le fichier lui-même (une image
## tout juste préparée, que l'éditeur n'a pas encore vue, s'affiche quand même).
static func _lire_image(chemin: String) -> Texture2D:
	if ResourceLoader.exists(chemin):
		var ressource: Resource = load(chemin)
		if ressource is Texture2D:
			return ressource
	if not FileAccess.file_exists(chemin):
		return null
	var image := Image.load_from_file(ProjectSettings.globalize_path(chemin))
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)
