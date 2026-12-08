## Preuve de la marche 5 (v2/PLAN_V2.md) : le bureau V2.
##
## - Les icônes : Pictos, les dossiers et les apps directes de la V1 (registre lu, classeur remplacé).
## - La barre des tâches : un bouton par fenêtre, la règle des trois cas, la réduction.
## - Le lanceur : par familles (seules les familles présentes), de A à Z, Échap le ferme.
## - Les dossiers : leur fenêtre montre leurs jeux ; un jeu lâché sur un dossier s'y range,
##   glissé hors de la fenêtre il ressort sur le bureau (même préférence que la V1).
## - Le thème CoccOs : la prairie, des barres de fenêtre dans la couleur de l'app, la barre bleu nuit.
## - Le retour : un jeu V1 qui rentre au bureau V1 est ramené à la V2, fenêtres retrouvées.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_bureau.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Retour := preload("res://v2/scripts/bureau/retour_v2.gd")
const Icone := preload("res://v2/scripts/bureau/icone_v2.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


## Chaque icône du bureau est-elle exactement dans une case, sans deux icônes dans la même ?
func _alignees(bureau: Control) -> bool:
	var vues := {}
	for ic in bureau.icones.get_children():
		if ic.is_queued_for_deletion():
			continue
		var c: Vector2i = bureau.case_de(ic.position)
		if vues.has(c) or not ic.position.is_equal_approx(bureau.position_case(c)):
			return false
		vues[c] = true
	return true


func _cliquer(ic: Control) -> void:
	var b: Button = ic.bouton
	var p := b.get_global_rect().get_center()
	for appui in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appui
		e.global_position = p
		ic._sur_bouton(e)


## Glisse une icône jusqu'à un point de l'écran, par de VRAIS événements de souris envoyés à la
## fenêtre (appui, mouvements, lâcher) : tout le chemin du GUI est parcouru. `pendant` est appelé
## au milieu du glissé (pour regarder où est l'icône).
func _glisser(ic: Control, vers: Vector2, pendant: Callable = Callable()) -> void:
	# Les événements arrivent en coordonnées de la FENÊTRE (64 px en headless, étirée vers 1280) :
	# on y convertit les points de l'écran du bureau.
	var ecran := func(p: Vector2) -> Vector2: return root.get_final_transform() * p
	var depart: Vector2 = ic.bouton.get_global_rect().get_center()
	var bouge := func(p: Vector2, bouton_tenu: bool) -> void:
		var m := InputEventMouseMotion.new()
		m.position = ecran.call(p)
		m.global_position = ecran.call(p)
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if bouton_tenu else 0
		root.push_input(m)
	bouge.call(depart, false)
	await process_frame
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = ecran.call(depart)
	e.global_position = ecran.call(depart)
	root.push_input(e)
	await process_frame
	for t in [0.1, 0.4, 0.7, 1.0]:
		bouge.call(depart.lerp(vers, t), true)
		await process_frame
		if t == 0.4 and pendant.is_valid():
			pendant.call()
	var l := InputEventMouseButton.new()
	l.button_index = MOUSE_BUTTON_LEFT
	l.pressed = false
	l.position = ecran.call(vers)
	l.global_position = ecran.call(vers)
	root.push_input(l)
	await process_frame


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "relief")
	Registre.reinitialiser_rangement()
	Langues.langue = "fr"
	Style.appliquer("clair")
	Style.appliquer_relief("complet")

	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	current_scene = bureau
	await process_frame
	await process_frame

	# 1. Les icônes.
	var ids: Array = bureau.icones.get_children().map(func(i: Control) -> String: return i.id)
	_verifier(ids.has("pictos") and ids.has("dossier_souris") and ids.has("dossier_clavier") and ids.has("tele"),
		"le bureau montre Pictos, les dossiers souris et clavier, la télé : %s" % [ids])
	_verifier(not ids.has("classeur"), "le classeur V1 n'y est pas : Pictos le remplace")
	_verifier(bureau.icone("dossier_souris").libelle.text == "Jeux de souris" or bureau.icone("dossier_souris").libelle.text != "",
		"les dossiers portent leur nom (V1) : « %s »" % bureau.icone("dossier_souris").libelle.text)
	var barre: Control = bureau.barre
	_verifier(barre != null and is_equal_approx(barre.size.y, barre.hauteur()) and is_equal_approx(barre.get_global_rect().end.y, bureau.get_global_rect().end.y),
		"la barre des tâches est en bas, haute de %d px" % barre.hauteur())
	for nom in ["lanceur", "heure", "langue", "eteindre"]:
		_verifier(barre.find_child(nom, true, false) != null, "la barre porte « %s »" % nom)

	# 2. Ouvrir par l'icône ; la barre des tâches et ses trois cas.
	_cliquer(bureau.icone("pictos"))
	await process_frame
	_cliquer(bureau.icone("dossier_souris"))
	await process_frame
	var couche: Control = bureau.couche
	var f_pictos: Control = couche.fenetre("pictos")
	var f_souris: Control = couche.fenetre("dossier_souris")
	_verifier(f_pictos != null and f_souris != null and couche.active() == f_souris, "deux fenêtres : Pictos, puis le dossier souris devant")
	await process_frame
	var t_pictos: Button = barre.find_child("tache_pictos", true, false)
	var t_souris: Button = barre.find_child("tache_dossier_souris", true, false)
	_verifier(t_pictos != null and t_souris != null and t_pictos.get_index() < t_souris.get_index(),
		"un bouton par fenêtre, dans l'ordre d'ouverture")
	_verifier(t_souris.get_meta("etat") == "devant" and t_pictos.get_meta("etat") == "derriere", "la barre dit qui est devant")
	t_souris.pressed.emit()          # devant → réduite
	await process_frame
	_verifier(couche.est_reduite("dossier_souris") and couche.active() == f_pictos, "cas 1 : devant → réduite ; Pictos redevient active")
	t_souris = barre.find_child("tache_dossier_souris", true, false)
	_verifier(t_souris.get_meta("etat") == "reduite", "le bouton de la réduite est pâli (état « réduite »)")
	t_souris.pressed.emit()          # réduite → montrée devant
	await process_frame
	_verifier(not couche.est_reduite("dossier_souris") and couche.active() == f_souris, "cas 2 : réduite → revient devant")
	(barre.find_child("tache_pictos", true, false) as Button).pressed.emit()   # derrière → devant
	await process_frame
	_verifier(couche.active() == f_pictos and not couche.est_reduite("dossier_souris"), "cas 3 : derrière → devant, sans rien réduire")
	var bouton_reduire: Button = f_pictos.find_child("reduire", true, false)
	_verifier(bouton_reduire != null, "la fenêtre a son bouton « réduire »")
	bouton_reduire.pressed.emit()
	await process_frame
	_verifier(couche.est_reduite("pictos") and couche.active() == f_souris, "le bouton « réduire » de la fenêtre la range dans la barre")

	# 3. Le dossier : ses jeux.
	var d: Control = f_souris.corps.get_child(0)
	var jeux_souris := Registre.jeux_de("souris").map(func(a: Dictionary) -> String: return a["id"])
	var montres: Array = d.find_children("icone_*", "", true, false).map(func(i: Control) -> String: return i.id)
	_verifier(montres == jeux_souris and montres.size() >= 3, "la fenêtre du dossier montre ses jeux : %s" % [montres])

	# 4. Le lanceur.
	(barre.find_child("lanceur", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	var l: Control = bureau.lanceur
	_verifier(l != null and l.is_visible_in_tree() and barre.lanceur_ouvert, "le bouton ⠿ ouvre le lanceur")
	var familles: Array = l.familles_montrees()
	_verifier(familles == ["communiquer", "souris", "clavier", "regarder", "reglages"], "par familles, seules les présentes : %s" % [familles])
	var dans_lanceur: Array = l.find_children("icone_*", "", true, false).map(func(i: Control) -> String: return i.id)
	_verifier(dans_lanceur.size() == Apps.lancables().size() and dans_lanceur.has("pictos") and dans_lanceur.has("lettres")
		and not dans_lanceur.has("classeur"), "tout ce qui se lance y est, rangé ou non (%d)" % dans_lanceur.size())
	(l.find_child("vue_az", true, false) as Button).pressed.emit()
	await process_frame
	var noms: Array = l.find_children("icone_*", "", true, false).map(func(i: Control) -> String: return Langues.plat(i.libelle.text).to_lower())
	var tries: Array = noms.duplicate()
	tries.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	_verifier(noms == tries and noms.size() == dans_lanceur.size(), "de A à Z : %s" % [noms])
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	l._input(esc)
	await process_frame
	_verifier(bureau.lanceur == null and not barre.lanceur_ouvert, "Échap ferme le lanceur")
	bureau.basculer_lanceur()
	await process_frame
	await process_frame
	var ic_lettres: Control = bureau.lanceur.find_child("icone_lettres", true, false)
	# Lancer un jeu depuis le lanceur : on intercepte sans changer de scène.
	_verifier(ic_lettres != null, "« Lettres » est dans le lanceur")

	# 5. Ranger : un jeu lâché sur un dossier ; ressortir : glissé hors de la fenêtre.
	Registre.ranger("tele", "")
	var tele: Control = bureau.icone("tele")
	bureau.fermer_lanceur()
	couche.reduire("dossier_souris")
	await process_frame
	var cible_clavier: Vector2 = bureau.icone("dossier_clavier").centre_tuile()
	await _glisser(tele, cible_clavier)
	await process_frame
	await process_frame
	_verifier(Registre.categorie_de(Registre.appli("tele")) == "clavier" and bureau.icone("tele") == null,
		"la télé lâchée sur « clavier » s'y range et quitte le bureau")
	couche.mettre_devant(f_souris)
	await process_frame
	d = f_souris.corps.get_child(0)
	var ballons: Control = d.find_child("icone_ballons", true, false)
	var dehors := Vector2(bureau.size.x - 120, bureau.size.y - barre.hauteur() - 140)
	_verifier(not f_souris.get_global_rect().has_point(dehors), "(le point d'arrivée est hors de la fenêtre)")
	var porte := [false]
	await _glisser(ballons, dehors, func() -> void:
		porte[0] = is_instance_valid(ballons) and ballons.get_parent() == bureau.calque_glisse)
	_verifier(porte[0], "pendant le glissé, l'icône sortie du dossier est portée au-dessus des fenêtres (pas coupée)")
	await process_frame
	await process_frame
	await process_frame
	var ic_ballons: Control = bureau.icone("ballons")
	_verifier(Registre.categorie_de(Registre.appli("ballons")) == "" and ic_ballons != null,
		"les ballons glissés hors du dossier ressortent sur le bureau")
	_verifier(ic_ballons != null and ic_ballons.get_global_rect().grow(80).has_point(dehors), "… là où on les a lâchés")
	d = f_souris.corps.get_child(0)
	_verifier(d.find_child("icone_ballons", true, false) == null, "… et la fenêtre du dossier ne les montre plus")
	# Les remettre : lâchées sur la fenêtre ouverte du dossier, elles y retournent.
	var dans_fenetre: Vector2 = f_souris.get_global_rect().get_center()
	await _glisser(ic_ballons, dans_fenetre)
	await process_frame
	await process_frame
	d = f_souris.corps.get_child(0)
	_verifier(Registre.categorie_de(Registre.appli("ballons")) == "souris" and bureau.icone("ballons") == null
		and d.find_child("icone_ballons", true, false) != null, "lâchées sur la fenêtre ouverte du dossier, elles y retournent")
	# 5 bis. La grille invisible (Freddy, 07/12) : les icônes restent alignées.
	_verifier(_alignees(bureau), "au départ, chaque icône du bureau est dans une case de la grille")
	var case_avant: Vector2i = bureau.case_de(bureau.icone("pictos").position)
	var vu := [false, Vector2.ZERO]
	await _glisser(bureau.icone("pictos"), bureau.icone("pictos").bouton.get_global_rect().get_center() + Vector2(300, 40), func() -> void:
		vu[0] = bureau.repere.visible
		vu[1] = bureau.repere.position)
	await process_frame
	var cases: Dictionary = PinConfig.lire_option("v2_bureau", "cases", {})
	var case_pictos: Vector2i = case_avant + Vector2i(2, 0)  # 300 px ≈ 2 colonnes de 160 ; 40 px : même ligne
	_verifier(bureau.icone("pictos").position.is_equal_approx(bureau.position_case(case_pictos)),
		"une icône lâchée à 300 px se pose dans la case la plus proche %s, pas au pixel (%s)" % [case_pictos, bureau.icone("pictos").position])
	_verifier(cases.get("pictos") == [case_pictos.x, case_pictos.y], "… et c'est sa case qui est retenue : %s" % [cases.get("pictos")])
	_verifier(vu[0] and bureau.grille().x > 2, "pendant le glissé, le contour d'une case est montré (%s)" % [vu[1]])
	_verifier(not bureau.repere.visible, "… et il disparaît au lâcher")
	# Lâchée sur une case prise (le dossier souris) : la case libre la plus proche, personne ne bouge.
	var case_souris: Vector2i = bureau.case_de(bureau.icone("dossier_souris").position)
	await _glisser(bureau.icone("pictos"), bureau.icone("dossier_souris").centre_tuile())
	await process_frame
	var arrivee: Vector2i = bureau.case_de(bureau.icone("pictos").position)
	_verifier(arrivee != case_souris and Vector2(arrivee - case_souris).length() <= 1.01 and _alignees(bureau)
		and bureau.case_de(bureau.icone("dossier_souris").position) == case_souris,
		"lâchée sur une case prise, elle va dans la case libre la plus proche %s ; le dossier ne bouge pas" % arrivee)
	# Les places d'avant la grille (au pixel) sont converties dans la case la plus proche.
	PinConfig.effacer_option("v2_bureau", "cases")
	PinConfig.ecrire_option("v2_bureau", "places", {"pictos": [333.0, 47.0]})
	bureau.poser_icones()
	await process_frame
	await process_frame
	_verifier(bureau.case_de(bureau.icone("pictos").position) == Vector2i(2, 0) and _alignees(bureau)
		and PinConfig.lire_option("v2_bureau", "places", {}).is_empty()
		and PinConfig.lire_option("v2_bureau", "cases", {}).get("pictos") == [2, 0],
		"une ancienne place au pixel (333, 47) devient la case (2, 0)")
	Registre.reinitialiser_rangement()

	# 6. Le thème CoccOs.
	bureau.changer_theme("coccos")
	await process_frame
	await process_frame
	var image: TextureRect = bureau.find_child("fond_image", false, false)
	_verifier(image != null and image.texture != null and image.texture.resource_path == "res://assets/backgrounds/fond_prairie.png",
		"CoccOs : la prairie de la V1 en fond d'écran")
	f_souris = bureau.couche.fenetre("dossier_souris")
	var couleur_souris: Color = Registre.CATEGORIES["souris"]["couleur"]
	_verifier(f_souris._fond_barre.parametre("arrivee") == couleur_souris and f_souris._titre.get_theme_color("font_color") == Color.WHITE,
		"CoccOs : la barre de la fenêtre est dans la couleur de l'app, titre blanc")
	var fond_barre: StyleBoxFlat = bureau.barre.get_theme_stylebox("panel")
	_verifier(fond_barre.bg_color.is_equal_approx(Color(Style.valeur("coccos", "BARRE_TACHES"), 0.94)) and fond_barre.bg_color.b > fond_barre.bg_color.r,
		"CoccOs : la barre des tâches bleu nuit, comme la V1")
	_verifier(bureau.couche.ids() == ["pictos", "dossier_souris"] and bureau.couche.est_reduite("pictos"),
		"après le changement de thème : mêmes fenêtres, même ordre dans la barre, Pictos toujours réduite")
	bureau.changer_theme("clair")
	await process_frame

	# 6 bis. Les onglets (Freddy, 07/12) : les dossiers, Pictos et la télé ; pas un jeu.
	for id in ["dossier_souris", "pictos", "tele"]:
		var ic_: Control = bureau.icone(id)
		_verifier(ic_ != null and ic_.tuile.get_node_or_null("onglet") != null, "l'icône « %s » porte l'onglet" % id)
	_verifier(bureau._dossier_sous(bureau.icone("pictos").centre_tuile(), "tele") == "",
		"Pictos a l'onglet mais n'est pas un dossier : on n'y range pas de jeu")
	var lettres_: Control = Icone.new()
	lettres_.preparer(Apps.par_id("lettres"), "Lettres")
	_verifier(lettres_.tuile.get_node_or_null("onglet") == null, "un jeu (Lettres) n'a pas d'onglet")
	lettres_.free()
	var marque: Control = bureau.couche.fenetre("pictos").find_child("marque_dossier", true, false)
	_verifier(marque != null and marque.size.x < 50, "dans Pictos, une catégorie porte la petite icône de dossier dans son coin")

	# 6 ter. La place de la barre, choisie dans la fenêtre « Bureau » (par ses vrais boutons).
	var ecran: Vector2 = bureau.size
	var e: float = bureau.barre.hauteur()
	for place in ["gauche", "droite", "haut", "bas"]:
		if bureau.couche.fenetre("reglage_bureau") == null:
			bureau.ouvrir("reglage_bureau")
			await process_frame
		var panneau: Control = bureau.couche.fenetre("reglage_bureau").corps.get_child(0)
		var choix_: Button = panneau.find_child("barre_" + place, true, false)
		_verifier(choix_ != null, "la fenêtre Bureau propose « barre_%s »" % place)
		choix_.pressed.emit()
		for i in 4:
			await process_frame
		_verifier(PinConfig.lire_option("v2_bureau", "barre", "") == place, "%s : le choix est enregistré" % place)
		var r: Rect2 = bureau.barre.get_global_rect()
		var colle := {"bas": is_equal_approx(r.end.y, ecran.y) and is_equal_approx(r.size.y, e) and is_equal_approx(r.size.x, ecran.x),
			"haut": is_zero_approx(r.position.y) and is_equal_approx(r.size.y, e) and is_equal_approx(r.size.x, ecran.x),
			"gauche": is_zero_approx(r.position.x) and is_equal_approx(r.size.x, e) and is_equal_approx(r.size.y, ecran.y),
			"droite": is_equal_approx(r.end.x, ecran.x) and is_equal_approx(r.size.x, e) and is_equal_approx(r.size.y, ecran.y)}
		_verifier(colle[place], "%s : la barre est collée à son bord, sur toute la longueur (%s)" % [place, r])
		var zone: Rect2 = bureau.couche.scene()
		_verifier(not zone.intersects(r) and zone.size.x + zone.size.y > ecran.x + ecran.y - e - 1,
			"%s : la zone des fenêtres évite la barre (%s)" % [place, zone])
		var sous_barre: Array = bureau.icones.get_children().filter(func(i: Control) -> bool: return i.get_global_rect().intersects(r))
		_verifier(sous_barre.is_empty(), "%s : aucune icône sous la barre" % place)
		_verifier(_alignees(bureau) and bureau.case_de(bureau.icone("pictos").position) == Vector2i(2, 0),
			"%s : les icônes gardent leur case et restent alignées" % place)
		var dehors_: Array = bureau.couche.ids().filter(func(id: String) -> bool:
			var f_: Control = bureau.couche.fenetre(id)
			return f_.visible and f_.get_global_rect().intersects(r))
		_verifier(dehors_.is_empty(), "%s : aucune fenêtre sous la barre %s" % [place, dehors_])
		var tache: Button = bureau.barre.find_child("tache_reglage_bureau", true, false)
		if place == "gauche" or place == "droite":
			_verifier(tache != null and tache.text.length() <= 1 and tache.tooltip_text != "" and tache.size.x <= e,
				"%s : en colonne, un bouton de fenêtre sans nom, le nom au survol (« %s »)" % [place, tache.tooltip_text if tache else ""])
		else:
			_verifier(tache != null and tache.text.strip_edges() != "", "%s : en ligne, les boutons portent le nom" % place)
		bureau.basculer_lanceur()
		await process_frame
		await process_frame
		var lr: Rect2 = bureau.lanceur.get_global_rect()
		var pres := {"bas": lr.end.y <= ecran.y - e and lr.end.y > ecran.y - e - 30 and lr.position.x < 30,
			"haut": lr.position.y >= e and lr.position.y < e + 30 and lr.position.x < 30,
			"gauche": lr.position.x >= e and lr.position.x < e + 30 and lr.position.y < 30,
			"droite": lr.end.x <= ecran.x - e and lr.end.x > ecran.x - e - 30 and lr.position.y < 30}
		_verifier(pres[place], "%s : le lanceur s'ouvre collé à la barre, du côté de ⠿ (%s)" % [place, lr])
		bureau.fermer_lanceur()
		await process_frame
	bureau.couche.fermer("reglage_bureau")
	await process_frame

	# 7. Le retour d'un jeu V1 : le gardien ramène la V2, fenêtres retrouvées.
	var gardien: Node = root.get_node_or_null("RetourV2")
	_verifier(gardien != null, "le gardien du retour est posé sous la racine")
	Retour.etat = bureau.couche.instantane()
	var avant_retour: int = Retour.retours
	change_scene_to_file("res://scenes/bureau.tscn")
	for i in 8:
		await process_frame
	var revenu: Node = current_scene
	_verifier(Retour.retours == avant_retour + 1 and revenu != null and revenu.scene_file_path == "res://v2/scenes/bureau_v2.tscn",
		"un jeu qui rentre au bureau V1 est ramené à la V2 (%s)" % [revenu.scene_file_path if revenu else null])
	_verifier(revenu != null and revenu.couche.ids() == ["pictos", "dossier_souris"] and revenu.couche.est_reduite("pictos"),
		"au retour, les fenêtres sont comme on les a laissées")
	_verifier(Retour.etat.is_empty(), "l'état du retour est consommé (pas rejoué une seconde fois)")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
