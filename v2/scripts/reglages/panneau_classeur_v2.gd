## CoccOs V2 — la fenêtre de réglage « Classeur » (panneau de configuration, 07/12).
##
## Portée de l'écran V1 scripts/reglages_classeur.gd : l'adulte gère la BANQUE du classeur de
## communication (scripts/classeur/banque.gd, user://classeur/), par son API, sans rien changer :
##   CATÉGORIES  une catégorie = une plaquette 6×4 ; créer, supprimer (les vignettes restent,
##               détaguées), importer une plaquette TLAb (le SVG de l'outil de l'école) ;
##   VIGNETTES   la banque complète ; toucher une vignette ouvre sa fiche DANS la fenêtre
##               (son mot, ses catégories, sa suppression) ; « Nouvelle vignette » importe une image.
## Chaque geste est enregistré tout de suite (la banque se sauve elle-même). Le mot se saisit,
## donc il a son bouton « Enregistrer », comme en V1. Toute suppression demande une confirmation :
## un second bouton « Confirmer » apparaît à côté, jamais de popup.
## Les sélecteurs de fichiers sont ceux de la V1 (FileDialog natif).
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const Banque := preload("res://scripts/classeur/banque.gd")

## Côté max (px) d'une image importée (le même que la V1).
const TAILLE_MAX_IMPORT := 512
const CARTE := Vector2(116, 128)

