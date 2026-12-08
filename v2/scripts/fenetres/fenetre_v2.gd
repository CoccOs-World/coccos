## CoccOs V2 — une fenêtre du bureau (v2/PLAN_V2.md, marche 1).
##
## La fenêtre ne décide rien d'elle-même : sa place, sa taille, son rang et son état
## (active, agrandie) sont tenus par la couche (couche_fenetres.gd). L'app ne dessine
## rien de tout cela : elle livre un contenu, posé dans `corps`.
##
##   ┌──────────────────────────────────────────────┐
##   │ ●  Nom de l'app                —   ⛶    ✕  │  barre : 60 px (× 1,15 sur Android)
##   ├──────────────────────────────────────────────┤
##   │  le corps : le contenu de l'app              │
##   │                                            ◢ │  poignée de taille
##   └──────────────────────────────────────────────┘
##
## Règles reprises de DesktOop (RES du 07/12) : tout appui dans la fenêtre la met devant
## (fait par la couche) ; un appui sur un bouton de la barre ne la déplace pas ; le
## déplacement et la taille s'écoutent sur toute la scène (le doigt sort vite de la barre)
## et se terminent aussi quand le geste est perdu ; on n'enregistre qu'au relâché.
## Règle CoccOs gardée : la fenêtre reste ENTIÈRE dans la zone de bureau (pas de débordement).
extends Control

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Degrade := preload("res://v2/scripts/degrade_v2.gd")

## Un geste de déplacement ou de taille vient de finir : la couche enregistre.
signal geste_fini(fenetre: Control)
signal fermer_demande(fenetre: Control)
signal agrandir_demande(fenetre: Control)
signal reduire_demande(fenetre: Control)

const HAUTEUR_BARRE := 60
const COTE_BOUTON := 44
const COTE_POIGNEE := 30
const RAYON := 18

var id := ""
var titre := ""
## La couleur de l'app : le point de la barre quand la fenêtre est active.
var couleur := Style.ACCENT
var echelle := 1.0
## Réglage adulte (« fenêtres déplaçables », lu par la couche).
var deplacable := false
## Faux en petit écran : la fenêtre est une carte plein écran, sans poignée ni « agrandir ».
var libre := true
var active := false
var agrandie := false
## La géométrie d'avant l'agrandissement : « un agrandissement sans retour est une perte ».
var avant := Rect2()
## Le rectangle où la fenêtre doit rester (la zone de bureau), posé par la couche.
var scene := Rect2()
## Là où l'app pose son contenu.
var corps: MarginContainer

var _cadre: PanelContainer
## Derrière le cadre : l'ombre longue et diffuse, puis le halo d'accent de la fenêtre active.
var _ombre_longue: Panel
var _halo: Panel
var _barre: PanelContainer
## Le fond de la barre : uni derrière, voile d'accent qui part du coin quand la fenêtre est active.
var _fond_barre: ColorRect
var _point: Panel
var _titre: Label
var _bouton_agrandir: Button
var _poignee: Control
var _geste := ""            # "" | "deplacer" | "taille"
var _depart_pointeur := Vector2.ZERO
var _depart_rect := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for nom in ["_ombre_longue", "_halo"]:
		var p := Panel.new()
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		set(nom, p)
	_cadre = PanelContainer.new()
	_cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cadre.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_cadre)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 0)
	_cadre.add_child(pile)
	pile.add_child(_creer_barre())
	corps = MarginContainer.new()
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.clip_contents = true
	for cote in ["left", "right", "top", "bottom"]:
		corps.add_theme_constant_override("margin_" + cote, 12)
	pile.add_child(corps)
	_poignee = Control.new()
	_poignee.custom_minimum_size = Vector2.ONE * roundi(COTE_POIGNEE * echelle)
	_poignee.size = _poignee.custom_minimum_size
	_poignee.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_poignee.position = size - _poignee.size
	_poignee.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	_poignee.tooltip_text = Langues.t("fenetre_taille")
	_poignee.draw.connect(_dessiner_poignee)
	_poignee.gui_input.connect(_sur_poignee)
	add_child(_poignee)
	resized.connect(func() -> void: _poignee.position = size - _poignee.size)
	rafraichir()


