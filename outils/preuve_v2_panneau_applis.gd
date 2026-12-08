## Preuve de la fenêtre de réglage « Logithèque » (v2/scripts/reglages/panneau_applis_v2.gd).
##
## - La liste : chaque appli (jeux CoccOs, externes) avec sa tuile, son nom, son descriptif, son oui / non.
## - Le oui / non écrit la clé de la V1 ([logitheque] <id>), déplace l'accent, émet bureau_change,
##   et le bureau V2 (apps_v2.gd) suit.
## - La recherche et le filtre par étiquette.
## - La fiche : retour, étiquettes ajoutées / retirées ([logitheque_etiquettes]), celles d'origine fixes.
## - Le rangement remis par défaut ([bureau_rangement] effacée), après confirmation dans la fenêtre.
## - La restauration (ce_que_je_montre / recevoir_cible), les trois thèmes, les trois langues.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_applis.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const AppliExternes := preload("res://scripts/applis_externes.gd")
const Raccourcis := preload("res://scripts/raccourcis.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_applis_v2.gd"

var _echecs := 0
var _signaux := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _nouvelle() -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(800, 600)
	root.add_child(p)
	p.bureau_change.connect(func() -> void: _signaux += 1)
	await process_frame
	return p


func _bouton(p: Control, nom: String) -> Button:
	return p.find_child(nom, true, false) as Button


func _appuyer(p: Control, nom: String) -> bool:
	var b := _bouton(p, nom)
	if b == null:
		print("        (bouton introuvable : %s)" % nom)
		return false
	b.pressed.emit()
	return true


func _accent(b: Button) -> bool:
	if b == null:
		return false
	var s := b.get_theme_stylebox("normal") as StyleBoxFlat
	return s != null and s.bg_color == Style.ACCENT


func _cartes(p: Control) -> Array:
	var liste: Node = p.find_child("liste", true, false)
	if liste == null:
		return []
	return liste.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("appli_")) \
		.map(func(n: Node) -> String: return String(n.name).trim_prefix("appli_"))


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	Langues.langue = "fr"
	Style.appliquer("clair")
	# Ce que la preuve touche, pour le remettre à la fin.
	var avant_ballons: Variant = PinConfig.lire_option("logitheque", "ballons", null)
	var avant_tele: Variant = PinConfig.lire_option("logitheque", "tele", null)
	var avant_etiquettes: Variant = PinConfig.lire_option("logitheque_etiquettes", "ballons", null)
	var avant_rangement: Variant = PinConfig.lire_option("bureau_rangement", "ballons", null)
	Registre.activer("ballons", true)
	Registre.activer("tele", true)

	var p := await _nouvelle()

	# 1. La liste : toutes les applis, chacune sa tuile et son oui / non.
	var cartes := _cartes(p)
	var attendues := Registre.APPLIS.size() + AppliExternes.catalogue_plateforme().size()
	_verifier(cartes.size() == attendues, "la liste montre les %d applis (jeux et externes) : %s" % [attendues, cartes])
	_verifier(cartes.has("classeur"), "le classeur V1 reste dans la logithèque (son réglage d'activation)")
	var note: Node = p.find_child("appli_classeur", true, false).find_child("note", true, false)
	_verifier(note != null and (note as Label).text == p.t("note_classeur"), "le classeur dit que Pictos le remplace sur ce bureau")
	var img: TextureRect = p.find_child("appli_ballons_mots", true, false).find_child("image", true, false)
	_verifier(img != null and img.texture != null and img.texture.resource_path == "res://assets/icones/ballons.png",
		"la tuile vient de res://assets/icones/<picto>.png (les ballons-mots prennent celle des ballons)")
	var tx: Node = p.find_child("appli_tuxpaint", true, false)
	_verifier(tx != null and tx.find_child("tuile", true, false) != null, "une externe a sa tuile (plaque et dessin)")
	_verifier(_accent(_bouton(p, "bureau_ballons_true")) and not _accent(_bouton(p, "bureau_ballons_false")),
		"les ballons actifs : l'accent sur « Oui »")
	_verifier(_bouton(p, "fiche_ballons") != null and _bouton(p, "fiche_ballons").custom_minimum_size.y >= 56
		and _bouton(p, "bureau_ballons_true").is_in_group(&"au_doigt"), "boutons au doigt (≥ 56 px, groupe au_doigt)")
	var cartes_premier: String = cartes[0] if not cartes.is_empty() else ""
	_verifier(cartes_premier == "ballons" or cartes_premier == "ballons_mots" or cartes_premier == "chasse",
		"triée de A à Z, articles ignorés (première : %s)" % cartes_premier)

	# 2. Le oui / non : la clé V1, l'accent, bureau_change, le bureau V2 suit.
	_signaux = 0
	_appuyer(p, "bureau_ballons_false")
	_verifier(PinConfig.lire_option("logitheque", "ballons", true) == false and not Registre.est_active("ballons"),
		"« Non » : [logitheque] ballons = false (clé V1)")
	_verifier(_accent(_bouton(p, "bureau_ballons_false")) and not _accent(_bouton(p, "bureau_ballons_true")),
		"l'accent passe sur « Non »")
	_verifier(_signaux == 1, "bureau_change émis")
	var du_dossier: Array = Apps.du_dossier("souris").map(func(a: Dictionary) -> String: return a["id"])
	_verifier(not du_dossier.has("ballons"), "le dossier souris du bureau V2 ne montre plus les ballons")
	_appuyer(p, "bureau_ballons_true")
	_verifier(Registre.est_active("ballons") and _signaux == 2, "« Oui » : remis, bureau_change émis")
	_appuyer(p, "bureau_tele_false")
	var ids: Array = Apps.du_bureau().map(func(a: Dictionary) -> String: return a["id"])
	_verifier(not ids.has("tele") and _signaux == 3, "la télé masquée quitte le bureau V2 : %s" % [ids])
	_appuyer(p, "bureau_tele_true")
	ids = Apps.du_bureau().map(func(a: Dictionary) -> String: return a["id"])
	_verifier(ids.has("tele"), "la télé revient sur le bureau V2")

	# Une externe : oui / non si installée (clé [applis_externes]), sinon « Installer » (pas lancé ici).
	var tux: Dictionary = AppliExternes.CATALOGUE[0]
	if AppliExternes.est_installee(tux):
		var avant_tux: Variant = PinConfig.lire_option("applis_externes", "tuxpaint", null)
		_appuyer(p, "bureau_tuxpaint_true")
		_verifier(PinConfig.lire_option("applis_externes", "tuxpaint", false) == true, "externe installée : [applis_externes] tuxpaint = true")
		if avant_tux == null:
			PinConfig.effacer_option("applis_externes", "tuxpaint")
		else:
			PinConfig.ecrire_option("applis_externes", "tuxpaint", avant_tux)
	else:
		_verifier(_bouton(p, "installer_tuxpaint") != null and _bouton(p, "bureau_tuxpaint_true") == null,
			"externe pas installée : « Installer » à la place du oui / non")

	# 3. La recherche et les étiquettes.
	var champ := p.find_child("recherche", true, false) as LineEdit
	champ.text = "ballon"
	champ.text_changed.emit("ballon")
	cartes = _cartes(p)
	_verifier(cartes.size() == 2 and cartes.has("ballons") and cartes.has("ballons_mots"), "recherche « ballon » : %s" % [cartes])
	champ.text = "lettres au clavier"
	champ.text_changed.emit("lettres au clavier")
	_verifier(_cartes(p) == ["chasse"], "la recherche lit aussi le descriptif : %s" % [_cartes(p)])
	champ.text = "zzzz"
	champ.text_changed.emit("zzzz")
	_verifier(_cartes(p).is_empty() and p.find_child("aucun", true, false) != null, "rien ne correspond : il le dit")
	champ.text = ""
	champ.text_changed.emit("")
	_verifier(_cartes(p).size() == attendues, "recherche vidée : toutes reviennent")
	_verifier(_accent(_bouton(p, "etiquette_toutes")), "étiquettes : « Toutes » porte l'accent")
	_appuyer(p, "etiquette_logique")
	cartes = _cartes(p)
	_verifier(cartes.size() == 2 and cartes.has("pousse") and cartes.has("puzzle"), "étiquette « logique » : %s" % [cartes])
	_verifier(_accent(_bouton(p, "etiquette_logique")) and not _accent(_bouton(p, "etiquette_toutes")), "l'accent passe sur « logique »")

	# 4. La restauration de la liste filtrée (nouvelle fenêtre, même état).
	var etat: Dictionary = p.ce_que_je_montre()
	var p2 := await _nouvelle()
	p2.recevoir_cible(etat)
	await process_frame
	_verifier(_cartes(p2).size() == 2 and _accent(_bouton(p2, "etiquette_logique")), "restaurée : le filtre « logique » revient")
	p2.queue_free()
	_appuyer(p, "etiquette_toutes")

	# 5. La fiche : retour, étiquettes.
	_appuyer(p, "fiche_ballons")
	await process_frame
	_verifier(_bouton(p, "retour_liste") != null and p.find_child("liste", true, false) == null, "« Détails » ouvre la fiche des ballons")
	_verifier(_accent(_bouton(p, "bureau_ballons_true")), "la fiche a son oui / non « Sur le bureau »")
	_verifier(p.find_child("etiquette_souris", true, false) is Label and _bouton(p, "retirer_souris") == null,
		"une étiquette d'origine reste fixe (pas de bouton pour la retirer)")
	if Raccourcis.possible():
		_verifier(_bouton(p, "raccourci") != null, "l'icône sur l'appareil est proposée (pas créée par la preuve)")
	var saisie := p.find_child("nouvelle_etiquette", true, false) as LineEdit
	saisie.text = "  Rouge "
	_appuyer(p, "ajouter_etiquette")
	_verifier(Registre.etiquettes_ajoutees("ballons") == ["rouge"], "étiquette ajoutée : [logitheque_etiquettes] ballons = %s" % [Registre.etiquettes_ajoutees("ballons")])
	_verifier(_bouton(p, "retirer_rouge") != null, "elle s'affiche, retirable")
	etat = p.ce_que_je_montre()
	_verifier(etat.get("fiche", "") == "ballons", "ce_que_je_montre retient la fiche")
	p2 = await _nouvelle()
	p2.recevoir_cible(etat)
	await process_frame
	_verifier(_bouton(p2, "retour_liste") != null and _bouton(p2, "retirer_rouge") != null, "restaurée : la fiche des ballons revient")
	p2.queue_free()
	_appuyer(p, "retirer_rouge")
	_verifier(Registre.etiquettes_ajoutees("ballons").is_empty() and _bouton(p, "retirer_rouge") == null, "étiquette retirée")
	_signaux = 0
	_appuyer(p, "bureau_ballons_false")
	_verifier(not Registre.est_active("ballons") and _signaux == 1, "dans la fiche aussi : « Non » écrit la clé et émet bureau_change")
	_appuyer(p, "bureau_ballons_true")
	_appuyer(p, "retour_liste")
	await process_frame
	_verifier(p.find_child("liste", true, false) != null and p.ce_que_je_montre().get("fiche", "x") == "", "retour à la liste")

	# 6. Le rangement par défaut, confirmé dans la fenêtre.
	Registre.ranger("ballons", "")
	_verifier(PinConfig.lire_option("bureau_rangement", "ballons", null) == "", "l'enfant a sorti les ballons de leur dossier")
	var confirmer := _bouton(p, "rangement_confirmer")
	_verifier(confirmer != null and not confirmer.visible, "« Confirmer » caché au départ")
	_appuyer(p, "rangement")
	_verifier(confirmer.visible and PinConfig.lire_option("bureau_rangement", "ballons", null) == "", "1er appui : « Confirmer » paraît, rien n'est effacé")
	_signaux = 0
	_appuyer(p, "rangement_confirmer")
	_verifier(PinConfig.lire_option("bureau_rangement", "ballons", null) == null, "confirmé : [bureau_rangement] effacée")
	_verifier(_signaux == 1, "bureau_change émis")
	var m := p.find_child("rangement_message", true, false) as Label
	_verifier(m != null and m.text == p.t("rangement_fait"), "le message le dit")
	etat = p.ce_que_je_montre()
	p2 = await _nouvelle()
	p2.recevoir_cible(etat)
	await process_frame
	var m2 := p2.find_child("rangement_message", true, false) as Label
	_verifier(m2 != null and m2.text == p2.t("rangement_fait"), "après la reconstruction du bureau, le message est encore là")
	p2.queue_free()
	p.queue_free()

	# 7. Les trois thèmes et les trois langues.
	for nom in ["sombre", "coccos", "clair"]:
		Style.appliquer(nom)
		var q := await _nouvelle()
		_verifier(_cartes(q).size() == attendues and _accent(_bouton(q, "bureau_ballons_true")), "thème %s : la fenêtre se construit" % nom)
		q.queue_free()
	for code in ["en", "es", "fr"]:
		Langues.langue = code
		var q := await _nouvelle()
		_verifier(q.t("desc_ballons") == (load(CHEMIN) as GDScript).get_script_constant_map()["TEXTES"]["desc_ballons"][code]
			and q.t("applis_titre") != "applis_titre", "langue %s : « %s »" % [code, q.t("desc_ballons")])
		q.queue_free()
	var textes: Dictionary = (load(CHEMIN) as GDScript).get_script_constant_map()["TEXTES"]
	var manquants := []
	for cle in textes:
		for code in ["fr", "en", "es"]:
			if not (textes[cle] as Dictionary).has(code):
				manquants.append("%s.%s" % [cle, code])
	_verifier(manquants.is_empty(), "chaque texte existe en fr, en, es %s" % [manquants])

	# Remise en état.
	for paire in [["logitheque", "ballons", avant_ballons], ["logitheque", "tele", avant_tele],
			["logitheque_etiquettes", "ballons", avant_etiquettes], ["bureau_rangement", "ballons", avant_rangement]]:
		if paire[2] == null:
			PinConfig.effacer_option(paire[0], paire[1])
		else:
			PinConfig.ecrire_option(paire[0], paire[1], paire[2])
	await process_frame
	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
