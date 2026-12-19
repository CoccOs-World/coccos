## CoccOs V2 — le premier jet du bureau-classeur (06/12/2026), gardé au chaud : il deviendra
## l'app de parole, le composeur de phrases (Freddy, 07/12). Le bureau V2 est v2/scripts/bureau_v2.gd ;
## l'explorateur des pictos, v2/scripts/explorateur/.
##
## D'après les décisions de Freddy du 06/12 et la maquette DOCS/maquettes/stitch_02_bureau.png :
##   en haut       la phrase : les vignettes touchées s'alignent, la voix la relit ;
##                 le bouton de langue FR | EN | ES, que l'enfant voit et touche lui-même ;
##   à gauche      le menu : Pictos, Jeux, Vidéos ;
##   au centre     la barre « Écris un mot… », puis le dossier ouvert (l'explorateur) ;
##                 dès la première lettre, un panneau : les images à gauche, les mots en bulles à droite ;
##   à droite      les mots essentiels, toujours à la même place ;
##   en bas        le dock : le dossier des pictos et les jeux préférés.
## Toucher une vignette : la voix dit le mot et il entre dans la phrase.
## Garder le doigt dessus (ou clic droit) : sa fiche — ses dossiers, ses mots associés.
##
## Lancer : godot --path . --scene res://v2/scenes/parole_v2.tscn
extends Control

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Carte := preload("res://v2/scripts/carte_v2.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Lang := preload("res://scripts/lang.gd")
const Voix := preload("res://scripts/voix.gd")
const Videotheque := preload("res://scripts/tele/videotheque.gd")

const ESSENTIELS := "essentiels"
## L'ordre des mots essentiels : celui des planches de l'école, qui ne bouge jamais.
const ORDRE_ESSENTIELS := ["je", "tu", "veux", "veux-pas", "oui", "non", "encore", "fini",
	"attendre", "aide", "assis", "pas-disponible"]
## Le dock : les jeux préférés (premier jet : choisis ici ; plus tard, par l'adulte).
const PREFERES := ["lettres", "puzzle", "ballons_mots", "chasse", "tele"]
## Les tailles tiennent dans 1280 × 720 (la fenêtre de CoccOs) : haut ≈ 96, dock ≈ 84,
## il reste ≈ 488 pour le milieu — la colonne des essentiels y tient en 3 × 4.
const CARTE_CENTRE := 132
const CARTE_PHRASE := 52
const CARTE_ESSENTIEL := 74
const CARTE_DOCK := 62

var _vue := "pictos"          # pictos | jeux | videos
var _dossier := ""            # le tag du dossier ouvert ("" = la bibliothèque)
var _phrase: Array = []       # les ids des vignettes de la phrase

var _boite_phrase: HBoxContainer
var _boutons_langue := {}
var _boutons_menu := {}
var _recherche: LineEdit
var _fil: HBoxContainer
var _centre: VBoxContainer
var _colonne: GridContainer
var _fiche: Control = null


func _ready() -> void:
	Voix.amorcer()
	var fond := ColorRect.new()
	fond.color = Style.SURFACE
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 14)
	add_child(marge)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 12)
	marge.add_child(pile)
	pile.add_child(_creer_haut())
	var milieu := HBoxContainer.new()
	milieu.add_theme_constant_override("separation", 12)
	milieu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(milieu)
	milieu.add_child(_creer_menu())
	milieu.add_child(_creer_centre())
	milieu.add_child(_creer_colonne())
	pile.add_child(_creer_dock())
	_rafraichir()


# --- En haut : la coccinelle, la phrase, parler, effacer, la langue -------------------------

func _creer_haut() -> Control:
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 12)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/curseurs/coccinelle.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(64, 64)
	haut.add_child(logo)

	var bande := PanelContainer.new()
	bande.add_theme_stylebox_override("panel", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON, 10))
	bande.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(bande)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 10)
	bande.add_child(rang)
	var defile := ScrollContainer.new()
	defile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defile.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rang.add_child(defile)
	_boite_phrase = HBoxContainer.new()
	_boite_phrase.add_theme_constant_override("separation", 8)
	defile.add_child(_boite_phrase)

	var effacer := Style.bouton("⌫", 30)
	effacer.custom_minimum_size = Vector2(64, 64)
	effacer.tooltip_text = "Effacer le dernier mot (garder : tout effacer)"
	effacer.pressed.connect(_effacer_dernier)
	effacer.gui_input.connect(_effacer_tout_si_garde.bind(effacer))
	rang.add_child(effacer)
	var parler := Style.bouton("🔊", 34, true)
	parler.custom_minimum_size = Vector2(84, 64)
	Style.habiller(parler, true, 40)
	parler.pressed.connect(_dire_la_phrase)
	rang.add_child(parler)

	var pastille := PanelContainer.new()
	pastille.add_theme_stylebox_override("panel", Style.boite(Style.BOUTON, Style.TRAIT, 2, 40, 6))
	pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	haut.add_child(pastille)
	var langues := HBoxContainer.new()
	langues.add_theme_constant_override("separation", 4)
	pastille.add_child(langues)
	for code in Langues.LANGUES:
		var b := Style.bouton(code.to_upper(), 22)
		b.custom_minimum_size = Vector2(64, 56)
		b.pressed.connect(_choisir_langue.bind(code))
		langues.add_child(b)
		_boutons_langue[code] = b
	return haut


