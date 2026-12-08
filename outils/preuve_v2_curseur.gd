## Preuve du lot B du bureau V2 (07/12) : le curseur CoccOs.
##
## - Le curseur de la V1 (scripts/effets/curseur.gd, réutilisé tel quel) est sur le bureau V2, dans un
##   calque au-dessus de tout ; le pointeur système est masqué. (Sans tête, le serveur d'affichage ne
##   retient pas Input.mouse_mode : on lit ce que le bureau a demandé, Bureau.pointeur_visible ; la
##   capture en fenêtre réelle, capture_v2_langue.gd, affiche le vrai mode.)
## - Il suit la vraie souris (de vrais événements envoyés à la fenêtre) et pulse au clic.
## - Il reflète [souris] (forme, taille, vitesse) ; la fenêtre « Souris » le change sans reconstruire.
## - Au doigt, il se cache ; la vraie souris le ramène.
## - Bulles et lanceur sont des panneaux du bureau, sous le calque du curseur (aucune fenêtre surgissante).
## - Un jeu V1 lancé : pointeur système rendu, rien du bureau V2 ne reste ; au retour, le curseur revient.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_curseur.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Retour := preload("res://v2/scripts/bureau/retour_v2.gd")
const CurseurOS := preload("res://scripts/effets/curseur.gd")
const Bureau := preload("res://v2/scripts/bureau_v2.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _attendre(n := 3) -> void:
	for i in n:
		await process_frame


func _vers_fenetre(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func _bouger(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = _vers_fenetre(p)
	m.global_position = _vers_fenetre(p)
	m.relative = Vector2(4, 4)
	root.push_input(m)
	await process_frame


func _cliquer(p: Vector2, appui := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = appui
	e.position = _vers_fenetre(p)
	e.global_position = _vers_fenetre(p)
	root.push_input(e)


## Le plus haut calque (CanvasLayer) de l'arbre, hors celui du curseur.
func _plus_haut_calque(sauf: Node) -> int:
	var haut := 0
	for c in root.find_children("*", "CanvasLayer", true, false):
		if c != sauf:
			haut = maxi(haut, (c as CanvasLayer).layer)
	return haut


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "langue")
	for cle in ["forme_curseur", "taille_curseur", "vitesse_curseur"]:
		PinConfig.effacer_option("souris", cle)
	Registre.reinitialiser_rangement()
	Style.appliquer("clair")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	current_scene = bureau
	await _attendre(2)

	# 1. Le curseur CoccOs, au-dessus de tout ; le pointeur système masqué.
	var c: Node2D = bureau.curseur
	_verifier(c != null and c.get_script() == CurseurOS, "le bureau V2 porte le curseur de la V1 (curseur.gd, tel quel)")
	_verifier(c._forme == "coccinelle" and c.scale.is_equal_approx(Vector2.ONE * CurseurOS.ECHELLES_TAILLE["moyen"]),
		"sans réglage : la coccinelle, taille moyenne (PC)")
	_verifier(not Bureau.pointeur_visible, "le bureau a masqué le pointeur système")
	var calque: CanvasLayer = c.get_parent()
	bureau.ouvrir("pictos")
	bureau.basculer_lanceur()
	await _attendre(2)
	_verifier(calque.layer > _plus_haut_calque(calque) and calque.get_parent() == bureau,
		"son calque (%d) est au-dessus de tout le reste (fenêtres, lanceur, icône portée)" % calque.layer)
	_verifier(bureau.lanceur.get_viewport() == root and bureau.find_children("*", "Window", true, false).is_empty(),
		"le lanceur est dessiné dans le bureau, sous le curseur (pas de fenêtre à part)")
	bureau.fermer_lanceur()
	bureau.barre.basculer_langues()
	await _attendre(1)
	_verifier(bureau.barre._langues.get_viewport() == root and bureau.find_children("*", "Window", true, false).is_empty(),
		"la bulle des langues aussi")
	bureau.barre.fermer_bulles()
	if bureau.barre.find_child("volume", true, false):
		bureau.barre._ouvrir_volume()
		await _attendre(1)
		_verifier(bureau.barre._volume.get_viewport() == root and bureau.find_children("*", "Window", true, false).is_empty(),
			"et la bulle du volume (plus de PopupPanel)")
		bureau.barre.fermer_bulles()
	bureau.couche.fermer("pictos")
	await _attendre(1)

	# 2. Il suit la vraie souris, il pulse au clic.
	var p := Vector2(640, 400)
	await _bouger(p)
	_verifier(c.visible and c.position.distance_to(p) < 1.5, "il suit la vraie souris : %s pour %s" % [c.position, p])
	var p2 := Vector2(300, 220)
	await _bouger(p2)
	_verifier(c.position.distance_to(p2) < 1.5, "… partout : %s" % c.position)
	var base: float = c.scale.x
	_cliquer(p2)
	await create_timer(0.04).timeout
	var pendant: float = c.scale.x
	_cliquer(p2, false)
	await create_timer(0.4).timeout
	_verifier(pendant < base - 0.01 and is_equal_approx(c.scale.x, base), "au clic il pulse (%.2f → %.2f → %.2f)" % [base, pendant, c.scale.x])

	# 3. La fenêtre « Souris » : forme, taille, vitesse suivent sans reconstruire le bureau.
	var couche_avant: Control = bureau.couche
	bureau.ouvrir("reglage_souris")
	await _attendre(2)
	var ps: Control = bureau.couche.fenetre("reglage_souris").corps.get_child(0)
	(ps.find_child("forme_abeille", true, false) as Button).pressed.emit()
	await _attendre(1)
	_verifier(bureau.curseur != c and bureau.curseur._forme == "abeille", "forme « abeille » : le curseur du bureau devient l'abeille")
	(ps.find_child("taille_grand", true, false) as Button).pressed.emit()
	await _attendre(1)
	_verifier(bureau.curseur.scale.is_equal_approx(Vector2.ONE * CurseurOS.ECHELLES_TAILLE["grand"]), "taille « grand » : il grossit")
	(ps.find_child("vitesse", true, false) as HSlider).value = 0.5
	await _attendre(1)
	_verifier(is_equal_approx(bureau.curseur._vitesse, 0.5), "vitesse 50 %% : le curseur la prend (%.2f)" % bureau.curseur._vitesse)
	_verifier(bureau.couche == couche_avant and bureau.couche.fenetre("reglage_souris") != null and bureau.curseur.position.distance_to(p2) < 1.5,
		"sans reconstruire le bureau : la fenêtre Souris reste ouverte, le curseur reste où il était")
	(ps.find_child("forme_coccinelle", true, false) as Button).pressed.emit()
	(ps.find_child("taille_moyen", true, false) as Button).pressed.emit()
	(ps.find_child("vitesse", true, false) as HSlider).value = 1.0
	await _attendre(1)
	bureau.couche.fermer("reglage_souris")
	c = bureau.curseur
	_verifier(c._forme == "coccinelle", "retour à la coccinelle")

	# 4. Au doigt : il se cache ; la vraie souris le ramène.
	var doigt := InputEventScreenTouch.new()
	doigt.index = 0
	doigt.pressed = true
	doigt.position = _vers_fenetre(Vector2(500, 500))
	root.push_input(doigt)
	await _attendre(1)
	_verifier(not c.visible and not bureau.souris_reelle, "au doigt, le curseur se cache")
	doigt = doigt.duplicate()
	doigt.pressed = false
	root.push_input(doigt)
	await _attendre(1)
	_verifier(not c.visible, "… et le reste quand le doigt se lève")
	await _bouger(Vector2(700, 300))
	_verifier(c.visible and bureau.souris_reelle and c.position.distance_to(Vector2(700, 300)) < 1.5, "la vraie souris le ramène, à sa place")
	bureau.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	_verifier(not c.visible, "la souris sort de la fenêtre : il se cache")
	bureau.notification(Node.NOTIFICATION_WM_MOUSE_ENTER)
	_verifier(c.visible, "elle revient : il revient")

	# 5. Le thème change (le bureau se reconstruit) : un seul curseur, toujours là.
	bureau.changer_theme("sombre")
	await _attendre(2)
	_verifier(bureau.curseur != null and is_instance_valid(bureau.curseur) and bureau.find_children("curseur", "", true, false).size() == 1
		and bureau.curseur.position.distance_to(Vector2(700, 300)) < 1.5, "après une reconstruction : un seul curseur, à la même place")
	bureau.changer_theme("clair")
	await _attendre(2)

	# 6. Un jeu V1 : le pointeur système lui est rendu, rien du bureau V2 ne reste ; au retour, le curseur.
	var jeu := Apps.par_id("ballons")
	bureau.lancer_jeu(jeu)
	_verifier(Bureau.pointeur_visible, "au lancement d'un jeu, le pointeur système est rendu")
	await _attendre(4)
	var scene: Node = current_scene
	_verifier(scene != null and scene.scene_file_path == jeu["scene"], "le jeu a pris l'écran (%s)" % [scene.scene_file_path if scene else null])
	_verifier(root.find_children("calque_curseur", "CanvasLayer", true, false).is_empty() and not is_instance_valid(bureau),
		"rien du bureau V2 ne reste derrière (ni bureau, ni calque du curseur)")
	change_scene_to_file("res://scenes/bureau.tscn")  # le jeu rentre au bureau V1 : le gardien ramène la V2
	for i in 8:
		await process_frame
	var revenu: Node = current_scene
	_verifier(revenu != null and revenu.scene_file_path == "res://v2/scenes/bureau_v2.tscn" and revenu.curseur != null
		and revenu.curseur.is_inside_tree() and not Bureau.pointeur_visible,
		"au retour, le curseur du bureau V2 est là, le pointeur système de nouveau masqué")
	_verifier(root.find_children("calque_curseur", "CanvasLayer", true, false).size() == 1, "un seul calque de curseur")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
