## CoccOs V2 — le bureau (v2/PLAN_V2.md). État après la marche 5 :
##
##   ┌───────────────────────────────────────────────────────────────┐
##   │ [Pictos]                                                      │  le fond d'écran du thème
##   │ [Souris]      ┌ fenêtre ─────────────────────┐                │  (la prairie pour « CoccOs »)
##   │ [Clavier]     │                              │                │
##   │ [Télé]        └──────────────────────────────┘                │  les icônes se déplacent ;
##   │ [Réglages]                                                    │  lâchées sur un dossier, s'y rangent
##   ├───────────────────────────────────────────────────────────────┤
##   │ ⠿  [● Pictos] [● Souris]                   🔊  14:32  🇫🇷  ⏻  │  la barre des tâches
##   └───────────────────────────────────────────────────────────────┘
##   (la barre peut aussi aller en haut, à gauche ou à droite : fenêtre « Bureau »)
##
## Les apps : Pictos (l'explorateur, une fenêtre V2), les dossiers et les jeux de la V1 (apps_v2.gd).
## Un jeu V1 prend l'écran, puis REVIENT à la V2 (retour_v2.gd), qui retrouve ses fenêtres.
## Changer de thème, de relief ou de langue reconstruit le bureau : chaque fenêtre revient telle quelle.
## La langue se choisit au drapeau de la barre ; elle est retenue ([v2] langue) et relue au lancement.
## Les réglages de l'adulte : une icône du bureau (que l'adulte peut retirer) et du lanceur (toujours).
##
## Le curseur CoccOs (la coccinelle de la V1, scripts/effets/curseur.gd, réutilisé tel quel) est
## dessiné au-dessus de tout ; le pointeur système est masqué tant que ce bureau est affiché. Au
## doigt, il se cache ; il revient dès que la vraie souris bouge. Pas de « visée à la pointe » ici.
##
## La V1 n'est pas touchée : ce bureau se lance à part.
##   godot --path . --scene res://v2/scenes/bureau_v2.tscn
extends Control

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Voix := preload("res://scripts/voix.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Migration := preload("res://scripts/migration.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const PinGate := preload("res://scripts/pin_gate.gd")
const Android := preload("res://scripts/android.gd")
const Couche := preload("res://v2/scripts/fenetres/couche_fenetres.gd")
const Explorateur := preload("res://v2/scripts/explorateur/explorateur.gd")
const Reglages := preload("res://v2/scripts/reglages/reglages_v2.gd")
const Panneaux := preload("res://v2/scripts/reglages/panneaux_v2.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Icone := preload("res://v2/scripts/bureau/icone_v2.gd")
const BarreTaches := preload("res://v2/scripts/bureau/barre_taches_v2.gd")
const Lanceur := preload("res://v2/scripts/bureau/lanceur_v2.gd")
const Dossier := preload("res://v2/scripts/bureau/dossier_v2.gd")
const Retour := preload("res://v2/scripts/bureau/retour_v2.gd")
const CurseurOS := preload("res://scripts/effets/curseur.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const DocumentFiche := preload("res://v2/scripts/explorateur/document_fiche_v2.gd")
const TailleInterface := preload("res://v2/scripts/taille_interface.gd")
const BarreTexte := preload("res://v2/scripts/bureau/barre_texte_v2.gd")
const IndexBarre := preload("res://scripts/barre/index_barre.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Tactile := preload("res://scripts/tactile.gd")
const ClavierVirtuel := preload("res://scripts/clavier/clavier_virtuel.gd")
const Videotheque := preload("res://scripts/tele/videotheque.gd")
const Tele := preload("res://scripts/tele/tele.gd")
const Paquets := preload("res://v2/scripts/logitheque_paquets.gd")
## Le bandeau du mode parent (DOCS/CDC_mode_parent_pictos.md) : sa couleur, qu'on ne confonde jamais.
const COULEUR_PARENT := Color(0.86, 0.42, 0.16)  # donnée

## Les réglages de l'adulte : une fenêtre, une icône du bureau et du lanceur (apps_v2.gd).
## Les fenêtres de fiche : « fiche:<id de la vignette> ».
const PREFIXE_FICHE := "fiche:"
const REGLAGES := Apps.REGLAGES
## Le calque du curseur CoccOs : au-dessus de tout (fenêtres, lanceur, bulles, icône portée).
const CALQUE_CURSEUR := 100
const COTE_ICONE := 96
const PAS := Vector2(160, 152)  # quatre icônes par colonne sur un écran de 720 px
const MARGE := Vector2(24, 24)
const SECTION_PLACES := "v2_bureau"
## La taille d'une icône du bureau (tuile et nom), pour savoir combien de cases tiennent.
const TAILLE_ICONE := Vector2(140, 148)

var couche: Control
var barre: Control
var lanceur: Control
var icones: Control
var calque_glisse: Control
## Le contour de la case où tombera l'icône qu'on fait glisser (sous les fenêtres).
var repere: Panel
## Le dernier pointeur était-il une vraie souris ? Le soulèvement au survol n'a de sens qu'à la
## souris : au doigt, rien ne s'allume (le toucher émulé en souris ne compte pas).
var souris_reelle := not OS.has_feature("android")
## Le coin du bureau quand il a été construit (pour décaler les fenêtres si la barre change de côté).
var _origine_posee := Vector2.ZERO
## Le curseur CoccOs (curseur.gd de la V1) et où il en est.
var curseur: Node2D
var _point_curseur := Vector2.ZERO
var _souris_dans_fenetre := true
var _reconstruction_prevue := false
## La barre de texte du haut (null si l'adulte l'a retirée) et le clavier dessiné monté pour elle.
var barre_texte: Node = null
var _clavier_barre: Control = null
var bandeau_parent: PanelContainer
var _texte_parent: Label


func _ready() -> void:
	Migration.migrer()
	TailleInterface.appliquer()  # « Grande » ou « Compacte » (Réglages › Bureau)
	# La langue retenue (défaut : le français ; une valeur inconnue aussi).
	Langues.langue = Langues.valide(PinConfig.lire_option("v2", "langue", "fr"))
	# Le pointeur système est masqué : le curseur CoccOs le remplace (rendu au départ d'un jeu).
	_pointeur_systeme(false)
	_point_curseur = get_viewport().get_mouse_position()
	# Plein écran au lancement, comme la V1 (réglage adulte « Bureau »).
	if DisplayServer.get_name() != "headless" and PinConfig.lire_option("interface", "plein_ecran", false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	BarreTaches.appliquer_volume(Voix.volume())
	Voix.amorcer()
	Style.poser()
	Retour.installer(get_tree())
	# Les jeux installés en paquets (user://jeux/) entrent au registre avant que le bureau se dessine
	# (DOCS/CDC_logitheque_paquets.md) ; un paquet déjà chargé ne l'est pas deux fois.
	Paquets.charger_tous()
	_construire()
	# De retour d'un jeu de la V1 : le bureau reprend là où on l'avait laissé.
	if not Retour.etat.is_empty():
		var etat := Retour.etat.duplicate()
		Retour.etat = []
		_reprendre.call_deferred(etat)


func _construire() -> void:
	_origine_posee = _origine()
	var fond := ColorRect.new()
	fond.name = "fond"
	fond.color = Style.FOND_ECRAN
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)
	if Style.FOND_IMAGE != "" and ResourceLoader.exists(Style.FOND_IMAGE):
		var image := TextureRect.new()
		image.name = "fond_image"
		image.texture = load(Style.FOND_IMAGE)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image)
	icones = Control.new()
	icones.name = "icones"
	icones.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icones)
	repere = Panel.new()
	repere.name = "repere_case"
	repere.visible = false
	repere.size = TAILLE_ICONE
	repere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	repere.add_theme_stylebox_override("panel", Style.boite(Color(Style.ACCENT, 0.10), Color(Style.ACCENT, 0.85), 3, Style.RAYON, 0))
	add_child(repere)
	couche = Couche.new()
	# La première colonne d'icônes reste visible (après la barre, si elle est à gauche).
	couche.depart_min = _origine() + Vector2(MARGE.x + PAS.x, 12)
	add_child(couche)
	couche.reserver(BarreTaches.place(), BarreTaches.hauteur())
	barre = BarreTaches.new()
	barre.couche = couche
	_poser_barre_texte()
	if barre_texte:
		barre.champ_texte = barre_texte.champ
	barre.decrire = func(id: String) -> Dictionary:
		var a := _app(id)
		var info := {"nom": _titre(id), "couleur": a.get("couleur", Style.ACCENT), "icone": a.get("icone", "")}
		if a.has("dessin"):
			info["dessin"] = a["dessin"]
		return info
	barre.lanceur_demande.connect(basculer_lanceur)
	barre.langue_choisie.connect(changer_langue)
	couche.fenetre_fermee.connect(_sur_fermee)
	barre.eteindre_demande.connect(eteindre)
	add_child(barre)
	if barre_texte:
		add_child(barre_texte.bulle)  # au-dessus des fenêtres
	_poser_bandeau_parent()
	# Au-dessus de tout : là où l'on porte une icône prise dans une fenêtre de dossier.
	calque_glisse = Control.new()
	calque_glisse.name = "calque_glisse"
	calque_glisse.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	calque_glisse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(calque_glisse)
	_poser_curseur()
	poser_icones.call_deferred()


# --- Les icônes du bureau -------------------------------------------------------------------

## Pose les icônes sur la grille invisible du bureau (Freddy, 07/12 : « pour qu'elles restent
## alignées ») : chacune dans sa case retenue, les autres dans les premières cases libres, colonne
## après colonne depuis le coin haut-gauche. On retient la CASE, pas le pixel : la barre peut changer
## de côté, l'écran de taille, les icônes restent alignées.
func poser_icones() -> void:
	for ic in icones.get_children():
		ic.name = "ancienne_%d" % ic.get_instance_id()  # les nouvelles gardent leur nom
		ic.queue_free()
	var cases: Dictionary = PinConfig.lire_option(SECTION_PLACES, "cases", {})
	# Les places d'avant la grille (au pixel) : converties une fois dans la case la plus proche.
	var anciennes: Dictionary = PinConfig.lire_option(SECTION_PLACES, "places", {})
	var prises := {}
	var sans_case := []
	for a in Apps.du_bureau():
		var ic: Control = Icone.new()
		ic.preparer(a, _titre(a["id"]), COTE_ICONE, 20, true)
		ic.deplacable = not Registre.est_verrouille("bureau")
		ic.souris_reelle = func() -> bool: return souris_reelle
		ic.lancee.connect(ouvrir)
		ic.lachee.connect(_sur_lachee)
		ic.glisse.connect(_sur_glisse)
		icones.add_child(ic)
		var c: Variant = cases.get(a["id"])
		var p: Variant = anciennes.get(a["id"])
		if c is Array and c.size() == 2:
			c = Vector2i(int(c[0]), int(c[1]))
		elif p is Array and p.size() == 2:
			c = case_de(Vector2(p[0], p[1]))
			cases[a["id"]] = [c.x, c.y]
		else:
			sans_case.append(ic)
			continue
		var ici := case_libre(c, prises)  # hors de l'écran ou déjà prise : la case libre la plus proche
		prises[ici] = a["id"]
		ic.position = position_case(ici)
	for ic in sans_case:
		var ici := case_libre(Vector2i.ZERO, prises, true)
		prises[ici] = ic.id
		ic.position = position_case(ici)
	if not anciennes.is_empty():
		PinConfig.ecrire_option(SECTION_PLACES, "cases", cases)
		PinConfig.effacer_option(SECTION_PLACES, "places")


## Combien de cases tiennent sur le bureau : colonnes × lignes (au moins une).
func grille() -> Vector2i:
	var z := zone_bureau()
	var libre := z.size - MARGE - TAILLE_ICONE
	return Vector2i(maxi(1, floori(libre.x / PAS.x) + 1), maxi(1, floori(libre.y / PAS.y) + 1))


## Le coin haut-gauche d'une case, à l'écran.
func position_case(c: Vector2i) -> Vector2:
	return zone_bureau().position + MARGE + Vector2(c) * PAS


## La case la plus proche d'un coin d'icône (dans la grille).
func case_de(coin: Vector2) -> Vector2i:
	var g := grille()
	var c := ((coin - zone_bureau().position - MARGE) / PAS).round()
	return Vector2i(clampi(int(c.x), 0, g.x - 1), clampi(int(c.y), 0, g.y - 1))


## La case voulue si elle est libre, sinon la case libre la plus proche (à égalité : colonne après
## colonne). `en_ordre` : la première libre, colonne après colonne (les icônes sans case retenue).
func case_libre(voulue: Vector2i, prises: Dictionary, en_ordre := false) -> Vector2i:
	var g := grille()
	var meilleure := Vector2i(-1, -1)
	var distance := INF
	for x in g.x:
		for y in g.y:
			var c := Vector2i(x, y)
			if prises.has(c):
				continue
			if en_ordre:
				return c
			var d := Vector2(c - voulue).length_squared()
			if d < distance:
				distance = d
				meilleure = c
	# Plus une case de libre (un tout petit écran) : on empile dans la voulue, ramenée dans la grille.
	return meilleure if meilleure.x >= 0 else voulue.clamp(Vector2i.ZERO, g - Vector2i.ONE)


## Les cases prises par les icônes du bureau, sauf celle de `sauf` (l'icône qu'on déplace).
func _prises(sauf: String) -> Dictionary:
	var prises := {}
	for ic in icones.get_children():
		if ic.id != sauf and not ic.is_queued_for_deletion():
			prises[case_de(ic.position)] = ic.id
	return prises


func icone(id: String) -> Control:
	return icones.get_node_or_null("icone_" + id) if icones else null


## Une icône lâchée : sur un dossier, un jeu s'y range (comme en V1) ; ailleurs, elle se pose dans
## la case la plus proche, ou la case libre la plus proche si celle-là est prise.
func _sur_lachee(id: String, point: Vector2) -> void:
	repere.hide()
	var a := _app(id)
	var dossier := _dossier_sous(point, id)
	if dossier != "" and a.get("genre", "") == "jeu":
		_ranger(id, dossier)
		return
	var ic := icone(id)
	var c := case_libre(case_de(ic.position), _prises(id))
	ic.position = position_case(c)
	_retenir_place(id, c)


## Pendant un glissé : le contour de la case où l'icône tombera. Rien si elle va dans un dossier.
func _sur_glisse(id: String, coin: Vector2, fini: bool) -> void:
	var dossier := _dossier_sous(coin + Vector2(TAILLE_ICONE.x / 2.0, COTE_ICONE / 2.0), id)
	if fini or (dossier != "" and _app(id).get("genre", "") == "jeu"):
		repere.hide()
		return
	repere.position = position_case(case_libre(case_de(coin), _prises(id)))
	repere.show()


## Un jeu glissé hors de la fenêtre de son dossier : dans un autre dossier, ou ressorti sur le bureau,
## là où on l'a lâché (Registre.ranger(id, "") : la même préférence que la V1).
func _sur_sortie(id: String, point: Vector2) -> void:
	repere.hide()
	var dossier := _dossier_sous(point, "")
	if dossier != "":
		_ranger(id, dossier)
		return
	Registre.ranger(id, "")
	_retenir_place(id, case_libre(case_de(point - Vector2(TAILLE_ICONE.x / 2.0, COTE_ICONE / 2.0)), _prises(id)))
	_apres_rangement()


## La catégorie du dossier sous ce point ("" si aucun) : la fenêtre d'un dossier ouverte (celle du
## dessus, si plusieurs fenêtres se chevauchent), sinon l'icône d'un dossier sur le bureau.
func _dossier_sous(point: Vector2, sauf: String) -> String:
	var fenetres := couche.get_children()
	fenetres.reverse()
	for f in fenetres:
		if f.get("id") == null or not f.visible or not f.get_global_rect().has_point(point):
			continue
		var c: Control = f.corps.get_child(0) if f.corps and f.corps.get_child_count() > 0 else null
		var cat: Variant = c.get("categorie") if c else null
		return String(cat) if cat != null else ""  # une autre fenêtre est dessus : pas de dossier visé
	for autre in icones.get_children():
		if autre.id != sauf and autre.app.get("genre", "") == "dossier" and autre.contient(point):
			return autre.app["categorie"]
	return ""


func _ranger(id: String, categorie: String) -> void:
	Registre.ranger(id, categorie)
	_oublier_place(id)
	_apres_rangement()


## Les icônes et les fenêtres de dossier ouvertes suivent le rangement.
func _apres_rangement() -> void:
	poser_icones.call_deferred()
	if barre_texte:
		barre_texte.oublier_l_index()
	for fid in couche.ids():
		var contenu: Control = couche.fenetre(fid).corps.get_child(0)
		if contenu.has_method("redessiner") and contenu.get("categorie") != null:
			contenu.redessiner.call_deferred()


func _retenir_place(id: String, c: Vector2i) -> void:
	var cases: Dictionary = PinConfig.lire_option(SECTION_PLACES, "cases", {})
	cases[id] = [c.x, c.y]
	PinConfig.ecrire_option(SECTION_PLACES, "cases", cases)


func _oublier_place(id: String) -> void:
	var cases: Dictionary = PinConfig.lire_option(SECTION_PLACES, "cases", {})
	cases.erase(id)
	PinConfig.ecrire_option(SECTION_PLACES, "cases", cases)


## La zone du bureau : l'écran moins la barre des tâches (de quelque côté qu'elle soit).
func zone_bureau() -> Rect2:
	return BarreTaches.zone(size)


## Le coin haut-gauche de la zone du bureau (décalé si la barre est en haut ou à gauche).
func _origine() -> Vector2:
	return BarreTaches.decalage()


# --- Ouvrir, lancer -------------------------------------------------------------------------

## Ouvre une app : dans sa fenêtre (ou la ramène devant) ; un jeu de la V1 prend l'écran.
func ouvrir(id: String, cible: Variant = null) -> Control:
	var app := _app(id)
	if app.is_empty():
		push_warning("Bureau V2 : app inconnue « %s »." % id)
		return null
	fermer_lanceur()
	if app["genre"] == "jeu":
		lancer_jeu(app)
		return null
	var contenu: Control = null
	if couche.fenetre(id) == null:
		contenu = _contenu(id, app)
	return couche.ouvrir(id, _titre(id), app["couleur"], contenu, app.get("taille", Vector2(760, 480)), cible)


## Un jeu de la V1 : le bureau retient ses fenêtres, le jeu prend l'écran, et revient ici.
func lancer_jeu(app: Dictionary) -> void:
	if not ResourceLoader.exists(app.get("scene", "")):
		push_warning("Bureau V2 : la scène du jeu « %s » est introuvable." % app["id"])
		return
	Retour.etat = couche.instantane()
	# Le jeu gère son propre curseur : on lui rend le pointeur système (le calque du curseur
	# CoccOs part avec le bureau).
	_pointeur_systeme(true)
	TailleInterface.neutre()  # le jeu de la V1 garde sa taille d'origine
	get_tree().change_scene_to_file(app["scene"])


func basculer_lanceur(vue := "") -> void:
	if lanceur:
		fermer_lanceur()
		return
	barre.fermer_bulles()
	lanceur = Lanceur.new()
	if vue != "":
		lanceur.vue = vue
	lanceur.bouton_lanceur = barre.find_child("lanceur", true, false)
	lanceur.position = Vector2(10, 0)
	# Collé à la barre, du côté de son bouton ⠿ : en bas à gauche, en haut à gauche ou en haut à droite.
	lanceur.coin = BarreTaches.place()
	lanceur.lancer.connect(ouvrir)
	lanceur.fermeture.connect(fermer_lanceur)
	var place := Control.new()
	place.name = "place_lanceur"
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := BarreTaches.hauteur()
	place.anchor_right = 1.0
	place.anchor_bottom = 1.0
	match BarreTaches.place():
		"bas": place.offset_bottom = -e
		"haut": place.offset_top = e
		"gauche": place.offset_left = e
		"droite": place.offset_right = -e
	add_child(place)
	place.add_child(lanceur)
	barre.lanceur_ouvert = true


func fermer_lanceur() -> void:
	if lanceur:
		lanceur.get_parent().queue_free()
		lanceur = null
		barre.lanceur_ouvert = false


## Éteindre : comme la V1 — derrière le code si l'adulte l'a demandé, sinon on quitte.
func eteindre() -> void:
	if PinConfig.lire_option("interface", "eteindre_sous_pin", false):
		PinGate.action_apres = "eteindre"
		Retour.etat = couche.instantane()
		_pointeur_systeme(true)
		get_tree().change_scene_to_file("res://scenes/pin_gate.tscn")
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '../';")
	elif Android.ouvrir_reglage_bureau():
		pass  # le réglage « Écran d'accueil » s'ouvre (comme la V1) ; le bureau V2 reste prêt
	else:
		get_tree().quit()


# --- Thème et relief : le bureau se reconstruit -----------------------------------------------

## Le thème choisi par l'adulte : enregistré, puis appliqué sur-le-champ.
func changer_theme(nom: String) -> void:
	if nom == Style.theme:
		return
	PinConfig.ecrire_option("v2", "theme", nom)
	Style.appliquer(nom)
	_reconstruire()


## Le relief choisi par l'adulte : enregistré, appliqué sur-le-champ (même reconstruction).
func changer_relief(nom: String) -> void:
	if nom == Style.relief:
		return
	PinConfig.ecrire_option("v2", "relief", nom)
	Style.appliquer_relief(nom)
	_reconstruire()


## La langue choisie au drapeau de la barre (ou dans Pictos) : enregistrée, puis tout se redessine
## dans cette langue (icônes, barre, lanceur, titres, Pictos, fenêtres de réglage).
func changer_langue(code: String) -> void:
	if not Langues.LANGUES.has(code):
		return
	if code == Langues.langue and PinConfig.lire_option("v2", "langue", "fr") == code:
		return
	Langues.langue = code
	PinConfig.ecrire_option("v2", "langue", code)
	_reconstruire_bientot()


func _input(event: InputEvent) -> void:
	# Un geste de l'adulte garde le mode parent ouvert (il se referme seul après 10 min sans geste).
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch) and event.is_pressed():
		ModeParent.geste()
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		souris_reelle = false
		_montrer_curseur()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		souris_reelle = true
		_point_curseur = event.position
		if curseur:
			curseur.position = _point_curseur
		_montrer_curseur()
	elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_point_curseur = event.position
		if curseur:
			curseur.position = _point_curseur
			curseur.pulser()


# Les lettres tapées sur le bureau (qu'aucune fenêtre n'a prises) vont dans la barre de texte.
func _unhandled_key_input(event: InputEvent) -> void:
	if barre_texte and event is InputEventKey and barre_texte.saisir(event):
		get_viewport().set_input_as_handled()


# --- La barre de texte : écrire pour demander ------------------------------------------------------

## (Freddy, 09/12) Intégrée à la barre des tâches : son champ y est posé, sa bulle s'ouvre sur le bureau.
func _poser_barre_texte() -> void:
	barre_texte = null
	if not BarreTexte.voulue():
		return
	barre_texte = BarreTexte.new()
	barre_texte.place = BarreTaches.place()
	barre_texte.etroit = BarreTaches.verticale()
	barre_texte.cote = roundf(BarreTaches.hauteur() - 20)
	barre_texte.zone = zone_bureau
	barre_texte.fournisseur = vignettes_barre
	barre_texte.demandee.connect(_sur_demande_barre)
	barre_texte.touchee.connect(_basculer_clavier_barre)
	barre_texte.construire()
	add_child(barre_texte)


## Ce que l'enfant peut demander en l'écrivant : Pictos, les dossiers et les jeux de son bureau (jamais
## les réglages de l'adulte), les pictos de la bibliothèque (par leur mot et leurs tags), les vidéos.
func vignettes_barre() -> Array:
	var liste := []
	var vus := {}
	var apps: Array = Apps.du_bureau()
	for cat in Registre.CATEGORIES:
		apps.append_array(Apps.du_dossier(cat))
	for a: Dictionary in apps:
		var id: String = a["id"]
		if vus.has(id) or id == REGLAGES["id"]:
			continue
		vus[id] = true
		var de_plus: Array = []
		if a.get("genre", "") == "jeu":
			de_plus = Registre.etiquettes_de(id)
		liste.append(IndexBarre.vignette("appli", id, _titre(id), de_plus, {"app": a}))
	for fiche in Bibliotheque.vignettes():
		liste.append(IndexBarre.vignette("mot", "mot:" + String(fiche["id"]), Langues.mot(fiche["id"]), fiche["tags"],
			{"vignette": fiche["id"]}))
	var tele: Dictionary = Registre.appli("tele")
	if not tele.is_empty() and Registre.existe_ici(tele) and Registre.est_active("tele"):
		var videos: Array = [Tele.VIDEO_PAR_DEFAUT]
		videos.append_array(Videotheque.lister())
		for video in videos:
			liste.append(IndexBarre.vignette("video", "video:" + String(video["nom"]), video["nom"], [],
				{"texture": video.get("vignette"), "video": video["nom"]}))
	return liste


## L'enfant a pris une vignette : le bureau donne. Un picto ouvre sa fiche dans Pictos (Freddy,
## 09/12 : « il faudrait que la fiche s'affiche quand je clique ou tape dessus »).
func _sur_demande_barre(fiche: Dictionary, _mot_complet: bool) -> void:
	_fermer_clavier_barre()
	match fiche["type"]:
		"appli":
			ouvrir(fiche["id"])
		"mot":
			ouvrir_fiche(fiche["vignette"])
		"video":
			Videotheque.a_ouvrir = fiche["video"]
			ouvrir("tele")


## Au doigt : toucher le champ fait monter le clavier dessiné ; le retoucher le range.
func _basculer_clavier_barre() -> void:
	if not Tactile.actif():
		return
	if _clavier_barre != null:
		_fermer_clavier_barre()
		return
	_clavier_barre = ClavierVirtuel.new()
	add_child(_clavier_barre)


func _fermer_clavier_barre() -> void:
	if _clavier_barre != null and is_instance_valid(_clavier_barre):
		_clavier_barre.queue_free()
	_clavier_barre = null


# --- Le mode parent -----------------------------------------------------------------------------

## Le bandeau, en haut au centre : « Mode parent », le temps qui reste, et « Terminer ».
func _poser_bandeau_parent() -> void:
	bandeau_parent = PanelContainer.new()
	bandeau_parent.name = "bandeau_parent"
	bandeau_parent.add_theme_stylebox_override("panel", Style.boite(COULEUR_PARENT, COULEUR_PARENT.darkened(0.25), 3, Style.RAYON_PETIT, 10))
	bandeau_parent.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bandeau_parent.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau_parent.position.y = 8
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 16)
	bandeau_parent.add_child(rangee)
	_texte_parent = Style.libelle("", 22, Style.SUR_ACCENT)
	_texte_parent.name = "texte"
	_texte_parent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rangee.add_child(_texte_parent)
	var verrou := Style.bouton("", 20)
	verrou.name = "verrou_bureau"
	verrou.add_to_group(&"au_doigt")
	verrou.pressed.connect(func() -> void:
		Registre.verrouiller("bureau", not Registre.est_verrouille("bureau"))
		_maj_bandeau_parent()
		poser_icones())
	rangee.add_child(verrou)
	var terminer := Style.bouton(Langues.t("parent_terminer"), 20)
	terminer.name = "terminer"
	terminer.add_to_group(&"au_doigt")
	terminer.pressed.connect(ModeParent.fermer)
	rangee.add_child(terminer)
	add_child(bandeau_parent)
	var horloge := Timer.new()
	horloge.name = "horloge_parent"
	horloge.wait_time = 1.0
	horloge.autostart = true
	horloge.timeout.connect(_maj_bandeau_parent)
	bandeau_parent.add_child(horloge)
	add_to_group(ModeParent.GROUPE)
	_maj_bandeau_parent()


