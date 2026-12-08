## La barre du bureau — écrire pour demander (spec :
## DOCS/specs/spec-barre-du-bureau.md, idée Freddy 2026-12-03 : « on doit
## penser le bureau comme un classeur de communication »).
## Une bande en haut du bureau. L'enfant tape : les lettres s'y écrivent en
## capitales, la voix dit chaque lettre, et les VIGNETTES dont le mot commence
## ainsi arrivent DANS la barre — applications, mots du classeur, vidéos.
## Toucher une vignette, c'est l'obtenir.
##
##   - rien ne correspond → rien ne s'affiche, rien ne sonne ; les lettres restent
##   - Entrée → la première vignette ; s'il n'y en a aucune, la voix lit ce qui
##     est écrit (la barre devient la voix de l'enfant)
##   - haut-parleur → la voix lit ce qui est écrit, toujours
##   - retour arrière → efface une lettre ; croix ou Échap → tout effacer
##
## Le bureau lui passe les touches (`saisir`) et lui fournit l'index des
## vignettes (`fournisseur`, appelé à la première lettre seulement). La barre
## n'ouvre rien elle-même : elle signale la demande, le bureau donne.
extends PanelContainer

## Une vignette a été choisie. `mot_complet` : ce qui était écrit était son mot entier.
signal demandee(fiche: Dictionary, mot_complet: bool)
## La voix a lu ce qui était écrit (texte libre).
signal texte_dit
## Le champ a été touché (le bureau y fait monter le clavier dessiné, au doigt).
signal touchee

const Index := preload("res://scripts/barre/index_barre.gd")
const UIStyle := preload("res://scripts/ui_style.gd")
const IconeBureau := preload("res://scripts/icone_bureau.gd")
const Pictogramme := preload("res://scripts/pictogramme.gd")
const Voix := preload("res://scripts/voix.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")

const COULEUR_BANDE := Color(0.13, 0.17, 0.28, 0.92)   # celle de la barre des tâches
const COULEUR_CHAMP := Color(0.98, 0.97, 0.92)         # crème des touches du clavier dessiné
const COULEUR_ENCRE := Color(0.13, 0.17, 0.28)
const COULEUR_DIRE := Color(0.32, 0.58, 0.45)          # vert doux du haut-parleur du bureau
const COULEUR_EFFACER := Color(0.40, 0.50, 0.65)       # bleu-gris des boutons effacer
const HAUTEUR_CHAMP := 72.0
const MARGE_ECRAN := 16.0
const MARGE_HAUT := 10.0
const LONGUEUR_MAX := 24
const DELAI_MOT := 1.3  # s : le mot choisi reste un instant avant que la barre se vide

## La place que la barre prend en haut du bureau quand elle est au repos
## (les icônes commencent dessous). Les vignettes, elles, passent par-dessus.
const HAUTEUR_REPOS := 104

## Rend l'index des vignettes : Array de fiches (voir index_barre.gd).
var fournisseur := Callable()
var texte := ""

var _vignettes: Array = []
var _index_charge := false
var _propositions: Array = []
var _label: Label
var _rangee: HFlowContainer
var _cartes: Array = []
var _voix_lettres := true
var _en_attente := false  # un mot vient d'être choisi : la barre va se vider


## La barre est-elle voulue sur cet appareil ? (réglage adulte ; défaut : oui sur
## ordinateur, non sur Android tant qu'elle n'y a pas été éprouvée au doigt)
static func voulue() -> bool:
	return bool(PinConfig.lire_option("interface", "barre_bureau", not OS.has_feature("android")))


