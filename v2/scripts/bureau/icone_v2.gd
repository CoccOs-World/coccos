## CoccOs V2 — une icône : une tuile dans la couleur de son app et son nom dessous (marches 4 et 5).
##
## La tuile (DesktOop §5.3) : dégradé à 150°, clair en haut, franchement foncé en bas, reflet d'un pixel,
## ombre portée ; au survol à la vraie souris elle se soulève (4 px en relief complet), en 0,15 s.
## Un dossier porte en plus un onglet ; les collections aussi (Pictos, la télé : « onglet » dans l'app).
##
## Sur le bureau, l'icône se déplace (comme en V1) : appuyer puis glisser de plus de 10 px la prend ;
## lâchée (« lachee »), le bureau la laisse là où elle est, ou la range dans le dossier visé.
## Un appui sans glisser la lance (« lancee »).
extends Control

const Style := preload("res://v2/scripts/style_v2.gd")
const Degrade := preload("res://v2/scripts/degrade_v2.gd")
const Pictogramme := preload("res://scripts/pictogramme.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")

signal lancee(id: String)
signal lachee(id: String, point: Vector2)
## Pendant le glissé, à chaque mouvement : le coin haut-gauche de l'icône à l'écran (le bureau y montre
## la case où elle tombera) ; `fini` au lâcher.
signal glisse(id: String, coin: Vector2, fini: bool)

const SEUIL_GLISSE := 10.0

var id := ""
var app := {}
var cote := 96
var deplacable := false
## Dans une fenêtre (un dossier), l'icône prise est portée au-dessus de tout : sinon le bord de la
## fenêtre la coupe dès qu'elle en sort. Lâchée, elle disparaît (le dossier et le bureau se redessinent).
var porteur: Control = null
## Le bureau dit si le dernier pointeur était une vraie souris (pas de soulèvement au doigt).
var souris_reelle: Callable = func() -> bool: return true

var tuile: Control
var bouton: Button
var libelle: Label
var _ombre: Panel
var _appui := false
var _glisse := false
var _depart_pointeur := Vector2.ZERO
var _depart_position := Vector2.ZERO
var _emportee := false


## `nom` : le nom affiché ; `taille_nom` : 0 pour une tuile sans nom (le lanceur en met un à côté).
func preparer(entree: Dictionary, nom: String, cote_tuile := 96, taille_nom := 20, sur_fond := true) -> void:
	app = entree
	id = entree["id"]
	cote = cote_tuile
	name = "icone_" + id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var largeur := maxf(cote + 40.0, 140.0) if taille_nom > 0 else float(cote)
	custom_minimum_size = Vector2(largeur, cote + (taille_nom * 2.6 if taille_nom > 0 else 0.0))
	size = custom_minimum_size
	var couleur: Color = entree["couleur"]
	tuile = Control.new()
	tuile.name = "tuile_" + id
	tuile.size = Vector2(cote, cote)
	tuile.position = Vector2((largeur - cote) / 2.0, 0)
	tuile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tuile)
	var rayon := roundi(cote * 0.25)
	_ombre = Panel.new()
	_ombre.name = "ombre"
	_ombre.size = tuile.size
	_ombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ombre.add_theme_stylebox_override("panel", Style.ombre(Style.boite(couleur.darkened(0.38), Color.TRANSPARENT, 0, rayon, 0), "tuile", 1))
	tuile.add_child(_ombre)
	if entree.get("genre", "") == "dossier" or entree.get("onglet", false):
		var onglet := Panel.new()
		onglet.name = "onglet"
		onglet.position = Vector2(cote * 0.12, -cote * 0.1)
		onglet.size = Vector2(cote * 0.42, cote * 0.25)
		onglet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		onglet.add_theme_stylebox_override("panel", Style.boite(couleur.lightened(0.15), Color.TRANSPARENT, 0, roundi(rayon * 0.5), 0))
		tuile.add_child(onglet)
	var fond: ColorRect = Degrade.new()
	fond.name = "degrade"
	fond.size = tuile.size
	fond.peindre(couleur.lerp(Color.WHITE, 0.12), couleur.lerp(Color.BLACK, 0.38), 150.0)  # donnée : éclaircir / foncer la couleur de l'app
	fond.arrondir(rayon, rayon)
	fond.reflet(Color(Color.WHITE, 0.35))  # donnée : le reflet d'un pixel, blanc à 35 %
	tuile.add_child(fond)
	bouton = Button.new()
	bouton.name = "bouton"
	bouton.size = tuile.size
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bouton.add_to_group(&"au_doigt")
	var chemin: String = entree.get("icone", "")
	bouton.icon = Apps.texture(chemin)  # res:// ou, pour un jeu en paquet, user://
	bouton.expand_icon = true
	bouton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bouton.tooltip_text = nom if taille_nom == 0 else ""
	var marge := roundi(cote * 0.1)
	bouton.add_theme_stylebox_override("normal", Style.boite(Color.TRANSPARENT, Color.TRANSPARENT, 0, rayon, marge))
	bouton.add_theme_stylebox_override("hover", Style.boite(Color.TRANSPARENT, Style.ACCENT, 3, rayon, marge))
	bouton.add_theme_stylebox_override("pressed", Style.boite(Color(Style.OMBRE, 0.15), Style.ACCENT, 3, rayon, marge))
	bouton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Sans image (les Réglages) : le pictogramme de l'app, en blanc sur la tuile.
	if bouton.icon == null and entree.has("dessin"):
		var dessin: Control = Pictogramme.new()
		dessin.name = "dessin"
		dessin.id = entree["dessin"]
		dessin.couleur = Color.WHITE  # donnée : le dessin blanc sur la couleur de l'app
		dessin.couleur_creux = couleur
		dessin.position = Vector2(cote * 0.18, cote * 0.18)
		dessin.size = Vector2(cote * 0.64, cote * 0.64)
		bouton.add_child(dessin)
	bouton.gui_input.connect(_sur_bouton)
	bouton.mouse_entered.connect(func() -> void: soulever(true))
	bouton.mouse_exited.connect(func() -> void: soulever(false))
	tuile.add_child(bouton)
	if taille_nom > 0:
		# Sur le fond d'écran, l'encre vient du FOND (DesktOop §5.2) ; dans une fenêtre, du thème.
		libelle = Style.libelle(nom, taille_nom, Style.ENCRE_ICONE if sur_fond else Style.ENCRE)
		if sur_fond:
			libelle.add_theme_color_override("font_outline_color", Style.OMBRE_ICONE)
			libelle.add_theme_constant_override("outline_size", 6)
		libelle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		libelle.max_lines_visible = 2
		libelle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		libelle.position = Vector2(0, cote + 6)
		libelle.size = Vector2(largeur, taille_nom * 2.5)
		libelle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(libelle)


