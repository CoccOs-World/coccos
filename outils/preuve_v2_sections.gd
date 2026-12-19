## Preuve des SECTIONS d'un dossier de pictos (DOCS/CDC_sections_pictos.md, 19/12/2026).
##
## ① La répartition (règles 2 à 5) sur l'arbre réel : Le repas et La toilette donnent exactement le
##   premier rangement validé par Freddy ; chaque picto une seule fois ; les titres en fr, en, es
##   (« Les habits » : le nom de la catégorie) ; un dossier sans sections ne change pas.
## ② Une section vide n'existe pas (arbre d'essai) ; une section visitée comme un sous-dossier.
## ③ Le catalogue distant : « sections » lues et titrées ; un ancien cache (sans la clé) ou une valeur
##   abîmée ne casse rien.
## ④ L'explorateur : vue sections par défaut (sous-titres), bouton de bascule visible seulement là où il
##   sert, vue dossiers (on entre dans une section, on en revient), le choix retenu sur le poste, le
##   mode parent (choix de fiches) dans les deux vues.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_sections.gd
extends SceneTree

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Source := preload("res://v2/scripts/explorateur/source_pictos.gd")
const Distante := preload("res://v2/scripts/pictotheque_distante.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const EXEMPLE := "res://outils/donnees/catalogue_pictotheque_exemple.json"

## Le premier rangement (CdC, validé le 19/12) : dossier → [[section, [ids]]…], dans l'ordre.
const REPAS := [
	["fruits", ["pomme", "banane", "clementine", "fraise", "framboise"]],
	["plats", ["frites", "pate-igname"]],
	["gourmandises", ["guimauve"]],
	["ustensiles", ["verre", "cuillere", "fourchette", "couteau", "assiette", "biberon", "casserole"]],
	["actions", ["manger", "boire", "faim"]],
]
const TOILETTE := [
	["actions", ["laver-mains", "se-brosser-les-dents", "se-coiffer", "s-habiller", "se-moucher", "faire-pipi",
		"faire-caca", "s-essuyer"]],
	["ustensiles", ["brosse-a-dents", "serviette", "eponge", "poubelle"]],
	["produits", ["savon", "dentifrice", "papier-toilette"]],
	["lieux", ["toilettes", "bain", "douche"]],
	["habits", ["couche", "culotte"]],
]
const TITRES := {
	"fruits": ["Fruits", "Fruits", "Frutas"], "plats": ["Plats", "Dishes", "Platos"],
	"gourmandises": ["Gourmandises", "Treats", "Dulces"], "ustensiles": ["Ustensiles", "Utensils", "Utensilios"],
	"actions": ["Actions", "Actions", "Acciones"], "produits": ["Produits", "Products", "Productos"],
	"lieux": ["Lieux", "Places", "Lugares"], "habits": ["Les habits", "Clothes", "La ropa"],
}

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


func _derouler() -> void:
	print("=== PREUVE V2 : LES SECTIONS D'UN DOSSIER ===")
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)  # la preuve ne parle pas
	Langues.langue = "fr"
	Bibliotheque.oublier()
	Langues.oublier()
	_repartition()
	_essai()
	_catalogue()
	await _explorateur()
	print("=== %s (%d échec(s)) ===" % ["TOUT VERT" if _echecs == 0 else "ROUGE", _echecs])
	quit(1 if _echecs > 0 else 0)


func _trie(liste: Array) -> Array:
	var copie := liste.duplicate()
	copie.sort()
	return copie


