## Les ballons-mots — comprendre et lire (spec : DOCS/specs/spec-ballons-mots.md,
## 2026-12-03). On part d'un jeu aimé, Les ballons : la voix dit un mot, des
## ballons montent en portant des VIGNETTES du classeur, l'enfant éclate le bon.
##
##   - le bon ballon   → confettis, la voix redit le mot, la vignette (image ET
##                       mot écrit) grandit un instant au centre
##   - un autre ballon → il s'en va par le haut : ni son, ni rouge
##   - le bon, manqué  → il revient par le bas tant qu'il n'est pas éclaté
## Aucun chrono : les ballons montent lentement, le modèle reste affiché, et le
## haut-parleur redit le mot autant de fois qu'on veut.
##
## Trois PALIERS — la difficulté suit le succès, jamais le temps :
##   1 comprendre       la voix dit le mot, qui est aussi ÉCRIT ; les ballons portent
##                      des IMAGES (demande de Freddy, 05-12 : le mot se lit dès le début)
##   2 lire avec appui  le modèle montre l'image et la voix dit le mot ; les
##                      ballons portent des MOTS ÉCRITS
##   3 lire             le modèle est un MOT ÉCRIT, sans voix ; les ballons
##                      portent des images ; la voix vient après la réussite
## Dans un palier, on commence à 2 ballons, puis 3, puis 4. Quatre réussites
## DU PREMIER COUP de suite font monter d'un cran ; deux manches de suite où il
## a fallu chercher en retirent un ballon, sans rien dire. Le palier ne redescend pas.
##
## Le vocabulaire vient de la bibliothèque de vignettes
## (scripts/commun/bibliotheque.gd). L'adulte peut le limiter à certains tags :
## user://config.cfg, [ballons_mots] tags.
## Le journal des réussites ne note que les réussites du premier coup.
##
## Jeu AUTONOME (patron du puzzle) : son dossier porte ses briques (ballon,
## confettis, curseur, sons). Il ne demande au bureau que ses services communs
## — fond, voix, classeur, journal — et d'y revenir à la croix.
extends Control