const TEXTES := {
	"cl_categories": {"fr": "Catégories", "en": "Categories", "es": "Categorías"},
	"cl_note_v1": {"fr": "Ce sont les vignettes du classeur de la V1 et du jeu « Les mots ». Pictos montre la pictOthèque, pas ces vignettes.",
		"en": "These are the cards of the V1 binder and of the “Words” game. Pictos shows the pictOthèque, not these cards.",
		"es": "Son las tarjetas de la carpeta de la V1 y del juego «Las palabras». Pictos muestra la pictOthèque, no estas tarjetas."},
	"cl_categories_aide": {
		"fr": "Une catégorie = une plaquette de 24 vignettes. La supprimer garde ses vignettes.",
		"en": "A category is a board of up to 24 pictures. Deleting it keeps its pictures.",
		"es": "Una categoría es una plancha de hasta 24 viñetas. Al borrarla, sus viñetas se quedan."},
	"cl_aucune_categorie": {"fr": "Aucune catégorie pour l'instant.", "en": "No categories yet.",
		"es": "Todavía no hay categorías."},
	"cl_nouvelle_categorie": {"fr": "Nom de la nouvelle catégorie…", "en": "Name of the new category…",
		"es": "Nombre de la nueva categoría…"},
	"cl_creer": {"fr": "Créer", "en": "Create", "es": "Crear"},
	"cl_supprimer": {"fr": "Supprimer", "en": "Delete", "es": "Borrar"},
	"cl_annuler": {"fr": "Annuler", "en": "Cancel", "es": "Cancelar"},
	"cl_confirmer": {"fr": "Confirmer", "en": "Confirm", "es": "Confirmar"},
	"cl_categorie_creee": {"fr": "Catégorie « %s » créée.", "en": "Category “%s” created.",
		"es": "Categoría «%s» creada."},
	"cl_categorie_existe": {"fr": "Cette catégorie existe déjà.", "en": "This category already exists.",
		"es": "Esta categoría ya existe."},
	"cl_categorie_supprimee": {"fr": "Catégorie « %s » supprimée ; ses vignettes restent dans la banque.",
		"en": "Category “%s” deleted; its pictures stay in the bank.",
		"es": "Categoría «%s» borrada; sus viñetas siguen en el banco."},
	"cl_importer_plaquette": {"fr": "Importer une plaquette TLAb (SVG)", "en": "Import a TLAb board (SVG)",
		"es": "Importar una plancha TLAb (SVG)"},
	"cl_plaquette_importee": {"fr": "Plaquette « %s » importée.", "en": "Board “%s” imported.",
		"es": "Plancha «%s» importada."},
	"classeur_import_existe": {
		"fr": "Cette catégorie existe déjà : renommez le fichier ou supprimez d'abord la catégorie.",
		"en": "This category already exists: rename the file or delete the category first.",
		"es": "Esta categoría ya existe: cambie el nombre del archivo o borre antes la categoría."},
	"classeur_import_illisible": {"fr": "Fichier illisible : est-ce bien un export SVG de TLAb ?",
		"en": "Unreadable file: is it really an SVG export from TLAb?",
		"es": "Archivo ilegible: ¿es realmente una exportación SVG de TLAb?"},
	"cl_vignettes": {"fr": "Vignettes", "en": "Pictures", "es": "Viñetas"},
	"cl_vignettes_aide": {
		"fr": "Touchez une vignette pour la modifier. Une vignette peut servir plusieurs catégories.",
		"en": "Tap a picture to edit it. One picture can be used in several categories.",
		"es": "Toque una viñeta para modificarla. Una viñeta puede servir en varias categorías."},
	"cl_aucune_vignette": {"fr": "Aucune vignette pour l'instant.", "en": "No pictures yet.",
		"es": "Todavía no hay viñetas."},
	"cl_nouvelle_vignette": {"fr": "Nouvelle vignette (importer une image)", "en": "New picture (import an image)",
		"es": "Nueva viñeta (importar una imagen)"},
	"cl_image_illisible": {"fr": "Cette image ne peut pas être lue.", "en": "This image cannot be read.",
		"es": "No se puede leer esta imagen."},
	"cl_sans_mot": {"fr": "(sans mot)", "en": "(no word)", "es": "(sin palabra)"},
	"cl_modifier": {"fr": "Modifier la vignette", "en": "Edit the picture", "es": "Modificar la viñeta"},
	"cl_mot": {"fr": "Le mot", "en": "The word", "es": "La palabra"},
	"cl_mot_aide": {"fr": "Le mot dit par la voix quand l'enfant touche la vignette.",
		"en": "The word spoken aloud when the child taps the picture.",
		"es": "La palabra que dice la voz cuando el niño toca la viñeta."},
	"cl_mot_indice": {"fr": "Le mot dit par la voix…", "en": "The spoken word…", "es": "La palabra hablada…"},
	"cl_enregistrer": {"fr": "Enregistrer", "en": "Save", "es": "Guardar"},
	"cl_mot_enregistre": {"fr": "Mot enregistré.", "en": "Word saved.", "es": "Palabra guardada."},
	"cl_ses_categories": {"fr": "Ses catégories", "en": "Its categories", "es": "Sus categorías"},
	"cl_ses_categories_aide": {"fr": "Touchez une catégorie pour y mettre la vignette ou l'en retirer.",
		"en": "Tap a category to add the picture to it or remove it.",
		"es": "Toque una categoría para poner o quitar la viñeta."},
	"cl_supprimer_vignette": {"fr": "Supprimer la vignette", "en": "Delete the picture", "es": "Borrar la viñeta"},
	"cl_supprimer_vignette_aide": {"fr": "Elle disparaît de toutes ses catégories, avec son image.",
		"en": "It disappears from all its categories, along with its image.",
		"es": "Desaparece de todas sus categorías, con su imagen."},
	"cl_vignette_supprimee": {"fr": "Vignette supprimée.", "en": "Picture deleted.", "es": "Viñeta borrada."},
	"cl_retour": {"fr": "← Toutes les vignettes", "en": "← All pictures", "es": "← Todas las viñetas"},
}

var _banque: RefCounted
## La vignette ouverte en fiche (-1 : la liste).
var _edite := -1
## Un message à montrer après le prochain dessin : {zone: "categories" | "vignettes" | "fiche", texte, souci}.
var _annonce := {}
var _dialogue_image: FileDialog
var _dialogue_plaquette: FileDialog


func construire() -> void:
	if _banque == null:
		_banque = Banque.charger()
	if _edite >= 0 and not _edite in _banque.ids_vignettes():
		_edite = -1
	if _edite >= 0:
		_construire_fiche(_edite)
	else:
		_construire_liste()


