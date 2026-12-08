## CoccOs V2 — une carte : une vignette (image + mot), un dossier, un jeu ou une vidéo.
## Une plaque crème, une bordure épaisse de la couleur de la nature du mot, l'image,
## le mot écrit dessous par le logiciel (jamais dans l'image).
##
## Toucher = « touchee » ; garder le doigt (ou clic droit) = « gardee » : la fiche.
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")

signal touchee
signal gardee

const DUREE_APPUI_LONG := 0.55

## Une carte de dossier porte une petite icône de dossier dans son coin (Freddy, 07/12 : l'onglet
## d'avant était moins joli que celui des icônes du bureau). Coupée : le bord coloré seul.
static var marque_dossier := true

var _image: TextureRect
var _mot: Label
var _couleur := Style.TRAIT
var _appui := Timer.new()
var _garde_declenchee := false
var _enfonce := false


## cote : la taille de la carte ; taille_mot : la police du mot (0 = pas de mot).
func preparer(texture: Texture2D, texte: String, couleur: Color, cote := 140, taille_mot := 20,
		bordure := 6) -> void:
	_couleur = couleur
	custom_minimum_size = Vector2(cote, cote + (taille_mot * 1.6 if taille_mot > 0 else 0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_poser_style(bordure, false)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 2)
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pile)
	_image = TextureRect.new()
	_image.texture = texture
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.add_child(_image)
	if taille_mot > 0:
		_mot = Style.libelle(texte, taille_mot, Style.ENCRE_CARTE)
		_mot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_mot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pile.add_child(_mot)
	set_meta("bordure", bordure)
	_appui.one_shot = true
	_appui.wait_time = DUREE_APPUI_LONG
	_appui.timeout.connect(_sur_appui_long)
	add_child(_appui)


## La carte s'élargit pour montrer le mot entier (dans la phrase : « pomme », pas « pom… »).
func ne_pas_rogner() -> void:
	if _mot:
		_mot.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_mot.clip_text = false


## Le mot peut passer sur deux lignes (« Les mots essentiels », « pas disponible ») au lieu
## d'être coupé ; la carte grandit d'une ligne pour toutes, et elles restent alignées.
func sur_deux_lignes() -> void:
	if _mot == null:
		return
	_mot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mot.max_lines_visible = 2
	_mot.custom_minimum_size.y = _mot.get_theme_font_size("font_size") * 2.5
	_mot.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	custom_minimum_size.y += _mot.get_theme_font_size("font_size") * 1.2


## Une carte de dossier : son image reste la sienne (sa couverture) ; une petite icône de dossier,
## dans le coin en haut à droite et de la couleur de la catégorie, dit « ça s'ouvre » — sans elle,
## l'enfant ne distinguerait pas un dossier (qui ouvre) d'une fiche (qui parle).
func en_dossier() -> void:
	set_meta("dossier", true)
	if not marque_dossier or _image == null or _image.has_node("marque_dossier"):
		return
	var m := _MarqueDossier.new()
	m.name = "marque_dossier"
	m.couleur = _couleur
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.anchor_left = 1.0
	m.anchor_right = 1.0
	m.offset_left = -_MarqueDossier.TAILLE.x
	m.offset_right = 0
	m.offset_top = 0
	m.offset_bottom = _MarqueDossier.TAILLE.y
	_image.add_child(m)


func changer_mot(texte: String) -> void:
	if _mot:
		_mot.text = texte


func _poser_style(bordure: int, survol: bool) -> void:
	var fond := Style.CARTE.lightened(0.02) if survol else Style.CARTE
	# Une vignette se pose sur la page : l'ombre courte des tuiles (rien si le relief est coupé).
	add_theme_stylebox_override("panel", Style.ombre(Style.boite(fond, _couleur.lightened(0.1) if survol else _couleur,
		bordure, Style.RAYON, 8), "tuile", 0))


func _gui_input(event: InputEvent) -> void:
	var bouton := event as InputEventMouseButton
	if bouton:
		if bouton.button_index == MOUSE_BUTTON_RIGHT and bouton.pressed:
			gardee.emit()
			accept_event()
		elif bouton.button_index == MOUSE_BUTTON_LEFT:
			_appuyer(bouton.pressed)
			accept_event()
		return
	var doigt := event as InputEventScreenTouch
	if doigt:
		_appuyer(doigt.pressed)
		accept_event()


func _appuyer(enfonce: bool) -> void:
	if enfonce:
		_enfonce = true
		_garde_declenchee = false
		scale = Vector2(0.96, 0.96)
		pivot_offset = size / 2
		_appui.start()
		return
	if not _enfonce:
		return
	_enfonce = false
	_appui.stop()
	scale = Vector2.ONE
	if not _garde_declenchee:
		touchee.emit()


func _sur_appui_long() -> void:
	if _enfonce:
		_garde_declenchee = true
		scale = Vector2.ONE
		gardee.emit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_MOUSE_ENTER:
			_poser_style(get_meta("bordure", 6), true)
		NOTIFICATION_MOUSE_EXIT:
			_poser_style(get_meta("bordure", 6), false)
			if _enfonce:
				_enfonce = false
				_appui.stop()
				scale = Vector2.ONE


## La petite icône de dossier du coin : une pastille crème bordée de la couleur, un dossier dedans.
class _MarqueDossier extends Control:
	const TAILLE := Vector2(38, 32)
	var couleur := Style.TRAIT

	func _draw() -> void:
		draw_style_box(Style.boite(Style.CARTE, couleur, 2, 9, 0), Rect2(Vector2.ZERO, size))
		var o := (size - Vector2(22, 16)) / 2.0  # le dossier : 22 × 16, centré
		draw_style_box(Style.boite(couleur, Color.TRANSPARENT, 0, 2, 0), Rect2(o + Vector2(1, 0), Vector2(9, 5)))
		draw_style_box(Style.boite(couleur, Color.TRANSPARENT, 0, 3, 0), Rect2(o + Vector2(0, 3), Vector2(22, 13)))
