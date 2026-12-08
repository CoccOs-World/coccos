## Preuve de la marche 4 (v2/PLAN_V2.md) : le relief.
##
## - Trois ombres teintées par le thème (jamais un gris) ; complet > doux > coupé (rien).
## - La fenêtre active à trois signes : bordure d'accent, halo d'accent, voile de la barre qui part
##   du coin ; les fenêtres de derrière restent plates. Relief coupé : le halo part, la bordure et le
##   voile restent (ils disent où l'on tape).
## - La tuile d'icône : dégradé à 150°, bas franchement foncé, reflet d'un pixel.
## - Le soulèvement : 0,15 s, à la vraie souris seulement ; 4 px complet, 2 px doux, rien coupé.
## - Le réglage de l'adulte : appliqué sur-le-champ, enregistré, fenêtres revenues.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_relief.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _meme_teinte(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01


func _attendre(secondes: float) -> void:
	await create_timer(secondes).timeout


func _survoler(bureau: Control, tuile: Control, souris: bool) -> float:
	var bouton: Button = tuile.get_node("bouton")
	if souris:
		var m := InputEventMouseMotion.new()
		m.device = 0
		bureau._input(m)
	else:
		var t := InputEventScreenTouch.new()
		t.pressed = true
		bureau._input(t)
	bouton.mouse_entered.emit()
	await _attendre(Style.DUREE + 0.12)
	var y := tuile.position.y
	bouton.mouse_exited.emit()
	await _attendre(Style.DUREE + 0.12)
	return y


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "relief")
	Langues.langue = "fr"
	Style.appliquer("clair")
	Style.appliquer_relief(Style.relief_enregistre())
	_verifier(Style.relief == "complet" and Style.DUREE == 0.15, "par défaut : relief complet, mouvements de 0,15 s")

	# 1. Les ombres, teintées, dosées.
	var tailles := {}
	for nom in Style.RELIEFS:
		Style.appliquer_relief(nom)
		tailles[nom] = [Style.ombre(Style.boite(Style.SURFACE), "fenetre", 0).shadow_size,
			Style.ombre(Style.boite(Style.SURFACE), "fenetre", 1).shadow_size, Style.halo()["flou"],
			Style.soulevement(4.0)]
	_verifier(tailles["complet"][0] > tailles["doux"][0] and tailles["doux"][0] > 0 and tailles["coupe"][0] == 0
		and tailles["complet"][1] > tailles["doux"][1] and tailles["coupe"][1] == 0,
		"les ombres : complet > doux > coupé (aucune) %s" % [tailles])
	_verifier(tailles["coupe"][2] == 0 and tailles["doux"][2] > 0 and tailles["coupe"][3] == 0.0 and tailles["doux"][3] == 2.0,
		"halo et soulèvement : de moitié en doux, rien en coupé")
	Style.appliquer_relief("complet")
	var o_clair := Style.ombre(Style.boite(Style.SURFACE), "flottant", 1).shadow_color
	_verifier(_meme_teinte(o_clair, Style.OMBRE) and o_clair.s > 0.1, "au clair, l'ombre est brune (le rôle OMBRE), pas grise")
	Style.appliquer("sombre")
	var o_sombre := Style.ombre(Style.boite(Style.SURFACE), "flottant", 1).shadow_color
	_verifier(_meme_teinte(o_sombre, Color.BLACK) and o_sombre.a > o_clair.a, "au sombre, un vrai noir, plus dense")
	Style.appliquer("clair")

	# 2. Le bureau : deux fenêtres, l'une devant.
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	var pictos: Control = bureau.ouvrir("pictos")
	await process_frame
	var reglages: Control = bureau.ouvrir("reglage_theme")
	await process_frame
	var r: Control = reglages.corps.get_child(0)
	r.recevoir_cible({"ouvert": true})
	await process_frame
	_verifier(reglages.active and not pictos.active, "les réglages devant, Pictos derrière")
	var signes := func(f: Control) -> Dictionary:
		var cadre: StyleBoxFlat = f._cadre.get_theme_stylebox("panel")
		return {"bord": cadre.border_color, "halo": f._halo.visible,
			"voile": f._fond_barre.parametre("depart") != f._fond_barre.parametre("arrivee"),
			"ombre": cadre.shadow_size, "longue": (f._ombre_longue.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size}
	var devant: Dictionary = signes.call(reglages)
	var derriere: Dictionary = signes.call(pictos)
	_verifier(devant["bord"].is_equal_approx(Style.SURFACE.lerp(Style.ACCENT, 0.7)) and derriere["bord"] == Style.TRAIT,
		"signe 1 : la bordure de la fenêtre active prend l'accent")
	_verifier(devant["halo"] and not derriere["halo"], "signe 2 : le halo d'accent, sur l'active seulement")
	_verifier(devant["voile"] and not derriere["voile"] and reglages._fond_barre.parametre("etendue") == 0.6
		and reglages._fond_barre.parametre("angle") == 160.0, "signe 3 : le voile part du coin (160°, jusqu'à 60 %) ; derrière, une barre unie")
	_verifier(devant["ombre"] > 0 and devant["longue"] > devant["ombre"], "la fenêtre porte deux ombres : une courte, une longue")
	var halo_couleur: Color = (reglages._halo.get_theme_stylebox("panel") as StyleBoxFlat).shadow_color
	_verifier(_meme_teinte(halo_couleur, Style.ACCENT), "le halo est dans la couleur d'accent")

	# 3. La tuile d'icône.
	var tuile: Control = bureau.icone("pictos").tuile
	var degrade: ColorRect = tuile.get_node("degrade")
	var haut: Color = degrade.parametre("depart")
	var bas: Color = degrade.parametre("arrivee")
	var app: Color = bureau.Apps.PICTOS["couleur"]
	_verifier(degrade.parametre("angle") == 150.0 and haut.get_luminance() > app.get_luminance()
		and bas.get_luminance() < app.get_luminance() * 0.7, "la tuile : dégradé à 150°, clair en haut, franchement foncé en bas")
	_verifier(is_equal_approx((degrade.parametre("reflet") as Color).a, 0.35), "la tuile : un reflet d'un pixel, blanc à 35 %")
	_verifier((tuile.get_node("ombre").get_theme_stylebox("panel") as StyleBoxFlat).shadow_size > 0, "la tuile porte son ombre")

	# 4. Le soulèvement.
	var y_souris: float = await _survoler(bureau, tuile, true)
	_verifier(is_equal_approx(y_souris, -4.0) and is_zero_approx(tuile.position.y), "à la souris, la tuile se soulève de 4 px puis se repose : %.1f" % y_souris)
	var y_doigt: float = await _survoler(bureau, tuile, false)
	_verifier(is_zero_approx(y_doigt), "au doigt, rien ne se soulève")

	# 5. Le réglage : doux, puis coupé — sur-le-champ, fenêtres revenues.
	var bouton_doux: Button = r.find_child("relief_doux", true, false)
	_verifier(bouton_doux != null and r.find_child("relief_complet", true, false).get_theme_stylebox("normal").bg_color == Style.ACCENT,
		"les réglages montrent le relief, « complet » choisi")
	bouton_doux.pressed.emit()
	await process_frame
	await process_frame
	_verifier(Style.relief == "doux" and PinConfig.lire_option("v2", "relief", "") == "doux" and bureau.couche.ids().size() == 2,
		"« doux » appliqué, enregistré, les deux fenêtres revenues")
	tuile = bureau.icone("pictos").tuile
	var y_doux: float = await _survoler(bureau, tuile, true)
	_verifier(is_equal_approx(y_doux, -2.0), "en doux, la tuile se soulève de 2 px : %.1f" % y_doux)
	r = bureau.couche.fenetre("reglage_theme").corps.get_child(0)
	(r.find_child("relief_coupe", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	var f_reg: Control = bureau.couche.fenetre("reglage_theme")
	var coupe: Dictionary = signes.call(f_reg)
	_verifier(Style.relief == "coupe" and coupe["ombre"] == 0 and coupe["longue"] == 0 and not coupe["halo"],
		"coupé : ni ombre, ni halo")
	_verifier(coupe["voile"] and coupe["bord"].is_equal_approx(Style.SURFACE.lerp(Style.ACCENT, 0.7)),
		"coupé : la fenêtre active se reconnaît encore (bordure et voile)")
	tuile = bureau.icone("pictos").tuile
	var y_coupe: float = await _survoler(bureau, tuile, true)
	_verifier(is_zero_approx(y_coupe), "coupé : rien ne se soulève")
	var e: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	e.ouvrir_sur("habits")
	await process_frame
	var carte: PanelContainer = e._grille.get_child(0)
	_verifier((carte.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size == 0, "coupé : les vignettes sont à plat")
	r = bureau.couche.fenetre("reglage_theme").corps.get_child(0)
	(r.find_child("relief_complet", true, false) as Button).pressed.emit()
	await process_frame
	e = bureau.couche.fenetre("pictos").corps.get_child(0)
	carte = e._grille.get_child(0)
	_verifier((carte.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size > 0, "complet : les vignettes se posent sur la page (ombre courte)")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
