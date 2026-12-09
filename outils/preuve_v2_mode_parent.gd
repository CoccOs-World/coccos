## Preuve du MODE PARENT (DOCS/CDC_mode_parent_pictos.md, Freddy 09/12/2026), sur le vrai bureau V2.
##
## ① L'état : ouvrir, fermer, le signal ; il se referme seul après 10 min sans geste ; un geste fait
##   repartir le délai ; jamais enregistré.
## ② Réglages › Sécurité : la fenêtre s'appelle « Sécurité » ; son bouton ouvre et termine le mode.
## ③ Le bandeau du bureau : visible en mode parent seulement ; « Terminer » le referme ; « Verrouiller
##   les icônes » fige celles du bureau.
## ④ Un dossier du bureau : sa rangée d'adulte n'existe qu'en mode parent ; « Réinitialiser le dossier »
##   (deux appuis) y ramène un jeu sorti par l'enfant ; « Verrouiller » fige ses icônes.
## ⑤ Pictos : la rangée d'adulte n'existe qu'en mode parent ; Choisir → deux fiches → Retirer du jeu :
##   elles quittent la grille et le jeu, la vue « Pictos retirées » les montre, Remettre les rend ;
##   Créer une fiche (image, mot, dossier ouvert) ; Obtenir des pictos liste ce qu'un catalogue apporterait.
## ⑥ Le mode se referme : tout redevient l'écran de l'enfant.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_mode_parent.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const Famille := preload("res://v2/scripts/fiches_famille.gd")
const EXEMPLE := "res://outils/donnees/catalogue_pictotheque_exemple.json"

var _echecs := 0
var _bureau: Control


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


class _Temoin:
	extends Node
	var recus := []
	func _sur_mode_parent(a: bool) -> void:
		recus.append(a)


func _trames(n := 3) -> void:
	for i in n:
		await process_frame


func _derouler() -> void:
	print("=== PREUVE MODE PARENT ===")
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	Registre.reinitialiser_rangement()
	Langues.langue = "fr"
	Style.appliquer("clair")
	_etat()
	_bureau = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(_bureau)
	current_scene = _bureau
	await _trames()
	await _securite()
	await _bandeau()
	await _dossier()
	await _pictos()
	await _fermeture()
	print("=== %s (%d échec(s)) ===" % ["TOUT VERT" if _echecs == 0 else "ROUGE", _echecs])
	quit(1 if _echecs > 0 else 0)


func _etat() -> void:
	print("--- ① l'état ---")
	var temoin := _Temoin.new()
	temoin.add_to_group(ModeParent.GROUPE)
	root.add_child(temoin)
	var recus: Array = temoin.recus
	_verifier(not ModeParent.actif(), "fermé au départ (jamais enregistré)")
	ModeParent.horloge_test = 1000.0
	ModeParent.ouvrir()
	_verifier(ModeParent.actif() and recus == [true], "ouvrir : actif, le signal le dit")
	ModeParent.horloge_test = 1000.0 + ModeParent.DUREE - 5.0
	ModeParent.geste()
	ModeParent.horloge_test = 1000.0 + ModeParent.DUREE + 30.0
	_verifier(ModeParent.actif(), "un geste fait repartir le délai")
	ModeParent.horloge_test = 1000.0 + 2.0 * ModeParent.DUREE
	_verifier(not ModeParent.actif() and recus == [true, false], "10 min sans geste : il se referme seul, le signal le dit")
	ModeParent.horloge_test = -1.0
	_verifier(ModeParent.DUREE == 600.0, "le délai est de 10 minutes")
	var cfg := FileAccess.get_file_as_string("user://config.cfg")
	_verifier(not cfg.contains("parent"), "rien du mode parent n'est écrit dans la configuration")


func _securite() -> void:
	print("--- ② Réglages › Sécurité ---")
	_verifier(Langues.t("panneau_code") == "Sécurité", "la fenêtre du code s'appelle « Sécurité »")
	var entree: Dictionary = load("res://v2/scripts/reglages/panneaux_v2.gd").par_fenetre("reglage_code")
	_verifier(entree.get("picto", "") == "cadenas", "son icône est un cadenas")
	_bureau.ouvrir("reglages")
	await _trames()
	var porte: Control = _bureau.couche.fenetre("reglages").corps.get_child(0)
	var aide := porte.find_child("aide_code_defaut", true, false) as Label
	_verifier(aide != null and aide.text.contains("1234"), "code encore par défaut : l'écran du code le dit (« %s »)" % (aide.text if aide else ""))
	_bureau.couche.fermer("reglages")
	_bureau.ouvrir("reglage_code")
	await _trames()
	var panneau: Control = _bureau.couche.fenetre("reglage_code").corps.get_child(0)
	var b := panneau.find_child("mode_parent", true, false) as Button
	_verifier(b != null and b.text == "Passer en mode parent", "le bouton « Passer en mode parent »")
	b.pressed.emit()
	await _trames()
	_verifier(ModeParent.actif() and b.text == "Terminer le mode parent", "il ouvre le mode ; le bouton dit « Terminer le mode parent »")
	_verifier(panneau.find_child("touche_1", true, false) != null, "le changement du code reste dessous")