const Fond := preload("res://scripts/fond.gd")
const Voix := preload("res://scripts/voix.gd")
const Lancement := preload("res://scripts/lancement.gd")
const ViseePointe := preload("res://scripts/visee_pointe.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Banque := preload("res://scripts/classeur/banque.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Reussites := preload("res://scripts/commun/reussites.gd")
const CHEMIN_BUREAU := "res://scenes/bureau.tscn"
const CHEMIN_PROGRESSION := "user://ballons_mots.cfg"
const ID_JEU := "ballons_mots"

const COULEURS_BALLONS: Array[Color] = [
	Color(0.95, 0.35, 0.35), Color(1.0, 0.65, 0.2), Color(1.0, 0.85, 0.25),
	Color(0.4, 0.8, 0.4), Color(0.35, 0.65, 0.95), Color(0.75, 0.5, 0.95),
	Color(1.0, 0.55, 0.75),
]
const COULEUR_BOUTON_QUITTER := Color(0.85, 0.35, 0.30)
const COULEUR_DIRE := Color(0.32, 0.58, 0.45)
const COULEUR_MODELE := Color(0.13, 0.17, 0.28, 0.92)
const PALIER_MAX := 3
const CHOIX_MIN := 2
const CHOIX_MAX := 4
const SERIE_POUR_MONTER := 4
const AIDES_POUR_ALLEGER := 2
const PAUSE_APRES_REUSSITE := 2.2  # s : le temps de voir la vignette et d'entendre le mot

var _Ballon: GDScript
var _Confetti: GDScript
var _Curseur: GDScript
var _Sons: GDScript

var _calque_ballons: Node2D
var _calque_effets: Node2D
var _curseur: Node2D
var _lecteurs := {}

var _vocabulaire: Array = []   # [{id, mot, texture}]
var _recents: Array = []       # ids des dernières cibles (pas deux fois de suite le même mot)
var _cible := {}
var _ballons: Array = []
var _premier_essai := true
var _manche_ouverte := false

var _palier := 1
var _choix := CHOIX_MIN
var _serie := 0
var _aides := 0

var _modele: PanelContainer
var _modele_image: TextureRect
var _modele_mot: Label
var _modele_dire: Button
var _fete: Control = null


func _ready() -> void:
	_charger_briques()
	Fond.appliquer(self)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_lire_progression()

	# Ordre d'affichage : ballons < confettis < modèle/bouton < curseur (dessus)
	_calque_ballons = Node2D.new()
	add_child(_calque_ballons)
	_calque_effets = Node2D.new()
	add_child(_calque_effets)
	_creer_modele()
	_creer_bouton_quitter()

	_curseur = _Curseur.new()
	add_child(_curseur)
	_curseur.position = get_viewport().get_mouse_position()
	var visee: Node = ViseePointe.new()
	visee.curseur = _curseur
	add_child(visee)

	_creer_lecteurs()
	Voix.amorcer()

	_vocabulaire = _lire_vocabulaire()
	if _vocabulaire.size() < CHOIX_MIN:
		# Classeur sans assez de vignettes illustrées : le jeu n'a rien à montrer
		push_warning("Ballons-mots : il faut au moins %d vignettes avec image dans le classeur." % CHOIX_MIN)
		_quitter.call_deferred()
		return
	get_tree().create_timer(0.4).timeout.connect(_nouvelle_manche)


func _charger_briques() -> void:
	var dossier: String = (get_script() as GDScript).resource_path.get_base_dir()
	_Ballon = load(dossier + "/ballon_vignette.gd")
	_Confetti = load(dossier + "/confetti.gd")
	_Curseur = load(dossier + "/curseur.gd")
	_Sons = load(dossier + "/sons.gd")


func _creer_lecteurs() -> void:
	var flux := {"pop": _Sons.pop_ballon(), "clic": _Sons.petit_clic()}
	for nom in flux:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux[nom]
		lecteur.max_polyphony = 4
		add_child(lecteur)
		_lecteurs[nom] = lecteur


# --- Vocabulaire : les vignettes du classeur -----------------------------------

## Les vignettes de la BIBLIOTHÈQUE qui ont une image, limitées aux tags choisis
## par l'adulte ([ballons_mots] tags ; aucun = toutes) — « découvrons le repas »,
## c'est ce jeu limité au tag « repas ». Sans bibliothèque (ou trop petite), le
## jeu se rabat sur le classeur personnel de l'enfant.
func _lire_vocabulaire() -> Array:
	var tags_voulus: Array = Array(PinConfig.lire_option(ID_JEU, "tags", []))
	var liste := []
	var vus := {}
	for fiche in Bibliotheque.vignettes():
		if not tags_voulus.is_empty() and not (fiche["tags"] as Array).any(
				func(t: String) -> bool: return t in tags_voulus):
			continue
		var image := Bibliotheque.texture(fiche["id"])
		if image == null or vus.has(String(fiche["mot"]).to_lower()):
			continue
		vus[String(fiche["mot"]).to_lower()] = true
		liste.append({"id": fiche["id"], "mot": fiche["mot"], "texture": image})
	if liste.size() >= CHOIX_MIN:
		return liste
	return _lire_classeur_personnel()


## Le classeur personnel de l'enfant : ses vignettes qui ont une image ET un mot,
## dans les catégories choisies par l'adulte (aucune choisie = toutes).
func _lire_classeur_personnel() -> Array:
	var banque: RefCounted = Banque.charger()
	var voulues: Array = Array(PinConfig.lire_option(ID_JEU, "categories", []))
	var liste := []
	var vus := {}
	for id in banque.ids_vignettes():
		var mot: String = banque.mot(id).strip_edges()
		if mot == "" or vus.has(mot.to_lower()):
			continue
		if not voulues.is_empty():
			var dedans := false
			for tag in banque.tags(id):
				if tag in voulues:
					dedans = true
					break
			if not dedans:
				continue
		var texture: ImageTexture = banque.texture(id)
		if texture == null:
			continue
		vus[mot.to_lower()] = true
		liste.append({"id": id, "mot": mot, "texture": texture})
	return liste


# --- Progression (retenue d'une fois sur l'autre) -------------------------------

func _lire_progression() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CHEMIN_PROGRESSION) != OK:
		return
	_palier = clampi(int(cfg.get_value("progression", "palier", 1)), 1, PALIER_MAX)
	_choix = clampi(int(cfg.get_value("progression", "choix", CHOIX_MIN)), CHOIX_MIN, CHOIX_MAX)


