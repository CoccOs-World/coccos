## CoccOs V2 — « Créer une fiche » (mode parent, DOCS/CDC_mode_parent_pictos.md).
##
## Sur le modèle de la pictOthèque (Freddy, 09/12 : « Titre, catégorie, mots-clés, nature, le reste je
## m'en fiche ») : une image de l'appareil, le titre (le mot, dans la langue de la famille), la
## catégorie (un dossier de Pictos, celui qui est ouvert par défaut), des mots-clés qui feront trouver
## la fiche, la nature. La fiche va dans l'espace famille (FichesFamille) : dossier « Nos pictos »,
## plus la catégorie choisie.
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Famille := preload("res://v2/scripts/fiches_famille.gd")

signal creee(id: String)
signal annulee

const NATURES := ["chose", "action", "ressenti", "personne", "lieu", "petit mot"]

## Le dossier ouvert quand on a appuyé sur « Créer une fiche » ("" = la racine) : la catégorie par défaut.
var dossier := ""
## source_pictos (les dossiers proposés comme catégorie) ; posée par l'explorateur.
var source = null
var image: Image = null
var nature := "chose"

var _apercu: TextureRect
var _titre: LineEdit
var _motscles: LineEdit
var _categorie: OptionButton
var _tags_categorie: Array = []
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 16))
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defile)
	var pile := VBoxContainer.new()
	pile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pile.add_theme_constant_override("separation", 10)
	defile.add_child(pile)
	var titre_panneau := Style.libelle(Langues.t("fiche_creer"), 24)
	titre_panneau.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pile.add_child(titre_panneau)
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 18)
	pile.add_child(haut)
	# L'image : un aperçu et « Choisir une image ».
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 8)
	haut.add_child(gauche)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", Style.boite(Style.CARTE, Style.TRAIT, 2, Style.RAYON_PETIT, 6))
	gauche.add_child(cadre)
	_apercu = TextureRect.new()
	_apercu.name = "apercu"
	_apercu.custom_minimum_size = Vector2(180, 180)
	_apercu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_apercu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cadre.add_child(_apercu)
	var choisir := Style.bouton(Langues.t("fiche_image"), 18)
	choisir.name = "choisir_image"
	choisir.add_to_group(&"au_doigt")
	choisir.pressed.connect(_ouvrir_selecteur)
	gauche.add_child(choisir)
	# Les champs, comme la pictOthèque : titre, catégorie, mots-clés, nature.
	var champs := VBoxContainer.new()
	champs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champs.add_theme_constant_override("separation", 6)
	haut.add_child(champs)
	champs.add_child(_etiquette(Langues.t("fiche_titre")))
	_titre = _champ("titre", Langues.t("fiche_titre_aide"))
	champs.add_child(_titre)
	champs.add_child(_etiquette(Langues.t("fiche_categorie")))
	_categorie = OptionButton.new()
	_categorie.name = "categorie"
	_categorie.focus_mode = Control.FOCUS_NONE
	_categorie.custom_minimum_size.y = 44
	_categorie.add_theme_font_size_override("font_size", 18)
	_habiller_choix(_categorie)
	champs.add_child(_categorie)
	_remplir_categories()
	champs.add_child(_etiquette(Langues.t("fiche_motscles")))
	_motscles = _champ("motscles", Langues.t("fiche_motscles_aide"))
	champs.add_child(_motscles)
	champs.add_child(_etiquette(Langues.t("fiche_nature")))
	var natures := HFlowContainer.new()
	natures.name = "natures"
	natures.add_theme_constant_override("h_separation", 6)
	natures.add_theme_constant_override("v_separation", 6)
	champs.add_child(natures)
	var groupe := ButtonGroup.new()
	for n in NATURES:
		var b := Style.bouton(Langues.t("nature_" + n.replace(" ", "_")), 16)
		b.name = "nature_" + n.replace(" ", "_")
		b.toggle_mode = true
		b.button_group = groupe
		b.button_pressed = n == nature
		var couleur: Color = Bibliotheque.COULEURS_NATURE[n]
		b.add_theme_stylebox_override("pressed", Style.boite(couleur.lightened(0.55), couleur, 3, Style.RAYON, 8))
		b.add_theme_color_override("font_pressed_color", Style.ENCRE)
		b.pressed.connect(func() -> void: nature = n)
		natures.add_child(b)
	_message = Style.libelle("", 18, Style.ALERTE)
	_message.name = "message"
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pile.add_child(_message)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 10)
	bas.alignment = BoxContainer.ALIGNMENT_END
	pile.add_child(bas)
	var annuler := Style.bouton(Langues.t("fiche_annuler"), 18)
	annuler.name = "annuler"
	annuler.add_to_group(&"au_doigt")
	annuler.pressed.connect(func() -> void: annulee.emit())
	bas.add_child(annuler)
	var enregistrer := Style.bouton(Langues.t("fiche_enregistrer"), 18, true)
	enregistrer.name = "enregistrer"
	enregistrer.add_to_group(&"au_doigt")
	enregistrer.pressed.connect(enregistrer_fiche)
	bas.add_child(enregistrer)