## Soulève (ou repose) la tuile : 0,15 s, sans rebond ; seulement à la vraie souris.
func soulever(haut: bool) -> void:
	var hauteur := Style.soulevement(4.0) if haut and souris_reelle.call() and not _glisse else 0.0
	var boite_: StyleBoxFlat = _ombre.get_theme_stylebox("panel").duplicate()
	Style.ombre(boite_, "tuile", 1)
	boite_.shadow_size += roundi(hauteur * 1.5)
	boite_.shadow_offset.y += hauteur
	_ombre.add_theme_stylebox_override("panel", boite_)
	if tuile.has_meta("tween"):
		(tuile.get_meta("tween") as Tween).kill()
	if hauteur == 0.0 and is_zero_approx(tuile.position.y):
		return
	var t := tuile.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(tuile, "position:y", -hauteur, Style.DUREE)
	tuile.set_meta("tween", t)


## Le centre de la tuile, à l'écran (pour savoir si on la lâche sur un dossier).
func centre_tuile() -> Vector2:
	return tuile.get_global_rect().get_center()


func contient(point: Vector2) -> bool:
	return tuile.get_global_rect().grow(8).has_point(point)


func _sur_bouton(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b and b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed:
			_appui = true
			_glisse = false
			_depart_pointeur = b.global_position
			_depart_position = global_position
		else:
			_relacher(b.global_position)
		bouton.accept_event()
		return
	var m := event as InputEventMouseMotion
	if m and _appui:
		_suivre(m.global_position)
		bouton.accept_event()


func _input(event: InputEvent) -> void:
	# Le doigt sort vite de la tuile : on suit le glissé sur toute la scène.
	if not _glisse:
		return
	var m := event as InputEventMouseMotion
	if m:
		_suivre(m.global_position)
	var b := event as InputEventMouseButton
	if b and b.button_index == MOUSE_BUTTON_LEFT and not b.pressed:
		_relacher(b.global_position)


func _suivre(pointeur: Vector2) -> void:
	if not deplacable:
		return
	if not _glisse and pointeur.distance_to(_depart_pointeur) > SEUIL_GLISSE:
		_glisse = true
		soulever(false)
		z_index = 10
		modulate.a = 0.88
		if porteur and get_parent() != porteur:
			_emporter.call_deferred()
	if _glisse:
		global_position = _depart_position + (pointeur - _depart_pointeur)
		glisse.emit(id, global_position, false)


## Sort l'icône de sa fenêtre pour la porter au-dessus de tout (même place à l'écran).
func _emporter() -> void:
	if not _glisse or get_parent() == porteur:
		return
	var ici := global_position
	var garde := custom_minimum_size
	get_parent().remove_child(self)
	porteur.add_child(self)
	custom_minimum_size = garde
	size = garde
	global_position = ici
	_emportee = true


func _relacher(pointeur: Vector2) -> void:
	if not _appui:
		return
	_appui = false
	if _glisse:
		_glisse = false
		z_index = 0
		modulate.a = 1.0
		glisse.emit(id, global_position, true)
		lachee.emit(id, pointeur)
		if _emportee:
			queue_free()  # sa fenêtre la redessine (ou le bureau la pose ailleurs)
		return
	if bouton.get_global_rect().has_point(pointeur):
		lancee.emit(id)