func _conforme(source, dossier: String, attendu: Array) -> void:
	var r: Dictionary = source.repartir(dossier)
	_verifier(source.sections_de(dossier) == attendu.map(func(a: Array) -> String: return a[0]),
		"%s : sections dans l'ordre %s" % [dossier, source.sections_de(dossier)])
	_verifier(r["sans"].is_empty(), "%s : aucune picto sans section (%s)" % [dossier, r["sans"]])
	_verifier(r["sections"].size() == attendu.size(), "%s : %d sections non vides" % [dossier, r["sections"].size()])
	var vues := {}
	var doublon := false
	for i in mini(attendu.size(), r["sections"].size()):
		var s: Dictionary = r["sections"][i]
		_verifier(s["tag"] == attendu[i][0] and _trie(s["fiches"]) == _trie(attendu[i][1]),
			"%s › %s : %s" % [dossier, s["titre"], s["fiches"]])
		for id in s["fiches"]:
			doublon = doublon or vues.has(id)
			vues[id] = true
	_verifier(not doublon, "%s : aucune picto en double" % dossier)
	_verifier(_trie(vues.keys()) == _trie(source.fiches_de(dossier)),
		"%s : toutes ses %d pictos sont rangées, aucune n'est perdue" % [dossier, source.fiches_de(dossier).size()])


func _repartition() -> void:
	print("--- ① la répartition, sur l'arbre réel ---")
	var source = Source.new()
	_verifier(source.fiches_de("repas").size() == 18 and source.fiches_de("toilette").size() == 20,
		"18 pictos dans Le repas, 20 dans La toilette")
	_conforme(source, "repas", REPAS)
	_conforme(source, "toilette", TOILETTE)
	# s'habiller porte « habits » ET « actions » : la première section de la liste gagne (règle 3).
	_verifier(Bibliotheque.vignette("s-habiller")["tags"].has("habits"), "s'habiller porte aussi « habits »… et reste dans Actions (règle 3)")
	for i in 3:
		Langues.langue = Langues.LANGUES[i]
		var ok := true
		for tag in TITRES:
			ok = ok and source.titre_section(tag) == TITRES[tag][i]
		_verifier(ok, "les titres en %s : %s" % [Langues.langue, TITRES.keys().map(func(t: String) -> String: return source.titre_section(t))])
	Langues.langue = "fr"
	# Un dossier sans sections ne change pas.
	var r: Dictionary = source.repartir("habits")
	_verifier(source.sections_de("habits").is_empty() and r["sections"].is_empty() and r["sans"] == source.fiches_de("habits")
		and not source.a_des_sections("habits"), "Les habits (sans sections) : tout reste à plat, rien ne change")
	_verifier(source.a_des_sections("repas") and source.a_des_sections("toilette"), "Le repas et La toilette ont des sections")
	_verifier(source.sections_de("") .is_empty(), "la racine n'a pas de sections")


func _essai() -> void:
	print("--- ② section vide, section visitée ---")
	var essai := "user://arbre_sections.csv"
	var w := FileAccess.open(essai, FileAccess.WRITE)
	w.store_string("tag;parent;ordre;couverture;fr;en;es;tag_en;tag_es;sections\n"
		+ "repas;;3;;Le repas;Meals;La comida;;;inexistant, fruits, fruits, ustensiles\n"
		+ "habits;;6;;Les habits;Clothes;La ropa;;;\n")
	w.close()
	var s = Source.new(essai)
	var r: Dictionary = s.repartir("repas")
	_verifier(s.sections_de("repas") == ["inexistant", "fruits", "ustensiles"], "une section en double n'est comptée qu'une fois")
	_verifier(r["sections"].map(func(x: Dictionary) -> String: return x["tag"]) == ["fruits", "ustensiles"],
		"la section vide (« inexistant ») ne s'affiche pas (règle 5)")
	_verifier(r["sans"].has("frites") and r["sans"].has("manger") and not r["sans"].has("pomme"),
		"les pictos sans section viennent à part, en premier : %s" % [r["sans"]])
	var fruits := Source.section_tag("repas", "fruits")
	_verifier(s.existe(fruits) and s.nom(fruits) == "Fruits" and s.parent(fruits) == "repas"
		and s.chemin(fruits) == ["", "repas", fruits], "une section se visite : nom « Fruits », parent « repas », chemin")
	_verifier(_trie(s.fiches_de(fruits)) == _trie(["pomme", "banane", "clementine", "fraise", "framboise"])
		and s.couverture(fruits) == s.fiches_de(fruits)[0], "… ses fiches, et sa couverture est sa première picto")
	_verifier(s.dossiers_de(fruits).is_empty() and s.sections_de(fruits).is_empty(), "une section n'a ni sous-dossier ni section (règle 7)")
	_verifier(not s.existe(Source.section_tag("repas", "autre")) and not s.existe(Source.section_tag("habits", "fruits")),
		"une section qui n'est pas déclarée n'existe pas")
	_verifier(s.chercher_partout(fruits, "fra")["fiches"].has("fraise"), "chercher dans une section trouve ses fiches")
	# Un arbre d'avant, sans la colonne : pas de sections.
	w = FileAccess.open(essai, FileAccess.WRITE)
	w.store_string("tag;parent;ordre;couverture;fr;en;es;tag_en;tag_es\nrepas;;3;;Le repas;Meals;La comida;;\n")
	w.close()
	s = Source.new(essai)
	_verifier(s.sections_de("repas").is_empty() and s.repartir("repas")["sans"].size() == 18, "un arbre sans colonne « sections » : rien ne change")


