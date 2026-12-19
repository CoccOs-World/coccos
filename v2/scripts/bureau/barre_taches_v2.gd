## CoccOs V2 — la barre des tâches, en bas du bureau (v2/PLAN_V2.md, marche 5).
##
##   [ ⠿ ]  [● Pictos] [● Souris]                         🔊   14:32  [🇫🇷]  ⏻
##   lanceur  un bouton par fenêtre ouverte               volume heure langue éteindre
##
## Un bouton par fenêtre, dans l'ordre d'ouverture (il ne bouge pas quand on change de fenêtre), et la
## règle des trois cas (DesktOop) : réduite → on la montre ; devant → on la réduit ; derrière → devant.
## La fenêtre active porte l'accent ; une réduite est pâlie. Hauteur de la V1 : 76 px, × 1,495 sur Android.
##
## Sa place est un réglage de l'adulte (fenêtre « Bureau », [v2_bureau] barre) : en bas (par défaut),
## en haut, à gauche ou à droite. Sur un côté, elle devient une colonne : ⠿ en haut, les fenêtres
## ouvertes en icônes sans nom (le nom au survol), puis volume, heure, langue, éteindre en bas.
##
## La langue (Freddy, 07/12) : le drapeau de la langue en cours ; un appui ouvre une petite bulle,
## du côté du bureau, avec les deux autres drapeaux (le nom de la langue, dans sa langue, au survol).
## Un appui sur l'un émet « langue_choisie » : le bureau l'enregistre et se redessine. Les réglages
## de l'adulte ne sont plus ici : c'est une icône du bureau et du lanceur (apps_v2.gd).
## Les bulles (langue, volume) sont des panneaux ordinaires posés sur le bureau, pas des fenêtres
## surgissantes : le curseur CoccOs reste dessiné par-dessus. Échap ou un appui ailleurs les ferme.
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Pictogramme := preload("res://scripts/pictogramme.gd")
const Drapeau := preload("res://v2/scripts/drapeau_v2.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")

signal lanceur_demande
signal langue_choisie(code: String)
signal eteindre_demande

const HAUTEUR := 76
const AGRANDI_ANDROID := 1.495
const PLACES := ["bas", "haut", "gauche", "droite"]
const SECTION := "v2_bureau"

var couche: Control
## (09/12/2026) Le champ de la barre de texte du bureau, posé juste après ⠿ (null : pas de barre).
var champ_texte: Control = null
## id → {nom, couleur} pour les boutons des fenêtres.
var decrire: Callable
var lanceur_ouvert := false:
	set(v):
		lanceur_ouvert = v
		if _bouton_lanceur:
			_habiller_lanceur()

var _taches: BoxContainer
var _heure: Label
var _bouton_lanceur: Button
var _volume: Control
var _langues: Control


## L'épaisseur de la barre (sa hauteur en bas ou en haut, sa largeur sur un côté).
static func hauteur() -> float:
	return HAUTEUR * (AGRANDI_ANDROID if OS.has_feature("android") else 1.0)


## Où l'adulte a mis la barre : "bas", "haut", "gauche" ou "droite".
static func place() -> String:
	var p := String(PinConfig.lire_option(SECTION, "barre", "bas"))
	return p if PLACES.has(p) else "bas"


static func verticale() -> bool:
	return place() == "gauche" or place() == "droite"


## Le décalage du coin haut-gauche du bureau (la barre en haut ou à gauche le pousse).
static func decalage() -> Vector2:
	match place():
		"haut": return Vector2(0, hauteur())
		"gauche": return Vector2(hauteur(), 0)
	return Vector2.ZERO


## La zone du bureau sur un écran de cette taille : tout l'écran moins la barre.
static func zone(ecran: Vector2) -> Rect2:
	var e := hauteur()
	match place():
		"haut":
			return Rect2(0, e, ecran.x, maxf(0.0, ecran.y - e))
		"gauche":
			return Rect2(e, 0, maxf(0.0, ecran.x - e), ecran.y)
		"droite":
			return Rect2(0, 0, maxf(0.0, ecran.x - e), ecran.y)
	return Rect2(0, 0, ecran.x, maxf(0.0, ecran.y - e))


