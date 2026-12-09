## CoccOs V2 — la fiche d'une vignette, ouverte en grand dans l'explorateur (marche 2).
## Reprise de l'aperçu du premier jet, validé par Freddy le 06/12 : la grande vignette, le mot
## dit par la voix, le mot dans les deux autres langues, ses dossiers (on y va d'un appui),
## et précédente / suivante pour feuilleter le dossier sans revenir à la grille.
##
## Elle se pose par-dessus la grille, dans la fenêtre ; un appui sur le voile ou la croix la
## ferme. Sous une largeur étroite, l'image passe au-dessus du texte.
extends Control

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Carte := preload("res://v2/scripts/carte_v2.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Drapeau := preload("res://v2/scripts/drapeau_v2.gd")

signal fermee
signal aller_dossier(tag: String)
signal autre_fiche(id: String)

var id := ""
## (09/12/2026) Vrai quand la fiche est un DOCUMENT, dans sa propre fenêtre du bureau (Freddy :
## « que les fiches aient leur objet autonome ») : ni voile ni croix, la fenêtre a les siens.
var document := false
var _source
var _liste: Array = []
var _dire := true


## source : source_pictos ; liste : les fiches qu'on feuillette (le dossier, ou les résultats).
func preparer(source, id_fiche: String, liste: Array, dire_le_mot := true) -> void:
	_source = source
	id = id_fiche
	_liste = liste
	_dire = dire_le_mot


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not document:
		var voile := ColorRect.new()
		voile.color = Color(Style.OMBRE, 0.45)
		voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		voile.gui_input.connect(func(e: InputEvent) -> void:
			if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
				fermer())
		add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panneau := PanelContainer.new()
	if document:
		panneau.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE, Color.TRANSPARENT, 0, 0, 12))
	else:
		panneau.add_theme_stylebox_override("panel", Style.ombre(Style.boite(Style.SURFACE, Style.TRAIT, 3, 30, 24), "flottant", 1))
	centre.add_child(panneau)
	var etroite := size.x < 760
	var rang := BoxContainer.new()
	rang.vertical = etroite
	rang.add_theme_constant_override("separation", 24)
	panneau.add_child(rang)

	var cote := 220 if etroite else 280
	var grande: Carte = Carte.new()
	grande.preparer(Bibliotheque.texture(id), Langues.mot(id), Bibliotheque.couleur(id), cote, 32, 9)
	grande.touchee.connect(func() -> void: Langues.dire(self, Langues.mot(id)))
	grande.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rang.add_child(grande)

	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 14)
	droite.custom_minimum_size.x = 340
	rang.add_child(droite)
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 10)
	droite.add_child(tete)
	var ecouter := Style.bouton("▶  " + Langues.t("ecouter"), 24, true)
	ecouter.custom_minimum_size.y = 60
	ecouter.pressed.connect(func() -> void: Langues.dire(self, Langues.mot(id)))
	tete.add_child(ecouter)
	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(espace)
	if not document:
		var croix := Style.bouton("✕", 26)
		croix.custom_minimum_size = Vector2(60, 60)
		croix.tooltip_text = Langues.t("fenetre_fermer")
		croix.pressed.connect(fermer)
		tete.add_child(croix)

	droite.add_child(_titre(Langues.t("autres_langues")))
	var langues := HFlowContainer.new()
	langues.add_theme_constant_override("h_separation", 8)
	langues.add_theme_constant_override("v_separation", 8)
	droite.add_child(langues)
	# Le drapeau et le mot ; toucher la bulle dit le mot DANS SA langue (Freddy, 07/12).
	for code in Langues.LANGUES:
		if code != Langues.langue:
			var mot := Langues.mot(id, code)
			var bulle := _bulle(mot, Style.TRAIT)
			bulle.name = "langue_" + code
			bulle.icon = Drapeau.texture(code, 24)
			bulle.add_theme_constant_override("h_separation", 10)
			bulle.tooltip_text = "▶  " + Drapeau.NOMS.get(code, code)
			bulle.set_meta("langue", code)
			bulle.pressed.connect(func() -> void: Langues.dire(self, mot, "mots", code))
			langues.add_child(bulle)

	# (09/12/2026, Freddy) Une seule rangée « Mots-clés » : d'abord ses catégories (ses dossiers), à la
	# bordure de couleur des dossiers — un appui y va ; puis ses mots-clés simples, à bordure grise,
	# dans la langue en cours — un appui les dit.
	var dossiers: Array = _source.dossiers_de_la_fiche(id)
	var motscles: Array = _source.motscles_de_la_fiche(id) if _source.has_method("motscles_de_la_fiche") else []
	if not dossiers.is_empty() or not motscles.is_empty():
		droite.add_child(_titre(Langues.t("ses_motscles")))
		var rang_m := HFlowContainer.new()
		rang_m.name = "motscles"
		rang_m.add_theme_constant_override("h_separation", 8)
		rang_m.add_theme_constant_override("v_separation", 8)
		droite.add_child(rang_m)
		for tag in dossiers:
			var b := _bulle(_source.nom(tag), Style.DOSSIER)
			b.name = "dossier_" + String(tag)
			b.pressed.connect(func() -> void: aller_dossier.emit(tag))
			rang_m.add_child(b)
		for tag in motscles:
			var mot := Langues.motcle(tag)
			var b := _bulle(mot, Style.TRAIT)
			b.name = "motcle_" + String(tag)
			b.tooltip_text = "▶  " + mot
			b.pressed.connect(func() -> void: Langues.dire(self, mot))
			rang_m.add_child(b)

	var position_ici := _liste.find(id)
	if _liste.size() > 1 and position_ici >= 0:
		var pied := HBoxContainer.new()
		pied.add_theme_constant_override("separation", 10)
		pied.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pied.alignment = BoxContainer.ALIGNMENT_END
		droite.add_child(pied)
		var prec := Style.bouton("◀  " + Langues.t("precedente"), 22)
		prec.custom_minimum_size.y = 56
		prec.size_flags_vertical = Control.SIZE_SHRINK_END
		prec.disabled = position_ici == 0
		prec.pressed.connect(func() -> void: autre_fiche.emit(_liste[position_ici - 1]))
		pied.add_child(prec)
		var suiv := Style.bouton(Langues.t("suivante") + "  ▶", 22)
		suiv.custom_minimum_size.y = 56
		suiv.size_flags_vertical = Control.SIZE_SHRINK_END
		suiv.disabled = position_ici == _liste.size() - 1
		suiv.pressed.connect(func() -> void: autre_fiche.emit(_liste[position_ici + 1]))
		pied.add_child(suiv)
	if _dire:
		Langues.dire(self, Langues.mot(id))


func fermer() -> void:
	fermee.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not document and event.is_action_pressed("ui_cancel"):
		fermer()
		get_viewport().set_input_as_handled()


func _titre(texte: String) -> Label:
	var l := Style.libelle(texte, 17, Style.ENCRE_2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _bulle(texte: String, couleur: Color) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", Style.boite(Style.BOUTON, couleur, 3, 40, 10))
	b.add_theme_stylebox_override("hover", Style.boite(Style.BOUTON.darkened(0.03), couleur, 3, 40, 10))
	b.add_theme_stylebox_override("pressed", Style.boite(couleur.lightened(0.6), couleur, 3, 40, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for etat in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(etat, Style.ENCRE)
	return b
