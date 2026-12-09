## CoccOs V2 — « Créer une fiche » (mode parent, DOCS/CDC_mode_parent_pictos.md).
##
## Par-dessus la grille de Pictos : une image de l'appareil, le mot (français obligatoire ; anglais et
## espagnol si l'adulte les connaît), la nature, et « ranger aussi dans <dossier ouvert> ». La fiche va
## dans l'espace famille (FichesFamille) : dossier « Nos pictos », plus le dossier ouvert si coché.
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Famille := preload("res://v2/scripts/fiches_famille.gd")

signal creee(id: String)
signal annulee

const NATURES := ["chose", "action", "ressenti", "personne", "lieu", "petit mot"]

## Le dossier ouvert quand on a appuyé sur « Créer une fiche » ("" = la racine).
var dossier := ""
var nom_dossier := ""
var image: Image = null
var nature := "chose"

var _apercu: TextureRect
var _mots := {}
var _message: Label
var _ranger: CheckBox


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 18))
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defile)
	var pile := VBoxContainer.new()
	pile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pile.add_theme_constant_override("separation", 12)
	defile.add_child(pile)
	pile.add_child(Style.libelle(Langues.t("fiche_creer"), 28))
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 18)
	pile.add_child(haut)
	# L'image : un aperçu et « Choisir une image ».
	var gauche := VBoxContainer.new()
	haut.add_child(gauche)
	_apercu = TextureRect.new()
	_apercu.name = "apercu"
	_apercu.custom_minimum_size = Vector2(200, 200)
	_apercu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_apercu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gauche.add_child(_apercu)
	var choisir := Style.bouton(Langues.t("fiche_image"), 20)
	choisir.name = "choisir_image"
	choisir.add_to_group(&"au_doigt")
	choisir.pressed.connect(_ouvrir_selecteur)
	gauche.add_child(choisir)
	# Les mots.
	var droite := VBoxContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	droite.add_theme_constant_override("separation", 8)
	haut.add_child(droite)
	for code in ["fr", "en", "es"]:
		var champ := LineEdit.new()
		champ.name = "mot_" + code
		champ.placeholder_text = Langues.t("fiche_mot_" + code)
		champ.custom_minimum_size.y = 52
		champ.add_theme_font_size_override("font_size", 22)
		droite.add_child(champ)
		_mots[code] = champ
	# La nature.
	pile.add_child(Style.libelle(Langues.t("fiche_nature"), 20, Style.ENCRE_2))
	var natures := HFlowContainer.new()
	natures.name = "natures"
	natures.add_theme_constant_override("h_separation", 8)
	pile.add_child(natures)
	var groupe := ButtonGroup.new()
	for n in NATURES:
		var b := Style.bouton(Langues.t("nature_" + n.replace(" ", "_")), 18)
		b.name = "nature_" + n.replace(" ", "_")
		b.toggle_mode = true
		b.button_group = groupe
		b.button_pressed = n == nature
		b.add_theme_color_override("font_pressed_color", Bibliotheque.COULEURS_NATURE[n].darkened(0.35))
		b.pressed.connect(func() -> void: nature = n)
		natures.add_child(b)
	# Ranger aussi dans le dossier ouvert.
	_ranger = CheckBox.new()
	_ranger.name = "ranger"
	_ranger.text = Langues.t("fiche_ranger") % nom_dossier
	_ranger.button_pressed = dossier != ""
	_ranger.visible = dossier != "" and dossier != Famille.TAG
	_ranger.add_theme_font_size_override("font_size", 20)
	# Le texte de la case dans l'encre du thème (par défaut, Godot l'écrit presque blanc : illisible).
	for etat in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		_ranger.add_theme_color_override(etat, Style.ENCRE)
	pile.add_child(_ranger)
	_message = Style.libelle("", 20, Style.ALERTE)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pile.add_child(_message)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 12)
	pile.add_child(bas)
	var enregistrer := Style.bouton(Langues.t("fiche_enregistrer"), 22, true)
	enregistrer.name = "enregistrer"
	enregistrer.add_to_group(&"au_doigt")
	enregistrer.pressed.connect(enregistrer_fiche)
	bas.add_child(enregistrer)
	var annuler := Style.bouton(Langues.t("fiche_annuler"), 22)
	annuler.name = "annuler"
	annuler.add_to_group(&"au_doigt")
	annuler.pressed.connect(func() -> void: annulee.emit())
	bas.add_child(annuler)


## Pose l'image choisie (le sélecteur, ou une preuve).
func poser_image(nouvelle: Image) -> void:
	image = nouvelle
	_apercu.texture = ImageTexture.create_from_image(nouvelle) if nouvelle else null


## Le mot dans une langue (pour les preuves et le formulaire).
func poser_mot(code: String, texte: String) -> void:
	(_mots[code] as LineEdit).text = texte


## Enregistre la fiche ; dit ce qui manque, sinon émet « creee ».
func enregistrer_fiche() -> void:
	if image == null:
		_message.text = Langues.t("fiche_manque_image")
		return
	var mot_fr := (_mots["fr"] as LineEdit).text.strip_edges()
	if mot_fr == "":
		_message.text = Langues.t("fiche_manque_mot")
		return
	var dossiers := [dossier] if _ranger.visible and _ranger.button_pressed else []
	var id := Famille.creer(image, {"fr": mot_fr, "en": (_mots["en"] as LineEdit).text, "es": (_mots["es"] as LineEdit).text},
		nature, dossiers)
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