func _creer_barre() -> Control:
	_barre = PanelContainer.new()
	_barre.mouse_filter = Control.MOUSE_FILTER_STOP
	_barre.gui_input.connect(_sur_barre)
	_barre.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_fond_barre = Degrade.new()
	_barre.add_child(_fond_barre)
	var cote := roundi(COTE_BOUTON * echelle)
	@warning_ignore("integer_division")
	var marge_v := (roundi(HAUTEUR_BARRE * echelle) - cote) / 2
	var marge := MarginContainer.new()
	marge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marge.add_theme_constant_override("margin_left", 18)
	marge.add_theme_constant_override("margin_right", 10)
	marge.add_theme_constant_override("margin_top", marge_v)
	marge.add_theme_constant_override("margin_bottom", marge_v)
	_barre.add_child(marge)
	var ligne := HBoxContainer.new()
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.add_theme_constant_override("separation", 12)
	marge.add_child(ligne)
	_point = Panel.new()
	_point.custom_minimum_size = Vector2(16, 16)
	_point.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_point.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.add_child(_point)
	_titre = Style.libelle(titre, 26, Style.ENCRE_BARRE)
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_titre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_titre.clip_text = true
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.add_child(_titre)
	var reduire := _bouton_barre(cote, Style.BOUTON, _IconeReduire.new())
	reduire.name = "reduire"
	reduire.tooltip_text = Langues.t("fenetre_reduire")
	reduire.pressed.connect(func() -> void: reduire_demande.emit(self))
	ligne.add_child(reduire)
	_bouton_agrandir = _bouton_barre(cote, Style.BOUTON, _IconeAgrandir.new())
	_bouton_agrandir.pressed.connect(func() -> void: agrandir_demande.emit(self))
	ligne.add_child(_bouton_agrandir)
	var fermer := _bouton_barre(cote, Style.FERMER, _IconeCroix.new())
	fermer.tooltip_text = Langues.t("fenetre_fermer")
	fermer.pressed.connect(func() -> void: fermer_demande.emit(self))
	ligne.add_child(fermer)
	return _barre


