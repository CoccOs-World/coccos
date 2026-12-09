## Les mots — deuxième jeu clavier (idée Freddy, inspirée par Isabella).
## Un mot de la pictOthèque (la bibliothèque de vignettes), dans la langue
## choisie au bureau V2 (fr, en ou es), s'affiche en tuiles ; l'enfant retape
## ses lettres dans l'ordre :
##   - lettre juste  → la tuile se colore + gerbe d'étoiles + la voix dit la lettre
##   - lettre fausse → rien (ni rouge ni son : la bonne lettre seule fait avancer)
##   - mot complété  → explosion de fleurs + pop joyeux + la voix dit le mot,
##                     puis un nouveau mot arrive (au hasard, différent du courant)
## Le mot est prononcé à son apparition. Aucun échec, aucun chrono, aucun texte.
## La souris garde ses effets (curseur OS, traînée, clics) — cohérence de l'OS.
## En mode tactile, PAS de coccinelle-curseur (décision Fabrice 07-10) : l'enfant
## tape directement les touches du clavier dessiné, sous son doigt.
##
## Sortie : bouton croix (haut droit) ou Échap.
## Activité AUTO-CONTENUE (briques chargées depuis le dossier de CE script).
extends Control

const Fond := preload("res://scripts/fond.gd")
const Voix := preload("res://scripts/voix.gd")
const Tactile := preload("res://scripts/tactile.gd")
const CHEMIN_BUREAU := "res://scenes/bureau.tscn"
const Lancement := preload("res://scripts/lancement.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Carte := preload("res://v2/scripts/carte_v2.gd")
const Drapeau := preload("res://v2/scripts/drapeau_v2.gd")

## Les lettres que l'on tape partout, puis celles qu'ajoute chaque langue.
const LETTRES_COMMUNES := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const LETTRES_EN_PLUS := {
	"fr": "ÉÈÊËÀÂÄÎÏÔÖÙÛÜÇ",
	"en": "",
	"es": "ÑÁÉÍÓÚÜ",
}
## (Freddy, 09/12/2026) La lettre SANS accent remplace toujours la lettre accentuée : un clavier
## sans caractères spéciaux (QWERTY, clavier dessiné de la tablette) tape « BANO » pour BAÑO.
## La lettre accentuée elle-même reste juste, bien sûr.
const SANS_ACCENT := {
	"À": "A", "Â": "A", "Ä": "A", "Á": "A", "É": "E", "È": "E", "Ê": "E", "Ë": "E",
	"Î": "I", "Ï": "I", "Í": "I", "Ô": "O", "Ö": "O", "Ó": "O",
	"Ù": "U", "Û": "U", "Ü": "U", "Ú": "U", "Ç": "C", "Ñ": "N",
}

const MOTS_DEFAUT := ["ISABELLA", "PAPA", "MAMAN"]
const COULEUR_BOUTON_QUITTER := Color(0.85, 0.35, 0.30)
const PAS_TRAINEE := 26.0
const COULEURS_LETTRES: Array[Color] = [
	Color(0.90, 0.30, 0.40), Color(0.95, 0.55, 0.15), Color(0.80, 0.65, 0.10),
	Color(0.25, 0.65, 0.35), Color(0.20, 0.60, 0.90), Color(0.45, 0.40, 0.85),
	Color(0.75, 0.35, 0.75), Color(0.20, 0.70, 0.65),
]
const COULEURS_TRAINEE: Array[Color] = [
	Color(1.0, 0.9, 0.35), Color(1.0, 1.0, 1.0), Color(1.0, 0.75, 0.25),
]
const COULEURS_FLEURS: Array[Color] = [
	Color(1.0, 0.45, 0.7), Color(0.8, 0.5, 0.95), Color(0.5, 0.6, 1.0),
	Color(1.0, 0.6, 0.85),
]

# Briques de l'activité, chargées relativement au dossier de ce script
var _Etoile: GDScript
var _Fleur: GDScript
var _Anneau: GDScript
var _Sons: GDScript
var _Clavier: GDScript

var _clavier: Control = null
var _mots := []
var _mot_cible := ""
var _id_cible := ""             # l'id de la vignette du mot courant ("" pour un mot de repli)
var _id_du_mot := {}            # mot (majuscules) → id de sa vignette
var _langue := "fr"             # la langue du jeu (celle du bureau V2)
var _position := 0
var _en_transition := false
var _picto_mot: Control = null   # la grande vignette (carte de Pictos) du mot courant
var _zone_image: AspectRatioContainer  # la place de la vignette, au-dessus des lettres

var _ligne_tuiles: HBoxContainer
var _tuiles := []  # [PanelContainer, StyleBoxFlat, Label] par lettre
var _calque_effets: Node2D
var _curseur: Node2D
var _lecteurs := {}
var _dernier_point := Vector2.ZERO
var _distance_cumulee := 0.0


func _ready() -> void:
	_charger_briques()
	Fond.appliquer(self)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_calque_effets = Node2D.new()
	add_child(_calque_effets)

	# (Freddy, 09/12) La GRANDE VIGNETTE en haut, dès le début, et les lettres du mot dessous —
	# comme le mot écrit sous une vignette. En tactile, le tout remonte au-dessus du clavier.
	var pile := VBoxContainer.new()
	pile.set_anchors_preset(Control.PRESET_FULL_RECT)
	pile.offset_top = 28
	pile.offset_bottom = -36 - (_Clavier.HAUTEUR if Tactile.actif() else 0.0)
	pile.add_theme_constant_override("separation", 28)
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pile)
	_zone_image = AspectRatioContainer.new()
	_zone_image.ratio = 1.0
	_zone_image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zone_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.add_child(_zone_image)
	_ligne_tuiles = HBoxContainer.new()
	_ligne_tuiles.alignment = BoxContainer.ALIGNMENT_CENTER
	_ligne_tuiles.add_theme_constant_override("separation", 14)
	pile.add_child(_ligne_tuiles)
	# (Freddy, 09/12) La fête — fleurs et étoiles — passe DEVANT la vignette et les lettres
	# (la croix, la coccinelle-curseur et le clavier dessiné, ajoutés après, restent au-dessus).
	move_child(_calque_effets, pile.get_index())

	_creer_bouton_quitter()
	_creer_bouton_langue()
	var dossier: String = (get_script() as GDScript).resource_path.get_base_dir()
	_curseur = (load(dossier + "/curseur.gd") as GDScript).new()
	add_child(_curseur)
	_curseur.position = get_viewport().get_mouse_position()
	_dernier_point = _curseur.position

	_creer_lecteurs()
	Voix.amorcer()  # natif : voix prête tout de suite ; web : résolue à la volée
	if Tactile.actif():
		_clavier = _Clavier.new()  # clavier CoccOs dessiné (remplace celui du système)
		add_child(_clavier)
		_curseur.visible = false  # tap direct sur les touches : pas de coccinelle-curseur
	_charger_mots()
	_nouveau_mot()


