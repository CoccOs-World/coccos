## CoccOs V2 — les réglages de l'adulte : le PANNEAU DE CONFIGURATION, une fenêtre du bureau (07/12).
##
## D'abord le code de l'adulte (le même PIN que la V1 : PinConfig.lire_pin, jamais réécrit ici),
## au pavé ou au clavier. Puis une icône par réglage (Thème, Souris, Clavier, Bureau…, voir
## panneaux_v2.gd) : un appui ouvre sa petite fenêtre (« panneau_demande »). Il remplace l'ancien
## écran de réglages de la V1. Fermer le panneau ferme aussi ses fenêtres (le bureau s'en charge).
extends VBoxContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

const Panneaux := preload("res://v2/scripts/reglages/panneaux_v2.gd")
const Pictogramme := preload("res://scripts/pictogramme.gd")

## Un appui sur une icône : le bureau ouvre la fenêtre « reglage_<id> ».
signal panneau_demande(id: String)

const LONGUEUR_CODE := 4

var ouvert := false
var _saisie := ""
var _points: Label
var _message: Label


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 18)
	_dessiner()


func _dessiner() -> void:
	for enfant in get_children():
		enfant.queue_free()
	if ouvert:
		_dessiner_reglages()
	else:
		_dessiner_verrou()


# --- Le code ------------------------------------------------------------------------------

func _dessiner_verrou() -> void:
	var titre := Style.libelle(Langues.t("code_adulte"), 24)
	add_child(titre)
	_points = Style.libelle("", 40, Style.ENCRE)
	_points.custom_minimum_size.y = 52
	add_child(_points)
	_message = Style.libelle("", 20, Style.ALERTE)
	add_child(_message)
	# Tant que le code n'a pas été changé, l'écran dit lequel c'est (comme la V1) ; ensuite, plus un mot.
	if PinConfig.lire_pin() == PinConfig.PIN_DEFAUT:
		var aide := Style.libelle(Langues.t("code_defaut") % PinConfig.PIN_DEFAUT, 18, Style.ENCRE_2, false)
		aide.name = "aide_code_defaut"
		aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(aide)
	var pave := GridContainer.new()
	pave.columns = 3
	pave.add_theme_constant_override("h_separation", 12)
	pave.add_theme_constant_override("v_separation", 12)
	pave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(pave)
	for touche in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "✓"]:
		var b := Style.bouton(touche, 30, touche == "✓")
		b.custom_minimum_size = Vector2(84, 72)
		b.add_to_group(&"au_doigt")
		b.name = "touche_" + {"⌫": "effacer", "✓": "valider"}.get(touche, touche)
		b.tooltip_text = Langues.t("effacer") if touche == "⌫" else (Langues.t("valider") if touche == "✓" else "")
		b.pressed.connect(_touche.bind(touche))
		pave.add_child(b)
	_montrer_saisie()


func _touche(touche: String) -> void:
	match touche:
		"⌫":
			_saisie = _saisie.left(-1)
		"✓":
			valider()
			return
		_:
			if _saisie.length() < LONGUEUR_CODE:
				_saisie += touche
	_message.text = ""
	_montrer_saisie()
	if _saisie.length() == LONGUEUR_CODE:
		valider()


func _montrer_saisie() -> void:
	if _points:
		_points.text = " ".join(PackedStringArray(range(LONGUEUR_CODE).map(
			func(i: int) -> String: return "●" if i < _saisie.length() else "○")))


## Le bon code ouvre les réglages ; un mauvais le dit et vide la saisie.
func valider() -> bool:
	if _saisie == PinConfig.lire_pin():
		_saisie = ""
		ouvert = true
		_dessiner()
		return true
	_saisie = ""
	_montrer_saisie()
	_message.text = Langues.t("code_faux")
	return false


## Le clavier physique : chiffres (rangée du haut ou pavé), retour arrière, Entrée.
func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if ouvert or touche == null or not touche.pressed or not is_visible_in_tree():
		return
	if touche.keycode == KEY_BACKSPACE:
		_touche("⌫")
	elif touche.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_touche("✓")
	elif touche.unicode >= 48 and touche.unicode <= 57:
		_touche(char(touche.unicode))
	elif touche.keycode >= KEY_KP_0 and touche.keycode <= KEY_KP_9:
		_touche(str(touche.keycode - KEY_KP_0))
	else:
		return
	get_viewport().set_input_as_handled()


# --- Le panneau : une icône par réglage -------------------------------------------------------

func _dessiner_reglages() -> void:
	var titre := Style.libelle(Langues.t("panneau_titre"), 26)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(titre)
	var aide := Style.libelle(Langues.t("panneau_aide"), 18, Style.ENCRE_2, false)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(aide)
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(defile)
	var grille := HFlowContainer.new()
	grille.name = "icones_reglages"
	grille.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grille.add_theme_constant_override("h_separation", 14)
	grille.add_theme_constant_override("v_separation", 14)
	defile.add_child(grille)
	for p in Panneaux.presents():
		grille.add_child(_icone_reglage(p))


## Une icône du panneau : une tuile dans la couleur du réglage, son dessin, son nom dessous.
func _icone_reglage(p: Dictionary) -> Button:
	var b := Button.new()
	b.name = "panneau_" + p["id"]
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_to_group(&"au_doigt")
	b.custom_minimum_size = Vector2(150, 150)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Style.boite(Style.SURFACE_2, Style.ACCENT, 2, Style.RAYON, 0))
	b.add_theme_stylebox_override("pressed", Style.boite(Style.SURFACE_2, Style.ACCENT, 3, Style.RAYON, 0))
	b.add_theme_stylebox_override("focus", Style.boite(Color.TRANSPARENT, Style.FOCUS, 4, Style.RAYON, 0))
	b.pressed.connect(func() -> void: panneau_demande.emit(p["id"]))
	var couleur: Color = p["couleur"]
	var tuile := Panel.new()
	tuile.position = Vector2(31, 10)
	tuile.size = Vector2(88, 88)
	tuile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tuile.add_theme_stylebox_override("panel", Style.ombre(Style.boite(couleur, couleur.darkened(0.25), 2, 22, 0), "tuile", 1))
	b.add_child(tuile)
	if p.has("picto"):
		var dessin: Control = Pictogramme.new()
		dessin.id = p["picto"]
		dessin.couleur = Color.WHITE  # donnée : le dessin blanc sur la couleur du réglage
		dessin.couleur_creux = couleur
		dessin.position = Vector2(14, 14)
		dessin.size = Vector2(60, 60)
		dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tuile.add_child(dessin)
	else:
		var g := Style.libelle(String(p.get("glyphe", "?")), 34, Color.WHITE)  # donnée : blanc sur la couleur du réglage
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tuile.add_child(g)
	var nom := Style.libelle(Langues.t("panneau_" + p["id"]), 18, Style.ENCRE)
	nom.position = Vector2(0, 104)
	nom.size = Vector2(150, 44)
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nom)
	b.tooltip_text = nom.text
	return b


# --- Le bureau se reconstruit : la fenêtre revient ouverte ---------------------------------

func ce_que_je_montre() -> Dictionary:
	return {"ouvert": ouvert}


func recevoir_cible(cible: Variant) -> void:
	if cible is Dictionary and cible.get("ouvert", false) and not ouvert:
		ouvert = true
		if is_inside_tree():
			_dessiner()