func _sur_mode_parent(_actif: bool) -> void:
	if is_instance_valid(bandeau_parent):
		_maj_bandeau_parent()


## Chaque seconde : le mode parent a-t-il dépassé son délai ? Le bandeau dit le temps qui reste.
func _maj_bandeau_parent() -> void:
	ModeParent.verifier()
	if not is_instance_valid(bandeau_parent):
		return
	bandeau_parent.visible = ModeParent.actif()
	if bandeau_parent.visible:
		var minutes := ceili(ModeParent.restant() / 60.0)
		_texte_parent.text = Langues.t("parent_bandeau") % minutes
		(bandeau_parent.find_child("verrou_bureau", true, false) as Button).text = \
			Langues.t("parent_deverrouiller") if Registre.est_verrouille("bureau") else Langues.t("parent_verrouiller")
		bandeau_parent.reset_size()
		bandeau_parent.position.x = (size.x - bandeau_parent.size.x) / 2.0


func _notification(quoi: int) -> void:
	match quoi:
		NOTIFICATION_WM_MOUSE_EXIT:
			_souris_dans_fenetre = false
			_montrer_curseur()
		NOTIFICATION_WM_MOUSE_ENTER:
			_souris_dans_fenetre = true
			_montrer_curseur()


func _exit_tree() -> void:
	# Le bureau s'en va (un jeu, le code) : le pointeur système revient ; le jeu le règle à sa façon.
	_pointeur_systeme(true)