func _ready() -> void:
	name = "barre_taches"
	var e := hauteur()
	var p := place()
	var vert := verticale()
	# Collée à son bord, sur toute la longueur de l'écran.
	anchor_left = 1.0 if p == "droite" else 0.0
	anchor_right = 0.0 if p == "gauche" else 1.0
	anchor_top = 1.0 if p == "bas" else 0.0
	anchor_bottom = 0.0 if p == "haut" else 1.0
	offset_left = -e if p == "droite" else 0.0
	offset_right = e if p == "gauche" else 0.0
	offset_top = -e if p == "bas" else 0.0
	offset_bottom = e if p == "haut" else 0.0
	var fond := Style.boite(Color(Style.BARRE_TACHES, 0.94), Color.TRANSPARENT, 0, 0, 10)
	# Le filet est du côté du bureau.
	match p:
		"bas": fond.border_width_top = 1
		"haut": fond.border_width_bottom = 1
		"gauche": fond.border_width_right = 1
		"droite": fond.border_width_left = 1
	fond.border_color = Color(Style.TRAIT, 0.8) if Style.theme == "clair" else Color(Style.BARRE_TACHES.lightened(0.15), 0.9)
	add_theme_stylebox_override("panel", Style.ombre(fond, "flottant", 0))
	var ligne: BoxContainer = VBoxContainer.new() if vert else HBoxContainer.new()
	ligne.name = "ligne"
	ligne.add_theme_constant_override("separation", 10)
	add_child(ligne)
	var cote := roundi(hauteur() - 20)
	_bouton_lanceur = Button.new()
	_bouton_lanceur.name = "lanceur"
	_bouton_lanceur.custom_minimum_size = Vector2(cote, cote)
	_bouton_lanceur.focus_mode = Control.FOCUS_NONE
	_bouton_lanceur.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_bouton_lanceur.tooltip_text = Langues.t("lanceur")
	_bouton_lanceur.add_to_group(&"au_doigt")
	_bouton_lanceur.pressed.connect(func() -> void: lanceur_demande.emit())
	var points := _IconePoints.new()
	points.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	points.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bouton_lanceur.add_child(points)
	ligne.add_child(_bouton_lanceur)
	_habiller_lanceur()
	if champ_texte:
		ligne.add_child(champ_texte)
	_taches = VBoxContainer.new() if vert else HBoxContainer.new()
	_taches.name = "taches"
	_taches.add_theme_constant_override("separation", 8)
	if vert:
		_taches.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		_taches.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(_taches)
	if PinConfig.lire_option("interface", "bouton_volume", true):
		ligne.add_child(_bouton_rond("haut_parleur", "volume", _ouvrir_volume, cote))
	# Sur un côté, l'heure tient sur deux lignes (14 / 32) : la colonne est étroite.
	_heure = Style.libelle("", 26 if vert else 30, Style.ENCRE_TACHES)
	_heure.name = "heure"
	_heure.custom_minimum_size.x = cote if vert else 96
	ligne.add_child(_heure)
	ligne.add_child(_bouton_langue(cote))
	ligne.add_child(_bouton_rond("eteindre", "eteindre", func() -> void: eteindre_demande.emit(), cote))
	var minuterie := Timer.new()
	minuterie.wait_time = 1.0
	minuterie.autostart = true
	minuterie.timeout.connect(_tic)
	add_child(minuterie)
	_tic()
	if couche:
		couche.fenetre_ouverte.connect(func(_id: String) -> void: redessiner())
		couche.fenetre_fermee.connect(func(_id: String) -> void: redessiner.call_deferred())
		couche.active_changee.connect(func(_id: String) -> void: redessiner())
		couche.etat_change.connect(redessiner)
	redessiner()


