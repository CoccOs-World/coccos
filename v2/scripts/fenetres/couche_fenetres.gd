## CoccOs V2 — la couche de fenêtres (v2/PLAN_V2.md, marche 1).
##
## UNE seule couche tient toutes les fenêtres du bureau V2 : leur rang, la fenêtre active,
## leur place et leur taille. « La fenêtre s'écrit une fois » (DesktOop, RES du 07/12) :
## l'explorateur, les dossiers d'icônes, les réglages, demain les autres apps passent tous ici.
##
## Les règles :
##   - une fenêtre par app : rouvrir une app ouverte la remet devant et la recale sur sa cible ;
##   - tout appui dans une fenêtre la met devant, et la fenêtre active se voit ;
##   - agrandir garde la géométrie d'avant, et le même bouton la rend ;
##   - la place et la taille sont retenues PAR APP, une entrée par identifiant (jamais tout
##     le tableau réécrit), et seulement après un geste de l'utilisateur ;
##   - « une géométrie retenue est une préférence, pas un ordre » : elle est ajustée à la
##     zone de bureau à chaque lecture, et un écran qui change de taille n'enregistre rien ;
##   - sous une largeur de téléphone, chaque fenêtre devient une carte plein écran.
##
## Usage (le bureau) :
##   var couche := CoucheFenetres.new() ; add_child(couche)
##   couche.ouvrir("pictos", "Pictos", couleur, contenu, Vector2(1100, 620))
## Le contenu peut offrir `recevoir_cible(cible)` (ouvrir sur un dossier, une fiche…).
extends Control