# --- Le curseur CoccOs ------------------------------------------------------------------------

## Ce que le bureau a demandé au pointeur système (le serveur d'affichage sans tête ne le retient
## pas : les preuves lisent ceci).
static var pointeur_visible := true


## Montre ou masque le pointeur système.
static func _pointeur_systeme(visible_: bool) -> void:
	pointeur_visible = visible_
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible_ else Input.MOUSE_MODE_HIDDEN


## Le calque du curseur, au-dessus de tout, et le curseur lui-même (forme, taille, vitesse : [souris]).
func _poser_curseur() -> void:
	var calque := CanvasLayer.new()
	calque.name = "calque_curseur"
	calque.layer = CALQUE_CURSEUR
	add_child(calque)
	_recreer_curseur(calque)


## Un nouveau curseur, qui relit les réglages [souris] (la fenêtre « Souris » vient de les changer).
func _recreer_curseur(calque: CanvasLayer = null) -> void:
	if calque == null:
		calque = get_node_or_null("calque_curseur")
	if calque == null:
		return
	for ancien in calque.get_children():
		calque.remove_child(ancien)
		ancien.queue_free()
	curseur = CurseurOS.new()
	curseur.name = "curseur"
	curseur.position = _point_curseur
	calque.add_child(curseur)
	_montrer_curseur()