func _retenir_progression() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progression", "palier", _palier)
	cfg.set_value("progression", "choix", _choix)
	cfg.save(CHEMIN_PROGRESSION)


## La difficulté suit le succès : une réussite du premier coup nourrit la série ;
## une manche où il a fallu chercher la remet à zéro et, à la deuxième de suite,
## retire un ballon. Le palier, lui, ne redescend jamais.
func _avancer(du_premier_coup: bool) -> void:
	if du_premier_coup:
		_aides = 0
		_serie += 1
		if _serie >= SERIE_POUR_MONTER:
			_serie = 0
			if _choix < CHOIX_MAX:
				_choix += 1
			elif _palier < PALIER_MAX:
				_palier += 1
				_choix = CHOIX_MIN
	else:
		_serie = 0
		_aides += 1
		if _aides >= AIDES_POUR_ALLEGER:
			_aides = 0
			_choix = maxi(CHOIX_MIN, _choix - 1)
	_retenir_progression()


# --- Une manche ----------------------------------------------------------------

func _nouvelle_manche() -> void:
	if not is_inside_tree():
		return
	_vider_manche()
	var nombre := mini(_choix, _vocabulaire.size())
	# La cible : un mot qui n'a pas servi aux dernières manches
	var candidats := _vocabulaire.filter(func(v: Dictionary) -> bool: return not (v["id"] in _recents))
	if candidats.is_empty():
		candidats = _vocabulaire
	_cible = candidats.pick_random()
	_recents.append(_cible["id"])
	while _recents.size() > mini(3, _vocabulaire.size() - 1):
		_recents.pop_front()
	# Les autres ballons : des mots différents, tirés au hasard
	var autres := _vocabulaire.filter(func(v: Dictionary) -> bool: return v["id"] != _cible["id"])
	autres.shuffle()
	var portes := [_cible]
	portes.append_array(autres.slice(0, nombre - 1))
	portes.shuffle()

	var taille := get_viewport_rect().size
	var couleurs := COULEURS_BALLONS.duplicate()
	couleurs.shuffle()
	var etages := range(portes.size())
	etages.shuffle()
	for i in portes.size():
		var ballon: Node2D = _Ballon.new()
		ballon.fiche = portes[i]
		ballon.couleur = couleurs[i % couleurs.size()]
		ballon.vitesse = randf_range(52.0, 66.0)
		ballon.frequence = randf_range(0.7, 1.2)
		ballon.hauteur_ecran = taille.y
		if _palier == 2:
			ballon.mot = portes[i]["mot"]
		else:
			ballon.image = portes[i]["texture"]
		ballon.position = Vector2(
			taille.x * float(i + 1) / float(portes.size() + 1),
			taille.y + ballon.rayon * 2.2 + 20.0 + 110.0 * float(etages[i]))
		_calque_ballons.add_child(ballon)
		_ballons.append(ballon)

	_premier_essai = true
	_manche_ouverte = true
	_montrer_modele()
	if _palier < 3:
		_dire_le_mot()


func _vider_manche() -> void:
	for ballon in _ballons:
		if is_instance_valid(ballon):
			ballon.queue_free()
	_ballons = []
	if _fete != null and is_instance_valid(_fete):
		_fete.queue_free()
	_fete = null


func _dire_le_mot() -> void:
	if not _cible.is_empty():
		Voix.dire(self, _cible["mot"], "phrases")


# --- Le modèle, en haut : ce qu'il faut trouver ---------------------------------