func _ready() -> void:
	_voix_lettres = bool(PinConfig.lire_option("interface", "barre_voix_lettres", true))
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	offset_left = MARGE_ECRAN
	offset_right = -MARGE_ECRAN
	offset_top = MARGE_HAUT
	var fond := UIStyle.creer_style(COULEUR_BANDE, 26)
	fond.content_margin_left = 12
	fond.content_margin_right = 12
	fond.content_margin_top = 10
	fond.content_margin_bottom = 10
	add_theme_stylebox_override("panel", fond)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	add_child(colonne)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	colonne.add_child(ligne)

	# Le champ : une plaque claire où s'écrivent les lettres, avec le clavier en emblème
	var champ := PanelContainer.new()
	champ.custom_minimum_size = Vector2(0, HAUTEUR_CHAMP)
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style_champ := UIStyle.creer_style(COULEUR_CHAMP, 20)
	style_champ.content_margin_left = 14
	style_champ.content_margin_right = 14
	champ.add_theme_stylebox_override("panel", style_champ)
	champ.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			touchee.emit())
	ligne.add_child(champ)

	var dans_champ := HBoxContainer.new()
	dans_champ.add_theme_constant_override("separation", 14)
	dans_champ.mouse_filter = Control.MOUSE_FILTER_IGNORE
	champ.add_child(dans_champ)

	var plaque := Panel.new()
	plaque.custom_minimum_size = Vector2(52, 52)
	plaque.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel", UIStyle.creer_style(Color(0.25, 0.75, 0.50), 14))
	var embleme: Control = Pictogramme.new()
	embleme.id = "clavier"
	embleme.couleur_creux = Color(0.25, 0.75, 0.50).darkened(0.25)
	embleme.set_anchors_preset(Control.PRESET_FULL_RECT)
	embleme.offset_left = 7
	embleme.offset_top = 7
	embleme.offset_right = -7
	embleme.offset_bottom = -7
	plaque.add_child(embleme)
	dans_champ.add_child(plaque)

	_label = Label.new()
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.clip_text = true
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 46)
	_label.add_theme_color_override("font_color", COULEUR_ENCRE)
	dans_champ.add_child(_label)

	ligne.add_child(_creer_bouton(_IconeHautParleur.new(), COULEUR_DIRE, dire_le_texte))
	ligne.add_child(_creer_bouton(_IconeCroix.new(), COULEUR_EFFACER, vider))

	# Les vignettes arrivent DANS la barre, sous le champ (cachées tant qu'il n'y en a pas)
	# (elles passent à la ligne d'elles-mêmes : deux rangées au plus, cf. index_barre.gd)
	_rangee = HFlowContainer.new()
	_rangee.alignment = FlowContainer.ALIGNMENT_CENTER
	_rangee.add_theme_constant_override("h_separation", 12)
	_rangee.add_theme_constant_override("v_separation", 12)
	_rangee.visible = false
	colonne.add_child(_rangee)
	# Les vignettes passent à la ligne après la mise en page : la hauteur se rajuste alors d'elle-même
	minimum_size_changed.connect(func() -> void: _ajuster_hauteur.call_deferred())


func _creer_bouton(icone: Control, couleur: Color, action: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(HAUTEUR_CHAMP, HAUTEUR_CHAMP)
	btn.focus_mode = Control.FOCUS_NONE
	UIStyle.styliser(btn, couleur, 20)
	icone.set_anchors_preset(Control.PRESET_FULL_RECT)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icone)
	btn.add_to_group(&"au_doigt")  # Android : pris au doigt du joueur (cf. visee_pointe.gd)
	btn.pressed.connect(action)
	return btn


# --- Saisie -------------------------------------------------------------------