## Le curseur se montre à la vraie souris, dans la fenêtre ; au doigt, il se cache.
func _montrer_curseur() -> void:
	if curseur:
		curseur.visible = souris_reelle and _souris_dans_fenetre


## Une seule reconstruction, à la fin de l'image (plusieurs demandes dans la même image comptent pour une).
func _reconstruire_bientot() -> void:
	if _reconstruction_prevue:
		return
	_reconstruction_prevue = true
	(func() -> void:
		_reconstruction_prevue = false
		_reconstruire()).call_deferred()


## Tout est rebâti dans les nouvelles couleurs ; les fenêtres reviennent telles quelles.
func _reconstruire() -> void:
	var etat: Array = couche.instantane()
	var avant := _origine_posee
	var vue_lanceur: String = lanceur.vue if lanceur else ""
	lanceur = null
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_construire()
	# La barre a changé de côté : les fenêtres suivent le bureau (sinon, barre passée à gauche,
	# elles resteraient sur la colonne d'icônes, poussée d'autant).
	var decale := _origine_posee - avant
	if decale != Vector2.ZERO:
		for e in etat:
			e["rect"] = Rect2(e["rect"].position + decale, e["rect"].size)
			if e["avant"].size != Vector2.ZERO:
				e["avant"] = Rect2(e["avant"].position + decale, e["avant"].size)
	_reprendre(etat)
	# Le lanceur était ouvert : il revient, sur sa vue (après les fenêtres, qui le ferment en s'ouvrant).
	if vue_lanceur != "":
		basculer_lanceur(vue_lanceur)


