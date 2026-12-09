## Preuve de la barre de texte du bureau V2 (v2/scripts/bureau/barre_texte_v2.gd, 09/12/2026).
##
## ① Elle est intégrée à la barre des tâches (Freddy, 09/12 : la bande du haut « faisait un bloc trop
##   massif ») : un champ après ⠿ ; la bulle des vignettes s'ouvre au-dessus, collée, dès une lettre.
## ② Les vignettes arrivent : un picto par son mot, un jeu par son nom ; rien → rien.
## ③ Toucher la vignette d'un picto OUVRE SA FICHE, dans sa propre fenêtre (un document) (Freddy : « il faudrait que la fiche
##   s'affiche quand je clique ou tape dessus »), et la barre se vide.
## ④ Entrée prend la première ; retour arrière, Échap ; une barre vide laisse passer les touches.
## ⑤ Toucher un dossier l'ouvre ; jamais les réglages de l'adulte dans l'index.
## ⑥ Réglage « barre » à non : plus de champ ni de bulle.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_barre_texte.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const BarreTexte := preload("res://v2/scripts/bureau/barre_texte_v2.gd")

var _echecs := 0
var _bureau: Control


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


func _trames(n := 3) -> void:
	for i in n:
		await process_frame


func _taper(texte: String) -> void:
	for x in texte:
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = x.unicode_at(0)
		e.keycode = OS.find_keycode_from_string(x.to_upper()) as Key
		root.push_input(e)
		var r := e.duplicate() as InputEventKey
		r.pressed = false
		root.push_input(r)
	await _trames(2)


func _touche(code: Key) -> bool:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	return _bureau.barre_texte.saisir(e)


func _derouler() -> void:
	print("=== PREUVE BARRE DE TEXTE V2 ===")
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.ecrire_option("interface", "barre_voix_lettres", false)
	PinConfig.effacer_option("interface", "barre_bureau")
	Registre.reinitialiser_rangement()
	Langues.langue = "fr"
	Style.appliquer("clair")
	_bureau = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(_bureau)
	current_scene = _bureau
	await _trames(4)
	var barre: Node = _bureau.barre_texte

	print("--- ① la barre ---")
	var taches: Control = _bureau.barre
	var champ: Control = taches.find_child("champ_texte", true, false)
	_verifier(barre != null and champ != null and champ.get_index() == taches.find_child("lanceur", true, false).get_index() + 1,
		"le champ est dans la barre des tâches, juste après ⠿")
	_verifier(champ.size.y <= taches.size.y and not barre.bulle.visible, "discret : à la hauteur de la barre, et pas de bulle tant que rien n'est écrit")
	_verifier(is_equal_approx(_bureau.zone_bureau().position.y, 0.0), "le bureau garde toute sa hauteur (les icônes partent d'en haut)")
	await _taper("ban")
	_verifier(barre.texte == "BAN", "les lettres tapées sur le bureau s'y écrivent en capitales : « %s »" % barre.texte)
	await _trames(2)
	var rb: Rect2 = barre.bulle.get_global_rect()
	_verifier(barre.bulle.visible and rb.end.y <= taches.get_global_rect().position.y + 1 and rb.end.y >= taches.get_global_rect().position.y - 20,
		"la bulle s'ouvre au-dessus de la barre des tâches, collée (%s)" % rb)

	print("--- ② les vignettes ---")
	var props: Array = barre.propositions()
	_verifier(props.any(func(f: Dictionary) -> bool: return f.get("vignette", "") == "banane"), "« BAN » fait venir la banane")
	_verifier(barre.bulle.find_child("vignettes", true, false).visible and barre.bulle.find_child("premiere", true, false) != null,
		"les vignettes s'affichent dans la barre, la première soulignée")
	barre.vider()
	await _taper("zzq")
	_verifier(barre.propositions().is_empty() and not barre.bulle.find_child("vignettes", true, false).visible, "rien ne correspond : pas de vignette")
	barre.vider()

	print("--- ③ toucher un picto ouvre sa fiche ---")
	await _taper("banane")
	var rang := -1
	props = barre.propositions()
	for i in props.size():
		if props[i].get("vignette", "") == "banane":
			rang = i
	var carte: Control = barre.bulle.find_child("vignette_%d" % rang, true, false)
	_verifier(carte != null, "la carte de la banane est dans la barre")
	carte.touchee.emit()
	await _trames()
	var f: Control = _bureau.couche.fenetre("fiche:banane")
	var doc: Control = f.corps.get_child(0) if f else null
	_verifier(doc != null and doc.fiche != null and doc.fiche.id == "banane" and _bureau.couche.fenetre("pictos") == null,
		"la fiche « banane » s'ouvre dans sa propre fenêtre, sans Pictos")
	_verifier(barre.texte == "" and not barre.bulle.visible, "la barre s'est vidée, la bulle refermée")
	await _taper("pomme")
	barre.valider()
	await _trames()
	_verifier(_bureau.couche.fenetre("fiche:pomme") != null and _bureau.couche.fenetre("fiche:banane") != null,
		"Entrée prend la première : « pomme » s'ouvre dans une autre fenêtre, « banane » reste")

	print("--- ④ les touches ---")
	_bureau.couche.fermer("fiche:banane")
	_bureau.couche.fermer("fiche:pomme")
	await _trames()
	await _taper("ab")
	_verifier(_touche(KEY_BACKSPACE) and barre.texte == "A", "retour arrière efface une lettre")
	_verifier(_touche(KEY_ESCAPE) and barre.texte == "", "Échap efface tout")
	_verifier(not _touche(KEY_BACKSPACE) and not _touche(KEY_ENTER) and not _touche(KEY_ESCAPE),
		"une barre vide laisse passer retour arrière, Entrée, Échap")

	print("--- ⑤ dossiers, jamais les réglages ---")
	var index: Array = _bureau.vignettes_barre()
	_verifier(not index.any(func(v: Dictionary) -> bool: return v["id"] == "reglages"), "les réglages de l'adulte ne sont pas dans l'index")
	var nom_souris: String = _bureau._titre("dossier_souris")
	await _taper(nom_souris.split(" ")[0])
	var dossier := -1
	props = barre.propositions()
	for i in props.size():
		if props[i]["id"] == "dossier_souris":
			dossier = i
	_verifier(dossier >= 0, "« %s » fait venir le dossier" % nom_souris.split(" ")[0])
	barre.choisir(dossier)
	await _trames()
	_verifier(_bureau.couche.fenetre("dossier_souris") != null, "toucher le dossier l'ouvre")

	print("--- ⑥ réglage à non ---")
	PinConfig.ecrire_option("interface", "barre_bureau", false)
	_bureau._reconstruire()
	await _trames(4)
	_verifier(_bureau.barre_texte == null and _bureau.find_child("champ_texte", true, false) == null
		and _bureau.find_child("bulle_texte", true, false) == null, "plus de champ ni de bulle")
	PinConfig.effacer_option("interface", "barre_bureau")
	print("=== %s (%d échec(s)) ===" % ["TOUT VERT" if _echecs == 0 else "ROUGE", _echecs])
	quit(1 if _echecs > 0 else 0)