# --- À gauche : le menu ----------------------------------------------------------------------

func _creer_menu() -> Control:
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	menu.custom_minimum_size.x = 150
	for entree in [["pictos", "res://assets/icones/classeur.png"], ["jeux", "res://assets/icones/puzzle.png"],
			["videos", "res://assets/icones/tele.png"]]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.icon = load(entree[1])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 72)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(_choisir_vue.bind(entree[0]))
		menu.add_child(b)
		_boutons_menu[entree[0]] = b
	return menu


# --- Au centre : la recherche, le fil, le contenu --------------------------------------------

func _creer_centre() -> Control:
	var panneau := PanelContainer.new()
	panneau.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panneau.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE_2, Style.TRAIT, 2, Style.RAYON, 14))
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 10)
	panneau.add_child(pile)
	_recherche = LineEdit.new()
	_recherche.custom_minimum_size.y = 58
	_recherche.add_theme_font_size_override("font_size", 26)
	_recherche.add_theme_color_override("font_color", Style.ENCRE)
	_recherche.add_theme_color_override("font_placeholder_color", Style.ENCRE_2)
	_recherche.add_theme_stylebox_override("normal", Style.boite(Style.BOUTON, Style.TRAIT, 2, 40, 16))
	_recherche.add_theme_stylebox_override("focus", Style.boite(Style.BOUTON, Style.ACCENT, 3, 40, 16))
	_recherche.right_icon = null
	_recherche.clear_button_enabled = true
	_recherche.text_changed.connect(func(_t: String) -> void: _remplir_centre())
	pile.add_child(_recherche)
	_fil = HBoxContainer.new()
	_fil.add_theme_constant_override("separation", 8)
	pile.add_child(_fil)
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pile.add_child(defile)
	_centre = VBoxContainer.new()
	_centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_centre.add_theme_constant_override("separation", 14)
	defile.add_child(_centre)
	return panneau


# --- À droite : les mots essentiels -----------------------------------------------------------

func _creer_colonne() -> Control:
	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE_2, Style.TRAIT, 2, Style.RAYON, 10))
	_colonne = GridContainer.new()
	_colonne.columns = 3
	_colonne.add_theme_constant_override("h_separation", 8)
	_colonne.add_theme_constant_override("v_separation", 8)
	panneau.add_child(_colonne)
	return panneau


# --- En bas : le dock -------------------------------------------------------------------------

func _creer_dock() -> Control:
	var centre := CenterContainer.new()
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", Style.boite(Style.BOUTON, Style.TRAIT, 2, 30, 10))
	centre.add_child(dock)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 14)
	dock.add_child(rang)
	var dossier := _carte(load("res://assets/icones/classeur.png"), "", Style.DOSSIER, CARTE_DOCK, 0, 4)
	dossier.tooltip_text = Langues.t("pictos")
	dossier.touchee.connect(func() -> void: _choisir_vue("pictos"); _ouvrir_dossier(""))
	rang.add_child(dossier)
	var separateur := VSeparator.new()
	separateur.add_theme_constant_override("separation", 6)
	rang.add_child(separateur)
	for id in PREFERES:
		var appli := Registre.appli(id)
		if appli.is_empty() or not Registre.est_active(id) or not Registre.existe_ici(appli):
			continue
		var c := _carte(_icone(appli), "", appli.get("couleur", Style.TRAIT), CARTE_DOCK, 0, 4)
		c.tooltip_text = Langues.nom_v1(appli["nom_cle"])
		c.touchee.connect(_lancer.bind(id))
		rang.add_child(c)
	return centre


# --- Remplir selon l'état ---------------------------------------------------------------------

