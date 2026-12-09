## Preuve du lot A du bureau V2 (07/12) : la langue dans la barre, les réglages en icône.
##
## - La barre : un drapeau (la langue en cours) à la place de l'engrenage ; un appui ouvre une bulle
##   avec les DEUX autres drapeaux (nom de la langue dans sa langue au survol), du côté du bureau,
##   quelle que soit la place de la barre ; Échap, un appui ailleurs ou le drapeau la ferment.
## - Le choix est enregistré ([v2] langue) et relu au lancement (défaut fr, inconnu → fr).
## - Tout suit sur-le-champ : icônes, barre, lanceur ouvert, titres, Pictos (dossier, recherche,
##   fiche), fenêtres de réglage ouvertes.
## - Pictos n'a plus ses drapeaux (la recherche a pris la place) et suit la langue venue du bureau.
## - L'icône Réglages : sur le bureau (engrenage dessiné), dans le lanceur (famille « Pour l'adulte »),
##   ouvre la fenêtre du code ; ne se range pas dans un dossier ; l'adulte la retire du bureau
##   (fenêtre « Bureau »), elle reste dans le lanceur et l'ouvre toujours.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_langue.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Drapeau := preload("res://v2/scripts/drapeau_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _attendre(n := 3) -> void:
	for i in n:
		await process_frame


## Un vrai appui (appui + lâcher) de souris à ce point de l'écran du bureau, envoyé à la fenêtre.
func _appuyer(p: Vector2) -> void:
	var fenetre: Vector2 = root.get_final_transform() * p
	var m := InputEventMouseMotion.new()
	m.position = fenetre
	m.global_position = fenetre
	root.push_input(m)
	for appui in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appui
		e.position = fenetre
		e.global_position = fenetre
		root.push_input(e)
		await process_frame


