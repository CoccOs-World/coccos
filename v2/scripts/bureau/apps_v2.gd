## CoccOs V2 — les apps du bureau V2 (v2/PLAN_V2.md, marche 5).
##
## Une seule liste, faite de trois sortes d'entrées, que le bureau, le lanceur et la barre lisent :
##   « fenetre » : une app de la V2 qui s'ouvre dans une fenêtre (Pictos, l'explorateur) ;
##   « jeu »     : un jeu ou une app de la V1 (registre_jeux.gd), qui prend tout l'écran puis revient ;
##   « dossier » : une catégorie de la V1 (souris, clavier) : une fenêtre qui montre ses jeux.
## Plus les Réglages de l'adulte (une fenêtre, l'engrenage dessiné sur la tuile) : sur le bureau si
## l'adulte le veut ([v2_bureau] icone_reglages), TOUJOURS dans le lanceur (le seul accès sinon).
## Le registre de la V1 est LU, jamais modifié ; le rangement de l'enfant (un jeu glissé dans un dossier)
## passe par son API (Registre.ranger), comme sur le bureau V1 : c'est la même préférence.
## Le classeur V1 n'apparaît pas : Pictos le remplace sur ce bureau.
## (19/12/2026) Les jeux installés en paquets (logitheque_paquets.gd) sont greffés au registre : ils
## arrivent ici comme les autres ; leur tuile est un PNG du poste (user://jeux/<id>/icone.png).
extends RefCounted

const Registre := preload("res://scripts/registre_jeux.gd")
const Lang := preload("res://scripts/lang.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

const REMPLACES := []  # (09/12/2026) l'ancien classeur, que Pictos remplaçait, est retiré
const PICTOS := {"id": "pictos", "genre": "fenetre", "icone": "res://assets/icones/classeur.png",
	"couleur": Color(0.90, 0.40, 0.45), "taille": Vector2(1090, 620), "famille": "communiquer", "onglet": true}  # donnée : la couleur propre de l'app
## Les réglages de l'adulte (le code est demandé dans la fenêtre). « dessin » : un pictogramme
## (scripts/pictogramme.gd) dessiné en blanc sur la tuile, faute d'image.
const REGLAGES := {"id": "reglages", "genre": "fenetre", "famille": "reglages", "dessin": "engrenage", "taille": Vector2(720, 640),
	"couleur": Color(0.55, 0.50, 0.46)}  # donnée : la couleur propre de l'app
## Les familles du lanceur, dans cet ordre ; une famille sans app n'est pas montrée.
const FAMILLES := ["communiquer", "souris", "clavier", "regarder", "autres", "reglages"]
const FAMILLE_DE := {"tele": "regarder"}
## Des apps qui sont des collections (Pictos, la télé) : leur icône porte l'onglet des dossiers,
## mais on n'y range pas de jeu (Freddy, 07/12).
const AVEC_ONGLET := ["tele"]


## Le nom d'une app dans la langue affichée (les noms de la V1 n'existent qu'en français).
static func nom(app: Dictionary) -> String:
	var cle: String = app.get("id", "")
	if Langues.TEXTES.has(cle):
		return Langues.t(cle)
	return Langues.nom_v1(app.get("nom_cle", cle))


## Ce qu'il y a sur le bureau : Pictos, les dossiers, puis les apps et jeux posés directement.
static func du_bureau() -> Array:
	var liste := [PICTOS.duplicate()]
	for cat in Registre.categories_visibles():
		liste.append(_dossier(cat))
	for a in Registre.actives_directes():
		if not REMPLACES.has(a["id"]):
			liste.append(_jeu(a))
	if reglages_sur_bureau():
		liste.append(REGLAGES.duplicate())
	return liste


## L'icône Réglages est-elle sur le bureau ? (réglage adulte, fenêtre « Bureau » ; oui par défaut)
static func reglages_sur_bureau() -> bool:
	return bool(PinConfig.lire_option("v2_bureau", "icone_reglages", true))


## Tout ce qui se lance (pour le lanceur) : Pictos, chaque jeu actif, rangé ou non, et les Réglages.
static func lancables() -> Array:
	var liste := [PICTOS.duplicate()]
	for a in Registre.applis():
		if REMPLACES.has(a["id"]) or not Registre.existe_ici(a) or not Registre.est_active(a["id"]):
			continue
		liste.append(_jeu(a))
	liste.append(REGLAGES.duplicate())  # toujours : retirée du bureau, elle reste ici
	return liste


## Les jeux d'un dossier (le contenu de sa fenêtre).
static func du_dossier(categorie: String) -> Array:
	return Registre.jeux_de(categorie).map(func(a: Dictionary) -> Dictionary: return _jeu(a))


## Une entrée par son id ("dossier_souris" pour un dossier).
static func par_id(id: String) -> Dictionary:
	if id == PICTOS["id"]:
		return PICTOS.duplicate()
	if id == REGLAGES["id"]:
		return REGLAGES.duplicate()
	if id.begins_with("dossier_"):
		var cat := id.trim_prefix("dossier_")
		if Registre.CATEGORIES.has(cat):
			var c: Dictionary = Registre.CATEGORIES[cat].duplicate()
			c["id"] = cat
			return _dossier(c)
		return {}
	var a := Registre.appli(id)
	return {} if a.is_empty() else _jeu(a)


static func _jeu(a: Dictionary) -> Dictionary:
	var picto: String = a.get("picto", a["id"])
	var famille: String = FAMILLE_DE.get(a["id"], a["categorie"] if a["categorie"] != "" else "autres")
	return {"id": a["id"], "genre": "jeu", "nom_cle": a["nom_cle"], "couleur": a["couleur"],
		"icone": a.get("icone", "res://assets/icones/%s.png" % picto), "picto": picto, "scene": a["scene"],
		"categorie": Registre.categorie_de(a), "famille": famille, "onglet": AVEC_ONGLET.has(a["id"])}


static func _dossier(cat: Dictionary) -> Dictionary:
	return {"id": "dossier_" + cat["id"], "genre": "dossier", "categorie": cat["id"], "nom_cle": cat["nom_cle"],
		"couleur": cat["couleur"], "icone": "res://assets/icones/dossiers/%s.png" % cat["id"],
		"taille": Vector2(760, 460), "famille": cat["id"]}


## L'image d'une tuile : une ressource du projet (res://), ou un PNG du poste (user://, la tuile d'un
## jeu en paquet), lu une fois puis gardé. null si elle manque.
static var _images_poste := {}


static func texture(chemin: String) -> Texture2D:
	if chemin == "":
		return null
	if not chemin.begins_with("user://"):
		return load(chemin) if ResourceLoader.exists(chemin) else null
	if not _images_poste.has(chemin):
		var image := Image.load_from_file(chemin) if FileAccess.file_exists(chemin) else null
		_images_poste[chemin] = ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null
	return _images_poste[chemin]


## Oublie les images du poste (un jeu mis à jour ou désinstallé).
static func oublier_images() -> void:
	_images_poste.clear()