func _rafraichir() -> void:
	for code in _boutons_langue:
		Style.habiller(_boutons_langue[code], code == Langues.langue, 40)
	for vue in _boutons_menu:
		var b: Button = _boutons_menu[vue]
		b.text = Langues.t(vue)
		Style.habiller(b, vue == _vue)
	_recherche.placeholder_text = Langues.t("ecris")
	_remplir_colonne()
	_remplir_phrase()
	_remplir_centre()


func _remplir_colonne() -> void:
	_vider(_colonne)
	var ids := ORDRE_ESSENTIELS.filter(func(id: String) -> bool: return not Bibliotheque.vignette(id).is_empty())
	for id in ids:
		var c := _carte_vignette(id, CARTE_ESSENTIEL, 14, 4)
		_colonne.add_child(c)


func _remplir_phrase() -> void:
	_vider(_boite_phrase)
	for i in _phrase.size():
		var id: String = _phrase[i]
		var c := _carte(Bibliotheque.texture(id), Langues.mot(id), Bibliotheque.couleur(id), CARTE_PHRASE, 15, 4)
		c.ne_pas_rogner()
		c.touchee.connect(func() -> void: Langues.dire(self, Langues.mot(id)))
		c.gardee.connect(_retirer_de_la_phrase.bind(i))
		_boite_phrase.add_child(c)


func _remplir_centre() -> void:
	_vider(_centre)
	_vider(_fil)
	var texte := _recherche.text.strip_edges()
	if texte != "":
		_remplir_recherche(texte)
		return
	match _vue:
		"jeux":
			_poser_fil([Langues.t("jeux")])
			_remplir_jeux()
		"videos":
			_poser_fil([Langues.t("videos")])
			_remplir_videos()
		_:
			_remplir_pictos()


func _remplir_pictos() -> void:
	if _dossier == "":
		_poser_fil([Langues.t("bibliotheque")])
		var grille := _grille(220)
		for c in Bibliotheque.categories():
			if c["tag"] == ESSENTIELS:
				continue
			grille.add_child(_carte_dossier(c["tag"]))
		var sans := Bibliotheque.vignettes().filter(func(v: Dictionary) -> bool:
			return not (v["tags"] as Array).any(func(t: String) -> bool: return _est_categorie(t)))
		_centre.add_child(grille)
		if not sans.is_empty():
			_centre.add_child(_planche(sans.map(func(v: Dictionary) -> String: return v["id"])))
		return
	_poser_fil([Langues.t("bibliotheque"), Langues.categorie(_dossier)])
	var ids := Bibliotheque.du_tag(_dossier).map(func(v: Dictionary) -> String: return v["id"])
	if ids.is_empty():
		_centre.add_child(Style.libelle(Langues.t("rien"), 22, Style.ENCRE_2, false))
	else:
		_centre.add_child(_planche(ids))


func _remplir_recherche(texte: String) -> void:
	_poser_fil([Langues.t("bibliotheque"), "« %s »" % texte])
	var trouvees := Langues.chercher(texte)
	var cats := Langues.categories_qui_repondent(texte)
	if trouvees.is_empty() and cats.is_empty():
		_centre.add_child(Style.libelle(Langues.t("aucun"), 22, Style.ENCRE_2, false))
		return
	var deux := HBoxContainer.new()
	deux.add_theme_constant_override("separation", 16)
	_centre.add_child(deux)
	var images := _planche(trouvees.slice(0, 12).map(func(v: Dictionary) -> String: return v["id"]))
	images.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	images.size_flags_stretch_ratio = 2.0
	deux.add_child(images)
	var bulles := HFlowContainer.new()
	bulles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bulles.add_theme_constant_override("h_separation", 8)
	bulles.add_theme_constant_override("v_separation", 8)
	deux.add_child(bulles)
	for tag in cats:
		var b := _bulle("📁 " + Langues.categorie(tag), Style.DOSSIER)
		b.pressed.connect(func() -> void: _recherche.clear(); _ouvrir_dossier(tag))
		bulles.add_child(b)
	for v in trouvees.slice(0, 16):
		var id: String = v["id"]
		var b := _bulle(Langues.mot(id), Bibliotheque.couleur(id))
		b.pressed.connect(_toucher_vignette.bind(id))
		bulles.add_child(b)


func _remplir_jeux() -> void:
	var grille := _grille(170)
	for appli in Registre.applis():
		var id: String = appli["id"]
		if not Registre.est_active(id) or not Registre.existe_ici(appli):
			continue
		var c := _carte(_icone(appli), Langues.nom_v1(appli["nom_cle"]), appli.get("couleur", Style.TRAIT), 140, 18, 6)
		c.touchee.connect(_lancer.bind(id))
		grille.add_child(c)
	_centre.add_child(grille)