## Une touche du clavier (physique ou dessiné). Rend vrai si la barre l'a prise :
## le bureau la marque alors traitée. Une barre VIDE laisse passer Entrée, Échap
## et l'espace — ils gardent leur rôle sur le bureau (icône au focus, menus).
func saisir(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return false
	if _en_attente:
		_finir_attente()
	match event.keycode:
		KEY_BACKSPACE:
			if texte == "":
				return false
			texte = texte.substr(0, texte.length() - 1)
			_rafraichir()
			return true
		KEY_ESCAPE:
			if texte == "":
				return false
			vider()
			return true
		KEY_ENTER, KEY_KP_ENTER:
			if texte == "" or event.echo:
				return texte != ""
			valider()
			return true
	if event.unicode == 0 or event.echo:
		return false
	var caractere := char(event.unicode)
	if caractere == " ":
		if texte == "" or texte.ends_with(" "):
			return texte != ""
	elif not _ecrivable(caractere):
		return false
	if texte.length() >= LONGUEUR_MAX:
		return true  # la barre est pleine : la touche est prise, rien ne s'ajoute
	caractere = caractere.to_upper()
	texte += caractere
	_dire_caractere(caractere)
	_rafraichir()
	return true


## Lettre (accentuée ou non), chiffre, apostrophe ou trait d'union.
static func _ecrivable(caractere: String) -> bool:
	if caractere.to_upper() != caractere.to_lower():
		return true
	return caractere.is_valid_int() or caractere in ["'", "’", "-"]


func _dire_caractere(caractere: String) -> void:
	if not _voix_lettres or caractere == " ":
		return
	Voix.dire(self, caractere, "chiffres" if caractere.is_valid_int() else "lettres")


## Entrée : la première vignette ; sans aucune vignette, la voix lit le texte.
func valider() -> void:
	if not _propositions.is_empty():
		choisir(0)
	else:
		dire_le_texte()


## La voix lit ce qui est écrit — la barre parle pour l'enfant.
func dire_le_texte() -> void:
	var a_dire := texte.strip_edges()
	if a_dire == "":
		return
	Voix.dire(self, a_dire.to_lower(), "phrases")
	texte_dit.emit()


## Tout effacer.
func vider() -> void:
	_en_attente = false
	texte = ""
	Voix.arreter(self)
	_rafraichir()


## L'index sera relu à la prochaine lettre (le bureau a changé : logithèque, classeur…).
func oublier_l_index() -> void:
	_index_charge = false
	_vignettes = []


# --- Vignettes ----------------------------------------------------------------

func propositions() -> Array:
	return _propositions


func _charger_index() -> void:
	if _index_charge:
		return
	_index_charge = true
	_vignettes = fournisseur.call() if fournisseur.is_valid() else []


func _rafraichir() -> void:
	_label.text = texte
	if texte.strip_edges() == "":
		_propositions = []
	else:
		_charger_index()
		_propositions = Index.chercher(texte, _vignettes)
	for carte in _cartes:
		_rangee.remove_child(carte)  # sortie tout de suite : elle ne compte plus dans la hauteur
		carte.queue_free()
	_cartes = []
	for i in _propositions.size():
		var carte := _creer_carte(_propositions[i], i)
		_rangee.add_child(carte)
		_cartes.append(carte)
	_rangee.visible = not _propositions.is_empty()
	_ajuster_hauteur.call_deferred()


## La bande reprend sa HAUTEUR naturelle : elle grandit avec ses vignettes, se replie
## sans. Sa largeur, elle, ne bouge jamais — elle tient aux bords de l'écran. (Un
## `reset_size()` repliait AUSSI la largeur : la barre se réduisait à ses trois
## boutons et les lettres tapées n'avaient plus de place — vu par Freddy le 05-12.)
func _ajuster_hauteur() -> void:
	size.y = get_combined_minimum_size().y


## La vignette d'une proposition. Une application garde son icône du bureau ;
## un mot ou une vidéo porte son image et son mot écrit. La première — celle
## qu'Entrée prendra — est soulignée de jaune.
func _creer_carte(fiche: Dictionary, rang: int) -> Control:
	var carte: Control
	if fiche["type"] == "appli":
		var icone: Control = IconeBureau.new()
		icone.id = fiche["id"]
		icone.nom = fiche["nom"]
		icone.couleur = fiche.get("couleur", Color(0.3, 0.5, 0.8))
		icone.picto = fiche.get("picto", "")
		icone.chemin_image = fiche.get("image", "")
		icone.est_dossier = fiche.get("dossier", false)
		icone.lancee.connect(func(_id: String) -> void: choisir(rang))
		icone.add_to_group(&"au_doigt")
		carte = icone
	else:
		var image: Texture2D = fiche.get("texture")
		var vignette := _Vignette.new()
		if fiche.has("vignette"):
			# une vignette de la bibliothèque : son image, et sa bordure à la couleur de sa nature
			image = Bibliotheque.texture(fiche["vignette"])
			vignette.bordure = Bibliotheque.couleur(fiche["vignette"])
		elif image == null and fiche.has("banque"):
			image = fiche["banque"].texture(fiche["banque_id"])
		vignette.mot = fiche["nom"]
		vignette.image = image
		vignette.choisie.connect(func() -> void: choisir(rang))
		carte = vignette
	if rang == 0:
		var cadre := VBoxContainer.new()
		cadre.add_theme_constant_override("separation", 4)
		cadre.add_child(carte)
		var souligne := ColorRect.new()
		souligne.color = UIStyle.COULEUR_FOCUS
		souligne.custom_minimum_size = Vector2(0, 6)
		souligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre.add_child(souligne)
		return cadre
	return carte


## L'enfant prend la vignette de ce rang : la barre signale la demande. Un mot
## du classeur est DIT par la voix et sa vignette rebondit, puis la barre se
## vide ; une application ou une vidéo s'ouvre (c'est le bureau qui donne).
func choisir(rang: int) -> void:
	if rang < 0 or rang >= _propositions.size() or _en_attente:
		return
	var fiche: Dictionary = _propositions[rang]
	var complet := Index.est_exact(Index.normaliser(texte), fiche)
	if fiche["type"] == "mot":
		Voix.dire(self, fiche["nom"], "phrases")
		_rebondir(_cartes[rang])
		_en_attente = true
		get_tree().create_timer(DELAI_MOT).timeout.connect(func() -> void:
			if _en_attente:
				_finir_attente())
		demandee.emit(fiche, complet)
		return
	texte = ""
	_rafraichir()
	demandee.emit(fiche, complet)


func _finir_attente() -> void:
	_en_attente = false
	texte = ""
	_rafraichir()


func _rebondir(carte: Control) -> void:
	if not is_instance_valid(carte):
		return
	carte.pivot_offset = carte.size / 2.0
	var animation := carte.create_tween()
	animation.tween_property(carte, "scale", Vector2.ONE * 1.18, 0.12)
	animation.tween_property(carte, "scale", Vector2.ONE, 0.30) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Vignette d'un mot ou d'une vidéo : l'image sur une plaque claire, le mot
## écrit dessous — même gabarit qu'une icône du bureau.
class _Vignette extends VBoxContainer:
	signal choisie

	const UIStyle := preload("res://scripts/ui_style.gd")

	var mot := ""
	var image: Texture2D = null
	var bordure := Color(0, 0, 0, 0)  # transparente = pas de bordure (vidéo, vignette personnelle)

	func _ready() -> void:
		custom_minimum_size = Vector2(150, 0)
		add_theme_constant_override("separation", 6)
		var centre := CenterContainer.new()
		add_child(centre)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(104, 104)
		btn.focus_mode = Control.FOCUS_NONE
		UIStyle.styliser(btn, Color(0.98, 0.97, 0.92), 24)
		if bordure.a > 0.0:
			for etat in ["normal", "hover", "pressed"]:
				var style: StyleBoxFlat = btn.get_theme_stylebox(etat).duplicate()
				style.set_border_width_all(5)
				style.border_color = bordure
				btn.add_theme_stylebox_override(etat, style)
		btn.add_to_group(&"au_doigt")
		centre.add_child(btn)
		if image != null:
			var affichage := TextureRect.new()
			affichage.texture = image
			affichage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			affichage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			affichage.set_anchors_preset(Control.PRESET_FULL_RECT)
			affichage.offset_left = 8
			affichage.offset_top = 8
			affichage.offset_right = -8
			affichage.offset_bottom = -8
			affichage.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(affichage)
		var libelle := Label.new()
		libelle.text = mot
		libelle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		libelle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		libelle.add_theme_font_size_override("font_size", 24)
		libelle.add_theme_color_override("font_color", Color.WHITE)
		libelle.add_theme_color_override("font_outline_color", Color(0.10, 0.12, 0.10))
		libelle.add_theme_constant_override("outline_size", 6)
		add_child(libelle)
		btn.pressed.connect(func() -> void: choisie.emit())


## Haut-parleur blanc : « dis ce que j'ai écrit ».
class _IconeHautParleur extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var u := minf(size.x, size.y) / 2.0
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-u * 0.50, -u * 0.16), c + Vector2(-u * 0.24, -u * 0.16),
			c + Vector2(u * 0.06, -u * 0.44), c + Vector2(u * 0.06, u * 0.44),
			c + Vector2(-u * 0.24, u * 0.16), c + Vector2(-u * 0.50, u * 0.16),
		]), Color.WHITE)
		draw_arc(c + Vector2(u * 0.10, 0.0), u * 0.26, -PI / 3.5, PI / 3.5, 12, Color.WHITE, u * 0.10)
		draw_arc(c + Vector2(u * 0.10, 0.0), u * 0.46, -PI / 3.5, PI / 3.5, 14, Color.WHITE, u * 0.10)


## Croix blanche : tout effacer.
class _IconeCroix extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var u := minf(size.x, size.y) / 2.0
		var bras := u * 0.36
		var epaisseur := u * 0.20
		draw_line(c + Vector2(-bras, -bras), c + Vector2(bras, bras), Color.WHITE, epaisseur)
		draw_line(c + Vector2(-bras, bras), c + Vector2(bras, -bras), Color.WHITE, epaisseur)
		for coin: Vector2 in [Vector2(-bras, -bras), Vector2(bras, -bras), Vector2(-bras, bras), Vector2(bras, bras)]:
			draw_circle(c + coin, epaisseur / 2.0, Color.WHITE)