func _creer_modele() -> void:
	_modele = PanelContainer.new()
	_modele.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_modele.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_modele.position.y = 14.0
	var style := StyleBoxFlat.new()
	style.bg_color = COULEUR_MODELE
	style.set_corner_radius_all(26)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_modele.add_theme_stylebox_override("panel", style)
	_modele.visible = false
	add_child(_modele)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 18)
	_modele.add_child(ligne)

	_modele_image = TextureRect.new()
	_modele_image.custom_minimum_size = Vector2(112, 112)
	_modele_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_modele_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ligne.add_child(_modele_image)

	_modele_mot = Label.new()
	_modele_mot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_modele_mot.add_theme_font_size_override("font_size", 64)
	_modele_mot.add_theme_color_override("font_color", Color.WHITE)
	ligne.add_child(_modele_mot)

	# Haut-parleur : réentendre le mot, autant de fois qu'on veut
	_modele_dire = Button.new()
	_modele_dire.custom_minimum_size = Vector2(112, 112)
	_modele_dire.focus_mode = Control.FOCUS_NONE
	for etat in ["normal", "hover", "pressed", "focus"]:
		var style_btn := StyleBoxFlat.new()
		style_btn.bg_color = COULEUR_DIRE
		if etat == "hover":
			style_btn.bg_color = COULEUR_DIRE.lightened(0.15)
		elif etat == "pressed":
			style_btn.bg_color = COULEUR_DIRE.darkened(0.15)
		style_btn.set_corner_radius_all(28)
		_modele_dire.add_theme_stylebox_override(etat, style_btn)
	var icone := _IconeHautParleur.new()
	icone.set_anchors_preset(Control.PRESET_FULL_RECT)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modele_dire.add_child(icone)
	_modele_dire.add_to_group(&"au_doigt")
	_modele_dire.pressed.connect(_dire_le_mot)
	ligne.add_child(_modele_dire)


## Palier 1 : le mot écrit et le haut-parleur. Palier 2 : l'image et le haut-parleur
## (le mot est sur les ballons). Palier 3 : le mot écrit, sans voix.
func _montrer_modele() -> void:
	_modele_image.visible = _palier == 2
	_modele_image.texture = _cible["texture"] if _palier == 2 else null
	_modele_mot.visible = _palier != 2
	_modele_mot.text = _cible["mot"] if _palier != 2 else ""
	_modele_dire.visible = _palier < 3
	_modele.visible = true
	_modele.reset_size.call_deferred()


# --- Gestes ---------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_quitter()
		return
	if event is InputEventMouseMotion:
		_curseur.position = event.position
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			_curseur.position = event.position
		_clic_gauche(event.position)


func _sur_un_bouton(ou: Vector2) -> bool:
	for noeud in get_tree().get_nodes_in_group(&"au_doigt"):
		if noeud is Control and is_ancestor_of(noeud) and (noeud as Control).is_visible_in_tree() \
				and (noeud as Control).get_global_rect().has_point(ou):
			return true
	return false


func _clic_gauche(ou: Vector2) -> void:
	_curseur.pulser()
	if _sur_un_bouton(ou):
		return  # le haut-parleur et la croix font leur travail eux-mêmes
	if _manche_ouverte:
		for i in range(_ballons.size() - 1, -1, -1):
			var ballon: Node2D = _ballons[i]
			if is_instance_valid(ballon) and ballon.contient(ou):
				if ballon.fiche["id"] == _cible["id"]:
					_reussir(ballon)
				else:
					_ecarter(ballon)
				return
	# Clic dans le vide : petit scintillement — jamais punitif
	_lecteurs["clic"].play()
	for i in 4:
		_poser_confetti(ou, Color(1.0, 0.95, 0.7), randf_range(6.0, 10.0), 90.0)


## Ce n'était pas le bon : il s'en va, sans rien dire. La manche continue avec
## un ballon de moins — et ne comptera pas comme une réussite du premier coup.
func _ecarter(ballon: Node2D) -> void:
	_premier_essai = false
	ballon.s_envoler()
	_ballons.erase(ballon)