const Fenetre := preload("res://v2/scripts/fenetres/fenetre_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

signal fenetre_ouverte(id: String)
signal fenetre_fermee(id: String)
signal active_changee(id: String)
## Une fenêtre a été réduite ou remontrée (la barre des tâches se redessine).
signal etat_change

const SECTION := "v2_fenetres"
## En dessous de cette largeur, plus de fenêtres : des cartes plein écran (DesktOop : 760 px).
const LARGEUR_TELEPHONE := 760.0
const PLANCHER := Vector2(240, 160)
const PAS_CASCADE := 26.0

## La place réservée à la barre des tâches du bureau V2 : en bas (par défaut), en haut, à gauche
## ou à droite (un seul côté à la fois, voir reserver()).
var reserve_bas := 0.0:
	set(valeur):
		reserve_bas = valeur
		_reposer_tout()
var reserve_haut := 0.0
var reserve_gauche := 0.0
var reserve_droite := 0.0
## Une fenêtre neuve ne se pose pas plus haut ni plus à gauche que ce point : le bureau y
## garde ses icônes visibles (la fenêtre peut ensuite être déplacée ou agrandie).
var depart_min := Vector2.ZERO
## Barre des fenêtres et boutons à l'échelle de la cible (V1 : 1,15 sur Android).
var echelle := 1.15 if OS.has_feature("android") else 1.0

var _fenetres := {}      # id → fenêtre
var _active: Control = null
var _cascade := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # le bureau, dessous, garde ses clics
	resized.connect(_reposer_tout)


## La zone de bureau : la couche moins la barre des tâches. Tout se calcule contre elle.
func scene() -> Rect2:
	return Rect2(Vector2(reserve_gauche, reserve_haut), Vector2(maxf(0.0, size.x - reserve_gauche - reserve_droite),
		maxf(0.0, size.y - reserve_haut - reserve_bas)))


## Réserve l'épaisseur de la barre sur un côté ("bas", "haut", "gauche", "droite"), les autres à 0.
func reserver(cote: String, epaisseur: float) -> void:
	reserve_haut = epaisseur if cote == "haut" else 0.0
	reserve_gauche = epaisseur if cote == "gauche" else 0.0
	reserve_droite = epaisseur if cote == "droite" else 0.0
	reserve_bas = epaisseur if cote == "bas" else 0.0  # en dernier : repose les fenêtres


func petit_ecran() -> bool:
	return size.x > 0.0 and size.x < LARGEUR_TELEPHONE


func fenetre(id: String) -> Control:
	return _fenetres.get(id)


func ids() -> Array:
	return _fenetres.keys()


func active() -> Control:
	return _active


## Ouvre l'app `id` dans sa fenêtre, ou la ramène devant si elle est déjà ouverte.
func ouvrir(id: String, titre: String, couleur: Color, contenu: Control, taille_voulue: Vector2,
		cible: Variant = null) -> Control:
	if _fenetres.has(id):
		var deja: Control = _fenetres[id]
		deja.visible = true
		mettre_devant(deja)
		if contenu and contenu != _contenu(deja):
			contenu.queue_free()  # une fenêtre par app : le second contenu n'est pas posé
		if cible != null and _contenu(deja) and _contenu(deja).has_method("recevoir_cible"):
			_contenu(deja).recevoir_cible(cible)
		return deja
	var f: Control = Fenetre.new()
	f.id = id
	f.titre = titre
	f.couleur = couleur
	f.echelle = echelle
	f.deplacable = PinConfig.lire_option("bureau", "fenetres_deplacables", false)
	f.scene = scene()
	add_child(f)
	f.corps.add_child(contenu)
	f.geste_fini.connect(_enregistrer)
	f.fermer_demande.connect(func(x: Control) -> void: fermer(x.id))
	f.agrandir_demande.connect(basculer_agrandie)
	f.reduire_demande.connect(func(x: Control) -> void: reduire(x.id))
	_fenetres[id] = f
	_poser_a_l_ouverture(f, taille_voulue * echelle)
	mettre_devant(f)
	if cible != null and contenu.has_method("recevoir_cible"):
		contenu.recevoir_cible(cible)
	fenetre_ouverte.emit(id)
	return f


func fermer(id: String) -> void:
	var f: Control = _fenetres.get(id)
	if f == null:
		return
	_fenetres.erase(id)
	remove_child(f)
	f.queue_free()
	if _active == f:
		_active = null
		# Celle de dessous redevient la fenêtre active (on ne reste pas sans fenêtre active).
		_activer_celle_du_dessus()
	fenetre_fermee.emit(id)


## Met la fenêtre au premier plan et en fait la fenêtre active (une fenêtre réduite revient).
func mettre_devant(f: Control) -> void:
	var revenue := not f.visible
	f.visible = true
	move_child(f, -1)
	if revenue:
		etat_change.emit()
	if _active == f:
		return
	if _active and is_instance_valid(_active):
		_active.active = false
		_active.rafraichir()
	_active = f
	f.active = true
	f.rafraichir()
	active_changee.emit(f.id)


func est_reduite(id: String) -> bool:
	var f: Control = _fenetres.get(id)
	return f != null and not f.visible


## Réduire : la fenêtre se cache dans la barre des tâches ; celle de dessous devient active.
func reduire(id: String) -> void:
	var f: Control = _fenetres.get(id)
	if f == null or not f.visible:
		return
	f.visible = false
	f.active = false
	f.rafraichir()
	if _active == f:
		_active = null
		_activer_celle_du_dessus()
	etat_change.emit()


## Le bouton d'une fenêtre dans la barre des tâches, la règle des trois cas (DesktOop) :
## réduite → on la montre ; devant → on la réduit ; derrière → on la ramène devant.
func basculer_depuis_barre(id: String) -> void:
	var f: Control = _fenetres.get(id)
	if f == null:
		return
	if not f.visible:
		mettre_devant(f)
	elif f == _active:
		reduire(id)
	else:
		mettre_devant(f)


func _activer_celle_du_dessus() -> void:
	var dessus: Control = null
	for autre in get_children():
		if autre.get("id") != null and _fenetres.has(autre.id) and autre.visible:
			dessus = autre
	if dessus:
		mettre_devant(dessus)
	else:
		active_changee.emit("")


## Ce qui est ouvert, de la fenêtre du fond à celle de devant : de quoi tout reposer à l'identique
## après une reconstruction du bureau (changement de thème). Le contenu dit où il en est
## (`ce_que_je_montre`). Rien n'est enregistré.
func instantane() -> Array:
	var etat := []
	for f in get_children():
		if f.get("id") == null or not _fenetres.has(f.id):
			continue
		var contenu := _contenu(f)
		etat.append({
			"id": f.id, "rect": Rect2(f.position, f.size), "agrandie": f.agrandie, "avant": f.avant,
			"active": f == _active, "reduite": not f.visible, "rang": _fenetres.keys().find(f.id),
			"cible": contenu.ce_que_je_montre() if contenu and contenu.has_method("ce_que_je_montre") else null,
		})
	return etat


## Repose une fenêtre rouverte selon son instantané (position, taille, agrandie).
func reprendre(f: Control, e: Dictionary) -> void:
	f.agrandie = e.get("agrandie", false)
	f.avant = e.get("avant", Rect2())
	_reposer(f, e.get("rect", Rect2(f.position, f.size)))


## Agrandir, ou rendre la taille d'avant — le même bouton.
func basculer_agrandie(f: Control) -> void:
	if petit_ecran():
		return
	if f.agrandie:
		f.agrandie = false
		_poser(f, ajuster(f.avant))
	else:
		f.avant = Rect2(f.position, f.size)
		f.agrandie = true
		_poser(f, scene())
	f.rafraichir()
	_enregistrer(f)


## Une géométrie retenue est une préférence : taille plafonnée à la zone, plancher, et
## position ramenée ENTIÈREMENT dans la zone.
func ajuster(r: Rect2) -> Rect2:
	var zone := scene()
	var taille := Vector2(clampf(r.size.x, minf(PLANCHER.x, zone.size.x), zone.size.x),
		clampf(r.size.y, minf(PLANCHER.y, zone.size.y), zone.size.y))
	var pos := Vector2(clampf(r.position.x, zone.position.x, zone.end.x - taille.x),
		clampf(r.position.y, zone.position.y, zone.end.y - taille.y))
	return Rect2(pos, taille)


## Tout appui dans une fenêtre la met devant — pas seulement sur sa barre de titre.
## On regarde avant que l'interface distribue l'appui, sans le consommer.
func _input(event: InputEvent) -> void:
	var appui := Vector2.INF
	var bouton := event as InputEventMouseButton
	if bouton and bouton.pressed:
		appui = bouton.global_position
	var doigt := event as InputEventScreenTouch
	if doigt and doigt.pressed:
		appui = doigt.position
	if appui == Vector2.INF:
		return
	var enfants := get_children()
	for i in range(enfants.size() - 1, -1, -1):
		var f := enfants[i] as Control
		if f and f.visible and f.get_global_rect().has_point(appui):
			if f != _active:
				mettre_devant(f)
			return


# --- Place et taille ------------------------------------------------------------------------

func _poser_a_l_ouverture(f: Control, taille_voulue: Vector2) -> void:
	f.libre = not petit_ecran()
	var lue: Variant = PinConfig.lire_option(SECTION, f.id, null)
	if lue is Dictionary and not petit_ecran():
		var r := Rect2(lue.get("x", 0.0), lue.get("y", 0.0), lue.get("l", taille_voulue.x), lue.get("h", taille_voulue.y))
		var av: Array = lue.get("avant", [])
		if av.size() == 4:
			f.avant = Rect2(av[0], av[1], av[2], av[3])
		if lue.get("agrandie", false):
			f.agrandie = true
			if f.avant.size == Vector2.ZERO:
				f.avant = r
		_reposer(f, r)
		return
	# Première ouverture : au centre, puis en cascade pour les suivantes.
	var zone := scene()
	var depart := (zone.position + (zone.size - taille_voulue) / 2.0).max(depart_min)
	var r := Rect2(depart + Vector2.ONE * PAS_CASCADE * _cascade, taille_voulue)
	_cascade = (_cascade + 1) % 6
	_reposer(f, r)


## Pose la fenêtre selon son état, sans rien enregistrer.
func _reposer(f: Control, voulue: Rect2) -> void:
	f.scene = scene()
	f.libre = not petit_ecran()
	if not f.libre or f.agrandie:
		_poser(f, scene())
	else:
		_poser(f, ajuster(voulue))
	f.rafraichir()


func _poser(f: Control, r: Rect2) -> void:
	f.position = r.position
	f.size = r.size


## L'écran a changé de taille : on rapatrie, on n'enregistre RIEN (un écran qui rétrécit ne
## doit pas écraser la disposition choisie sur grand écran).
func _reposer_tout() -> void:
	for f in _fenetres.values():
		var retenue := Rect2(f.position, f.size)
		var lue: Variant = PinConfig.lire_option(SECTION, f.id, null)
		if lue is Dictionary and not f.agrandie:
			retenue = Rect2(lue.get("x", retenue.position.x), lue.get("y", retenue.position.y),
				lue.get("l", retenue.size.x), lue.get("h", retenue.size.y))
		_reposer(f, retenue)


## Après un geste explicite : une entrée pour CETTE app, fusionnée avec les autres.
func _enregistrer(f: Control) -> void:
	if petit_ecran():
		return  # une carte plein écran n'est pas une préférence de place
	var r: Rect2 = f.avant if f.agrandie else Rect2(f.position, f.size)
	PinConfig.ecrire_option(SECTION, f.id, {
		"x": r.position.x, "y": r.position.y, "l": r.size.x, "h": r.size.y,
		"agrandie": f.agrandie,
		"avant": [f.avant.position.x, f.avant.position.y, f.avant.size.x, f.avant.size.y],
	})


func _contenu(f: Control) -> Control:
	return f.corps.get_child(0) if f.corps.get_child_count() > 0 else null