## Rouvre les fenêtres d'un instantané, sans rien dire : dans leur ordre d'ouverture (la barre des
## tâches ne bouge pas), puis empilées comme avant, la fenêtre active devant, les réduites rangées.
func _reprendre(etat: Array) -> void:
	var par_rang := etat.duplicate()
	par_rang.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("rang", 0) < b.get("rang", 0))
	var rouvertes := {}
	for e in par_rang:
		var cible: Variant = e.get("cible")
		if cible is Dictionary:
			cible = cible.duplicate()
			cible["silence"] = true
		var f := ouvrir(e["id"], cible)
		if f:
			couche.reprendre(f, e)
			rouvertes[e["id"]] = f
	var active: Control = null
	for e in etat:  # du fond vers le devant
		if rouvertes.has(e["id"]):
			couche.mettre_devant(rouvertes[e["id"]])
			if e.get("active", false):
				active = rouvertes[e["id"]]
	if active:
		couche.mettre_devant(active)
	for e in etat:
		if e.get("reduite", false):
			couche.reduire(e["id"])


func _app(id: String) -> Dictionary:
	if id == REGLAGES["id"]:
		return REGLAGES
	if id.begins_with("reglage_"):
		return Panneaux.par_fenetre(id)
	if id.begins_with(PREFIXE_FICHE):
		var v := id.trim_prefix(PREFIXE_FICHE)
		if Bibliotheque.vignette(v).is_empty():
			return {}
		return {"id": id, "genre": "fiche", "couleur": Bibliotheque.couleur(v), "taille": Vector2(860, 540),
			"icone": Apps.PICTOS["icone"]}
	return Apps.par_id(id)