func _charger_briques() -> void:
	var dossier: String = (get_script() as GDScript).resource_path.get_base_dir()
	_Etoile = load(dossier + "/etoile.gd")
	_Fleur = load(dossier + "/fleur.gd")
	_Anneau = load(dossier + "/anneau.gd")
	_Sons = load(dossier + "/sons.gd")
	_Clavier = load(dossier + "/clavier_virtuel.gd")


func _creer_lecteurs() -> void:
	var flux := {
		"pop": _Sons.pop_joyeux(),
		"carillon": _Sons.carillon(),
		"boum": _Sons.boum_doux(),
		"tic": _Sons.tic(),
	}
	for nom in flux:
		var lecteur := AudioStreamPlayer.new()
		lecteur.stream = flux[nom]
		lecteur.max_polyphony = 4
		add_child(lecteur)
		_lecteurs[nom] = lecteur


## Les mots du jeu = LES MOTS DE LA PICTOTHÈQUE, et eux seuls (décision Freddy
## 09/12/2026 : l'ancien classeur et la liste de l'adulte sortent du jeu).
## Chaque vignette donne son mot dans la langue choisie au bureau V2
## (PinConfig [v2] langue) — taper le mot qu'on sait « dire » en vignette = le
## pont communication → écriture, dans la langue de l'enfant. Le jeu relit la
## langue lui-même : lancé seul (--app), il la suit aussi.
## Deux vignettes au même mot (« baño ») n'en font qu'un : une chose l'emporte sur un lieu
## (BAÑO montre le bain, pas les toilettes — Freddy 09/12), sinon la première garde l'image.
func _charger_mots() -> void:
	_langue = Langues.valide(PinConfig.lire_option("v2", "langue", "fr"))
	Langues.langue = _langue
	_mots = []
	_id_du_mot = {}
	var tactile := Tactile.actif()
	for v: Dictionary in Bibliotheque.vignettes():
		var id: String = v["id"]
		var mot: String = Langues.mot(id, _langue).strip_edges().to_upper()
		if not _mot_tapable(mot, _langue, tactile):
			continue
		if not _id_du_mot.has(mot):
			_mots.append(mot)
			_id_du_mot[mot] = id
		elif v.get("nature", "") == "chose" and Bibliotheque.vignette(_id_du_mot[mot]).get("nature", "") != "chose":
			_id_du_mot[mot] = id  # même mot : l'objet l'emporte sur le lieu (BAÑO = le bain, Freddy 09/12)
	if _mots.is_empty():
		_mots = MOTS_DEFAUT.duplicate()


