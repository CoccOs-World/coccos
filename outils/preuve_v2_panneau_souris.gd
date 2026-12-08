## Preuve de la fenêtre de réglage « Souris » (v2/scripts/reglages/panneau_souris_v2.gd).
##
## - Forme, taille, vitesse : les MÊMES clés que la V1 ([souris] forme_curseur, taille_curseur,
##   vitesse_curseur), écrites sur-le-champ ; l'accent suit le choix ; une nouvelle fenêtre relit.
## - Chaque forme montre son aperçu (le curseur de la V1, forme imposée).
## - Au doigt : tous les boutons sont du groupe « au_doigt » et hauts d'au moins 56 px.
## - Les trois thèmes : la fenêtre se construit sans erreur.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_souris.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_souris_v2.gd"
const CLES := ["forme_curseur", "taille_curseur", "vitesse_curseur"]

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _ouvrir() -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(800, 600)
	root.add_child(p)
	await process_frame
	return p


func _bouton(p: Control, nom: String) -> Button:
	return p.find_child(nom, true, false) as Button


func _accent(b: Button) -> bool:
	var s := b.get_theme_stylebox("normal") as StyleBoxFlat
	return s != null and s.bg_color == Style.ACCENT


func _initialize() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	print("Preuve — fenêtre de réglage Souris (V2)")
	var origine := {}
	for cle in CLES:
		origine[cle] = PinConfig.lire_option("souris", cle, null)
	var theme_origine: String = Style.theme

	var p: Control = await _ouvrir()
	# --- La forme ---
	for f in ["fleche", "main", "abeille", "coccinelle"]:
		var b := _bouton(p, "forme_" + f)
		_verifier(b != null, "le bouton de la forme « %s » est là" % f)
		if b:
			var apercu := b.find_child("apercu", true, false)
			var mini: Node = apercu.get_child(0) if apercu and apercu.get_child_count() > 0 else null
			_verifier(mini != null and mini.get("forme_forcee") == f, "« %s » montre son aperçu (curseur V1, forme imposée)" % f)
	var forme_actuelle: String = PinConfig.lire_option("souris", "forme_curseur", "coccinelle")
	_verifier(_accent(_bouton(p, "forme_" + forme_actuelle)), "la forme en place (%s) porte l'accent" % forme_actuelle)
	_bouton(p, "forme_abeille").pressed.emit()
	_verifier(PinConfig.lire_option("souris", "forme_curseur", "") == "abeille", "Abeille → [souris] forme_curseur = abeille")
	_verifier(_accent(_bouton(p, "forme_abeille")) and not _accent(_bouton(p, "forme_coccinelle")),
		"l'accent est passé sur Abeille")
	_bouton(p, "forme_fleche").pressed.emit()
	_verifier(PinConfig.lire_option("souris", "forme_curseur", "") == "fleche", "Flèche → [souris] forme_curseur = fleche")
	_verifier(_accent(_bouton(p, "forme_fleche")) and not _accent(_bouton(p, "forme_abeille")), "l'accent a suivi (Flèche)")

	# --- La taille ---
	for x in ["petit", "moyen", "grand"]:
		_verifier(_bouton(p, "taille_" + x) != null, "le bouton de taille « %s » est là" % x)
	_bouton(p, "taille_grand").pressed.emit()
	_verifier(PinConfig.lire_option("souris", "taille_curseur", "") == "grand", "Grand → [souris] taille_curseur = grand")
	_verifier(_accent(_bouton(p, "taille_grand")) and not _accent(_bouton(p, "taille_petit")), "l'accent est sur Grand")
	_bouton(p, "taille_petit").pressed.emit()
	_verifier(PinConfig.lire_option("souris", "taille_curseur", "") == "petit", "Petit → [souris] taille_curseur = petit")

	# --- La vitesse ---
	var g := p.find_child("vitesse", true, false) as HSlider
	_verifier(g != null and is_equal_approx(g.min_value, 0.3) and is_equal_approx(g.max_value, 1.5),
		"la glissière de vitesse va de 30 % à 150 % (comme la V1)")
	g.value = 0.5
	_verifier(is_equal_approx(float(PinConfig.lire_option("souris", "vitesse_curseur", 0.0)), 0.5),
		"vitesse 50 % → [souris] vitesse_curseur = 0.5")
	var lv := p.find_child("vitesse_valeur", true, false) as Label
	_verifier(lv != null and lv.text == "50 %", "la valeur affichée suit : « %s »" % (lv.text if lv else "?"))

	# --- Au doigt ---
	var tous_au_doigt := true
	for b in p.find_children("*", "Button", true, false):
		if not (b as Button).is_in_group(&"au_doigt") or (b as Button).custom_minimum_size.y < 56:
			tous_au_doigt = false
	_verifier(tous_au_doigt, "tous les boutons sont au doigt (groupe au_doigt, 56 px et plus)")
	p.queue_free()
	await process_frame

	# --- Une nouvelle fenêtre relit ce qui est enregistré (comme la V1 le ferait) ---
	var p2: Control = await _ouvrir()
	_verifier(_accent(_bouton(p2, "forme_fleche")), "rouverte : la forme enregistrée (Flèche) porte l'accent")
	_verifier(_accent(_bouton(p2, "taille_petit")), "rouverte : la taille enregistrée (Petit) porte l'accent")
	var g2 := p2.find_child("vitesse", true, false) as HSlider
	_verifier(g2 != null and is_equal_approx(g2.value, 0.5), "rouverte : la glissière est à 50 %")
	p2.queue_free()
	await process_frame

	# --- Les trois thèmes ---
	for th in Style.THEMES:
		Style.appliquer(th)
		var q: Control = await _ouvrir()
		_verifier(q.contenu != null and q.contenu.get_child_count() > 5 and _accent(_bouton(q, "forme_fleche")),
			"thème « %s » : la fenêtre se construit, l'accent est du thème" % th)
		q.queue_free()
		await process_frame
	Style.appliquer(theme_origine)

	# --- On remet tout comme avant ---
	for cle in CLES:
		if origine[cle] == null:
			PinConfig.effacer_option("souris", cle)
		else:
			PinConfig.ecrire_option("souris", cle, origine[cle])
	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