# --- La liste : catégories puis vignettes ---------------------------------------------------------

func _construire_liste() -> void:
	aide(t("cl_note_v1"))
	section(t("cl_categories"), t("cl_categories_aide"))
	var categories: Array = _banque.categories()
	if categories.is_empty():
		aide(t("cl_aucune_categorie"))
	for nom in categories:
		_ligne_categorie(String(nom))
	var r := rangee()
	var champ_ := champ("nouvelle_categorie", t("cl_nouvelle_categorie"), r)
	var creer := func() -> void: creer_categorie(champ_.text)
	bouton("creer_categorie", t("cl_creer"), creer, true, r)
	champ_.text_submitted.connect(func(_texte: String) -> void: creer.call())
	bouton("importer_plaquette", t("cl_importer_plaquette"), _ouvrir_dialogue_plaquette)
	_montrer_annonce("categories")

	separateur()
	section(t("cl_vignettes"), t("cl_vignettes_aide"))
	var ids: Array = _banque.ids_vignettes()
	if ids.is_empty():
		aide(t("cl_aucune_vignette"))
	else:
		var grille := HFlowContainer.new()
		grille.name = "vignettes"
		grille.add_theme_constant_override("h_separation", 10)
		grille.add_theme_constant_override("v_separation", 10)
		contenu.add_child(grille)
		for id in ids:
			grille.add_child(_carte_vignette(int(id)))
	bouton("nouvelle_vignette", t("cl_nouvelle_vignette"), _ouvrir_dialogue_image, true)
	_montrer_annonce("vignettes")