func _remplir_videos() -> void:
	var videos := Videotheque.lister()
	if videos.is_empty():
		_centre.add_child(Style.libelle(Langues.t("pas_de_video"), 22, Style.ENCRE_2, false))
		return
	var grille := _grille(220)
	for v in videos:
		var image: Texture2D = v["vignette"] if v["vignette"] else load("res://assets/icones/tele.png")
		var c := _carte(image, v["nom"], Color("#7466D9"), 190, 18, 6)  # donnée : la couleur des vidéos
		c.touchee.connect(func() -> void:
			Videotheque.a_ouvrir = v["nom"]
			_lancer("tele"))
		grille.add_child(c)
	_centre.add_child(grille)


# --- Les gestes -------------------------------------------------------------------------------

func _toucher_vignette(id: String) -> void:
	_phrase.append(id)
	_remplir_phrase()
	Langues.dire(self, Langues.mot(id))


func _retirer_de_la_phrase(index: int) -> void:
	if index < _phrase.size():
		_phrase.remove_at(index)
		_remplir_phrase()


func _effacer_dernier() -> void:
	if not _phrase.is_empty():
		_phrase.pop_back()
		_remplir_phrase()


func _effacer_tout_si_garde(event: InputEvent, bouton: Button) -> void:
	var clic := event as InputEventMouseButton
	if clic and clic.button_index == MOUSE_BUTTON_RIGHT and clic.pressed:
		_phrase.clear()
		_remplir_phrase()
		bouton.accept_event()


func _dire_la_phrase() -> void:
	if _phrase.is_empty():
		return
	var mots := _phrase.map(func(id: String) -> String: return Langues.mot(id))
	Langues.dire(self, " ".join(mots), "phrases")


func _choisir_langue(code: String) -> void:
	if code == Langues.langue:
		return
	Langues.langue = code
	_rafraichir()
	if not _phrase.is_empty():
		_dire_la_phrase()
	if _fiche:
		var id: String = _fiche.get_meta("id")
		_fermer_fiche()
		_ouvrir_fiche(id)


func _choisir_vue(vue: String) -> void:
	_vue = vue
	_recherche.clear()
	if vue == "pictos":
		_dossier = ""
	_rafraichir()


func _ouvrir_dossier(tag: String) -> void:
	_vue = "pictos"
	_dossier = tag
	_rafraichir()
	if tag != "":
		Langues.dire(self, Langues.categorie(tag))


func _lancer(id: String) -> void:
	var appli := Registre.appli(id)
	if appli.has("scene") and ResourceLoader.exists(appli["scene"]):
		get_tree().change_scene_to_file(appli["scene"])


# --- La fiche d'une vignette ------------------------------------------------------------------

func _ouvrir_fiche(id: String) -> void:
	_fermer_fiche()
	var voile := ColorRect.new()
	voile.color = Color(Style.OMBRE, 0.45)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_STOP
	voile.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_fermer_fiche())
	voile.set_meta("id", id)
	add_child(voile)
	_fiche = voile
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voile.add_child(centre)
	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE, Style.TRAIT, 3, 30, 26))
	panneau.custom_minimum_size = Vector2(860, 0)
	centre.add_child(panneau)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 28)
	panneau.add_child(rang)

	var grande := _carte(Bibliotheque.texture(id), Langues.mot(id), Bibliotheque.couleur(id), 280, 34, 9)
	grande.touchee.connect(_toucher_vignette.bind(id))
	rang.add_child(grande)

	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 12)
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rang.add_child(droite)
	var tete := HBoxContainer.new()
	droite.add_child(tete)
	var parler := Style.bouton("🔊  " + Langues.mot(id), 26, true)
	parler.custom_minimum_size.y = 64
	parler.pressed.connect(func() -> void: Langues.dire(self, Langues.mot(id)))
	tete.add_child(parler)
	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(espace)
	var fermer := Style.bouton("✕", 26)
	fermer.custom_minimum_size = Vector2(64, 64)
	fermer.pressed.connect(_fermer_fiche)
	tete.add_child(fermer)

	droite.add_child(_titre(Langues.t("autres_langues")))
	var langues := HFlowContainer.new()
	langues.add_theme_constant_override("h_separation", 8)
	droite.add_child(langues)
	for code in Langues.LANGUES:
		if code != Langues.langue:
			langues.add_child(_bulle("%s  %s" % [code.to_upper(), Langues.mot(id, code)], Style.TRAIT))

	var tags: Array = Bibliotheque.vignette(id).get("tags", [])
	var cats := tags.filter(func(t: String) -> bool: return _est_categorie(t))
	if not cats.is_empty():
		droite.add_child(_titre(Langues.t("categories")))
		var rang_cats := HFlowContainer.new()
		rang_cats.add_theme_constant_override("h_separation", 8)
		droite.add_child(rang_cats)
		for tag in cats:
			var b := _bulle("📁 " + Langues.categorie(tag), Style.DOSSIER)
			b.pressed.connect(func() -> void: _fermer_fiche(); _recherche.clear(); _ouvrir_dossier(tag))
			rang_cats.add_child(b)

	var associes := _associes(id)
	if not associes.is_empty():
		droite.add_child(_titre(Langues.t("associes")))
		var rang_a := HBoxContainer.new()
		rang_a.add_theme_constant_override("separation", 10)
		droite.add_child(rang_a)
		for autre in associes:
			var c := _carte(Bibliotheque.texture(autre), Langues.mot(autre), Bibliotheque.couleur(autre), 86, 14, 4)
			c.touchee.connect(_ouvrir_fiche.bind(autre))
			rang_a.add_child(c)
	Langues.dire(self, Langues.mot(id))