func _etiquette(texte: String) -> Label:
	var l := Style.libelle(texte, 16, Style.ENCRE_2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _champ(nom: String, aide: String) -> LineEdit:
	var c := LineEdit.new()
	c.name = nom
	c.placeholder_text = aide
	c.custom_minimum_size.y = 44
	c.add_theme_font_size_override("font_size", 18)
	c.add_theme_color_override("font_color", Style.ENCRE)
	c.add_theme_color_override("font_placeholder_color", Style.ENCRE_3)
	c.add_theme_stylebox_override("normal", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 10))
	c.add_theme_stylebox_override("focus", Style.boite(Style.BOUTON, Style.ACCENT, 2, Style.RAYON_PETIT, 10))
	return c


func _habiller_choix(b: OptionButton) -> void:
	for etat in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(etat, Style.boite(Style.BOUTON, Style.ACCENT if etat != "normal" else Style.TRAIT, 2, Style.RAYON_PETIT, 10))
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, Style.ENCRE)


## La catégorie : « Nos pictos » seul, puis chaque dossier de Pictos (en retrait selon sa profondeur).
func _remplir_categories() -> void:
	_categorie.clear()
	_tags_categorie = [""]
	_categorie.add_item(Langues.t("fiche_categorie_aucune"))
	if source != null:
		_ajouter_dossiers("", 0)
	var i := _tags_categorie.find(dossier)
	_categorie.select(maxi(0, i))


func _ajouter_dossiers(parent: String, profondeur: int) -> void:
	for tag in source.dossiers_de(parent):
		if tag != Famille.TAG:
			_tags_categorie.append(tag)
			_categorie.add_item("    ".repeat(profondeur) + String(source.nom(tag)))
		_ajouter_dossiers(tag, profondeur + 1)


## Pose l'image choisie (le sélecteur, ou une preuve).
func poser_image(nouvelle: Image) -> void:
	image = nouvelle
	_apercu.texture = ImageTexture.create_from_image(nouvelle) if nouvelle else null


## Les champs, pour les preuves.
func poser_titre(texte: String) -> void:
	_titre.text = texte


func poser_motscles(texte: String) -> void:
	_motscles.text = texte


func choisir_categorie(tag: String) -> void:
	_categorie.select(maxi(0, _tags_categorie.find(tag)))


func categorie() -> String:
	return String(_tags_categorie[maxi(0, _categorie.selected)])


## Enregistre la fiche ; dit ce qui manque, sinon émet « creee ».
func enregistrer_fiche() -> void:
	if image == null:
		_message.text = Langues.t("fiche_manque_image")
		return
	var titre := _titre.text.strip_edges()
	if titre == "":
		_message.text = Langues.t("fiche_manque_mot")
		return
	# Le titre est le mot de la famille : il vaut dans les trois langues (la famille écrit dans la sienne).
	var mots := {"fr": titre, "en": titre, "es": titre}
	var motscles := Array(_motscles.text.replace(";", ",").split(",", false)).map(func(m: String) -> String: return m.strip_edges())
	var cat := categorie()
	var id := Famille.creer(image, mots, nature, [cat] if cat != "" else [], motscles)
	if id == "":
		_message.text = Langues.t("fiche_echec")
		return
	creee.emit(id)


func _ouvrir_selecteur() -> void:
	var dialogue := FileDialog.new()
	dialogue.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialogue.access = FileDialog.ACCESS_FILESYSTEM
	dialogue.use_native_dialog = true
	dialogue.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Images"])
	dialogue.file_selected.connect(func(chemin: String) -> void:
		var lue := Famille.lire_image(chemin)
		if lue == null:
			_message.text = Langues.t("fiche_image_illisible")
		else:
			_message.text = ""
			poser_image(lue)
		dialogue.queue_free())
	dialogue.canceled.connect(dialogue.queue_free)
	add_child(dialogue)
	dialogue.popup_centered_ratio(0.7)
