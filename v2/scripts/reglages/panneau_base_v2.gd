## CoccOs V2 — la base commune des fenêtres de réglage (le panneau de configuration, 07/12).
##
## Chaque réglage (Thème, Souris, Clavier, Bureau…) est une petite fenêtre du bureau, dans le style de
## la fenêtre du thème : des sections (un titre, une aide d'une ligne), des choix en boutons segmentés
## (le choix en place porte l'accent), des oui/non, appliqués SUR-LE-CHAMP et enregistrés aux MÊMES
## clés que la V1 (PinConfig) : la V1 et la V2 partagent leurs réglages.
##
## Une fenêtre de réglage étend ce script :
##   extends "res://v2/scripts/reglages/panneau_base_v2.gd"
##   const TEXTES := {"souris_titre": {"fr": "…", "en": "…", "es": "…"}, …}
##   func construire() -> void:
##       section(t("souris_titre"), t("souris_aide"))
##       choix("taille", [[1, t("petite")], [2, t("grande")]], valeur_actuelle, func(v): …)
##
## Rien n'est jamais écrit en couleur ici : tout vient des rôles du thème (style_v2.gd).
extends VBoxContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Lang := preload("res://scripts/lang.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

## Le bureau doit se reconstruire (un réglage qui change la barre, les icônes…).
signal bureau_change

## Là où les sections s'empilent (dans une zone qui défile si la fenêtre est petite).
var contenu: VBoxContainer
var _defile: ScrollContainer


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile = ScrollContainer.new()
	_defile.name = "defile"
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_defile)
	contenu = VBoxContainer.new()
	contenu.name = "contenu"
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 18)
	_defile.add_child(contenu)
	dessiner()


## Redessine tout (après un choix qui change ce qui est montré).
func dessiner() -> void:
	if contenu == null:
		return
	for enfant in contenu.get_children():
		contenu.remove_child(enfant)
		enfant.queue_free()
	construire()


## À écrire par chaque fenêtre : ses sections, de haut en bas.
func construire() -> void:
	pass


# --- Les textes ---------------------------------------------------------------------------------

## Le texte d'une clé : d'abord les TEXTES de la fenêtre (fr/en/es), puis ceux de la V2, puis la V1.
func t(cle: String) -> String:
	var propres: Dictionary = get_script().get_script_constant_map().get("TEXTES", {})
	if propres.has(cle):
		var e: Dictionary = propres[cle]
		return String(e.get(Langues.langue, e.get("fr", cle)))
	if Langues.TEXTES.has(cle):
		return Langues.t(cle)
	return Lang.t(cle)


# --- Les briques ----------------------------------------------------------------------------------

