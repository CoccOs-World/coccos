## Preuve de la fenêtre de réglage « Bureau » de la V2 (v2/scripts/reglages/panneau_bureau_v2.gd).
##
## - Chaque oui / non écrit la MÊME clé PinConfig que l'écran V1 « Réglages de l'interface ».
## - La valeur lue au départ est celle de la V1 (défauts compris) ; l'accent suit le choix.
## - Le bouton de volume et « éteindre sous code » demandent au bureau de se reconstruire ;
##   les autres non.
## - Pas de couleur de fenêtre ni de fond de bureau (la fenêtre Thème les remplace).
## - Les trois thèmes : la fenêtre se construit sans erreur.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_bureau.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Tactile := preload("res://scripts/tactile.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_bureau_v2.gd"

## [section, clé, défaut de la V1, le bureau V2 se reconstruit ?]
const CLES := [
	["interface", "barre_bureau", null, true],  # (09/12) le bureau V2 pose ou retire sa barre de texte
	["interface", "barre_voix_lettres", true, false],
	["interface", "bouton_volume", true, true],
	["interface", "eteindre_sous_pin", false, true],
	["bureau", "fenetres_deplacables", false, true],
	["interface", "menu_contextuel_bureau", false, false],
	["interface", "plein_ecran", false, false],
	["interface", "mode_tactile", null, false],
	["v2_bureau", "icone_reglages", true, true],  # propre à la V2 (07/12) : l'icône Réglages sur le bureau
]

var _echecs := 0
var _signaux := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _defaut(c: Array) -> bool:
	match c[1]:
		"barre_bureau":
			return not OS.has_feature("android")
		"mode_tactile":
			return Tactile.par_defaut()
	return c[2]


func _bouton(p: Control, nom: String) -> Button:
	return p.find_child(nom, true, false) as Button


## L'accent est sur ce bouton : son fond « normal » est la couleur d'accent du thème.
func _accent(b: Button) -> bool:
	var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
	return sb != null and sb.bg_color == Style.ACCENT


func _nouvelle() -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(800, 600)
	root.add_child(p)
	return p


func _initialize() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	# Les réglages d'origine, pour les remettre à la fin.
	var origine := {}
	for c in CLES:
		origine[c[0] + "/" + c[1]] = PinConfig.lire_option(c[0], c[1], null)
	for c in CLES:
		PinConfig.effacer_option(c[0], c[1])

	Style.appliquer("clair")
	var p := _nouvelle()
	await process_frame
	p.connect("bureau_change", func() -> void: _signaux += 1)

	print("— Valeurs de départ = défauts de la V1")
	for c in CLES:
		var d := _defaut(c)
		var b_oui := _bouton(p, c[1] + "_true")
		var b_non := _bouton(p, c[1] + "_false")
		_verifier(b_oui != null and b_non != null, "%s : les deux boutons existent" % c[1])
		if b_oui == null or b_non == null:
			continue
		_verifier(_accent(b_oui) == d and _accent(b_non) == (not d),
			"%s : l'accent est sur « %s » (défaut V1)" % [c[1], "oui" if d else "non"])
		_verifier(b_oui.custom_minimum_size.y >= 56 and b_oui.is_in_group(&"au_doigt"),
			"%s : bouton au doigt (≥ 56 px)" % c[1])

	print("— Chaque choix écrit la clé V1, déplace l'accent, prévient (ou non) le bureau")
	for c in CLES:
		var d := _defaut(c)
		var autre := not d
		var b_autre := _bouton(p, "%s_%s" % [c[1], str(autre)])
		var b_retour := _bouton(p, "%s_%s" % [c[1], str(d)])
		if b_autre == null or b_retour == null:
			continue
		var avant := _signaux
		b_autre.pressed.emit()
		_verifier(PinConfig.lire_option(c[0], c[1], null) == autre,
			"[%s] %s = %s après l'appui" % [c[0], c[1], str(autre)])
		_verifier(_accent(b_autre) and not _accent(b_retour), "%s : l'accent a bougé" % c[1])
		_verifier((_signaux - avant == 1) == c[3],
			"%s : bureau_change %s" % [c[1], "émis" if c[3] else "non émis"])
		b_retour.pressed.emit()
		_verifier(PinConfig.lire_option(c[0], c[1], null) == d,
			"[%s] %s revient à %s" % [c[0], c[1], str(d)])

	print("— Une valeur posée par la V1 est relue par la V2")
	PinConfig.ecrire_option("interface", "bouton_volume", false)
	PinConfig.ecrire_option("bureau", "fenetres_deplacables", true)
	p.call("dessiner")
	await process_frame
	_verifier(_accent(_bouton(p, "bouton_volume_false")), "bouton_volume = false lu (accent sur Non)")
	_verifier(_accent(_bouton(p, "fenetres_deplacables_true")), "fenetres_deplacables = true lu (accent sur Oui)")

	print("— Ce que la fenêtre ne reprend pas (la fenêtre Thème le remplace)")
	var textes := ""
	for n in p.find_children("*", "Label", true, false):
		textes += (n as Label).text + "\n"
	_verifier(not textes.to_lower().contains("couleur") and not textes.to_lower().contains("fond d'écran"),
		"aucune couleur de fenêtre ni fond de bureau")
	_verifier(p.find_children("*", "ColorPicker", true, false).is_empty(), "aucun sélecteur de couleur")
	_verifier(_bouton(p, "bureau_telephone") == null, "pas de bouton « bureau du téléphone » hors Android")
	p.queue_free()

	print("— Les trois thèmes")
	for nom in Style.THEMES:
		Style.appliquer(nom)
		var q := _nouvelle()
		await process_frame
		var contenu: Control = q.get("contenu")
		var nb := contenu.get_child_count() if contenu else 0
		_verifier(nb >= 16, "thème %s : la fenêtre se construit (%d éléments)" % [nom, nb])
		_verifier(_accent(_bouton(q, "fenetres_deplacables_true")), "thème %s : l'accent est celui du thème" % nom)
		q.queue_free()
		await process_frame
	Style.appliquer(Style.theme_enregistre())

	# On remet tout comme avant.
	for c in CLES:
		var v: Variant = origine[c[0] + "/" + c[1]]
		if v == null:
			PinConfig.effacer_option(c[0], c[1])
		else:
			PinConfig.ecrire_option(c[0], c[1], v)

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