func _reussir(ballon: Node2D) -> void:
	_manche_ouverte = false
	_lecteurs["pop"].play()
	var couleur: Color = ballon.couleur
	for i in 16:
		_poser_confetti(ballon.position,
			[couleur, couleur.lightened(0.3), Color.WHITE].pick_random(),
			randf_range(8.0, 16.0), randf_range(180.0, 420.0))
	ballon.queue_free()
	_ballons.erase(ballon)
	for autre in _ballons:
		if is_instance_valid(autre):
			autre.s_envoler()
	_ballons = []
	_modele.visible = false
	_feter()
	_dire_le_mot()
	if _premier_essai:
		Reussites.noter(ID_JEU, "comprendre" if _palier == 1 else "lire", _palier)
	_avancer(_premier_essai)
	get_tree().create_timer(PAUSE_APRES_REUSSITE).timeout.connect(_nouvelle_manche)


## La vignette trouvée, en grand au centre : son image ET son mot écrit, pendant
## que la voix le dit — l'image, le mot et le son s'associent.
func _feter() -> void:
	var carte := PanelContainer.new()
	carte.set_anchors_preset(Control.PRESET_CENTER)
	carte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	carte.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.98, 0.97, 0.92)
	style.set_corner_radius_all(32)
	style.set_content_margin_all(22)
	carte.add_theme_stylebox_override("panel", style)
	carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	carte.add_child(colonne)
	var image := TextureRect.new()
	image.texture = _cible["texture"]
	image.custom_minimum_size = Vector2(240, 240)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	colonne.add_child(image)
	var mot := Label.new()
	mot.text = _cible["mot"]
	mot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mot.add_theme_font_size_override("font_size", 56)
	mot.add_theme_color_override("font_color", Color(0.13, 0.17, 0.28))
	colonne.add_child(mot)
	add_child(carte)
	move_child(carte, _calque_effets.get_index() + 1)  # sous la croix et le curseur
	_fete = carte
	carte.scale = Vector2.ONE * 0.4
	carte.pivot_offset = Vector2(142, 180)
	var animation := carte.create_tween()
	animation.tween_property(carte, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _poser_confetti(ou: Vector2, couleur: Color, taille: float, force: float) -> void:
	var confetti: Node2D = _Confetti.new()
	confetti.position = ou
	confetti.couleur = couleur
	confetti.taille = taille
	confetti.vitesse = Vector2.from_angle(randf_range(-PI, 0.0)) * force
	confetti.duree_vie = randf_range(0.6, 1.0)
	_calque_effets.add_child(confetti)


# --- Sortie du jeu ----------------------------------------------------------------

func _creer_bouton_quitter() -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(72, 72)
	btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn.position = Vector2(-88, 16)
	btn.focus_mode = Control.FOCUS_NONE
	for etat in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = COULEUR_BOUTON_QUITTER
		if etat == "hover":
			style.bg_color = COULEUR_BOUTON_QUITTER.lightened(0.15)
		elif etat == "pressed":
			style.bg_color = COULEUR_BOUTON_QUITTER.darkened(0.15)
		style.set_corner_radius_all(36)
		btn.add_theme_stylebox_override(etat, style)
	var icone := _IconeCroixFermer.new()
	icone.set_anchors_preset(Control.PRESET_FULL_RECT)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icone)
	btn.add_to_group(&"au_doigt")
	btn.pressed.connect(_quitter)
	add_child(btn)


func _quitter() -> void:
	Voix.arreter(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# En lancement direct (--app), la croix quitte CoccOs au lieu du retour bureau
	if Lancement.app_directe() == "" and ResourceLoader.exists(CHEMIN_BUREAU):
		get_tree().change_scene_to_file(CHEMIN_BUREAU)
	else:
		get_tree().quit()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		_quitter()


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


class _IconeCroixFermer extends Control:
	func _draw() -> void:
		var centre := size / 2.0
		var u := minf(size.x, size.y) / 2.0
		var bras := u * 0.42
		var epaisseur := u * 0.24
		draw_line(centre + Vector2(-bras, -bras), centre + Vector2(bras, bras), Color.WHITE, epaisseur)
		draw_line(centre + Vector2(-bras, bras), centre + Vector2(bras, -bras), Color.WHITE, epaisseur)
		for coin: Vector2 in [Vector2(-bras, -bras), Vector2(bras, -bras), Vector2(-bras, bras), Vector2(bras, bras)]:
			draw_circle(centre + coin, epaisseur / 2.0, Color.WHITE)