func _bandeau() -> void:
	print("--- ③ le bandeau du bureau ---")
	await _trames()
	var bandeau: Control = _bureau.bandeau_parent
	_verifier(bandeau.visible and String((bandeau.find_child("texte", true, false) as Label).text).begins_with("Mode parent"),
		"le bandeau « Mode parent · se referme dans … » est visible")
	var verrou := bandeau.find_child("verrou_bureau", true, false) as Button
	verrou.pressed.emit()
	await _trames()
	_verifier(Registre.est_verrouille("bureau") and _bureau.icone("pictos").deplacable == false, "« Verrouiller les icônes » fige celles du bureau")
	verrou.pressed.emit()
	await _trames()
	_verifier(not Registre.est_verrouille("bureau") and _bureau.icone("pictos").deplacable, "… et les libère")
	(bandeau.find_child("terminer", true, false) as Button).pressed.emit()
	await _trames()
	_verifier(not ModeParent.actif() and not bandeau.visible, "« Terminer » referme le mode et le bandeau")
	ModeParent.ouvrir()
	await _trames()
	_verifier(bandeau.visible, "rouvert, le bandeau revient")


func _dossier() -> void:
	print("--- ④ un dossier du bureau ---")
	Registre.ranger("pointeur", "")  # l'enfant a sorti un jeu du dossier souris sur le bureau
	_bureau.ouvrir("dossier_souris")
	await _trames()
	var d: Control = _bureau.couche.fenetre("dossier_souris").corps.get_child(0)
	_verifier(d.find_child("barre_parent", true, false) != null, "en mode parent : la rangée d'adulte du dossier")
	_verifier(not Registre.jeux_de("souris").any(func(a: Dictionary) -> bool: return a["id"] == "pointeur"), "le jeu « pointeur » est sorti du dossier")
	var reinit := d.find_child("reinitialiser", true, false) as Button
	d.reinitialiser(reinit)
	_verifier(not Registre.jeux_de("souris").any(func(a: Dictionary) -> bool: return a["id"] == "pointeur"), "un premier appui ne fait que demander confirmation")
	d.reinitialiser()
	await _trames()
	_verifier(Registre.jeux_de("souris").any(func(a: Dictionary) -> bool: return a["id"] == "pointeur"), "« Réinitialiser le dossier » : le jeu revient dans son dossier")
	d.basculer_verrou()
	await _trames()
	var icones := d.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n.get("deplacable") != null)
	_verifier(Registre.est_verrouille("souris") and not icones.is_empty() and icones.all(func(n: Node) -> bool: return n.deplacable == false),
		"« Verrouiller » : les icônes du dossier ne se glissent plus (%d)" % icones.size())
	d.basculer_verrou()
	_verifier(not Registre.est_verrouille("souris"), "… « Déverrouiller » les libère")