func _bouton_barre(cote: int, fond: Color, icone: Control) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(cote, cote)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_to_group(&"au_doigt")  # Android : prise au doigt (comme la croix V1, cf. visee_pointe.gd)
	var rayon := ceili(cote / 2.0)
	b.add_theme_stylebox_override("normal", Style.boite(fond, Style.TRAIT if fond == Style.BOUTON else fond, 2, rayon, 0))
	b.add_theme_stylebox_override("hover", Style.boite(fond.lightened(0.08), Style.ACCENT, 2, rayon, 0))
	b.add_theme_stylebox_override("pressed", Style.boite(fond.darkened(0.1), Style.ACCENT, 3, rayon, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	icone.set_anchors_preset(Control.PRESET_FULL_RECT)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icone)
	return b


## Redessine l'état : active ou derrière, agrandie ou non, libre ou carte plein écran.
func rafraichir() -> void:
	if not is_inside_tree() or _cadre == null:
		return
	_titre.text = titre
	var rayon := RAYON if libre else 0
	# La fenêtre active se reconnaît à trois signes à la fois (DesktOop §5.3) : 1) sa bordure prend
	# l'accent ; 2) un halo d'accent s'ajoute à son ombre ; 3) sa barre porte un voile d'accent qui
	# part du coin. Les fenêtres de derrière restent plates. Les deux premiers signes et le voile
	# demeurent même relief coupé : ils disent OÙ l'on tape ; seuls l'ombre et le halo se dosent.
	var bord := Style.SURFACE.lerp(Style.ACCENT, 0.7) if active else Style.TRAIT
	var cadre := Style.boite(Style.SURFACE, bord, 3 if active else 2, rayon, 0)
	_cadre.add_theme_stylebox_override("panel", Style.ombre(cadre, "fenetre", 0))
	_ombre_longue.add_theme_stylebox_override("panel",
		Style.ombre(Style.boite(Style.SURFACE, Color.TRANSPARENT, 0, rayon, 0), "fenetre", 1))
	var halo := Style.halo()
	var boite_halo := Style.boite(Style.SURFACE, Color.TRANSPARENT, 0, rayon, 0)
	boite_halo.shadow_size = halo["flou"]
	boite_halo.shadow_color = halo["couleur"]
	_halo.add_theme_stylebox_override("panel", boite_halo)
	_halo.visible = active and halo["flou"] > 0
	if Style.BARRE_DE_L_APP:
		# Thème CoccOs : la barre est dans la couleur de l'app (V1) ; l'active s'éclaire depuis le coin.
		if active:
			_fond_barre.peindre(couleur.lightened(0.22), couleur, 160.0, 0.6)
		else:
			_fond_barre.peindre(couleur.darkened(0.08), couleur.darkened(0.08))
	elif active:
		_fond_barre.peindre(Style.BARRE_VIVE.lerp(Style.ACCENT, 0.22), Style.BARRE_VIVE, 160.0, 0.6)
	else:
		_fond_barre.peindre(Style.BARRE, Style.BARRE)
	_fond_barre.arrondir(maxf(rayon - 3, 0), 0)
	_fond_barre.filet(Style.TRAIT, 2)
	var point := Style.ENCRE_BARRE if Style.BARRE_DE_L_APP else (couleur if active else Style.ENCRE_2.lightened(0.3))
	_point.add_theme_stylebox_override("panel", Style.boite(point, Color.TRANSPARENT, 0, 8, 0))
	_barre.mouse_default_cursor_shape = Control.CURSOR_MOVE if _peut_deplacer() else Control.CURSOR_ARROW
	_bouton_agrandir.visible = libre
	_bouton_agrandir.tooltip_text = Langues.t("fenetre_rendre_taille" if agrandie else "fenetre_agrandir")
	(_bouton_agrandir.get_child(0) as _IconeAgrandir).agrandie = agrandie
	_bouton_agrandir.get_child(0).queue_redraw()
	_poignee.visible = libre and not agrandie


func _peut_deplacer() -> bool:
	return deplacable and libre and not agrandie


# --- Les deux gestes ------------------------------------------------------------------------

func _sur_barre(event: InputEvent) -> void:
	var bouton := event as InputEventMouseButton
	if bouton and bouton.button_index == MOUSE_BUTTON_LEFT and bouton.pressed and _peut_deplacer():
		_commencer("deplacer", bouton.global_position)
		accept_event()


func _sur_poignee(event: InputEvent) -> void:
	var bouton := event as InputEventMouseButton
	if bouton and bouton.button_index == MOUSE_BUTTON_LEFT and bouton.pressed and libre and not agrandie:
		_commencer("taille", bouton.global_position)
		accept_event()


func _commencer(geste: String, pointeur: Vector2) -> void:
	_geste = geste
	_depart_pointeur = pointeur
	_depart_rect = Rect2(position, size)


## Le mouvement et le relâché s'écoutent sur toute la scène : le pointeur sort de la barre
## dès qu'on va vite. Le doigt levé ailleurs (toucher relâché) termine aussi le geste.
func _input(event: InputEvent) -> void:
	if _geste == "":
		return
	var mouvement := event as InputEventMouseMotion
	if mouvement:
		suivre(mouvement.global_position)
		get_viewport().set_input_as_handled()
		return
	var bouton := event as InputEventMouseButton
	if bouton and bouton.button_index == MOUSE_BUTTON_LEFT and not bouton.pressed:
		terminer()
		get_viewport().set_input_as_handled()
		return
	var doigt := event as InputEventScreenTouch
	if doigt and not doigt.pressed:
		terminer()


## Le geste suit le pointeur (appelé par _input ; public pour les preuves).
func suivre(pointeur: Vector2) -> void:
	var ecart := pointeur - _depart_pointeur
	if _geste == "deplacer":
		position = borner_position(_depart_rect.position + ecart, size)
	elif _geste == "taille":
		var plafond := scene.end - position
		size = Vector2(clampf(_depart_rect.size.x + ecart.x, minimum().x, plafond.x),
			clampf(_depart_rect.size.y + ecart.y, minimum().y, plafond.y))


## Fin du geste : on enregistre une seule fois, au relâché.
func terminer() -> void:
	if _geste == "":
		return
	_geste = ""
	geste_fini.emit(self)


## La fenêtre reste entière dans la zone de bureau.
func borner_position(voulue: Vector2, taille: Vector2) -> Vector2:
	return Vector2(clampf(voulue.x, scene.position.x, maxf(scene.position.x, scene.end.x - taille.x)),
		clampf(voulue.y, scene.position.y, maxf(scene.position.y, scene.end.y - taille.y)))


func minimum() -> Vector2:
	return Vector2(320, 240) * echelle


func _notification(what: int) -> void:
	# Le système a pris la main (fenêtre perdue, appli en arrière-plan) : on lâche le geste.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_MOUSE_EXIT:
		terminer()


func _dessiner_poignee() -> void:
	var s := _poignee.size
	var c := Style.ENCRE_2
	for i in 2:
		var d := 8.0 + i * 8.0
		_poignee.draw_line(Vector2(s.x - 5, s.y - 5 - d), Vector2(s.x - 5 - d, s.y - 5), c, 2.5, true)


## La croix (dessin de la V1), dans l'encre de la croix.
class _IconeCroix extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var u := minf(size.x, size.y) * 0.22
		draw_line(c + Vector2(-u, -u), c + Vector2(u, u), Style.SUR_FERMER, 5.0)
		draw_line(c + Vector2(-u, u), c + Vector2(u, -u), Style.SUR_FERMER, 5.0)


## Réduire : un trait en bas.
class _IconeReduire extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var u := minf(size.x, size.y) * 0.2
		draw_line(c + Vector2(-u, u * 0.6), c + Vector2(u, u * 0.6), Style.ENCRE, 3.5)


## Agrandir : un carré ; rendre la taille : deux carrés décalés.
class _IconeAgrandir extends Control:
	var agrandie := false

	func _draw() -> void:
		var c := size / 2.0
		var u := minf(size.x, size.y) * 0.2
		var trait_ := Style.ENCRE
		if agrandie:
			draw_rect(Rect2(c + Vector2(-u + 4, -u - 3), Vector2(u * 2 - 3, u * 2 - 3)), trait_, false, 2.5)
			draw_rect(Rect2(c + Vector2(-u - 2, -u + 3), Vector2(u * 2 - 3, u * 2 - 3)), Style.BOUTON, true)
			draw_rect(Rect2(c + Vector2(-u - 2, -u + 3), Vector2(u * 2 - 3, u * 2 - 3)), trait_, false, 2.5)
		else:
			draw_rect(Rect2(c - Vector2(u, u), Vector2(u, u) * 2), trait_, false, 3.0)