## Un bouton par fenêtre ouverte, dans l'ordre d'ouverture.
func redessiner() -> void:
	if _taches == null:
		return
	for b in _taches.get_children():
		b.name = "ancien_%d" % b.get_instance_id()  # les nouveaux boutons gardent leur nom
		b.queue_free()
	if couche == null:
		return
	var cote := roundi(hauteur() - 20)
	for id in couche.ids():
		var info: Dictionary = decrire.call(id) if decrire.is_valid() else {"nom": id, "couleur": Style.ACCENT}
		var f: Control = couche.fenetre(id)
		var reduite: bool = couche.est_reduite(id)
		var devant: bool = couche.active() == f and not reduite
		var b := Button.new()
		b.name = "tache_" + id
		if verticale():
			_en_icone(b, info, cote, reduite)
		else:
			b.text = "      " + String(info["nom"])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.custom_minimum_size = Vector2(minf(240, 60 + String(info["nom"]).length() * 13), cote)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_to_group(&"au_doigt")
		b.add_theme_font_size_override("font_size", 22)
		var fond := Color(Style.ENCRE_TACHES, 0.06) if not devant else Color(Style.ACCENT, 0.16)
		var bord := Style.ACCENT if devant else Color(Style.ENCRE_TACHES, 0.18)
		b.add_theme_stylebox_override("normal", Style.boite(fond, bord, 3 if devant else 1, Style.RAYON_PETIT, 10))
		b.add_theme_stylebox_override("hover", Style.boite(Color(Style.ENCRE_TACHES, 0.12), Style.ACCENT, 2, Style.RAYON_PETIT, 10))
		b.add_theme_stylebox_override("pressed", Style.boite(Color(Style.ENCRE_TACHES, 0.18), Style.ACCENT, 3, Style.RAYON_PETIT, 10))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		for etat in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(etat, Color(Style.ENCRE_TACHES, 0.55 if reduite else 1.0))
		var point := Panel.new()
		point.size = Vector2(16, 16)
		# En colonne, le point de couleur se pose dans le coin (l'icône prend le milieu).
		point.position = Vector2(cote - 18, cote - 18) if verticale() else Vector2(14, (cote - 16) / 2.0)
		point.mouse_filter = Control.MOUSE_FILTER_IGNORE
		point.add_theme_stylebox_override("panel", Style.boite(Color(info["couleur"], 0.5 if reduite else 1.0), Color.TRANSPARENT, 0, 8, 0))  # donnée : la couleur de l'app
		b.add_child(point)
		b.set_meta("etat", "reduite" if reduite else ("devant" if devant else "derriere"))
		b.pressed.connect(couche.basculer_depuis_barre.bind(id))
		_taches.add_child(b)


## Un bouton de fenêtre en colonne : l'icône de l'app, sans nom (le nom au survol).
func _en_icone(b: Button, info: Dictionary, cote: int, reduite: bool) -> void:
	b.custom_minimum_size = Vector2(cote, cote)
	b.tooltip_text = String(info["nom"])
	var chemin: String = info.get("icone", "")
	if Apps.texture(chemin) != null:  # res:// ou, pour un jeu en paquet, user://
		b.icon = Apps.texture(chemin)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_color_override("icon_normal_color", Color(Color.WHITE, 0.5 if reduite else 1.0))  # donnée : l'image telle quelle, pâlie si réduite
	elif info.has("dessin"):
		# Sans image mais avec un pictogramme (les Réglages) : le dessin.
		var p: Control = Pictogramme.new()
		p.id = info["dessin"]
		p.couleur = Color(Style.ENCRE_TACHES, 0.5 if reduite else 0.9)
		p.couleur_creux = Style.BARRE_TACHES
		p.position = Vector2(10, 10)
		p.size = Vector2(cote - 20, cote - 20)
		b.add_child(p)
	else:
		# Sans image (une fenêtre de réglage) : l'initiale de son nom.
		b.text = String(info["nom"]).left(1).to_upper()
		b.add_theme_font_size_override("font_size", 28)


func _tic() -> void:
	var h := Time.get_time_dict_from_system()
	_heure.text = ("%02d\n%02d" if verticale() else "%02d:%02d") % [h["hour"], h["minute"]]


