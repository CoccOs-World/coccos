## Preuve de la marche 3 (v2/PLAN_V2.md) : le thème par rôles.
##
## - Aucune couleur écrite dans v2/ hors de style_v2.gd, sauf les données marquées « # donnée ».
## - Chaque thème donne une valeur à chaque rôle ; les paires qui se lisent ont le contraste voulu.
## - Les réglages de l'adulte : fermés sans le code ; un mauvais code le dit ; le bon les ouvre.
## - Choisir « sombre » : enregistré, appliqué sur-le-champ ; le bureau se reconstruit et chaque fenêtre
##   revient à sa place, dans son état (dossier, fiche, historique), la fenêtre active devant.
## - L'encre des libellés d'icônes suit le fond d'écran.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_theme.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _fichiers(dossier: String) -> Array:
	var liste := []
	for f in DirAccess.get_files_at(dossier):
		if f.ends_with(".gd"):
			liste.append(dossier.path_join(f))
	for d in DirAccess.get_directories_at(dossier):
		liste.append_array(_fichiers(dossier.path_join(d)))
	return liste


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	Langues.langue = "fr"
	Style.appliquer(Style.theme_enregistre())

	# 1. Aucune couleur écrite hors du thème.
	var motif := RegEx.create_from_string("Color\\((?!Style\\.)|Color\\.(?!TRANSPARENT)[A-Z]")
	var fautes := []
	for chemin in _fichiers("res://v2/scripts"):
		if chemin.ends_with("style_v2.gd"):
			continue
		var lignes := FileAccess.get_file_as_string(chemin).split("\n")
		for i in lignes.size():
			var ligne: String = lignes[i]
			if ligne.strip_edges().begins_with("#") or ligne.contains("# donnée"):
				continue
			if motif.search(ligne):
				fautes.append("%s:%d" % [chemin.get_file(), i + 1])
	_verifier(fautes.is_empty(), "aucune couleur écrite dans v2/ hors du thème (données marquées à part) %s" % [fautes])

	# 2. Les tables : chaque rôle a sa valeur, et les lectures tiennent.
	for nom in Style.THEMES:
		var v: Dictionary = Style.valeurs(nom)
		var manquants := Style.ROLES.keys().filter(func(r: String) -> bool: return not v.has(r))
		var en_trop := v.keys().filter(func(r: String) -> bool: return not Style.ROLES.has(r))
		_verifier(manquants.is_empty() and en_trop.is_empty(), "« %s » : les %d rôles, ni plus ni moins %s %s" % [nom, Style.ROLES.size(), manquants, en_trop])
		var c := func(a: String, b: String) -> float: return Style.contraste(Style.valeur(nom, a), Style.valeur(nom, b))
		var lectures := [["ENCRE", "SURFACE", 7.0], ["ENCRE", "BOUTON", 7.0], ["ENCRE_BARRE", "BARRE_VIVE", 4.5], ["ENCRE_TACHES", "BARRE_TACHES", 7.0],
			["ENCRE_2", "SURFACE", 4.5], ["ENCRE_3", "SURFACE", 3.0], ["SUR_ACCENT", "ACCENT", 4.5],
			["ENCRE_CARTE", "CARTE", 7.0], ["SUR_FERMER", "FERMER", 3.0], ["ACCENT", "SURFACE", 4.5]]
		var faibles := []
		for l in lectures:
			var r: float = c.call(l[0], l[1])
			if r < l[2]:
				faibles.append("%s/%s=%.1f<%.1f" % [l[0], l[1], r, l[2]])
		_verifier(faibles.is_empty(), "« %s » : texte, accent, vignette et croix se lisent %s" % [nom, faibles])
		var fond: Dictionary = Style.FONDS[Style.FOND_DU_THEME[nom]]
		# Sur une image (la prairie), c'est le contour sombre qui porte la lecture, comme en V1.
		var sous: Color = Color(fond["ombre"]) if fond.has("image") else Color(fond["fond"])
		_verifier(Style.contraste(Color(fond["encre"]), sous) >= 7.0, "« %s » : les libellés d'icônes se lisent sur leur fond%s" % [nom, " (contour)" if fond.has("image") else ""])
	_verifier(Style.valeur("sombre", "CARTE").get_luminance() > 0.8, "au sombre, les vignettes gardent leur papier")

	# 3. Le bureau, au thème par défaut ; une fenêtre au travail.
	_verifier(Style.theme == "clair", "par défaut : le thème clair")
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	var pictos: Control = bureau.ouvrir("pictos")
	await process_frame
	var e: Control = pictos.corps.get_child(0)
	e.ouvrir_sur("essentiels")
	e.ouvrir_sur("habits")
	# (09/12/2026) Une fiche est un document dans sa propre fenêtre : on la ferme ici, la preuve suit
	# Pictos ; le retour des fenêtres de fiche est prouvé plus bas.
	e.ouvrir_fiche("bonnet")
	await process_frame
	await process_frame
	_verifier(bureau.couche.fenetre("fiche:bonnet") != null, "la fiche « bonnet » s'ouvre dans sa fenêtre")
	bureau.couche.fermer("fiche:bonnet")
	await process_frame
	var rect_pictos := Rect2(pictos.position, pictos.size)
	var avant_pictos: Array = e.navigation._precedents.duplicate()

	# 4. Les réglages : le code d'abord. (07/12 : l'engrenage a quitté la barre pour une icône du bureau.)
	var icone_reglages: Control = bureau.icone("reglages")
	var ecran: Rect2 = bureau.get_global_rect()
	_verifier(icone_reglages != null and bureau.barre.find_child("reglages", true, false) == null
		and ecran.encloses(icone_reglages.get_global_rect()),
		"les réglages sont une icône du bureau (plus d'engrenage dans la barre) : %s" % [icone_reglages.get_global_rect() if icone_reglages else null])
	icone_reglages.lancee.emit("reglages")
	await process_frame
	var fen_reglages: Control = bureau.couche.fenetre("reglages")
	var r: Control = fen_reglages.corps.get_child(0)
	_verifier(not r.ouvert and r.find_child("panneau_theme", true, false) == null, "fermés : on ne voit que le pavé du code")
	var code: String = PinConfig.lire_pin()
	var faux := "0000" if code != "0000" else "1111"
	for chiffre in faux:
		r.find_child("touche_" + chiffre, true, false).pressed.emit()
	await process_frame
	_verifier(not r.ouvert and r._message.text == Langues.t("code_faux"), "un mauvais code le dit et n'ouvre rien")
	for chiffre in code:
		r.find_child("touche_" + chiffre, true, false).pressed.emit()
	await process_frame
	_verifier(r.ouvert and r.find_child("panneau_theme", true, false) != null, "le bon code ouvre le panneau de configuration (ses icônes)")
	var rect_reglages := Rect2(fen_reglages.position, fen_reglages.size)
	(r.find_child("panneau_theme", true, false) as Button).pressed.emit()
	await process_frame
	var fen_theme: Control = bureau.couche.fenetre("reglage_theme")
	_verifier(fen_theme != null and bureau.couche.active() == fen_theme, "l'icône « Thème » ouvre sa propre fenêtre, devant")
	var w: Control = fen_theme.corps.get_child(0)
	await process_frame
	_verifier(w.find_child("theme_sombre", true, false) != null, "la fenêtre Thème montre les thèmes")
	var rect_theme := Rect2(fen_theme.position, fen_theme.size)

	# 5. Sombre, sur-le-champ.
	(w.find_child("theme_sombre", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	_verifier(Style.theme == "sombre" and PinConfig.lire_option("v2", "theme", "") == "sombre", "« sombre » est appliqué et enregistré")
	var fond: ColorRect = bureau.find_child("fond", false, false)
	_verifier(fond != null and fond.color == Style.FOND_ECRAN and Style.FOND_ECRAN == Color(Style.FONDS["soiree"]["fond"]),
		"le fond d'écran a suivi le thème")
	_verifier(bureau.couche.ids().size() == 3, "les trois fenêtres sont revenues : %s" % [bureau.couche.ids()])
	var pictos2: Control = bureau.couche.fenetre("pictos")
	var e2: Control = pictos2.corps.get_child(0)
	_verifier(Rect2(pictos2.position, pictos2.size) == rect_pictos, "Pictos à sa place et à sa taille")
	_verifier(e2 != e and e2.navigation.ici == "habits", "Pictos rouvert sur « Les habits »")
	_verifier(e2.navigation._precedents == avant_pictos and not e2._retour.disabled, "← retrouve son historique")
	var fen2: Control = bureau.couche.fenetre("reglages")
	_verifier(Rect2(fen2.position, fen2.size) == rect_reglages and fen2.corps.get_child(0).ouvert,
		"le panneau revient ouvert, à sa place")
	var theme2: Control = bureau.couche.fenetre("reglage_theme")
	_verifier(theme2 != null and Rect2(theme2.position, theme2.size) == rect_theme and bureau.couche.active() == theme2,
		"la fenêtre Thème revient à sa place, et reste devant")
	var cadre: StyleBoxFlat = pictos2._cadre.get_theme_stylebox("panel")
	_verifier(cadre.bg_color == Style.SURFACE and Style.SURFACE == Style.valeur("sombre", "SURFACE"), "les fenêtres sont dans les couleurs du sombre")
	var libelle: Label = bureau.icone("pictos").libelle
	_verifier(libelle.get_theme_color("font_color") == Style.ENCRE_ICONE and Style.ENCRE_ICONE.get_luminance() > 0.7,
		"le libellé de l'icône passe en clair sur le fond sombre")
	await process_frame
	var tuile: Button = theme2.corps.get_child(0).find_child("theme_sombre", true, false)
	_verifier((tuile.get_theme_stylebox("normal") as StyleBoxFlat).border_color == Style.ACCENT, "la tuile « sombre » porte l'accent")

	# 6. Retour au clair.
	(theme2.corps.get_child(0).find_child("theme_clair", true, false) as Button).pressed.emit()
	await process_frame
	_verifier(Style.theme == "clair" and bureau.couche.ids().size() == 3 and Style.SURFACE == Style.valeur("clair", "SURFACE"),
		"retour au clair, fenêtres toujours là")

	# 7. Fermer le panneau : ses fenêtres partent avec lui ; Pictos reprend la main.
	bureau.couche.fermer("reglages")
	await process_frame
	_verifier(bureau.couche.ids() == ["pictos"], "fermer le panneau ferme aussi la fenêtre Thème : %s" % [bureau.couche.ids()])
	_verifier(bureau.couche.active() == bureau.couche.fenetre("pictos") and bureau.couche.fenetre("pictos").active,
		"Pictos redevient la fenêtre active")

	# 8. Une fenêtre de fiche revient elle aussi d'un changement de thème, sur sa fiche.
	bureau.ouvrir_fiche("bonnet", ["bonnet", "pull"])
	await process_frame
	await process_frame
	var doc: Control = bureau.couche.fenetre("fiche:bonnet").corps.get_child(0)
	doc.montrer("pull")
	await process_frame
	bureau.changer_theme("sombre")
	for i in 3:
		await process_frame
	var f3: Control = bureau.couche.fenetre("fiche:bonnet")
	var doc3: Control = f3.corps.get_child(0) if f3 else null
	_verifier(doc3 != null and doc3 != doc and doc3.id == "pull" and doc3.fiche != null and doc3.fiche.id == "pull" and f3.titre == "pull",
		"la fenêtre de fiche revient, sur la fiche feuilletée (« pull »), titrée")
	bureau.changer_theme("clair")
	await process_frame

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