func _catalogue() -> void:
	print("--- ③ le catalogue distant ---")
	var catalogue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EXEMPLE))
	catalogue["vignettes"].append({"id": "essai-velo", "mot": {"fr": "vélo", "en": "bike", "es": "bici"},
		"tags": ["jouets", "roues"], "nature": "chose", "paquet": "jeux", "auteur": "essai", "licence": "CC BY 4.0", "maj": 1})
	catalogue["vignettes"].append({"id": "essai-toupie", "mot": {"fr": "toupie", "en": "spinning top", "es": "peonza"},
		"tags": ["jouets"], "nature": "chose", "paquet": "jeux", "auteur": "essai", "licence": "CC BY 4.0", "maj": 1})
	catalogue["dossiers"].append({"tag": "jouets", "parent": "", "ordre": 50, "couverture": "", "fr": "Les jouets",
		"en": "Toys", "es": "Los juguetes", "tag_en": "toys", "tag_es": "juguetes",
		"sections": [{"tag": "roues", "fr": "Les roues", "en": "Wheels", "es": "Ruedas"}, {"tag": "vide", "fr": "Vide"}, "abîmé"]})
	catalogue["dossiers"].append({"tag": "bizarre", "parent": "", "ordre": 51, "couverture": "", "fr": "Bizarre",
		"sections": "pas une liste"})
	var octets := FileAccess.get_file_as_bytes("res://classeur/bibliotheque/images/pomme.webp")
	Distante.ecrire(catalogue, {"essai-velo": octets, "essai-toupie": octets})
	var source = Source.new()
	_verifier(source.sections_de("jouets") == ["roues", "vide"], "les sections du catalogue arrivent dans l'arbre du poste : %s" % [source.sections_de("jouets")])
	var r: Dictionary = source.repartir("jouets")
	_verifier(r["sans"] == ["essai-toupie"] and r["sections"].size() == 1 and r["sections"][0]["fiches"] == ["essai-velo"],
		"Les jouets : la toupie sans section, le vélo dans « roues », la section vide absente")
	Langues.langue = "es"
	_verifier(source.titre_section("roues") == "Ruedas", "le titre venu du catalogue, en espagnol : %s" % source.titre_section("roues"))
	Langues.langue = "fr"
	_verifier(source.titre_section("roues") == "Les roues", "… en français : %s" % source.titre_section("roues"))
	_verifier(source.existe("bizarre") and source.sections_de("bizarre").is_empty(), "une valeur abîmée : pas de sections, pas d'erreur")
	_verifier(source.sections_de("repas").size() == 5, "Le repas garde ses sections du paquet de départ (la première source gagne)")
	# Un ancien catalogue (sans la clé « sections ») : rien ne casse, pas de sections.
	for d: Dictionary in catalogue["dossiers"]:
		d.erase("sections")
	Distante.ecrire(catalogue, {})
	source = Source.new()
	_verifier(source.existe("jouets") and source.sections_de("jouets").is_empty() and source.repartir("jouets")["sans"].size() == 2,
		"un catalogue d'avant (sans « sections ») : Les jouets à plat, rien ne casse")
	Distante.retirer_du_poste(["essai-velo", "essai-toupie"])