## Un mot entre dans le jeu s'il se TAPE bien : un seul mot, lettres uniquement,
## de 2 à 12 caractères. A–Z partout, plus les lettres de la langue (accents
## français ; Ñ et ÁÉÍÓÚÜ en espagnol). Depuis le 09/12, le mode tactile les garde
## aussi : la lettre sans accent du clavier dessiné les remplace (SANS_ACCENT).
static func _mot_tapable(mot: String, langue := "fr", _tactile := false) -> bool:
	if mot.length() < 2 or mot.length() > 12:
		return false
	var admises: String = LETTRES_COMMUNES + String(LETTRES_EN_PLUS.get(langue, ""))
	for i in mot.length():
		if not admises.contains(mot[i]):
			return false
	return true


# --- Déroulé du jeu -----------------------------------------------------------

## Nouveau mot au hasard (différent du courant si possible), tuiles reconstruites.
func _nouveau_mot() -> void:
	if _picto_mot != null:
		_picto_mot.queue_free()  # l'image du mot précédent s'efface
		_picto_mot = null
	var candidat: String = _mots.pick_random()
	if _mots.size() > 1:
		while candidat == _mot_cible:
			candidat = _mots.pick_random()
	_mot_cible = candidat
	_id_cible = String(_id_du_mot.get(candidat, ""))
	_position = 0
	for tuile in _tuiles:
		tuile[0].queue_free()
	_tuiles.clear()
	for i in _mot_cible.length():
		_tuiles.append(_creer_tuile(_mot_cible[i]))
	_maj_tuiles()
	_poser_vignette()
	_prononcer(_mot_cible)


func _creer_tuile(caractere: String) -> Array:
	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(88, 112)
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(18)
	style.set_border_width_all(5)
	panneau.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = caractere
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 68)
	panneau.add_child(label)
	_ligne_tuiles.add_child(panneau)
	return [panneau, style, label]


