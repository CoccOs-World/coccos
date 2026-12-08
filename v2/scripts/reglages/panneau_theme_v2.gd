## CoccOs V2 — la fenêtre de réglage « Thème » (panneau de configuration) : le THÈME, choisi sur une
## tuile qui montre ses couleurs, et le RELIEF (complet, doux, coupé). Chaque choix s'applique
## sur-le-champ : la fenêtre le signale au bureau, qui enregistre et se reconstruit (cette fenêtre
## rouverte telle quelle). C'est le modèle des autres fenêtres de réglage.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

signal theme_choisi(nom: String)
signal relief_choisi(nom: String)


func construire() -> void:
	section(t("theme"), t("theme_aide"))
	var rang := HFlowContainer.new()
	rang.add_theme_constant_override("h_separation", 18)
	rang.add_theme_constant_override("v_separation", 18)
	contenu.add_child(rang)
	for nom in Style.THEMES:
		rang.add_child(_tuile_theme(nom))
	# Le relief et les mouvements : une stimulation, dosée par l'adulte (principe 4 du CDC).
	section(t("relief"), t("relief_aide"))
	var options := Style.RELIEFS.map(func(nom: String) -> Array: return [nom, t("relief_" + nom)])
	choix("relief", options, Style.relief, func(nom: Variant) -> void: relief_choisi.emit(nom))


## Une tuile : un petit bureau dans les couleurs du thème (fond, fenêtre, barre, carte, accent).
## Le thème en place porte l'accent ; le toucher en applique un autre.
func _tuile_theme(nom: String) -> Button:
	var v := func(role: String) -> Color: return Style.valeur(nom, role)
	var b := Button.new()
	b.name = "theme_" + nom
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_to_group(&"au_doigt")
	b.custom_minimum_size = Vector2(230, 190)
	var choisi := nom == Style.theme
	var cadre := Style.boite(Style.BOUTON, Style.ACCENT if choisi else Style.TRAIT, 4 if choisi else 2, Style.RAYON, 12)
	b.add_theme_stylebox_override("normal", cadre)
	b.add_theme_stylebox_override("hover", Style.boite(Style.SURFACE_2, Style.ACCENT, 4 if choisi else 2, Style.RAYON, 12))
	b.add_theme_stylebox_override("pressed", Style.boite(Style.SURFACE_2, Style.ACCENT, 4, Style.RAYON, 12))
	b.add_theme_stylebox_override("focus", Style.boite(Color.TRANSPARENT, Style.FOCUS, 4, Style.RAYON, 12))
	b.pressed.connect(func() -> void: theme_choisi.emit(nom))
	var pile := VBoxContainer.new()
	pile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pile.offset_left = 14
	pile.offset_right = -14
	pile.offset_top = 14
	pile.offset_bottom = -10
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.add_theme_constant_override("separation", 8)
	b.add_child(pile)
	# L'aperçu : le fond d'écran, une fenêtre avec sa barre, une vignette, un bouton d'accent.
	var fond := Panel.new()
	fond.custom_minimum_size.y = 118
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond_ecran: Color = Color(Style.FONDS[Style.FOND_DU_THEME[nom]]["fond"])
	fond.add_theme_stylebox_override("panel", Style.boite(fond_ecran, v.call("TRAIT"), 1, 12, 0))
	pile.add_child(fond)
	var fenetre := Panel.new()
	fenetre.position = Vector2(22, 14)
	fenetre.size = Vector2(158, 92)
	fenetre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.add_theme_stylebox_override("panel", Style.boite(v.call("SURFACE"), v.call("ACCENT"), 2, 10, 0))
	fond.add_child(fenetre)
	var barre := Panel.new()
	barre.position = Vector2(2, 2)
	barre.size = Vector2(154, 20)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := Style.boite(v.call("BARRE_VIVE"), Color.TRANSPARENT, 0, 8, 0)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	barre.add_theme_stylebox_override("panel", sb)
	fenetre.add_child(barre)
	var croix := Panel.new()
	croix.position = Vector2(136, 4)
	croix.size = Vector2(14, 14)
	croix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	croix.add_theme_stylebox_override("panel", Style.boite(v.call("FERMER"), Color.TRANSPARENT, 0, 7, 0))
	fenetre.add_child(croix)
	for i in 2:
		var carte := Panel.new()
		carte.position = Vector2(12 + i * 42, 32)
		carte.size = Vector2(34, 44)
		carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carte.add_theme_stylebox_override("panel", Style.boite(v.call("CARTE"), v.call("DOSSIER") if i == 0 else v.call("TRAIT"), 3, 8, 0))
		fenetre.add_child(carte)
	var bouton := Panel.new()
	bouton.position = Vector2(104, 50)
	bouton.size = Vector2(44, 24)
	bouton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bouton.add_theme_stylebox_override("panel", Style.boite(v.call("ACCENT"), Color.TRANSPARENT, 0, 12, 0))
	fenetre.add_child(bouton)
	var nom_theme := Style.libelle(Langues.t("theme_" + nom), 22, Style.ENCRE)
	nom_theme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pile.add_child(nom_theme)
	return b


