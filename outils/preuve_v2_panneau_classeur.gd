## Preuve de la fenêtre de réglage « Classeur » (v2/scripts/reglages/panneau_classeur_v2.gd).
##
## - Les catégories : créer (enregistré dans la banque de la V1), refuser un doublon, supprimer en
##   deux temps (« Confirmer » apparaît, rien n'est supprimé avant) ; les vignettes restent, détaguées.
## - L'import d'une plaquette TLAb : réussi, « existe déjà », « illisible ».
## - Les vignettes : importer une image (réduite à 512 px, la fiche s'ouvre), enregistrer le mot,
##   (dé)taguer d'un appui (l'accent suit), supprimer en deux temps (image comprise).
## - La fiche ouverte revient après un changement de thème ; les trois thèmes ; l'anglais.
## - Aucune couleur écrite ; les boutons sont au doigt.
## Tout se passe dans user:// (XDG_DATA_HOME jetable) :
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_classeur.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Banque := preload("res://scripts/classeur/banque.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_classeur_v2.gd"
const ESSAI := "essai preuve"

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _panneau() -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(900, 640)
	root.add_child(p)
	await process_frame
	return p


func _attendre() -> void:
	await process_frame
	await process_frame


func _bouton(p: Control, nom: String) -> Button:
	return p.find_child(nom, true, false) as Button


func _appuyer(p: Control, nom: String) -> bool:
	var b := _bouton(p, nom)
	if b == null:
		print("        (bouton « %s » introuvable)" % nom)
		return false
	b.pressed.emit()
	return true


## La banque telle qu'enregistrée sur le disque (ce que la V1 relira).
func _disque() -> RefCounted:
	return Banque.charger()


func _accent(b: Button) -> bool:
	return b != null and (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Style.ACCENT


func _texte_message(p: Control, zone: String) -> String:
	var m := p.find_child("message_" + zone, true, false) as Label
	return m.text if m else ""


func _image_essai(chemin: String, l: int, h: int) -> void:
	var image := Image.create(l, h, false, Image.FORMAT_RGBA8)
	image.fill(Style.ACCENT)
	image.save_png(chemin)


func _initialize() -> void:
	Langues.langue = "fr"
	Style.appliquer("clair")
	_lancer.call_deferred()


func _lancer() -> void:
	var banque0 := _disque()
	var categories0: Array = banque0.categories()
	var ids0: Array = banque0.ids_vignettes()
	print("  (banque de départ : %d catégories, %d vignettes)" % [categories0.size(), ids0.size()])

	# --- 1. La fenêtre se construit ---
	var p := await _panneau()
	for nom in ["creer_categorie", "importer_plaquette", "nouvelle_vignette"]:
		var b := _bouton(p, nom)
		_verifier(b != null and b.custom_minimum_size.y >= 56 and b.is_in_group(&"au_doigt"), "bouton « %s » présent, au doigt" % nom)
	_verifier(p.find_child("nouvelle_categorie", true, false) is LineEdit, "le champ « nouvelle catégorie » est là")
	var grille := p.find_child("vignettes", true, false)
	_verifier(grille != null and grille.get_child_count() == ids0.size(), "une carte par vignette de la banque (%d)" % ids0.size())
	for nom in categories0:
		_verifier(_bouton(p, "supprimer_categorie_" + String(nom).validate_node_name()) != null, "la catégorie « %s » a sa ligne" % nom)

	# --- 2. Créer une catégorie ---
	(p.find_child("nouvelle_categorie", true, false) as LineEdit).text = "  " + ESSAI + " "
	_appuyer(p, "creer_categorie")
	await _attendre()
	var cle := ESSAI.validate_node_name()
	_verifier(ESSAI in _disque().categories(), "« Créer » : la catégorie est dans la banque de la V1 (nom nettoyé)")
	_verifier(_bouton(p, "supprimer_categorie_" + cle) != null, "elle a sa ligne et son « Supprimer »")
	_verifier(_texte_message(p, "categories").contains(ESSAI), "un message dit qu'elle est créée")
	(p.find_child("nouvelle_categorie", true, false) as LineEdit).text = ESSAI
	_appuyer(p, "creer_categorie")
	await _attendre()
	_verifier(_disque().categories().count(ESSAI) == 1, "un doublon n'est pas créé")
	var m := p.find_child("message_categories", true, false) as Label
	_verifier(m != null and m.get_theme_color("font_color") == Style.ALERTE and m.text != "", "le doublon est signalé (en alerte)")

	# --- 3. Importer une image : réduite, la fiche s'ouvre ---
	var png := "user://preuve_classeur.png"
	_image_essai(png, 800, 600)
	var id: int = p.importer_image(ProjectSettings.globalize_path(png))
	await _attendre()
	var disque := _disque()
	_verifier(id > 0 and id in disque.ids_vignettes(), "l'image importée est une vignette de la banque (id %d)" % id)
	var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%d.png" % [Banque.DOSSIER_PICTOS, id]))
	_verifier(img != null and maxi(img.get_width(), img.get_height()) == 512, "elle est réduite à 512 px de côté")
	var champ_mot := p.find_child("mot", true, false) as LineEdit
	_verifier(champ_mot != null and champ_mot.text == "", "sa fiche s'ouvre dans la fenêtre, mot vide")
	_verifier(p.find_child("apercu", true, false) != null, "la fiche montre l'image")
	_verifier(p.find_child("vignettes", true, false) == null, "la liste laisse la place à la fiche")
	_verifier(p.importer_image("/chemin/qui/n/existe/pas.png") == -1, "une image illisible n'ajoute rien")
	await _attendre()
	_verifier(_disque().ids_vignettes().size() == disque.ids_vignettes().size(), "la banque n'a pas bougé")

	# Rouvrir la nouvelle vignette (l'image illisible a ramené à la liste avec son message)
	_verifier(_texte_message(p, "vignettes") != "", "l'image illisible est signalée")
	_verifier(_appuyer(p, "vignette_%d" % id), "toucher sa carte rouvre sa fiche")
	await _attendre()
	champ_mot = p.find_child("mot", true, false) as LineEdit

	# --- 4. Le mot ---
	champ_mot.text = "  doudou "
	_appuyer(p, "enregistrer_mot")
	await _attendre()
	_verifier(_disque().mot(id) == "doudou", "« Enregistrer » : le mot est dans la banque")
	_verifier(_texte_message(p, "fiche") != "", "un message dit que le mot est enregistré")

	# --- 5. Les catégories de la vignette : un appui, enregistré, l'accent suit ---
	var tag := _bouton(p, "tag_" + cle)
	_verifier(tag != null and not _accent(tag), "la catégorie d'essai est éteinte au départ")
	_appuyer(p, "tag_" + cle)
	_verifier(ESSAI in _disque().tags(id) and _accent(tag), "un appui : la vignette entre dans la catégorie (enregistré, accent)")
	_appuyer(p, "tag_" + cle)
	_verifier(not ESSAI in _disque().tags(id) and not _accent(tag), "un second : elle en sort")
	_appuyer(p, "tag_" + cle)
	_verifier(ESSAI in _disque().tags(id), "remise dedans (pour la suite)")

	# --- 6. Changement de thème : la fiche revient ---
	var cible: Dictionary = p.ce_que_je_montre()
	_verifier(int(cible.get("vignette", -1)) == id, "ce_que_je_montre retient la fiche ouverte")
	p.queue_free()
	await process_frame
	for theme in Style.THEMES:
		Style.appliquer(theme)
		var q := await _panneau()
		q.recevoir_cible(cible)
		await _attendre()
		var c := q.find_child("mot", true, false) as LineEdit
		_verifier(c != null and c.text == "doudou", "« %s » : la fiche rouverte telle quelle" % theme)
		_verifier(_accent(_bouton(q, "tag_" + cle)), "« %s » : sa catégorie porte l'accent du thème" % theme)
		q.recevoir_cible({"vignette": -1})
		await _attendre()
		var carte := _bouton(q, "vignette_%d" % id)
		_verifier(carte != null and (carte.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Style.CARTE, "« %s » : les cartes ont le papier des vignettes" % theme)
		q.queue_free()
		await process_frame
	Style.appliquer("clair")

	# --- 7. Supprimer une catégorie : deux temps ; ses vignettes restent ---
	p = await _panneau()
	var suppr := _bouton(p, "supprimer_categorie_" + cle)
	var conf := _bouton(p, "confirmer_categorie_" + cle)
	_verifier(suppr != null and conf != null and not conf.visible, "« Confirmer » est caché au départ")
	_appuyer(p, "supprimer_categorie_" + cle)
	await _attendre()
	_verifier(conf.visible and _accent(conf) and ESSAI in _disque().categories(), "« Supprimer » : « Confirmer » apparaît, rien n'est supprimé")
	_verifier(suppr.text == p.t("cl_annuler"), "« Supprimer » devient « Annuler »")
	_appuyer(p, "supprimer_categorie_" + cle)
	_verifier(not conf.visible and suppr.text == p.t("cl_supprimer"), "« Annuler » : « Confirmer » disparaît")
	_verifier(ESSAI in _disque().categories(), "toujours rien de supprimé")
	_appuyer(p, "supprimer_categorie_" + cle)
	_appuyer(p, "confirmer_categorie_" + cle)
	await _attendre()
	disque = _disque()
	_verifier(not ESSAI in disque.categories(), "« Confirmer » : la catégorie est supprimée")
	_verifier(id in disque.ids_vignettes() and not ESSAI in disque.tags(id), "sa vignette reste, détaguée")
	_verifier(_bouton(p, "supprimer_categorie_" + cle) == null and _texte_message(p, "categories") != "", "sa ligne disparaît, un message le dit")

	# --- 8. Supprimer la vignette : deux temps, image comprise ---
	_appuyer(p, "vignette_%d" % id)
	await _attendre()
	var conf_v := _bouton(p, "confirmer_vignette")
	_verifier(conf_v != null and not conf_v.visible, "la fiche : « Confirmer » caché")
	_appuyer(p, "supprimer_vignette")
	_verifier(conf_v.visible and id in _disque().ids_vignettes(), "« Supprimer » : « Confirmer » apparaît, la vignette est encore là")
	_appuyer(p, "confirmer_vignette")
	await _attendre()
	_verifier(not id in _disque().ids_vignettes(), "« Confirmer » : la vignette est supprimée de la banque")
	_verifier(not FileAccess.file_exists("%s/%d.png" % [Banque.DOSSIER_PICTOS, id]), "son image aussi")
	_verifier(p.find_child("vignettes", true, false) != null and p.find_child("mot", true, false) == null, "retour à la liste")
	_verifier(_bouton(p, "vignette_%d" % id) == null, "sa carte n'y est plus")

	# --- 9. Le bouton retour de la fiche ---
	var premier: int = int(_disque().ids_vignettes()[0]) if not _disque().ids_vignettes().is_empty() else -1
	if premier >= 0:
		_appuyer(p, "vignette_%d" % premier)
		await _attendre()
		_verifier(p.find_child("mot", true, false) != null, "une vignette de la banque s'ouvre en fiche")
		_appuyer(p, "retour")
		await _attendre()
		_verifier(p.find_child("vignettes", true, false) != null, "« Toutes les vignettes » ramène à la liste")

	# --- 10. Importer une plaquette TLAb ---
	var avant: Array = _disque().ids_vignettes()
	var source := "res://classeur/toilette.tlab"
	if FileAccess.file_exists(source):
		var copie := "user://preuve_plaquette.tlab"
		var f := FileAccess.open(copie, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(source))
		f.close()
		var erreur: String = p.importer_plaquette(ProjectSettings.globalize_path(copie))
		await _attendre()
		_verifier(erreur == "" and "preuve_plaquette" in _disque().categories(), "une plaquette TLAb importée devient une catégorie")
		_verifier(_bouton(p, "supprimer_categorie_preuve_plaquette") != null, "elle a sa ligne")
		_verifier(_disque().plaquette("preuve_plaquette").size() > 0, "ses vignettes y sont (dédupliquées avec la banque)")
		erreur = p.importer_plaquette(ProjectSettings.globalize_path(copie))
		await _attendre()
		_verifier(erreur == "classeur_import_existe" and _texte_message(p, "categories") == p.t("classeur_import_existe"), "la même plaquette : « existe déjà »")
		# Remise en état : la catégorie (par la fenêtre), les vignettes nées de l'import, les copies.
		_appuyer(p, "supprimer_categorie_preuve_plaquette")
		_appuyer(p, "confirmer_categorie_preuve_plaquette")
		await _attendre()
		var banque := _disque()
		for nouvel in banque.ids_vignettes():
			if not nouvel in avant:
				banque.supprimer_vignette(nouvel)
		DirAccess.remove_absolute(copie)
		DirAccess.remove_absolute("user://classeur/preuve_plaquette.tlab")
		_verifier(not "preuve_plaquette" in _disque().categories(), "la plaquette d'essai est retirée")
	var faux := "user://preuve_faux.svg"
	var g := FileAccess.open(faux, FileAccess.WRITE)
	g.store_string("pas une plaquette")
	g.close()
	var erreur_faux: String = p.importer_plaquette(ProjectSettings.globalize_path(faux))
	await _attendre()
	m = p.find_child("message_categories", true, false) as Label
	_verifier(erreur_faux == "classeur_import_illisible" and m.get_theme_color("font_color") == Style.ALERTE, "un faux fichier : « illisible », en alerte")
	_verifier(not "preuve_faux" in _disque().categories(), "et aucune catégorie créée")
	DirAccess.remove_absolute(faux)
	DirAccess.remove_absolute("user://classeur/preuve_faux.svg")
	p.queue_free()
	await process_frame

	# --- 11. La banque est revenue à son état de départ ---
	var fin := _disque()
	_verifier(fin.categories() == categories0, "les catégories sont celles du départ")
	_verifier(fin.ids_vignettes() == ids0, "les vignettes sont celles du départ")
	DirAccess.remove_absolute(png)

	# --- 12. En anglais ---
	Langues.langue = "en"
	var en := await _panneau()
	_verifier(_bouton(en, "creer_categorie").text == "Create" and _bouton(en, "nouvelle_vignette").text.begins_with("New picture"), "en anglais, les boutons parlent anglais")
	en.queue_free()
	Langues.langue = "es"
	var es := await _panneau()
	_verifier(_bouton(es, "creer_categorie").text == "Crear", "en espagnol aussi")
	es.queue_free()
	Langues.langue = "fr"
	await process_frame

	# --- 13. Aucune couleur écrite, textes complets ---
	var motif := RegEx.create_from_string("Color\\((?!Style\\.)|Color\\.(?!TRANSPARENT)[A-Z]")
	var fautes := []
	var lignes := FileAccess.get_file_as_string(CHEMIN).split("\n")
	for i in lignes.size():
		var ligne: String = lignes[i]
		if ligne.strip_edges().begins_with("#") or ligne.contains("# donnée"):
			continue
		if motif.search(ligne):
			fautes.append(i + 1)
	_verifier(fautes.is_empty(), "aucune couleur écrite dans la fenêtre %s" % [fautes])
	var textes: Dictionary = load(CHEMIN).get_script_constant_map()["TEXTES"]
	var trous := []
	for k in textes:
		for langue in ["fr", "en", "es"]:
			if String(textes[k].get(langue, "")) == "":
				trous.append("%s/%s" % [k, langue])
	_verifier(trous.is_empty(), "chaque texte existe en fr, en, es %s" % [trous])

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