## Met à jour l'apparence des tuiles : faites (colorées), courante (bord jaune), à venir.
func _maj_tuiles() -> void:
	for i in _tuiles.size():
		var style: StyleBoxFlat = _tuiles[i][1]
		var label: Label = _tuiles[i][2]
		if i < _position:
			var couleur := COULEURS_LETTRES[_mot_cible.unicode_at(i) % COULEURS_LETTRES.size()]
			style.bg_color = couleur
			style.border_color = couleur.darkened(0.2)
			label.add_theme_color_override("font_color", Color.WHITE)
		else:
			style.bg_color = Color(0.99, 0.98, 0.94, 0.95)
			style.border_color = Color(1.0, 0.85, 0.2) if i == _position else Color(0.65, 0.70, 0.75)
			label.add_theme_color_override("font_color",
				Color(0.35, 0.42, 0.52) if i == _position else Color(0.65, 0.70, 0.75))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_quitter()
		return
	if event is InputEventMouseMotion:
		_curseur.position = event.position
		_distance_cumulee += event.position.distance_to(_dernier_point)
		_dernier_point = event.position
		if _distance_cumulee >= PAS_TRAINEE:
			_distance_cumulee = 0.0
			_poser_etoile(
				event.position + Vector2(randf_range(-10, 10), randf_range(-10, 10)),
				COULEURS_TRAINEE.pick_random(), randf_range(13, 19),
				Vector2(0, randf_range(20, 60)), 60.0, randf_range(0.5, 0.8))
		return
	if event is InputEventMouseButton and event.pressed:
		_curseur.pulser()
		if _clavier and _clavier.contient(event.position):
			return  # le tap appartient au clavier dessiné : la touche fera le travail
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_curseur.zoomer(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_curseur.zoomer(-1)
		return
	if not (event is InputEventKey) or not event.pressed or event.echo or _en_transition:
		return
	if event.unicode == 0:
		return
	var caractere := char(event.unicode).to_upper()
	if _position < _mot_cible.length() and lettre_convient(caractere, _mot_cible[_position]):
		_lettre_juste()
	# Lettre fausse : rien — ni rouge, ni son. La bonne lettre seule fait avancer.


## La touche tapée convient à la lettre attendue : la même lettre, ou sa forme sans accent.
static func lettre_convient(tapee: String, attendue: String) -> bool:
	return tapee == attendue or tapee == String(SANS_ACCENT.get(attendue, attendue))


## Lettre juste : la tuile se remplit, gerbe d'étoiles, la voix dit la lettre.
func _lettre_juste() -> void:
	var tuile: PanelContainer = _tuiles[_position][0]
	var centre_tuile: Vector2 = tuile.global_position + tuile.size / 2.0
	var couleur := COULEURS_LETTRES[_mot_cible.unicode_at(_position) % COULEURS_LETTRES.size()]
	for i in 6:
		var direction := Vector2.from_angle(randf() * TAU)
		_poser_etoile(centre_tuile, couleur, randf_range(12, 18),
			direction * randf_range(100, 220), 300.0, randf_range(0.5, 0.8))
	_prononcer(_mot_cible[_position])
	_position += 1
	_maj_tuiles()
	if _position >= _mot_cible.length():
		_mot_complete()


## Mot complété : explosion de fleurs + pop joyeux + la voix dit le mot,
## et la grande vignette au-dessus saute de joie.
func _mot_complete() -> void:
	_en_transition = true
	_lecteurs["pop"].play()
	_feter_vignette()
	for tuile_infos in _tuiles:
		var tuile: PanelContainer = tuile_infos[0]
		var ou: Vector2 = tuile.global_position + tuile.size / 2.0
		# Les fleurs fleurissent AUTOUR des tuiles (au-dessus et au-dessous), sans cacher
		# les lettres : le mot reste lisible pendant que la voix le dit.
		for i in 3:
			var cote := -1.0 if i % 2 == 0 else 1.0
			_poser_fleur(ou + Vector2(randf_range(-40, 40), cote * randf_range(70, 95)),
				randf_range(12, 18), randf_range(0.0, 0.4))
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree():
		return
	_prononcer(_mot_cible)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return
	_nouveau_mot()
	_en_transition = false


## La grande vignette du mot courant, telle que Pictos la montre (plaque crème, bordure de la
## couleur de sa nature), posée dès le début du mot : l'enfant voit la chose, l'entend, et tape
## son nom. Pas de mot écrit dans la carte : ce sont les tuiles dessous qui l'écrivent.
## Rien pour un mot de repli sans vignette, ou si l'image manque.
func _poser_vignette() -> void:
	if _id_cible == "":
		return
	var texture: Texture2D = Bibliotheque.texture(_id_cible)
	if texture == null:
		return
	var carte: PanelContainer = Carte.new()
	carte.preparer(texture, "", Bibliotheque.couleur(_id_cible), 120, 0, 12)
	carte.mouse_filter = Control.MOUSE_FILTER_IGNORE  # elle se regarde : le jeu se joue au clavier
	carte.resized.connect(func() -> void: carte.pivot_offset = carte.size / 2.0)
	_picto_mot = carte
	_zone_image.add_child(carte)
	carte.scale = Vector2(0.6, 0.6)
	carte.modulate.a = 0.0
	var arrivee := create_tween().set_parallel()
	arrivee.tween_property(carte, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	arrivee.tween_property(carte, "modulate:a", 1.0, 0.25)


## Mot fini : la vignette saute de joie (elle grossit un instant puis revient).
func _feter_vignette() -> void:
	if _picto_mot == null:
		return
	# Une couronne de fleurs et une gerbe d'étoiles jaillissent de la vignette, au premier plan.
	var r: Rect2 = _picto_mot.get_global_rect()
	var centre := r.get_center()
	var rayon := minf(r.size.x, r.size.y) / 2.0
	for i in 10:
		var angle := TAU * i / 10.0 + randf_range(-0.2, 0.2)
		_poser_fleur(centre + Vector2.from_angle(angle) * rayon * randf_range(0.75, 1.05),
			randf_range(18, 28), randf_range(0.0, 0.35))
	for i in 14:
		var direction := Vector2.from_angle(randf() * TAU)
		_poser_etoile(centre + direction * rayon * 0.3, COULEURS_TRAINEE.pick_random(), randf_range(16, 24),
			direction * randf_range(220, 420), 260.0, randf_range(0.9, 1.3))
	var saut := create_tween()
	saut.tween_property(_picto_mot, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_SINE)
	saut.tween_property(_picto_mot, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Dans la langue du jeu : le français par la voix de CoccOs (enregistrements
## lang/fr/voix/, puis synthèse) comme avant ; l'anglais et l'espagnol par la
## synthèse du système dans leur langue (Langues.dire). Une lettre seule passe
## par la catégorie « lettres », un mot par « mots ».
func _prononcer(texte: String) -> void:
	var categorie := "lettres" if texte.length() == 1 else "mots"
	Langues.dire(self, texte, categorie, _langue)


# --- Fabriques d'effets ---------------------------------------------------------

func _poser_etoile(ou: Vector2, couleur: Color, rayon: float,
		vitesse: Vector2, gravite: float, duree_vie: float) -> void:
	var etoile: Node2D = _Etoile.new()
	etoile.position = ou
	etoile.couleur = couleur
	etoile.rayon = rayon
	etoile.vitesse = vitesse
	etoile.gravite = gravite
	etoile.rotation_vitesse = randf_range(-6.0, 6.0)
	etoile.duree_vie = duree_vie
	_calque_effets.add_child(etoile)


func _poser_fleur(ou: Vector2, taille: float, delai: float) -> void:
	var fleur: Node2D = _Fleur.new()
	fleur.position = ou
	fleur.couleur = COULEURS_FLEURS.pick_random()
	fleur.rayon = taille
	fleur.delai = delai
	_calque_effets.add_child(fleur)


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
	btn.pressed.connect(_quitter)
	add_child(btn)


## (Freddy, 09/12) La langue dans le jeu : un drapeau rond à gauche de la croix ; chaque appui passe
## à la langue suivante (français → anglais → espagnol), comme le drapeau du bureau, qui la suivra
## au retour (même réglage [v2] langue). Un nouveau mot est tiré dans la nouvelle langue.
var _bouton_langue: Button = null


func _creer_bouton_langue() -> void:
	_bouton_langue = Button.new()
	_bouton_langue.name = "langue"
	_bouton_langue.custom_minimum_size = Vector2(72, 72)
	_bouton_langue.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_bouton_langue.position = Vector2(-176, 16)
	_bouton_langue.focus_mode = Control.FOCUS_NONE
	_bouton_langue.expand_icon = false
	_bouton_langue.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for etat in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 1, 1, 0.92 if etat != "pressed" else 0.75)  # donnée : la plaque blanche du drapeau
		style.set_corner_radius_all(36)
		_bouton_langue.add_theme_stylebox_override(etat, style)
	_bouton_langue.pressed.connect(langue_suivante)
	add_child(_bouton_langue)
	_maj_bouton_langue()


func _maj_bouton_langue() -> void:
	var code := Langues.valide(PinConfig.lire_option("v2", "langue", "fr"))
	_bouton_langue.icon = Drapeau.texture(code, 30)
	_bouton_langue.tooltip_text = Drapeau.NOMS.get(code, code)


## Passe à la langue suivante et tire un mot dans cette langue.
func langue_suivante() -> void:
	if _en_transition:
		return
	var i := Langues.LANGUES.find(_langue)
	var code: String = Langues.LANGUES[(i + 1) % Langues.LANGUES.size()]
	PinConfig.ecrire_option("v2", "langue", code)
	_maj_bouton_langue()
	_charger_mots()
	if _mots.is_empty():
		return
	_nouveau_mot()


func _quitter() -> void:
	Voix.arreter(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# En lancement direct (--app), la croix quitte CoccOs au lieu du retour bureau
	if Lancement.app_directe() == "" and ResourceLoader.exists(CHEMIN_BUREAU):
		get_tree().change_scene_to_file(CHEMIN_BUREAU)
	else:
		get_tree().quit()


## Croix blanche du bouton Quitter — « fermer », le geste universel des fenêtres
## (préférence Freddy 2026-07-09, retour du test d'Isabella : plus parlant que la maison).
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


## Bouton Retour d'Android (mode bureau/launcher) : même geste que la croix.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		_quitter()