func _pictos() -> void:
	print("--- ⑤ Pictos ---")
	_bureau.ouvrir("pictos")
	await _trames()
	var e: Control = _bureau.couche.fenetre("pictos").corps.get_child(0)
	e.ouvrir_sur("repas")
	await _trames()
	_verifier(e._barre_parent.visible and e._barre_parent.get_node_or_null("choisir") != null and e._barre_parent.get_node_or_null("creer") != null
		and e._barre_parent.get_node_or_null("obtenir") != null, "la rangée d'adulte : Choisir, Créer une fiche, Obtenir des pictos")
	e.choisir(true)
	var deux: Array = e.fiches_montrees.slice(0, 2)
	for id in deux:
		e.basculer_choix(id)
	_verifier(e.choisies == deux, "deux fiches choisies : %s" % [deux])
	e.retirer_choisies()
	await _trames()
	_verifier(not e.fiches_montrees.has(deux[0]) and Bibliotheque.est_masquee(deux[1]), "« Retirer du jeu » : elles quittent la grille et le jeu")
	e.montrer_retirees(true)
	await _trames()
	_verifier(e.fiches_montrees == deux or (e.fiches_montrees.has(deux[0]) and e.fiches_montrees.has(deux[1])), "« Pictos retirées » les montre")
	e.choisir(true)
	for id in deux:
		e.basculer_choix(id)
	e.remettre_choisies()
	e.montrer_retirees(false)
	e.ouvrir_sur("repas")
	await _trames()
	_verifier(e.fiches_montrees.has(deux[0]) and not Bibliotheque.est_masquee(deux[0]), "« Remettre dans le jeu » les rend")
	# Créer une fiche dans le dossier ouvert.
	e.ouvrir_creation()
	await _trames()
	var f: Control = e.calque
	_verifier(f != null and f.dossier == "repas", "« Créer une fiche » s'ouvre, sur le dossier ouvert")
	f.enregistrer_fiche()
	_verifier(e.calque == f, "sans image ni mot : rien n'est créé, le formulaire reste")
	var image := Image.create_empty(300, 300, false, Image.FORMAT_RGB8)
	image.fill(Color(0.9, 0.7, 0.2))
	f.poser_image(image)
	_verifier(f.categories() == ["repas"] and f.find_child("titre", true, false) != null and f.find_child("motscles", true, false) != null
		and f.find_child("natures", true, false) != null, "comme la pictOthèque : titre, catégorie (le dossier ouvert), mots-clés, nature")
	f.choisir_categorie("besoins")
	_verifier(f.categories() == ["repas", "besoins"], "plusieurs catégories à la fois : %s" % [f.categories()])
	f.poser_titre("Coing")
	f.poser_motscles("fruit d'automne, confiture")
	f.enregistrer_fiche()
	await _trames()
	var cree: Array = Bibliotheque.vignettes().filter(func(v: Dictionary) -> bool: return v["mot"] == "Coing")
	_verifier(cree.size() == 1 and Famille.est_de_la_famille(cree[0]["id"]) and (cree[0]["tags"] as Array).has("repas")
		and (cree[0]["tags"] as Array).has("besoins") and (cree[0]["tags"] as Array).has("confiture"), "la fiche « Coing » est créée, dans l'espace famille, rangée dans le repas, avec ses mots-clés")
	await _trames()
	var fenetre_cree: Control = _bureau.couche.fenetre("fiche:" + String(cree[0]["id"]))
	_verifier(fenetre_cree != null, "elle s'ouvre, dans sa propre fenêtre")
	var bulle_mc := fenetre_cree.find_child("motcle_confiture", true, false) as Button if fenetre_cree else null
	_verifier(bulle_mc != null and bulle_mc.text == "confiture" and not bulle_mc.pressed.get_connections().is_empty(),
		"la fiche montre ses mots-clés, chacun se dit d'un toucher")
	var bulle_cat := fenetre_cree.find_child("dossier_repas", true, false) as Button if fenetre_cree else null
	_verifier(bulle_cat != null and bulle_mc != null and bulle_cat.get_parent() == bulle_mc.get_parent() and bulle_cat.get_index() < bulle_mc.get_index()
		and (bulle_cat.get_theme_stylebox("normal") as StyleBoxFlat).border_color == Style.DOSSIER
		and (bulle_mc.get_theme_stylebox("normal") as StyleBoxFlat).border_color == Style.TRAIT,
		"une seule rangée « Mots-clés » : les catégories d'abord (bordure des dossiers), puis les mots-clés (bordure grise)")
	_bureau.couche.fermer("fiche:" + String(cree[0]["id"]))
	e.ouvrir_sur("famille")
	await _trames()
	_verifier(e.fiches_montrees.has(cree[0]["id"]), "le dossier « Nos pictos » la montre")
	e.choisir(true)
	e.basculer_choix(cree[0]["id"])
	_verifier(e._barre_parent.get_node_or_null("supprimer") != null, "une fiche de la famille choisie : « Supprimer nos fiches »")
	e.supprimer_choisies_famille()
	_verifier(not Bibliotheque.vignette(cree[0]["id"]).is_empty(), "un premier appui demande confirmation")
	e.supprimer_choisies_famille()
	await _trames()
	_verifier(Bibliotheque.vignette(cree[0]["id"]).is_empty(), "le second la supprime pour de bon")
	# Obtenir des pictos (catalogue d'exemple + une picto absente du poste ; pas de téléchargement ici).
	var catalogue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EXEMPLE))
	catalogue["vignettes"].append({"id": "essai-kaki", "mot": {"fr": "kaki", "en": "persimmon", "es": "caqui"},
		"tags": ["repas", "fruits"], "nature": "chose", "paquet": "repas", "auteur": "essai", "licence": "CC BY 4.0", "maj": 1})
	e.ouvrir_obtenir(catalogue)
	await _trames()
	var o: Control = e.calque
	_verifier(o != null and o.find_child("dossier_repas", true, false) != null and o.find_child("motcle_fruits", true, false) != null,
		"« Obtenir des pictos » propose ce qui apporterait quelque chose (le dossier repas, le mot-clé fruits)")
	e.fermer_calque()


func _fermeture() -> void:
	print("--- ⑥ le mode se referme ---")
	var e: Control = _bureau.couche.fenetre("pictos").corps.get_child(0)
	e.choisir(true)
	ModeParent.fermer()
	await _trames()
	_verifier(not e._barre_parent.visible and not e.choix_actif, "Pictos : plus de rangée d'adulte, plus de choix")
	_bureau.ouvrir("dossier_souris")
	await _trames()
	var d: Control = _bureau.couche.fenetre("dossier_souris").corps.get_child(0)
	_verifier(d.find_child("barre_parent", true, false) == null, "le dossier redevient celui de l'enfant")
	_verifier(not _bureau.bandeau_parent.visible, "le bandeau a disparu")
