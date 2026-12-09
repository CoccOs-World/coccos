## Preuve de la marche 2 (v2/PLAN_V2.md) : l'explorateur des pictos, dans une fenêtre du bureau V2.
##
## Avec l'arbre réel (arbre.csv, exporté de coccos.org) : la racine montre les dossiers d'Odoo dans
## leur ordre, chacun avec sa propre image ; un dossier montre ses fiches ; un dossier vide le dit ;
## la fiche s'ouvre en trois langues ; le filtre agit dès la première lettre, dans les trois langues
## et sans les accents ; Entrée cherche partout ; un résultat ouvre la fiche ; la langue change à la
## volée ; une autre app ouvre l'explorateur sur un dossier.
## Avec un arbre d'essai (« fruits » sous « repas ») : ← → ↑ et leurs trois sens, le chemin.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_explorateur.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")
const Source := preload("res://v2/scripts/explorateur/source_pictos.gd")
const Navigation := preload("res://v2/scripts/explorateur/navigation.gd")
const Explorateur := preload("res://v2/scripts/explorateur/explorateur.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Drapeau := preload("res://v2/scripts/drapeau_v2.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _arbre_odoo() -> Array:
	var tags := []
	var f := FileAccess.open(Source.ARBRE, FileAccess.READ)
	f.get_csv_line(";")
	while not f.eof_reached():
		var l := f.get_csv_line(";")
		if l.size() > 1:
			tags.append(l)
	return tags


## Le document d'une fiche ouverte dans sa fenêtre (null sinon).
func _doc(bureau: Control, id: String) -> Control:
	var f: Control = bureau.couche.fenetre("fiche:" + id)
	return f.corps.get_child(0) if f and f.corps.get_child_count() > 0 else null


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)  # la preuve ne parle pas
	Langues.langue = "fr"
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	var f: Control = bureau.ouvrir("pictos")
	await process_frame
	await process_frame
	var e: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	_verifier(e != null and bureau.couche.active() == f, "l'icône Pictos ouvre l'explorateur dans une fenêtre active")

	# La racine : les dossiers d'Odoo, dans l'ordre d'Odoo.
	var toutes_lignes := _arbre_odoo()
	var lignes := toutes_lignes.filter(func(l: PackedStringArray) -> bool: return l[1] == "")  # la racine seule
	var attendus := lignes.map(func(l: PackedStringArray) -> String: return l[0])
	_verifier(e.dossiers_montres == e.source.dossiers_de(""), "la racine montre ses dossiers")
	_verifier(e.dossiers_montres.size() == attendus.size(), "autant de dossiers qu'à coccos.org : %d" % attendus.size())
	var ordre_ok := true
	for i in range(1, lignes.size()):
		var a: PackedStringArray = lignes[i - 1]
		var b: PackedStringArray = lignes[i]
		var ia: int = e.dossiers_montres.find(a[0])
		var ib: int = e.dossiers_montres.find(b[0])
		if a[2].to_int() < b[2].to_int() and ia > ib:
			ordre_ok = false
	_verifier(ordre_ok, "dans l'ordre de pictOthèque : %s" % [e.dossiers_montres])
	# Un sous-dossier (Freddy, 07/12 : les couleurs dans le dessin) n'est pas à la racine, mais chez son parent.
	for l in toutes_lignes:
		if l[1] != "":
			_verifier(not e.dossiers_montres.has(l[0]) and e.source.dossiers_de(l[1]).has(l[0]),
				"« %s » est rangé dans « %s », pas à la racine" % [l[0], l[1]])
	var images_ok: bool = e.dossiers_montres.all(func(t: String) -> bool:
		return t == "action" or e.source.couverture(t) != "")
	_verifier(images_ok, "chaque dossier non vide a sa propre image")
	_verifier(e.fiches_montrees.is_empty(), "rien n'est hors dossier à la racine")
	_verifier(e._retour.disabled and e._monter.disabled, "à l'ouverture : ni retour ni parent")

	# Ouvrir un dossier, puis une fiche.
	e.ouvrir_sur("habits")
	await process_frame
	_verifier(e.navigation.ici == "habits" and e.fiches_montrees.has("bonnet"), "« Les habits » s'ouvre sur ses fiches")
	# (09/12) Le compte suit la bibliothèque : toutes les vignettes qui portent le tag « habits ».
	var nb_habits: int = e.source.fiches_de("habits").size()
	_verifier(e.fiches_montrees.size() == nb_habits and nb_habits >= 18,
		"ses %d fiches (tag « habits ») : %d" % [nb_habits, e.fiches_montrees.size()])
	_verifier(not e._message.visible, "pas de message quand il y a du contenu")
	_verifier(e._chemin.get_child_count() == 3, "le chemin : Pictos › Les habits")
	e.ouvrir_fiche("pantalon")
	for i in 2:
		await process_frame
	# (09/12/2026) La fiche est un document : sa propre fenêtre du bureau, la grille reste.
	var doc: Control = _doc(bureau, "pantalon")
	_verifier(doc != null and doc.fiche != null and doc.fiche.id == "pantalon" and e.fiche == null,
		"un appui sur une fiche l'ouvre dans sa propre fenêtre (un document), la grille reste")
	_verifier(bureau.couche.fenetre("fiche:pantalon").titre == "pantalon", "la fenêtre porte le mot : « %s »" % bureau.couche.fenetre("fiche:pantalon").titre)
	var bulles: Array = doc.fiche.find_children("langue_*", "Button", true, false)
	var textes: Array = bulles.map(func(b: Button) -> String: return b.text)
	_verifier(textes.size() == 2 and textes.any(func(t: String) -> bool: return t.contains("trousers"))
		and textes.any(func(t: String) -> bool: return t.contains("pantalón")), "la fiche donne le mot en anglais et en espagnol : %s" % [textes])
	_verifier(bulles.all(func(b: Button) -> bool: return b.icon != null and b.get_meta("langue", "") != "")
		and bulles.all(func(b: Button) -> bool: return b.pressed.get_connections().size() > 0),
		"chaque traduction porte son drapeau et se dit d'un toucher")
	# 07/12 : les drapeaux ont quitté Pictos pour la barre des tâches (preuve_v2_langue.gd) ; Pictos
	# suit la langue venue du bureau, qui le redessine tel qu'il était.
	_verifier(e.get("_langues") == null, "plus de drapeaux dans la barre de Pictos")
	var drapeau: Texture2D = Drapeau.texture("en", 28)
	_verifier(drapeau.get_width() == 42 and drapeau.get_height() == 28, "un drapeau 3:2 : %dx%d" % [drapeau.get_width(), drapeau.get_height()])
	bureau.changer_langue("es")
	for i in 3:
		await process_frame
	e = bureau.couche.fenetre("pictos").corps.get_child(0)
	doc = _doc(bureau, "pantalon")
	_verifier(doc != null and doc.fiche.id == "pantalon" and Langues.mot("pantalon") == "pantalón", "la langue change à la volée, fiche ouverte")
	_verifier(doc.fiche.find_children("langue_fr", "Button", true, false).size() == 1, "en espagnol, la fiche montre le français")
	_verifier(bureau.couche.fenetre("fiche:pantalon").titre == "pantalón", "le titre de la fiche suit la langue")
	_verifier((e._chemin.get_child(2) as Button).text == "La ropa", "le chemin suit la langue : %s" % (e._chemin.get_child(2) as Button).text)
	_verifier(bureau.couche.fenetre("pictos").titre == "Pictos", "le titre de la fenêtre suit la langue")
	bureau.changer_langue("fr")
	for i in 3:
		await process_frame
	e = bureau.couche.fenetre("pictos").corps.get_child(0)
	bureau.couche.fermer("fiche:pantalon")
	await process_frame

	# Le dossier vide le dit (« Agir » est rempli depuis le 09/12 : un dossier vide posé pour l'essai).
	e.source._dossiers["vide_essai"] = {"tag": "vide_essai", "parent": "", "ordre": 99, "couverture": "", "fr": "Vide", "en": "Empty", "es": "Vacío"}
	e.ouvrir_sur("vide_essai")
	await process_frame
	_verifier(e._message.visible and e._message.text == Langues.t("vide"), "un dossier vide le dit : « %s »" % e._message.text)

	# La recherche : le filtre, dès la première lettre, dans le dossier ouvert.
	e.ouvrir_sur("")
	await process_frame
	e.chercher("y")
	_verifier(not e.dossiers_montres.is_empty() and e.dossiers_montres.size() < e.source.dossiers_de("").size(),
		"une lettre filtre déjà les dossiers de la racine")
	e.chercher("ecole")
	_verifier(e.dossiers_montres == ["école"], "« ecole » trouve « L'école » (sans l'accent)")
	e.chercher("ropa")
	_verifier(e.dossiers_montres == ["habits"], "« ropa » (espagnol) trouve « Les habits » en français")
	e.chercher("zzz")
	_verifier(e._message.visible and e._message.text == Langues.t("rien_ici"), "rien ici : on le dit et on propose Entrée")
	e.ouvrir_sur("habits")
	await process_frame
	e.chercher("camiseta")
	_verifier(e.fiches_montrees == ["tee-shirt"], "« camiseta » trouve le tee-shirt en français")
	e.chercher("cha")
	_verifier(e.fiches_montrees.has("chapeau") and e.fiches_montrees.has("chaussures") and not e.fiches_montrees.has("pomme"),
		"le filtre reste dans le dossier ouvert : %s" % [e.fiches_montrees])
	# Entrée : partout.
	e.ouvrir_sur("")
	await process_frame
	e.chercher("recreation", true)
	_verifier(e.mode == "partout" and e.fiches_montrees.has("recreation"), "Entrée : « recreation » trouve « récréation » partout")
	e.chercher("manz", true)
	_verifier(e.fiches_montrees.has("pomme"), "« manz » trouve la pomme partout")
	e.chercher("p", true)
	_verifier(e.mode != "partout" and e._message.text == Langues.t("deux_lettres"), "une seule lettre : Entrée demande deux lettres")
	e.chercher("manz", true)
	var carte_pomme: Control = null
	for c in e._grille.get_children():
		if c.get_meta("fiche", "") == "pomme":
			carte_pomme = c
	carte_pomme.touchee.emit()
	await process_frame
	for i in 2:
		await process_frame
	_verifier(_doc(bureau, "pomme") != null and _doc(bureau, "pomme").fiche.id == "pomme", "un résultat de recherche ouvre la fiche directement")
	bureau.couche.fermer("fiche:pomme")
	e.effacer_recherche()
	_verifier(e._champ.text == "" and e.mode == "dossier", "effacer revient au dossier")

	# Une autre app ouvre l'explorateur sur un dossier : la même fenêtre, recalée.
	bureau.ouvrir("pictos", {"dossier": "couleurs"})
	await process_frame
	_verifier(bureau.couche.ids().size() == 1 and e.navigation.ici == "couleurs", "une cible recale la fenêtre ouverte (couleurs)")
	# La maison : retour à l'accueil, d'où qu'on soit.
	var maison: Button = e.find_child("accueil", true, false)
	_verifier(maison != null and not maison.disabled, "la maison est là, active hors de l'accueil")
	maison.pressed.emit()
	await process_frame
	_verifier(e.navigation.ici == "" and maison.disabled, "la maison ramène à l'accueil (et s'éteint)")
	# Fermée par la croix, rouverte : elle repart de l'accueil.
	e.ouvrir_sur("couleurs")
	bureau.couche.fermer("pictos")
	await process_frame
	var rouverte: Control = bureau.ouvrir("pictos")
	await process_frame
	e = rouverte.corps.get_child(0)
	_verifier(e.navigation.ici == "", "fermée par la croix puis rouverte : elle repart de l'accueil")

	# Les mots essentiels gardent l'ordre des planches, quelle que soit la langue.
	e.ouvrir_sur("essentiels")
	var fr: Array = e.fiches_montrees.duplicate()
	e.choisir_langue("en")  # Pictos se redessine tout de suite (le bureau suit à la fin de l'image)
	var en: Array = e.fiches_montrees.duplicate()
	e.choisir_langue("fr")
	_verifier(fr.slice(0, 4) == ["je", "tu", "veux", "veux-pas"] and fr == en, "les essentiels ne bougent pas d'une langue à l'autre")

	# Les trois flèches, sur un arbre d'essai avec un sous-dossier.
	var essai := "user://arbre_essai.csv"
	var w := FileAccess.open(essai, FileAccess.WRITE)
	w.store_string("tag;parent;ordre;couverture;fr;en;es;tag_en;tag_es\nrepas;;3;;Le repas;Meals;La comida;;\n"
		+ "fruits;repas;1;;Les fruits;Fruit;Las frutas;;\nhabits;;6;;Les habits;Clothes;La ropa;;\n")
	w.close()
	var s = Source.new(essai)
	var n = Navigation.new(s)
	_verifier(s.chemin("fruits") == ["", "repas", "fruits"], "le chemin d'un sous-dossier : Pictos › Le repas › Les fruits")
	_verifier(s.dossiers_de("repas") == ["fruits"], "« Le repas » montre son sous-dossier")
	n.aller("habits")
	n.aller("fruits")  # un saut, comme par une recherche
	n.monter()
	_verifier(n.ici == "repas", "↑ monte à « Le repas » (la hiérarchie)")
	n.retour()
	_verifier(n.ici == "fruits", "← revient à « Les fruits » (l'historique)")
	n.retour()
	_verifier(n.ici == "habits", "← encore : « Les habits », d'où l'on venait — pas le parent")
	n.suivant()
	_verifier(n.ici == "fruits", "→ repart vers « Les fruits »")
	n.aller("")
	_verifier(not n.peut_monter() and not n.peut_suivant(), "à la racine, ↑ est grisée ; aller ailleurs vide les suivants")
	n.aller("disparu")
	_verifier(n.ici == "", "un dossier qui n'existe plus mène à la racine, pas à une erreur")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