func _titre(id: String) -> String:
	if id == REGLAGES["id"]:
		return Langues.t("reglages")
	if id.begins_with("reglage_"):
		return Langues.t("panneau_" + id.trim_prefix("reglage_"))
	if id.begins_with(PREFIXE_FICHE):
		var f: Control = couche.fenetre(id) if couche else null
		var contenu: Control = f.corps.get_child(0) if f and f.corps.get_child_count() > 0 else null
		return Langues.mot(contenu.id if contenu and contenu.get("id") else id.trim_prefix(PREFIXE_FICHE))
	return Apps.nom(_app(id))


# --- Les fiches, comme des documents ---------------------------------------------------------------

## Ouvre une fiche dans sa propre fenêtre (Freddy, 09/12 : « comme un document »). `liste` : ce que
## précédente / suivante y feuillettent (le dossier de Pictos d'où l'on vient).
func ouvrir_fiche(id: String, liste: Array = []) -> Control:
	return ouvrir(PREFIXE_FICHE + id, {"fiche": id, "liste": liste})


## Fermer le panneau de configuration ferme aussi ses fenêtres : rien ne reste ouvert pour l'enfant.
func _sur_fermee(id: String) -> void:
	if id != REGLAGES["id"]:
		return
	for autre in couche.ids():
		if String(autre).begins_with("reglage_"):
			couche.fermer(autre)