## Un titre de section (26, gras) et, si donnée, son aide d'une ligne (18, encre secondaire).
func section(titre: String, aide_: String = "") -> void:
	var l := Style.libelle(titre, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenu.add_child(l)
	if aide_ != "":
		aide(aide_)


## Une ligne d'aide (ou une note) sous un titre.
func aide(texte: String) -> Label:
	var a := Style.libelle(texte, 18, Style.ENCRE_2, false)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenu.add_child(a)
	return a


## Un choix en boutons segmentés : `options` = [[valeur, libellé], …]. Le choix en place porte
## l'accent ; un appui appelle `rappel(valeur)` puis déplace l'accent. Les boutons s'appellent
## « <nom>_<valeur> » (pour les preuves).
func choix(nom: String, options: Array, actuel: Variant, rappel: Callable, parent: Control = null) -> HFlowContainer:
	var rang := HFlowContainer.new()
	rang.name = nom
	rang.add_theme_constant_override("h_separation", 12)
	rang.add_theme_constant_override("v_separation", 12)
	var boutons := []
	for o in options:
		var valeur: Variant = o[0]
		var b := Style.bouton(String(o[1]), 22, valeur == actuel)
		b.name = "%s_%s" % [nom, str(valeur)]
		b.custom_minimum_size = Vector2(150, 60)
		b.add_to_group(&"au_doigt")
		b.set_meta("valeur", valeur)
		boutons.append(b)
		rang.add_child(b)
	for b in boutons:
		b.pressed.connect(func() -> void:
			for autre in boutons:
				Style.habiller(autre, autre == b)
			rappel.call(b.get_meta("valeur")))
	(parent if parent else contenu).add_child(rang)
	return rang


## Un oui / non, avec son libellé à gauche. Boutons « <nom>_true » et « <nom>_false ».
func interrupteur(nom: String, libelle_: String, valeur: bool, rappel: Callable) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	var l := Style.libelle(libelle_, 20, Style.ENCRE, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(l)
	contenu.add_child(ligne)
	var rang := choix(nom, [[true, t("oui")], [false, t("non")]], valeur, rappel, ligne)
	for b in rang.get_children():
		b.custom_minimum_size = Vector2(96, 56)
	rang.custom_minimum_size.x = 96 * 2 + 12  # Oui et Non côte à côte, jamais l'un sous l'autre
	return ligne


## Un bouton d'action (« Ajouter », « Enregistrer »…). `plein` : l'action principale (l'accent).
func bouton(nom: String, texte: String, rappel: Callable, plein := false, parent: Control = null) -> Button:
	var b := Style.bouton(texte, 22, plein)
	b.name = nom
	b.custom_minimum_size = Vector2(0, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_to_group(&"au_doigt")
	b.pressed.connect(rappel)
	(parent if parent else contenu).add_child(b)
	return b


## Une rangée pour poser des briques côte à côte (champ + bouton…).
func rangee(parent: Control = null) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	(parent if parent else contenu).add_child(r)
	return r


## Un champ de saisie dans les couleurs du thème.
func champ(nom: String, indice: String = "", parent: Control = null) -> LineEdit:
	var e := LineEdit.new()
	e.name = nom
	e.placeholder_text = indice
	e.custom_minimum_size = Vector2(260, 56)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 22)
	e.add_theme_color_override("font_color", Style.ENCRE)
	e.add_theme_color_override("font_placeholder_color", Style.ENCRE_3)
	e.add_theme_color_override("caret_color", Style.ENCRE)
	e.add_theme_stylebox_override("normal", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 12))
	e.add_theme_stylebox_override("focus", Style.boite(Style.BOUTON, Style.ACCENT, 3, Style.RAYON_PETIT, 12))
	(parent if parent else contenu).add_child(e)
	return e


## Un curseur (vitesse, volume…), valeur affichée à droite.
func curseur(nom: String, mini: float, maxi: float, pas: float, valeur: float, rappel: Callable) -> HSlider:
	var r := rangee()
	var c := HSlider.new()
	c.name = nom
	c.min_value = mini
	c.max_value = maxi
	c.step = pas
	c.value = valeur
	c.custom_minimum_size = Vector2(320, 48)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var v := Style.libelle(str(valeur), 22, Style.ENCRE)
	v.custom_minimum_size.x = 72
	c.value_changed.connect(func(x: float) -> void:
		v.text = str(x) if pas < 1.0 else str(int(x))
		rappel.call(x))
	r.add_child(c)
	r.add_child(v)
	return c


## Une ligne de message (réussite en encre, souci en ALERTE) ; vide au départ.
func message(nom := "message") -> Label:
	var m := Style.libelle("", 20, Style.ENCRE_2, false)
	m.name = nom
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenu.add_child(m)
	return m


func dire(m: Label, texte: String, souci := false) -> void:
	m.text = texte
	m.add_theme_color_override("font_color", Style.ALERTE if souci else Style.ENCRE_2)


## Un trait discret entre deux groupes de sections.
func separateur() -> void:
	var s := Panel.new()
	s.custom_minimum_size = Vector2(0, 2)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_theme_stylebox_override("panel", Style.boite(Style.TRAIT, Color.TRANSPARENT, 0, 1, 0))
	contenu.add_child(s)


# --- Le bureau se reconstruit (changement de thème) : la fenêtre revient telle quelle ----------

func ce_que_je_montre() -> Dictionary:
	return {"defile": _defile.scroll_vertical if _defile else 0}


func recevoir_cible(cible: Variant) -> void:
	if cible is Dictionary and _defile:
		var y: int = cible.get("defile", 0)
		(func() -> void: _defile.scroll_vertical = y).call_deferred()