func _habiller_lanceur() -> void:
	# Le lanceur ouvert porte l'accent (« c'est ici que ça se passe ») ; fermé, la couleur des dossiers.
	var fond := Style.ACCENT if lanceur_ouvert else Style.DOSSIER
	_bouton_lanceur.add_theme_stylebox_override("normal", Style.boite(fond, Color.TRANSPARENT, 0, Style.RAYON_PETIT, 0))
	_bouton_lanceur.add_theme_stylebox_override("hover", Style.boite(fond.lightened(0.1), Style.ACCENT, 2, Style.RAYON_PETIT, 0))
	_bouton_lanceur.add_theme_stylebox_override("pressed", Style.boite(fond.darkened(0.1), Style.ACCENT, 3, Style.RAYON_PETIT, 0))
	_bouton_lanceur.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var points: Control = _bouton_lanceur.get_child(0)
	points.set("couleur", Style.SUR_ACCENT if lanceur_ouvert else Style.ENCRE_CARTE)
	points.queue_redraw()


func _bouton_rond(picto: String, cle: String, action: Callable, cote: int) -> Button:
	var b := Button.new()
	b.name = cle
	b.custom_minimum_size = Vector2(cote, cote)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = Langues.t(cle)
	b.add_to_group(&"au_doigt")
	var rayon := ceili(cote / 2.0)
	b.add_theme_stylebox_override("normal", Style.boite(Color(Style.ENCRE_TACHES, 0.08), Color.TRANSPARENT, 0, rayon, 0))
	b.add_theme_stylebox_override("hover", Style.boite(Color(Style.ENCRE_TACHES, 0.16), Style.ACCENT, 2, rayon, 0))
	b.add_theme_stylebox_override("pressed", Style.boite(Color(Style.ENCRE_TACHES, 0.22), Style.ACCENT, 2, rayon, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if picto != "":
		var p: Control = Pictogramme.new()
		p.id = picto
		p.couleur = Color(Style.ENCRE_TACHES, 0.85)
		p.couleur_creux = Style.BARRE_TACHES
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for cote_ in ["left", "top"]:
			p.set("offset_" + cote_, 12)
		for cote_ in ["right", "bottom"]:
			p.set("offset_" + cote_, -12)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(p)
	b.pressed.connect(action)
	return b


# --- La langue --------------------------------------------------------------------------------

## Le bouton rond qui montre le drapeau de la langue en cours.
func _bouton_langue(cote: int) -> Button:
	var b := _bouton_rond("", "langue", basculer_langues, cote)
	b.tooltip_text = Langues.t("changer_langue")
	b.icon = Drapeau.texture(Langues.langue, roundi(cote * 0.43))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.set_meta("langue", Langues.langue)
	return b


## Ouvre (ou referme) la bulle des deux autres langues.
func basculer_langues() -> void:
	if _langues:
		fermer_bulles()
		return
	fermer_bulles()
	var bouton: Control = find_child("langue", true, false)
	_langues = _Bulle.new()
	_langues.name = "bulle_langues"
	_langues.bouton = bouton
	_langues.fermeture.connect(fermer_bulles)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 10)
	_langues.add_child(rang)
	for code in Langues.LANGUES:
		if code == Langues.langue:
			continue
		var d := Style.bouton("", 20)
		d.name = "langue_" + code
		d.icon = Drapeau.texture(code, 32)
		d.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.custom_minimum_size = Vector2(80, 64)
		d.tooltip_text = Drapeau.NOMS.get(code, code)
		d.add_to_group(&"au_doigt")
		d.pressed.connect(func() -> void:
			fermer_bulles()
			langue_choisie.emit(code))
		rang.add_child(d)
	_poser_bulle(_langues, bouton)


## Ferme les bulles ouvertes (langue, volume).
func fermer_bulles() -> void:
	for bulle in [_langues, _volume]:
		if bulle and is_instance_valid(bulle):
			bulle.name = "ancienne_%d" % bulle.get_instance_id()  # la prochaine bulle garde son nom
			bulle.hide()
			bulle.queue_free()
	_langues = null
	_volume = null


## Pose une bulle sur le bureau (au-dessus des fenêtres), du côté du bureau, contre son bouton,
## sans sortir de l'écran.
func _poser_bulle(bulle: Control, bouton: Control) -> void:
	var hote: Control = get_parent() if get_parent() is Control else self
	hote.add_child(bulle)
	bulle.reset_size()
	var t := bulle.get_combined_minimum_size()
	bulle.size = t
	var r := bouton.get_global_rect()
	var ou := Vector2(r.get_center().x - t.x / 2.0, r.position.y - t.y - 10)
	match place():
		"haut": ou = Vector2(r.get_center().x - t.x / 2.0, r.end.y + 10)
		"gauche": ou = Vector2(r.end.x + 10, r.get_center().y - t.y / 2.0)
		"droite": ou = Vector2(r.position.x - t.x - 10, r.get_center().y - t.y / 2.0)
	var ecran := hote.get_global_rect()
	ou.x = clampf(ou.x, ecran.position.x + 8, maxf(ecran.position.x + 8, ecran.end.x - t.x - 8))
	ou.y = clampf(ou.y, ecran.position.y + 8, maxf(ecran.position.y + 8, ecran.end.y - t.y - 8))
	bulle.global_position = ou


## Le volume de l'enfant (le même réglage que la V1 : [interface] volume, bus principal).
func _ouvrir_volume() -> void:
	if _volume:
		fermer_bulles()
		return
	fermer_bulles()
	var bouton: Control = find_child("volume", true, false)
	_volume = _Bulle.new()
	_volume.name = "bulle_volume"
	_volume.bouton = bouton
	_volume.fermeture.connect(fermer_bulles)
	var curseur := VSlider.new()
	curseur.name = "curseur"
	curseur.min_value = 0
	curseur.max_value = 100
	curseur.step = 5
	curseur.custom_minimum_size = Vector2(48, 220)
	curseur.value = PinConfig.lire_option("interface", "volume", 100)
	curseur.value_changed.connect(func(v: float) -> void:
		PinConfig.ecrire_option("interface", "volume", int(v))
		appliquer_volume(int(v)))
	curseur.add_to_group(&"au_doigt")
	_volume.add_child(curseur)
	# Le curseur s'ouvre du côté du bureau, à côté du bouton.
	_poser_bulle(_volume, bouton)


## Comme la V1 (bureau.gd, _appliquer_volume) : 0 coupe le son.
static func appliquer_volume(v: int) -> void:
	AudioServer.set_bus_mute(0, v == 0)
	if v > 0:
		AudioServer.set_bus_volume_db(0, linear_to_db(clampf(v / 100.0, 0.0, 1.0)))


## Une bulle de la barre (langue, volume) : un panneau flottant, fermé par Échap ou un appui
## ailleurs (un appui sur son propre bouton la referme par le bouton lui-même).
class _Bulle extends PanelContainer:
	signal fermeture
	var bouton: Control

	func _ready() -> void:
		add_theme_stylebox_override("panel", Style.ombre(Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 14), "flottant", 1))

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if event.is_action_pressed("ui_cancel"):
			fermeture.emit()
			get_viewport().set_input_as_handled()
			return
		var b := event as InputEventMouseButton
		if b and b.pressed and not get_global_rect().has_point(b.global_position):
			if bouton and is_instance_valid(bouton) and bouton.get_global_rect().has_point(b.global_position):
				return
			fermeture.emit()


## Les neuf points du lanceur.
class _IconePoints extends Control:
	var couleur := Color.WHITE  # donnée : remplacée par le thème dès le premier dessin

	func _draw() -> void:
		var c := size / 2.0
		var pas := minf(size.x, size.y) * 0.2
		for i in 3:
			for j in 3:
				draw_circle(c + Vector2((i - 1) * pas, (j - 1) * pas), pas * 0.28, couleur, true, -1.0, true)