func _contenu(id: String, app: Dictionary) -> Control:
	if id == "pictos":
		var e: Control = Explorateur.new()
		e.langue_changee.connect(changer_langue)
		e.ouvrir_document.connect(ouvrir_fiche)
		return e
	if app.get("genre", "") == "fiche":
		var doc: Control = DocumentFiche.new()
		doc.id = id.trim_prefix(PREFIXE_FICHE)
		doc.aller_dossier.connect(func(tag: String) -> void: ouvrir("pictos", {"dossier": tag}))
		doc.titre_change.connect(func(titre: String) -> void:
			var f: Control = couche.fenetre(id)
			if f:
				f.titre = titre
				f.rafraichir()
				barre.redessiner())
		return doc
	if id == REGLAGES["id"]:
		var r: Control = Reglages.new()
		r.panneau_demande.connect(func(p: String) -> void: ouvrir("reglage_" + p))
		return r
	if app.get("genre", "") == "reglage":
		var w: Control = load(Panneaux.chemin(app["panneau"])).new()
		if w.has_signal("theme_choisi"):
			w.theme_choisi.connect(changer_theme)
		if w.has_signal("relief_choisi"):
			w.relief_choisi.connect(changer_relief)
		w.bureau_change.connect(_reconstruire_bientot)
		if w.has_signal("souris_changee"):
			w.souris_changee.connect(_recreer_curseur.bind(null))
		return w
	if app.get("genre", "") == "dossier":
		var d: Control = Dossier.new()
		d.categorie = app["categorie"]
		d.lancer.connect(ouvrir)
		d.sortir.connect(_sur_sortie)
		d.glisse.connect(_sur_glisse)
		d.rangement_change.connect(_apres_rangement)
		d.porteur = calque_glisse
		return d
	return Control.new()