func _explorateur() -> void:
	print("--- ④ l'explorateur : deux vues, un bouton ---")
	_verifier(PinConfig.lire_option("v2", "vue_sections", null) == null, "rien d'enregistré au départ")
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	bureau.ouvrir("pictos")
	await process_frame
	await process_frame
	var e: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	var bascule: Button = e.find_child("bascule_vue", true, false)
	_verifier(bascule != null and not bascule.visible, "à l'accueil, pas de bouton de bascule")
	_verifier(bascule.is_in_group(&"au_doigt") and bascule.custom_minimum_size.x >= 56 and bascule.custom_minimum_size.y >= 56,
		"le bouton est au doigt, grand (%s)" % [bascule.custom_minimum_size])
	e.ouvrir_sur("habits")
	await process_frame
	_verifier(not bascule.visible and e._grilles.is_empty() and e.fiches_montrees == e.source.fiches_de("habits"),
		"Les habits (sans sections) : pas de bouton, la grille d'avant")
	e.ouvrir_sur("repas")
	await process_frame
	_verifier(e.vue_sections and bascule.visible, "Le repas : vue sections par défaut, le bouton est là")
	_verifier(not ModeParent.actif(), "… pour l'enfant, sans le mode parent")
	var titres: Array = e._contenu.get_children().filter(func(n: Node) -> bool: return n is Label).map(func(l: Label) -> String: return l.text)
	_verifier(titres == ["Fruits", "Plats", "Gourmandises", "Ustensiles", "Actions"], "un sous-titre par section : %s" % [titres])
	_verifier(e._grilles.size() == 5 and not e._grille.visible, "une grille par section, rien au-dessus (aucune picto sans section)")
	var ids: Array = e.cartes().map(func(c: Node) -> String: return c.get_meta("fiche", ""))
	_verifier(ids.size() == 18 and _trie(ids) == _trie(e.source.fiches_de("repas")), "18 cartes, chaque picto une fois")
	_verifier(e.fiches_montrees == ids, "on feuillette la page dans l'ordre où elle se lit")
	_verifier(bascule.tooltip_text == "Ranger en dossiers", "la bulle dit où mène le bouton : « %s »" % bascule.tooltip_text)
	bureau.changer_langue("es")
	for i in 3:
		await process_frame
	e = bureau.couche.fenetre("pictos").corps.get_child(0)
	bascule = e.find_child("bascule_vue", true, false)
	titres = e._contenu.get_children().filter(func(n: Node) -> bool: return n is Label).map(func(l: Label) -> String: return l.text)
	_verifier(titres[0] == "Frutas" and bascule.tooltip_text == "Ver en carpetas", "en espagnol : %s, « %s »" % [titres, bascule.tooltip_text])
	bureau.changer_langue("fr")
	for i in 3:
		await process_frame
	e = bureau.couche.fenetre("pictos").corps.get_child(0)
	bascule = e.find_child("bascule_vue", true, false)
	e.ouvrir_sur("repas")
	await process_frame

	# Le mode parent, en vue sections : choisir une fiche d'une section la marque.
	ModeParent.ouvrir()
	await process_frame
	e.choisir(true)
	e.basculer_choix("fraise")
	var carte_fraise: Control = null
	for c in e.cartes():
		if c.get_meta("fiche", "") == "fraise":
			carte_fraise = c
	_verifier(carte_fraise != null and carte_fraise.get_node_or_null("coche") != null and e.choisies == ["fraise"],
		"mode parent, vue sections : la fraise (sous « Fruits ») se coche")
	e.retirer_choisies()
	_verifier(not e.cartes().any(func(c: Node) -> bool: return c.get_meta("fiche", "") == "fraise"), "retirée du jeu, elle quitte sa section")
	Bibliotheque.demasquer(["fraise"])
	e.choisir(false)

	# La bascule : vue dossiers.
	bascule.pressed.emit()
	await process_frame
	var attendus := ["fruits", "plats", "gourmandises", "ustensiles", "actions"].map(func(t: String) -> String:
		return Source.section_tag("repas", t))
	_verifier(not e.vue_sections and e.dossiers_montres == attendus and e.fiches_montrees.is_empty() and e._grilles.is_empty(),
		"vue dossiers : les 5 sections sont des sous-dossiers : %s" % [e.dossiers_montres])
	_verifier(PinConfig.lire_option("v2", "vue_sections", true) == false, "le choix est retenu sur le poste (v2/vue_sections)")
	_verifier(bascule.tooltip_text == "Tout sur une page", "la bulle dit l'autre vue : « %s »" % bascule.tooltip_text)
	var carte_fruits: Control = null
	for c in e._grille.get_children():
		if c.get_meta("dossier", "") == attendus[0]:
			carte_fruits = c
	_verifier(carte_fruits != null and e.source.couverture(attendus[0]) == e.source.fiches_de(attendus[0])[0],
		"le sous-dossier Fruits a pour couverture sa première picto")
	carte_fruits.touchee.emit()
	await process_frame
	_verifier(e.navigation.ici == attendus[0] and _trie(e.fiches_montrees) == _trie(REPAS[0][1]), "on entre dans Fruits : ses 5 pictos")
	_verifier(e._chemin.get_child_count() == 5 and (e._chemin.get_child(4) as Button).text == "Fruits", "le chemin : Pictos › Le repas › Fruits")
	_verifier(bascule.visible, "le bouton reste là dans la section")
	# Mode parent dans la vue dossiers.
	e.choisir(true)
	e.basculer_choix("pomme")
	_verifier(e._barre_parent.get_node_or_null("retirer") != null and not (e._barre_parent.get_node("retirer") as Button).disabled,
		"mode parent, vue dossiers : la pomme se choisit dans la section")
	e.choisir(false)
	ModeParent.fermer()
	await process_frame
	e._monter.pressed.emit()
	await process_frame
	_verifier(e.navigation.ici == "repas", "↑ ramène de Fruits au Repas")
	e._retour.pressed.emit()
	await process_frame
	_verifier(e.navigation.ici == attendus[0], "← retourne dans Fruits (l'historique habituel)")
	# Revenir à la vue sections depuis une section : retour à son dossier, sous-titres.
	bascule.pressed.emit()
	await process_frame
	_verifier(e.vue_sections and e.navigation.ici == "repas" and e._grilles.size() == 5, "rebascule depuis Fruits : Le repas, en sections")
	_verifier(PinConfig.lire_option("v2", "vue_sections", false) == true, "… et c'est retenu")
	bascule.pressed.emit()  # on laisse la vue dossiers pour la suite
	await process_frame

	# Persistance : la fenêtre fermée puis rouverte (ou le bureau relancé) garde la vue dossiers.
	bureau.couche.fermer("pictos")
	await process_frame
	var f: Control = bureau.ouvrir("pictos")
	await process_frame
	e = f.corps.get_child(0)
	_verifier(not e.vue_sections, "rouverte, la fenêtre garde la vue dossiers")
	e.ouvrir_sur("toilette")
	await process_frame
	var noms: Array = e.dossiers_montres.map(func(t: String) -> String: return e.source.nom(t))
	_verifier(noms == ["Actions", "Ustensiles", "Produits", "Lieux", "Les habits"], "La toilette en sous-dossiers : %s" % [noms])
	e.ouvrir_sur("habits")
	await process_frame
	_verifier(not e.find_child("bascule_vue", true, false).visible and e.dossiers_montres.is_empty(),
		"Les habits restent sans bouton, quelle que soit la vue")
	PinConfig.ecrire_option("v2", "vue_sections", true)
	bureau.queue_free()
	await process_frame