func _nouveau_bureau() -> Control:
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	current_scene = bureau
	await _attendre(2)
	return bureau


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "langue")
	PinConfig.effacer_option("v2_bureau", "barre")
	PinConfig.effacer_option("v2_bureau", "icone_reglages")
	Registre.reinitialiser_rangement()
	Langues.langue = "es"  # le bureau doit relire « fr », pas garder ce qui traîne
	Style.appliquer("clair")

	var bureau: Control = await _nouveau_bureau()
	var barre: Control = bureau.barre
	_verifier(Langues.langue == "fr", "sans réglage, le bureau démarre en français")

	# 1. Le drapeau dans la barre, à la place de l'engrenage.
	var drapeau: Button = barre.find_child("langue", true, false)
	_verifier(drapeau != null and barre.find_child("reglages", true, false) == null,
		"la barre porte le bouton « langue » et plus l'engrenage « reglages »")
	_verifier(drapeau.icon != null and drapeau.get_meta("langue", "") == "fr"
		and drapeau.icon == Drapeau.texture("fr", drapeau.icon.get_height()), "il montre le drapeau français")
	_verifier(drapeau.tooltip_text == "Changer de langue", "sa bulle d'aide : « %s »" % drapeau.tooltip_text)
	var eteindre: Button = barre.find_child("eteindre", true, false)
	_verifier(drapeau.get_index() < eteindre.get_index() and drapeau.get_parent() == eteindre.get_parent(),
		"il est à la place de l'engrenage, avant « éteindre »")

	# 2. La bulle : les deux autres langues, ouverte par un vrai appui.
	await _appuyer(drapeau.get_global_rect().get_center())
	var bulle: Control = bureau.find_child("bulle_langues", true, false)
	_verifier(bulle != null and bulle.is_visible_in_tree(), "un appui sur le drapeau ouvre la bulle des langues")
	var choix: Array = bulle.find_children("langue_*", "Button", true, false).map(func(b: Button) -> String: return b.name)
	_verifier(choix == ["langue_en", "langue_es"], "elle montre les DEUX autres langues : %s" % [choix])
	var b_en: Button = bulle.find_child("langue_en", true, false)
	var b_es: Button = bulle.find_child("langue_es", true, false)
	_verifier(b_en.tooltip_text == "English" and b_es.tooltip_text == "Español" and b_en.icon != null and b_en.text == "",
		"des drapeaux sans texte, le nom de la langue dans sa langue au survol")
	_verifier(bureau.find_children("*", "Window", true, false).is_empty(), "la bulle est un panneau du bureau, pas une fenêtre surgissante")
	await _appuyer(drapeau.get_global_rect().get_center())
	_verifier(bureau.find_child("bulle_langues", true, false) == null or not bureau.find_child("bulle_langues", true, false).is_visible_in_tree(),
		"un second appui sur le drapeau la referme")
	barre.basculer_langues()
	await _attendre(1)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _attendre(1)
	_verifier(barre._langues == null, "Échap la ferme")
	barre.basculer_langues()
	await _attendre(1)
	await _appuyer(Vector2(bureau.size.x / 2.0, bureau.size.y / 3.0))
	_verifier(barre._langues == null and Langues.langue == "fr", "un appui ailleurs la ferme, sans rien changer")

	# 3. La bulle du côté du bureau, sur les quatre places de la barre.
	for place in ["gauche", "droite", "haut", "bas"]:
		PinConfig.ecrire_option("v2_bureau", "barre", place)
		bureau._reconstruire()
		await _attendre(2)
		barre = bureau.barre
		var d: Button = barre.find_child("langue", true, false)
		barre.basculer_langues()
		await _attendre(2)
		var r: Rect2 = barre._langues.get_global_rect()
		var rb: Rect2 = barre.get_global_rect()
		var rd: Rect2 = d.get_global_rect()
		var ecran: Rect2 = bureau.get_global_rect()
		var cote := {"bas": r.end.y <= rb.position.y and r.end.y > rb.position.y - 40,
			"haut": r.position.y >= rb.end.y and r.position.y < rb.end.y + 40,
			"gauche": r.position.x >= rb.end.x and r.position.x < rb.end.x + 40,
			"droite": r.end.x <= rb.position.x and r.end.x > rb.position.x - 40}
		var face := {"bas": r.position.x < rd.end.x and r.end.x > rd.position.x, "haut": r.position.x < rd.end.x and r.end.x > rd.position.x,
			"gauche": r.position.y < rd.end.y and r.end.y > rd.position.y, "droite": r.position.y < rd.end.y and r.end.y > rd.position.y}
		_verifier(ecran.encloses(r) and not r.intersects(rb) and cote[place] and face[place],
			"barre %s : la bulle s'ouvre du côté du bureau, contre le drapeau, dans l'écran (%s)" % [place, r])
		barre.fermer_bulles()
	PinConfig.effacer_option("v2_bureau", "barre")
	bureau._reconstruire()
	await _attendre(2)

	# 4. Tout suit sur-le-champ : Pictos (dossier, recherche, fiche), réglages, lanceur ouvert.
	var f_pictos: Control = bureau.ouvrir("pictos")
	await _attendre(2)
	var e: Control = f_pictos.corps.get_child(0)
	_verifier(e.find_children("langue_*", "Button", true, false).is_empty() and e.get("_langues") == null,
		"Pictos n'a plus ses trois drapeaux")
	var champ: LineEdit = e.find_child("recherche", true, false)
	_verifier(champ != null and champ.custom_minimum_size.x >= 420, "la place rendue va au champ de recherche (%d px)" % champ.custom_minimum_size.x)
	e.ouvrir_sur("habits")
	e.chercher("cha")
	e.ouvrir_fiche("bonnet")
	await _attendre(1)
	bureau.ouvrir("reglages")
	await _attendre(1)
	var r_code: Control = bureau.couche.fenetre("reglages").corps.get_child(0)
	for chiffre in PinConfig.lire_pin():
		r_code.find_child("touche_" + chiffre, true, false).pressed.emit()
	await _attendre(1)
	bureau.ouvrir("reglage_bureau")
	await _attendre(1)
	barre = bureau.barre
	barre.basculer_langues()
	await _attendre(1)
	var vers_en: Button = barre._langues.find_child("langue_en", true, false)
	await _appuyer(vers_en.get_global_rect().get_center())
	await _attendre(3)
	barre = bureau.barre
	_verifier(Langues.langue == "en" and PinConfig.lire_option("v2", "langue", "") == "en", "un appui sur le drapeau anglais : la langue change, enregistrée")
	_verifier(barre._langues == null and bureau.find_child("bulle_langues", true, false) == null, "la bulle s'est refermée")
	var d_en: Button = barre.find_child("langue", true, false)
	_verifier(d_en.get_meta("langue", "") == "en" and d_en.tooltip_text == "Change language" and barre.find_child("lanceur", true, false).tooltip_text == "All apps",
		"la barre suit : drapeau anglais, bulles d'aide en anglais")
	_verifier(bureau.icone("pictos").libelle.text == "Pictures" and bureau.icone("reglages").libelle.text == "Settings",
		"les noms des icônes suivent : « %s », « %s »" % [bureau.icone("pictos").libelle.text, bureau.icone("reglages").libelle.text])
	var ic_souris: Control = bureau.icone("dossier_souris")
	_verifier(ic_souris != null and ic_souris.libelle.text == "The mouse", "un dossier V1 suit aussi : « %s » (Freddy, 09/12)" % (ic_souris.libelle.text if ic_souris else "?"))
	_verifier(Apps.nom(Apps.par_id("tele")) == "My TV" and Apps.nom(Apps.par_id("dossier_clavier")) == "The keyboard",
		"les jeux et apps de la V1 aussi : « %s », « %s »" % [Apps.nom(Apps.par_id("tele")), Apps.nom(Apps.par_id("dossier_clavier"))])
	var titres := {}
	for id in bureau.couche.ids():
		titres[id] = bureau.couche.fenetre(id).titre
	_verifier(titres.get("pictos") == "Pictures" and titres.get("reglages") == "Settings" and titres.get("reglage_bureau") == "Desktop",
		"les titres des fenêtres suivent : %s" % [titres])
	var e2: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	_verifier(e2 != e and e2.navigation.ici == "habits" and e2._champ.text == "cha" and bureau.couche.fenetre("fiche:bonnet") != null,
		"Pictos garde son dossier et sa recherche « cha » ; la fiche « bonnet » garde sa fenêtre")
	_verifier(e2._champ.placeholder_text == "Look for a word…" and (e2._chemin.get_child(2) as Button).text == "Clothes",
		"Pictos suit : recherche « %s », chemin « %s »" % [e2._champ.placeholder_text, (e2._chemin.get_child(2) as Button).text])
	var r2: Control = bureau.couche.fenetre("reglages").corps.get_child(0)
	var p_bureau: Control = bureau.couche.fenetre("reglage_bureau").corps.get_child(0)
	var libelles: Array = p_bureau.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	_verifier(r2.ouvert and libelles.has("The taskbar") and libelles.has("Settings icon on the desktop"),
		"les fenêtres de réglage ouvertes se redessinent en anglais")
	# Le lanceur ouvert pendant un changement de langue (venu d'ailleurs : un appui sur la bulle,
	# hors du lanceur, le ferme d'abord) : il reste ouvert, sur sa vue, dans la nouvelle langue.
	bureau.basculer_lanceur("az")
	await _attendre(2)
	bureau.changer_langue("es")
	await _attendre(3)
	_verifier(bureau.lanceur != null and bureau.lanceur.vue == "az" and (bureau.lanceur.find_child("vue_az", true, false) as Button).text == "De la A a la Z",
		"le lanceur ouvert reste ouvert, sur sa vue « De A à Z », en espagnol")
	bureau.fermer_lanceur()
	bureau.changer_langue("en")
	await _attendre(3)

	# 5. Le choix est relu au lancement ; une valeur inconnue donne le français.
	root.remove_child(bureau)
	bureau.free()
	Langues.langue = "fr"
	bureau = await _nouveau_bureau()
	_verifier(Langues.langue == "en" and bureau.barre.find_child("langue", true, false).get_meta("langue", "") == "en"
		and bureau.icone("pictos").libelle.text == "Pictures", "relancé, le bureau relit l'anglais")
	root.remove_child(bureau)
	bureau.free()
	PinConfig.ecrire_option("v2", "langue", "klingon")
	bureau = await _nouveau_bureau()
	_verifier(Langues.langue == "fr" and bureau.icone("pictos").libelle.text == "Pictos", "une langue inconnue enregistrée : le français")
	PinConfig.effacer_option("v2", "langue")

	# 6. Pictos suit une langue venue d'ailleurs (sa méthode publique), et le bureau l'enregistre.
	var fp: Control = bureau.ouvrir("pictos")
	await _attendre(2)
	var ex: Control = fp.corps.get_child(0)
	ex.choisir_langue("es")
	_verifier(ex._champ.placeholder_text == "Busca una palabra…", "choisir_langue : Pictos se redessine en espagnol tout de suite")
	await _attendre(3)
	_verifier(PinConfig.lire_option("v2", "langue", "") == "es" and bureau.couche.fenetre("pictos").titre == "Pictos"
		and bureau.icone("reglages").libelle.text == "Ajustes", "… et le bureau suit et l'enregistre")
	Langues.langue = "en"
	var ex2: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	ex2.suivre_langue()
	_verifier(ex2._champ.placeholder_text == "Look for a word…", "suivre_langue() redessine Pictos dans la langue en cours")
	bureau.changer_langue("fr")
	await _attendre(3)
	_verifier(Langues.langue == "fr" and PinConfig.lire_option("v2", "langue", "") == "fr", "retour au français")
	bureau.couche.fermer("pictos")
	await _attendre(1)

	# 7. L'icône Réglages.
	var ic: Control = bureau.icone("reglages")
	_verifier(ic != null and ic.libelle.text == "Réglages", "l'icône « Réglages » est sur le bureau")
	var dessin: Control = ic.bouton.get_node_or_null("dessin") if ic else null
	_verifier(dessin != null and dessin.get("id") == "engrenage" and ic.bouton.icon == null, "elle porte l'engrenage dessiné sur sa tuile")
	_verifier(ic.position.is_equal_approx(bureau.position_case(bureau.case_de(ic.position))),
		"elle est dans une case de la grille, comme les autres")
	await _appuyer(ic.bouton.get_global_rect().get_center())
	await _attendre(1)
	var fr_: Control = bureau.couche.fenetre("reglages")
	_verifier(fr_ != null and not fr_.corps.get_child(0).ouvert and fr_.corps.get_child(0).find_child("touche_1", true, false) != null,
		"un appui l'ouvre : la fenêtre des réglages, qui demande le code")
	bureau.couche.fermer("reglages")
	await _attendre(1)
	# Lâchée sur un dossier : elle ne s'y range pas (ce n'est pas un jeu).
	var vers: Vector2 = bureau.icone("dossier_souris").centre_tuile()
	bureau._sur_lachee("reglages", vers)
	await _attendre(2)
	_verifier(bureau.icone("reglages") != null and not Registre.jeux_de("souris").any(func(a: Dictionary) -> bool: return a["id"] == "reglages"),
		"lâchée sur un dossier, elle reste sur le bureau (on ne la range pas)")
	# Le lanceur : sa famille, libellée en trois langues.
	bureau.basculer_lanceur()
	await _attendre(2)
	_verifier(bureau.lanceur.familles_montrees().back() == "reglages" and bureau.lanceur.find_child("icone_reglages", true, false) != null,
		"dans le lanceur, famille « %s »" % Langues.t("famille_reglages"))
	_verifier(Langues.TEXTES["famille_reglages"].keys() == ["fr", "en", "es"], "la famille est libellée en fr, en, es")
	bureau.fermer_lanceur()

	# 8. L'adulte la retire du bureau (fenêtre « Bureau ») : elle reste dans le lanceur.
	bureau.ouvrir("reglage_bureau")
	await _attendre(1)
	var pb: Control = bureau.couche.fenetre("reglage_bureau").corps.get_child(0)
	(pb.find_child("icone_reglages_false", true, false) as Button).pressed.emit()
	await _attendre(3)
	_verifier(PinConfig.lire_option("v2_bureau", "icone_reglages", true) == false and bureau.icone("reglages") == null,
		"« Non » : enregistré, l'icône quitte le bureau")
	bureau.basculer_lanceur()
	await _attendre(2)
	var dans_lanceur: Control = bureau.lanceur.find_child("icone_reglages", true, false)
	_verifier(dans_lanceur != null, "… mais elle reste dans le lanceur")
	var defile: ScrollContainer = bureau.lanceur.find_children("*", "ScrollContainer", true, false)[0]
	defile.ensure_control_visible(dans_lanceur)
	await _attendre(2)
	await _appuyer(dans_lanceur.bouton.get_global_rect().get_center())
	await _attendre(1)
	_verifier(bureau.couche.fenetre("reglages") != null and bureau.lanceur == null, "et le lanceur ouvre toujours les réglages")
	bureau.couche.fermer("reglages")
	await _attendre(1)
	bureau.ouvrir("reglage_bureau")
	await _attendre(1)
	pb = bureau.couche.fenetre("reglage_bureau").corps.get_child(0)
	(pb.find_child("icone_reglages_true", true, false) as Button).pressed.emit()
	await _attendre(3)
	_verifier(bureau.icone("reglages") != null, "« Oui » : elle revient sur le bureau")
	PinConfig.effacer_option("v2_bureau", "icone_reglages")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