## Une catégorie : son nom, « Supprimer » ; un appui fait apparaître « Confirmer » à côté
## (et « Supprimer » devient « Annuler »).
func _ligne_categorie(nom: String) -> void:
	var r := rangee()
	var l := Style.libelle(nom.capitalize(), 22, Style.ENCRE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_child(l)
	var cle := nom.validate_node_name()
	_double_suppression(r, "supprimer_categorie_" + cle, "confirmer_categorie_" + cle, t("cl_supprimer"),
		func() -> void: supprimer_categorie(nom))


## Le geste de suppression en deux temps, commun aux catégories et à la vignette.
func _double_suppression(parent: Control, nom_bouton: String, nom_confirmer: String, texte: String,
		action: Callable) -> void:
	var confirmer: Button
	var b := bouton(nom_bouton, texte, func() -> void: pass, false, parent)
	b.custom_minimum_size.x = 170
	confirmer = bouton(nom_confirmer, t("cl_confirmer"), action, true, parent)
	confirmer.custom_minimum_size.x = 170
	confirmer.visible = false
	b.pressed.connect(func() -> void:
		confirmer.visible = not confirmer.visible
		b.text = t("cl_annuler") if confirmer.visible else texte)


## Une carte de la banque : le pictogramme et son mot, sur le papier des vignettes.
func _carte_vignette(id: int) -> Button:
	var b := Button.new()
	b.name = "vignette_%d" % id
	b.custom_minimum_size = CARTE
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_to_group(&"au_doigt")
	b.add_theme_stylebox_override("normal", Style.boite(Style.CARTE, Style.TRAIT, 2, Style.RAYON_PETIT, 6))
	b.add_theme_stylebox_override("hover", Style.boite(Style.CARTE, Style.ACCENT, 3, Style.RAYON_PETIT, 6))
	b.add_theme_stylebox_override("pressed", Style.boite(Style.CARTE, Style.ACCENT, 4, Style.RAYON_PETIT, 6))
	b.add_theme_stylebox_override("focus", Style.boite(Color.TRANSPARENT, Style.FOCUS, 4, Style.RAYON_PETIT, 6))
	var texture: ImageTexture = _banque.texture(id)
	if texture != null:
		var picto := TextureRect.new()
		picto.texture = texture
		picto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picto.position = Vector2(8, 6)
		picto.size = Vector2(CARTE.x - 16, 70)
		picto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(picto)
	var mot: String = _banque.mot(id)
	var l := Style.libelle(mot if mot != "" else t("cl_sans_mot"), 15, Style.ENCRE_CARTE if mot != "" else Style.ENCRE_3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_contents = true
	l.position = Vector2(4, 78)
	l.size = Vector2(CARTE.x - 8, 46)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(func() -> void: ouvrir_vignette(id))
	return b


# --- La fiche d'une vignette (dans la fenêtre) ----------------------------------------------------

func _construire_fiche(id: int) -> void:
	bouton("retour", t("cl_retour"), func() -> void: ouvrir_vignette(-1))
	section(t("cl_modifier"))
	var texture: ImageTexture = _banque.texture(id)
	if texture != null:
		var cadre := PanelContainer.new()
		cadre.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		cadre.add_theme_stylebox_override("panel", Style.boite(Style.CARTE, Style.TRAIT, 2, Style.RAYON_PETIT, 10))
		contenu.add_child(cadre)
		var picto := TextureRect.new()
		picto.name = "apercu"
		picto.texture = texture
		picto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picto.custom_minimum_size = Vector2(180, 150)
		cadre.add_child(picto)

	# Le mot : une saisie, donc son bouton « Enregistrer » (comme en V1).
	section(t("cl_mot"), t("cl_mot_aide"))
	var r := rangee()
	var champ_mot := champ("mot", t("cl_mot_indice"), r)
	champ_mot.text = _banque.mot(id)
	var enregistrer := func() -> void: enregistrer_mot(champ_mot.text)
	bouton("enregistrer_mot", t("cl_enregistrer"), enregistrer, true, r)
	champ_mot.text_submitted.connect(func(_texte: String) -> void: enregistrer.call())
	_montrer_annonce("fiche")

	# Ses catégories : chacune s'allume ou s'éteint d'un appui, enregistré sur-le-champ.
	var categories: Array = _banque.categories()
	if not categories.is_empty():
		section(t("cl_ses_categories"), t("cl_ses_categories_aide"))
		var rang := HFlowContainer.new()
		rang.name = "tags"
		rang.add_theme_constant_override("h_separation", 12)
		rang.add_theme_constant_override("v_separation", 12)
		contenu.add_child(rang)
		var tags: Array = _banque.tags(id)
		for nom in categories:
			var b := Style.bouton(String(nom).capitalize(), 22, nom in tags)
			b.name = "tag_" + String(nom).validate_node_name()
			b.custom_minimum_size = Vector2(150, 60)
			b.add_to_group(&"au_doigt")
			b.pressed.connect(func() -> void: Style.habiller(b, basculer_tag(String(nom))))
			rang.add_child(b)

	separateur()
	section(t("cl_supprimer_vignette"), t("cl_supprimer_vignette_aide"))
	_double_suppression(rangee(), "supprimer_vignette", "confirmer_vignette", t("cl_supprimer"),
		func() -> void: supprimer_vignette())


# --- Les gestes (publics : les preuves les appellent comme les boutons) ---------------------------

func creer_categorie(nom: String) -> bool:
	nom = nom.strip_edges()
	if nom == "":
		return false
	var cree: bool = _banque.creer_categorie(nom)
	if cree:
		_annoncer("categories", t("cl_categorie_creee") % nom)
	else:
		_annoncer("categories", t("cl_categorie_existe"), true)
	dessiner.call_deferred()
	return cree


func supprimer_categorie(nom: String) -> void:
	_banque.supprimer_categorie(nom)
	_annoncer("categories", t("cl_categorie_supprimee") % nom)
	dessiner.call_deferred()


## Ouvre la fiche d'une vignette (-1 : revient à la liste), en haut de la fenêtre.
func ouvrir_vignette(id: int) -> void:
	_edite = id
	_annonce = {}
	dessiner.call_deferred()
	(func() -> void: _defile.scroll_vertical = 0).call_deferred()


func enregistrer_mot(mot: String) -> void:
	if _edite < 0:
		return
	_banque.renommer(_edite, mot)
	_annoncer("fiche", t("cl_mot_enregistre"))
	dessiner.call_deferred()


## Met la vignette ouverte dans cette catégorie, ou l'en retire. Renvoie le nouvel état.
func basculer_tag(nom: String) -> bool:
	var tags: Array = _banque.tags(_edite)
	var dedans := not nom in tags
	if dedans:
		tags.append(nom)
	else:
		tags.erase(nom)
	_banque.retaguer(_edite, tags)
	return dedans


func supprimer_vignette() -> void:
	if _edite < 0:
		return
	_banque.supprimer_vignette(_edite)
	_edite = -1
	_annoncer("vignettes", t("cl_vignette_supprimee"))
	dessiner.call_deferred()


## Import d'une image (comme la V1) : réduite si besoin, la nouvelle vignette s'ouvre en fiche.
func importer_image(chemin: String) -> int:
	var image: Image = Image.load_from_file(chemin) if FileAccess.file_exists(chemin) else null
	if image == null or image.is_empty():
		_edite = -1  # le message vit sous la liste, là où est le bouton d'import
		_annoncer("vignettes", t("cl_image_illisible"), true)
		dessiner.call_deferred()
		return -1
	var cote := maxi(image.get_width(), image.get_height())
	if cote > TAILLE_MAX_IMPORT:
		var facteur := float(TAILLE_MAX_IMPORT) / float(cote)
		image.resize(int(image.get_width() * facteur), int(image.get_height() * facteur),
			Image.INTERPOLATE_LANCZOS)
	var id: int = _banque.creer_vignette("", image, [])
	ouvrir_vignette(id)
	return id


## Import d'une plaquette TLAb (comme la V1) : copiée dans user://classeur/ puis convertie.
func importer_plaquette(chemin: String) -> String:
	var erreur: String = _banque.importer_fichier(chemin)
	if erreur == "":
		_annoncer("categories", t("cl_plaquette_importee") % chemin.get_file().get_basename())
	else:
		_annoncer("categories", t(erreur), true)
	dessiner.call_deferred()
	return erreur


# --- Les sélecteurs de fichiers (ceux de la V1) ---------------------------------------------------

func _ouvrir_dialogue_image() -> void:
	if _dialogue_image == null:
		_dialogue_image = _dialogue(["*.png, *.jpg, *.jpeg, *.webp ; Images"], importer_image)
	_dialogue_image.popup_centered(Vector2i(900, 600))


func _ouvrir_dialogue_plaquette() -> void:
	if _dialogue_plaquette == null:
		_dialogue_plaquette = _dialogue(["*.svg, *.tlab ; Plaquettes TLAb"], importer_plaquette)
	_dialogue_plaquette.popup_centered(Vector2i(900, 600))


func _dialogue(filtres: Array, rappel: Callable) -> FileDialog:
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.filters = PackedStringArray(filtres)
	d.use_native_dialog = true
	d.file_selected.connect(func(chemin: String) -> void: rappel.call(chemin))
	add_child(d)
	return d


# --- Les messages -----------------------------------------------------------------------------------

func _annoncer(zone: String, texte: String, souci := false) -> void:
	_annonce = {"zone": zone, "texte": texte, "souci": souci}


func _montrer_annonce(zone: String) -> void:
	var m := message("message_" + zone)
	if _annonce.get("zone", "") == zone:
		dire(m, _annonce["texte"], _annonce["souci"])
		_annonce = {}


# --- Le bureau se reconstruit (changement de thème) : la fiche ouverte revient ---------------------

func ce_que_je_montre() -> Dictionary:
	var etat := super()
	etat["vignette"] = _edite
	return etat


func recevoir_cible(cible: Variant) -> void:
	if cible is Dictionary and int(cible.get("vignette", -1)) != _edite:
		_edite = int(cible.get("vignette", -1))
		dessiner()
	super(cible)