func _fermer_fiche() -> void:
	if _fiche:
		_fiche.queue_free()
		_fiche = null


## Les mots associés : ceux qui partagent le plus de mots-clés, puis la même catégorie.
func _associes(id: String) -> Array:
	var tags: Array = Bibliotheque.vignette(id).get("tags", [])
	var scores := []
	for v in Bibliotheque.vignettes():
		if v["id"] == id:
			continue
		var commun := 0
		for t in v["tags"]:
			if tags.has(t):
				commun += 1 if _est_categorie(t) else 2
		if commun > 0:
			scores.append([commun, v["id"]])
	scores.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return scores.slice(0, 5).map(func(s: Array) -> String: return s[1])


# --- Petites fabriques ------------------------------------------------------------------------

func _carte(texture: Texture2D, texte: String, couleur: Color, cote: int, taille_mot: int,
		bordure: int) -> Carte:
	var c: Carte = Carte.new()
	c.preparer(texture, texte, couleur, cote, taille_mot, bordure)
	return c


func _carte_vignette(id: String, cote := CARTE_CENTRE, taille_mot := 19, bordure := 6) -> Carte:
	var c := _carte(Bibliotheque.texture(id), Langues.mot(id), Bibliotheque.couleur(id), cote, taille_mot, bordure)
	c.touchee.connect(_toucher_vignette.bind(id))
	c.gardee.connect(_ouvrir_fiche.bind(id))
	return c


func _carte_dossier(tag: String) -> Control:
	var ids := Bibliotheque.du_tag(tag)
	var image: Texture2D = Bibliotheque.texture(ids[0]["id"]) if not ids.is_empty() else null
	var c := _carte(image, Langues.categorie(tag), Style.DOSSIER, 170, 22, 7)
	c.touchee.connect(_ouvrir_dossier.bind(tag))
	return c


func _planche(ids: Array) -> GridContainer:
	var grille := _grille(CARTE_CENTRE + 14)
	for id in ids:
		grille.add_child(_carte_vignette(id))
	return grille


## Une grille dont le nombre de colonnes suit la largeur disponible.
func _grille(largeur_case: int) -> GridContainer:
	var g := GridContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.columns = 4
	g.resized.connect(func() -> void:
		g.columns = maxi(1, int((g.size.x + 12) / (largeur_case + 12))))
	return g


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


func _titre(texte: String) -> Label:
	var l := Style.libelle(texte, 17, Style.ENCRE_2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _poser_fil(maillons: Array) -> void:
	for i in maillons.size():
		if i > 0:
			_fil.add_child(Style.libelle("›", 24, Style.ENCRE_2, false))
		var dernier := i == maillons.size() - 1
		if dernier:
			_fil.add_child(Style.libelle(maillons[i], 24))
		else:
			var b := Button.new()
			b.text = maillons[i]
			b.flat = true
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 24)
			b.add_theme_color_override("font_color", Style.ENCRE_2)
			b.pressed.connect(func() -> void: _recherche.clear(); _ouvrir_dossier(""))
			_fil.add_child(b)


func _icone(appli: Dictionary) -> Texture2D:
	var nom: String = appli.get("picto", appli["id"])
	# Un jeu en paquet porte sa tuile (user://jeux/<id>/icone.png) ; les autres, celle du projet.
	return Apps.texture(appli.get("icone", "res://assets/icones/%s.png" % nom))


func _est_categorie(tag: String) -> bool:
	return Bibliotheque.categories().any(func(c: Dictionary) -> bool: return c["tag"] == tag)


func _vider(noeud: Node) -> void:
	for enfant in noeud.get_children():
		enfant.queue_free()
