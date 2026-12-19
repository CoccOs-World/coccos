## CoccOs V2 — l'explorateur des pictos (v2/PLAN_V2.md, marche 2).
##
## Un explorateur de fichiers, dans une fenêtre du bureau, qui reflète pictOthèque :
##   la barre    ← → ↑ ⌂, le chemin en boutons (« Pictos » toujours en premier), le champ de
##               recherche (la langue se choisit au drapeau de la barre des tâches, 07/12) ;
##   la grille   les dossiers d'abord (chacun avec sa propre image et un onglet), puis les fiches ;
##   la fiche    un appui sur une fiche l'ouvre en grand, par-dessus la grille.
##
## Clic simple partout. La recherche a deux temps dans un seul champ : taper filtre le dossier
## ouvert dès la première lettre ; Entrée cherche dans tous ses sous-dossiers ; Échap ou la
## croix efface. Un résultat de recherche ouvre la fiche directement (choix pour l'enfant).
## Un dossier vide le dit.
##
## Cible : recevoir_cible({"dossier": tag}) ou ({"fiche": id}) — la barre de texte du bureau
## et les autres apps l'ouvriront ainsi. Il dit au bureau ce qu'il montre (lieu_change), pour y
## revenir après un jeu ou un redémarrage (dossier, historique, fiche ouverte et recherche en cours).
## La langue : suivre_langue() redessine tout dans Langues.langue ; choisir_langue(code) la change
## d'ici (preuves, autres apps) et le dit au bureau (langue_changee), qui l'enregistre.
##
## (19/12/2026, DOCS/CDC_sections_pictos.md) Un dossier qui a des sections (Le repas : Fruits, Plats…)
## se montre de deux façons, au choix de l'enfant (le bouton de bascule de la barre, à côté de la
## recherche ; il n'est là que dans un dossier qui a des sections non vides) :
##   vue sections (par défaut)  tout sur une page : les fiches sans section, puis un sous-titre par section ;
##   vue dossiers               chaque section est un sous-dossier (source : « repas§fruits »), puis les
##                              fiches sans section ; on y entre et on en revient par ← ↑ et le chemin.
## Le choix est retenu sur le poste : option v2/vue_sections.
extends VBoxContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Carte := preload("res://v2/scripts/carte_v2.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Voix := preload("res://scripts/voix.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Source := preload("res://v2/scripts/explorateur/source_pictos.gd")
const Navigation := preload("res://v2/scripts/explorateur/navigation.gd")
const Fiche := preload("res://v2/scripts/explorateur/fiche_v2.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const CreerFiche := preload("res://v2/scripts/explorateur/creer_fiche_v2.gd")
const ObtenirPictos := preload("res://v2/scripts/explorateur/obtenir_pictos_v2.gd")
const Famille := preload("res://v2/scripts/fiches_famille.gd")

## Le bureau retient ce que la fenêtre montre.
## (09/12/2026) Le bureau ouvre les fiches comme des documents, dans leur propre fenêtre : relié,
## ce signal remplace la fiche posée par-dessus la grille (gardée pour l'explorateur seul).
signal ouvrir_document(id: String, liste: Array)
signal lieu_change(tag: String)
signal langue_changee(code: String)

const CARTE := 132
const COTE_FLECHE := 56

var source = Source.new()
var navigation = Navigation.new(source)
## « partout » quand on montre les résultats de toute l'arborescence (après Entrée).
var mode := "dossier"
## Ce qui est affiché, dans l'ordre : on y feuillette la fiche.
var fiches_montrees: Array = []
var dossiers_montres: Array = []
var fiche: Control = null
## Réglage adulte : la voix dit le mot quand on ouvre une fiche (et le nom d'un dossier).
var dire_en_ouvrant: bool = PinConfig.lire_option("v2", "dire_en_ouvrant", true)
## Vrai : un dossier à sections se montre sur une page, avec ses sous-titres ; faux : en sous-dossiers.
var vue_sections: bool = PinConfig.lire_option("v2", "vue_sections", true)

var _retour: Button
var _suivant: Button
var _monter: Button
var _accueil: Button
var _chemin: HBoxContainer
var _champ: LineEdit
var _effacer: Button
var _message: Label
var _grille: GridContainer
## La page défilante : la grille (dossiers et fiches sans section), puis en vue sections, pour chaque
## section non vide, son sous-titre et sa grille.
var _contenu: VBoxContainer
var _grilles: Array = []
var _bascule: Button
var _defilement: ScrollContainer
var _zone: Control
## Mode parent (DOCS/CDC_mode_parent_pictos.md) : la rangée de l'adulte, le choix de fiches, la vue
## « Pictos retirées », et ce qui se pose par-dessus la grille (créer une fiche, obtenir des pictos).
var _barre_parent: HFlowContainer
var choix_actif := false
var choisies: Array = []
var vue_retirees := false
var calque: Control = null


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	add_child(_creer_barre())
	_barre_parent = HFlowContainer.new()
	_barre_parent.name = "barre_parent"
	_barre_parent.add_theme_constant_override("h_separation", 8)
	_barre_parent.add_theme_constant_override("v_separation", 6)
	add_child(_barre_parent)
	add_to_group(ModeParent.GROUPE)
	_message = Style.libelle("", 20, Style.ENCRE_2)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.visible = false
	add_child(_message)
	# La zone sous la barre : la grille qui défile, et la fiche posée par-dessus.
	_zone = Control.new()
	_zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zone.clip_contents = true
	add_child(_zone)
	_defilement = ScrollContainer.new()
	_defilement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_zone.add_child(_defilement)
	var marge := MarginContainer.new()
	marge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marge.add_theme_constant_override("margin_top", 6)
	marge.add_theme_constant_override("margin_left", 4)
	marge.add_theme_constant_override("margin_right", 4)
	_defilement.add_child(marge)
	_contenu = VBoxContainer.new()
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenu.add_theme_constant_override("separation", 14)
	marge.add_child(_contenu)
	_grille = _nouvelle_grille()
	_contenu.add_child(_grille)
	_defilement.resized.connect(_ajuster_colonnes)
	navigation.lieu_change.connect(_sur_lieu)
	# Une fenêtre neuve (rouverte après la croix) part toujours de l'accueil (Freddy, 07/12) ;
	# seul le bureau qui se reconstruit, ou le retour d'un jeu, la remet où elle en était (recevoir_cible).
	navigation.ici = ""
	_rafraichir()


# --- La barre -------------------------------------------------------------------------------

func _creer_barre() -> Control:
	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 8)
	_retour = _bouton_fleche(_IconeFleche.RETOUR, "retour", func() -> void: navigation.retour())
	_suivant = _bouton_fleche(_IconeFleche.SUIVANT, "suivant", func() -> void: navigation.suivant())
	_monter = _bouton_fleche(_IconeFleche.MONTER, "parent", func() -> void: navigation.monter())
	_accueil = _bouton_fleche(_IconeFleche.MAISON, "accueil", aller_accueil)
	_accueil.name = "accueil"
	for b in [_retour, _suivant, _monter, _accueil]:
		barre.add_child(b)
	# Le chemin, dans une bande qui défile si l'arbre est profond.
	var bande := PanelContainer.new()
	bande.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bande.add_theme_stylebox_override("panel", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 4))
	barre.add_child(bande)
	var defile := ScrollContainer.new()
	defile.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	defile.custom_minimum_size.y = COTE_FLECHE - 8
	bande.add_child(defile)
	_chemin = HBoxContainer.new()
	_chemin.add_theme_constant_override("separation", 2)
	_chemin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defile.add_child(_chemin)
	# (19/12/2026) La bascule sections / dossiers : à l'enfant aussi, au doigt, à côté de la recherche.
	_bascule = Style.bouton("", 22)
	_bascule.name = "bascule_vue"
	_bascule.custom_minimum_size = Vector2(COTE_FLECHE + 16, COTE_FLECHE)
	_bascule.add_to_group(&"au_doigt")
	_bascule.pressed.connect(basculer_vue)
	_bascule.visible = false
	var dessin := _IconeVue.new()
	dessin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bascule.add_child(dessin)
	barre.add_child(_bascule)
	# La recherche.
	var boite := HBoxContainer.new()
	boite.add_theme_constant_override("separation", 0)
	barre.add_child(boite)
	_champ = LineEdit.new()
	_champ.name = "recherche"
	# La place des trois drapeaux d'avant (07/12) revient au champ.
	_champ.custom_minimum_size = Vector2(420, COTE_FLECHE)
	_champ.placeholder_text = Langues.t("cherche")
	_champ.add_theme_font_size_override("font_size", 22)
	_champ.add_theme_color_override("font_color", Style.ENCRE)
	_champ.add_theme_color_override("font_placeholder_color", Style.ENCRE_2)
	_champ.add_theme_stylebox_override("normal", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 12))
	_champ.add_theme_stylebox_override("focus", Style.boite(Style.BOUTON, Style.ACCENT, 3, Style.RAYON_PETIT, 12))
	_champ.text_changed.connect(_sur_frappe)
	_champ.text_submitted.connect(_sur_entree)
	_champ.gui_input.connect(_sur_touche_champ)
	boite.add_child(_champ)
	_effacer = Style.bouton("✕", 22)
	_effacer.custom_minimum_size = Vector2(COTE_FLECHE, COTE_FLECHE)
	_effacer.tooltip_text = Langues.t("effacer")
	_effacer.visible = false
	_effacer.pressed.connect(effacer_recherche)
	boite.add_child(_effacer)
	return barre


func _bouton_fleche(sens: int, cle: String, action: Callable) -> Button:
	var b := Style.bouton("", 22)
	b.custom_minimum_size = Vector2(COTE_FLECHE, COTE_FLECHE)
	b.tooltip_text = Langues.t(cle)
	b.set_meta("cle", cle)
	b.add_to_group(&"au_doigt")
	b.pressed.connect(action)
	var icone := _IconeFleche.new()
	icone.sens = sens
	icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icone)
	return b


func _poser_chemin() -> void:
	_vider(_chemin)
	var maillons: Array = source.chemin(navigation.ici)
	for i in maillons.size():
		var tag: String = maillons[i]
		if i > 0:
			var sep := Style.libelle("›", 24, Style.ENCRE_2, false)
			sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_chemin.add_child(sep)
		var b := Button.new()
		b.text = source.nom(tag)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size", 22)
		var dernier := i == maillons.size() - 1 and mode == "dossier"
		# Le dossier ouvert est mis en évidence, en dernier.
		b.add_theme_color_override("font_color", Style.ENCRE if dernier else Style.ENCRE_2)
		b.add_theme_color_override("font_hover_color", Style.ACCENT)
		b.add_theme_stylebox_override("normal", Style.boite(Style.SURFACE_2 if dernier else Color.TRANSPARENT,
			Color.TRANSPARENT, 0, Style.RAYON_PETIT, 8))
		b.add_theme_stylebox_override("hover", Style.boite(Style.SURFACE_2, Color.TRANSPARENT, 0, Style.RAYON_PETIT, 8))
		b.add_theme_stylebox_override("pressed", Style.boite(Style.SURFACE_2, Color.TRANSPARENT, 0, Style.RAYON_PETIT, 8))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(ouvrir_sur.bind(tag))
		_chemin.add_child(b)
	if mode == "partout":
		_chemin.add_child(Style.libelle("›", 24, Style.ENCRE_2, false))
		var marge := MarginContainer.new()
		marge.add_theme_constant_override("margin_left", 8)
		marge.add_theme_constant_override("margin_right", 8)
		marge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marge.add_child(Style.libelle(Langues.t("partout"), 22, Style.ACCENT))
		_chemin.add_child(marge)


# --- Aller quelque part ---------------------------------------------------------------------

## Ouvre un dossier (par le chemin, une carte, une fiche, ou une autre app).
func ouvrir_sur(tag: String) -> void:
	fermer_fiche()
	navigation.aller(tag)


## Ouvre une fiche en grand. `liste` : ce qu'on feuillette avec précédente / suivante.
func ouvrir_fiche(id: String, liste: Array = []) -> void:
	if Bibliotheque.vignette(id).is_empty():
		push_warning("Explorateur V2 : pas de fiche « %s »." % id)
		return
	if not ouvrir_document.get_connections().is_empty():
		ouvrir_document.emit(id, liste if not liste.is_empty() else fiches_montrees.duplicate())
		return
	fermer_fiche()
	fiche = Fiche.new()
	fiche.preparer(source, id, liste if not liste.is_empty() else fiches_montrees, dire_en_ouvrant)
	fiche.fermee.connect(fermer_fiche)
	fiche.aller_dossier.connect(ouvrir_sur)
	fiche.autre_fiche.connect(func(autre: String) -> void: ouvrir_fiche(autre, fiche.get("_liste") if fiche else []))
	_zone.add_child(fiche)


func fermer_fiche() -> void:
	if fiche:
		fiche.queue_free()
		fiche = null


## La maison : retour à l'accueil de Pictos, d'où qu'on soit (dossier, fiche, recherche).
func aller_accueil() -> void:
	effacer_recherche(false)
	ouvrir_sur("")
	_rafraichir()


## Une autre app (ou la barre de texte du bureau) ouvre l'explorateur sur quelque chose.
## « silence » : le bureau se reconstruit (changement de thème) — on revient sans rien dire.
## « historique » : les flèches ← → retrouvent ce qu'elles avaient.
func recevoir_cible(cible: Variant) -> void:
	if not cible is Dictionary:
		return
	var parler := dire_en_ouvrant
	if cible.get("silence", false):
		dire_en_ouvrant = false
	if cible.has("dossier"):
		effacer_recherche(false)
		ouvrir_sur(String(cible["dossier"]))
	var historique: Array = cible.get("historique", [])
	if historique.size() == 2:
		navigation._precedents = historique[0].duplicate()
		navigation._suivants = historique[1].duplicate()
		_rafraichir()
	var recherche := String(cible.get("recherche", ""))
	if recherche != "":
		chercher(recherche, cible.get("mode", "dossier") == "partout")
	if cible.has("fiche"):
		ouvrir_fiche(String(cible["fiche"]))
	dire_en_ouvrant = parler


## Ce que la fenêtre montre : le bureau le retient pour y revenir.
func ce_que_je_montre() -> Dictionary:
	var ici := {"dossier": navigation.ici, "historique": [navigation._precedents.duplicate(),
		navigation._suivants.duplicate()]}
	if fiche:
		ici["fiche"] = fiche.id
	if _champ.text != "":
		ici["recherche"] = _champ.text
		ici["mode"] = mode
	return ici


func _sur_lieu(tag: String) -> void:
	effacer_recherche(false)
	lieu_change.emit(tag)
	_rafraichir()
	if tag != "" and dire_en_ouvrant:
		Langues.dire(self, source.nom(tag))


# --- La recherche ---------------------------------------------------------------------------

func _sur_frappe(texte: String) -> void:
	mode = "dossier"
	_effacer.visible = texte != ""
	_rafraichir()


## Entrée : tout le sous-arbre du dossier ouvert, à partir de deux lettres.
func _sur_entree(texte: String) -> void:
	if Langues.plat(texte).length() < 2:
		_dire_message(Langues.t("deux_lettres"))
		return
	mode = "partout"
	_rafraichir()


func _sur_touche_champ(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		effacer_recherche()
		_champ.accept_event()


func effacer_recherche(redessiner := true) -> void:
	mode = "dossier"
	_champ.text = ""
	_effacer.visible = false
	if redessiner:
		_rafraichir()


## Pour les preuves et la barre de texte : taper, puis (option) Entrée.
func chercher(texte: String, partout := false) -> void:
	_champ.text = texte
	_sur_frappe(texte)
	if partout:
		_sur_entree(texte)


# --- La langue ------------------------------------------------------------------------------

## Change la langue d'ici, puis le dit au bureau (qui l'enregistre et redessine le reste).
func choisir_langue(code: String) -> void:
	if code == Langues.langue or not Langues.LANGUES.has(code):
		return
	Langues.langue = code
	suivre_langue()
	langue_changee.emit(code)


## Tout se redessine dans la langue en cours (Langues.langue) : la grille, le chemin, la recherche,
## les bulles d'aide, la fiche ouverte. Sans rien enregistrer ni rien émettre.
func suivre_langue() -> void:
	_champ.placeholder_text = Langues.t("cherche")
	_effacer.tooltip_text = Langues.t("effacer")
	for b in [_retour, _suivant, _monter, _accueil]:
		b.tooltip_text = Langues.t(b.get_meta("cle"))
	_rafraichir()  # la bascule (bulle et sous-titres) se redessine avec le reste
	if fiche:
		ouvrir_fiche(fiche.id, fiche.get("_liste"))


# --- Dessiner -------------------------------------------------------------------------------

func _rafraichir() -> void:
	_retour.disabled = not navigation.peut_retour()
	_suivant.disabled = not navigation.peut_suivant()
	_monter.disabled = not navigation.peut_monter()
	_accueil.disabled = navigation.ici == "" and mode == "dossier" and _champ.text == ""
	for b in [_retour, _suivant, _monter, _accueil]:
		b.get_child(0).queue_redraw()  # la flèche grisée suit son bouton
	_poser_chemin()
	_poser_barre_parent()
	_vider(_grille)
	_grilles.clear()  # les sous-titres et grilles des sections d'avant
	for enfant in _contenu.get_children():
		if enfant != _grille:
			_contenu.remove_child(enfant)
			enfant.queue_free()
	var texte := _champ.text
	var resultat: Dictionary
	var sections: Array = []  # vue sections : [{tag, titre, fiches}] posées sous la grille
	var a_plat := not vue_retirees and mode == "dossier" and Langues.plat(texte) == ""
	var avec_sections := a_plat and not Source.est_section(navigation.ici) and source.a_des_sections(navigation.ici)
	_poser_bascule()
	if avec_sections:
		var r: Dictionary = source.repartir(navigation.ici)
		if vue_sections:
			sections = r["sections"]
			resultat = {"dossiers": source.dossiers_de(navigation.ici), "fiches": r["sans"]}
		else:
			var dossiers: Array = source.dossiers_de(navigation.ici)
			for s: Dictionary in r["sections"]:
				dossiers.append(Source.section_tag(navigation.ici, s["tag"]))
			resultat = {"dossiers": dossiers, "fiches": r["sans"]}
	elif vue_retirees:
		resultat = {"dossiers": [], "fiches": Bibliotheque.masquees().filter(func(id: String) -> bool:
			return not Bibliotheque.vignette(id).is_empty())}
	elif mode == "partout":
		resultat = source.chercher_partout(navigation.ici, texte)
	elif Langues.plat(texte) != "":
		resultat = source.filtrer(navigation.ici, texte)
	else:
		resultat = {"dossiers": source.dossiers_de(navigation.ici), "fiches": source.fiches_de(navigation.ici)}
	dossiers_montres = resultat["dossiers"]
	fiches_montrees = resultat["fiches"].duplicate()
	for s: Dictionary in sections:  # on feuillette la page entière, dans l'ordre où elle se lit
		fiches_montrees.append_array(s["fiches"])
	for tag in dossiers_montres:
		_grille.add_child(_carte_dossier(tag))
	for id in resultat["fiches"]:
		_grille.add_child(_carte_fiche(id))
	_grille.visible = _grille.get_child_count() > 0
	for s: Dictionary in sections:
		var titre := Style.libelle(s["titre"], 26, Style.ENCRE)
		titre.name = "section_" + String(s["tag"])
		titre.set_meta("section", s["tag"])
		titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_contenu.add_child(titre)
		var g := _nouvelle_grille()
		g.set_meta("section", s["tag"])
		for id in s["fiches"]:
			g.add_child(_carte_fiche(id))
		_contenu.add_child(g)
		_grilles.append(g)
	_ajuster_colonnes()
	_defilement.scroll_vertical = 0
	# Les messages : un écran vide n'est jamais muet.
	var vide := dossiers_montres.is_empty() and fiches_montrees.is_empty()
	if mode == "partout":
		if vide:
			_dire_message(Langues.t("rien_partout"))
		elif resultat.get("plafond", false):
			_dire_message(Langues.t("tape_plus"))
		else:
			_dire_message("")
	elif vue_retirees:
		_dire_message(Langues.t("parent_aucune_retiree") if vide else Langues.t("parent_vue_retirees"))
	elif vide and Langues.plat(texte) != "":
		_dire_message(Langues.t("rien_ici"))
	elif vide:
		_dire_message(Langues.t("vide"))
	else:
		_dire_message("")


func _dire_message(texte: String) -> void:
	_message.text = texte
	_message.visible = texte != ""


func _carte_dossier(tag: String) -> Control:
	var image_id: String = source.couverture(tag)
	var image: Texture2D = Bibliotheque.texture(image_id) if image_id != "" else null
	var c: Carte = Carte.new()
	c.preparer(image, source.nom(tag), Style.DOSSIER, CARTE, 19, 7)
	c.en_dossier()
	c.sur_deux_lignes()
	c.set_meta("dossier", tag)
	c.touchee.connect(ouvrir_sur.bind(tag))
	c.gardee.connect(ouvrir_sur.bind(tag))
	return c


func _carte_fiche(id: String) -> Control:
	var c: Carte = Carte.new()
	c.preparer(Bibliotheque.texture(id), Langues.mot(id), Bibliotheque.couleur(id), CARTE, 19, 6)
	c.sur_deux_lignes()
	c.set_meta("fiche", id)
	c.touchee.connect(func() -> void:
		if choix_actif:
			basculer_choix(id)
		else:
			ouvrir_fiche(id, fiches_montrees))
	c.gardee.connect(func() -> void:
		if choix_actif:
			basculer_choix(id)
		else:
			ouvrir_fiche(id, fiches_montrees))
	if choix_actif and choisies.has(id):
		_marquer(c, true)
	return c


# --- Le mode parent -------------------------------------------------------------------------

func _sur_mode_parent(actif: bool) -> void:
	if not is_inside_tree():
		return
	if not actif:
		choix_actif = false
		choisies.clear()
		vue_retirees = false
		fermer_calque()
	_rafraichir()


## La rangée de l'adulte (vide hors mode parent).
func _poser_barre_parent() -> void:
	_vider(_barre_parent)
	_barre_parent.visible = ModeParent.actif()
	if not _barre_parent.visible:
		return
	if choix_actif:
		_bouton_parent("retirer", (Langues.t("parent_remettre") if vue_retirees else Langues.t("parent_retirer")) % choisies.size(),
			remettre_choisies if vue_retirees else retirer_choisies, true).disabled = choisies.is_empty()
		var famille := choisies.filter(func(id: String) -> bool: return Famille.est_de_la_famille(id))
		if not vue_retirees and not famille.is_empty():
			_bouton_parent("supprimer", Langues.t("parent_supprimer") % famille.size(), supprimer_choisies_famille)
		_bouton_parent("fin_choix", Langues.t("parent_fin_choix"), func() -> void: choisir(false))
		return
	_bouton_parent("choisir", Langues.t("parent_choisir"), func() -> void: choisir(true))
	if vue_retirees:
		_bouton_parent("retour_jeu", Langues.t("parent_retour_pictos"), func() -> void: montrer_retirees(false))
		return
	_bouton_parent("creer", Langues.t("fiche_creer"), ouvrir_creation)
	_bouton_parent("obtenir", Langues.t("obtenir_titre"), ouvrir_obtenir)
	_bouton_parent("retirees", Langues.t("parent_retirees") % Bibliotheque.masquees().size(), func() -> void: montrer_retirees(true))


func _bouton_parent(nom: String, texte: String, action: Callable, plein := false) -> Button:
	var b := Style.bouton(texte, 18, plein)
	b.name = nom
	b.add_to_group(&"au_doigt")
	b.pressed.connect(action)
	_barre_parent.add_child(b)
	return b


## Entrer ou sortir du choix de fiches (cases cochées).
func choisir(oui: bool) -> void:
	choix_actif = oui and ModeParent.actif()
	choisies.clear()
	_rafraichir()


func basculer_choix(id: String) -> void:
	if choisies.has(id):
		choisies.erase(id)
	else:
		choisies.append(id)
	for c in cartes():
		if c.get_meta("fiche", "") == id:
			_marquer(c, choisies.has(id))
	_poser_barre_parent()


## Une fiche choisie : voilée, avec une coche.
func _marquer(carte: Control, oui: bool) -> void:
	var coche: Node = carte.get_node_or_null("coche")
	if oui and coche == null:
		var l := Style.libelle("✔", 40, Style.SUR_ACCENT)
		l.name = "coche"
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Style.ACCENT)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		carte.add_child(l)
	elif not oui and coche != null:
		coche.queue_free()
	carte.modulate = Color(1, 1, 1, 0.6) if oui else Color.WHITE  # donnée : voile de la fiche choisie


## Retire du jeu les fiches choisies (rien n'est supprimé de la pictOthèque).
func retirer_choisies() -> void:
	Bibliotheque.masquer(choisies)
	choisir(false)


func remettre_choisies() -> void:
	Bibliotheque.demasquer(choisies)
	choisir(false)


## Supprime pour de bon les fiches de la famille choisies (après le second appui).
func supprimer_choisies_famille() -> void:
	var b := _barre_parent.get_node_or_null("supprimer") as Button
	if b != null and not b.has_meta("confirme"):
		b.set_meta("confirme", true)
		b.text = Langues.t("parent_reinit_confirmer")
		return
	for id in choisies.duplicate():
		if Famille.est_de_la_famille(id):
			Famille.supprimer(id)
	recharger()
	choisir(false)


func montrer_retirees(oui: bool) -> void:
	vue_retirees = oui
	choix_actif = false
	choisies.clear()
	_rafraichir()


## Après un téléchargement ou une fiche créée : la source relit les trois sources.
func recharger() -> void:
	source = Source.new()
	navigation._source = source
	if not source.existe(navigation.ici):
		navigation.ici = ""
	_rafraichir()


func ouvrir_creation() -> void:
	fermer_calque()
	fermer_fiche()
	var f: Control = CreerFiche.new()
	f.dossier = Source.dossier_de_section(navigation.ici)  # dans une section : son dossier
	f.source = source
	f.creee.connect(func(id: String) -> void:
		fermer_calque()
		recharger()
		ouvrir_fiche(id, [id]))
	f.annulee.connect(fermer_calque)
	calque = f
	_zone.add_child(f)


func ouvrir_obtenir(catalogue: Dictionary = {}) -> void:
	fermer_calque()
	fermer_fiche()
	var o: Control = ObtenirPictos.new()
	o.catalogue = catalogue
	o.fini.connect(func(_n: int) -> void: recharger())
	o.ferme.connect(fermer_calque)
	calque = o
	_zone.add_child(o)


func fermer_calque() -> void:
	if is_instance_valid(calque):
		calque.queue_free()
	calque = null


func _ajuster_colonnes() -> void:
	var largeur := _defilement.size.x - 8
	if largeur > 0:
		for g in [_grille] + _grilles:
			g.columns = maxi(1, int((largeur + 14) / (CARTE + 14 + 6)))


func _nouvelle_grille() -> GridContainer:
	var g := GridContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 24)
	g.columns = 6
	return g


## Toutes les cartes affichées, grille du haut puis grilles des sections.
func cartes() -> Array:
	var liste := []
	for g in [_grille] + _grilles:
		if is_instance_valid(g):
			liste.append_array(g.get_children())
	return liste


# --- Les sections : la bascule (DOCS/CDC_sections_pictos.md) ----------------------------------

## Le bouton n'est là que dans un dossier qui a des sections non vides (ou dans l'une de ses sections,
## en vue dossiers) ; son dessin montre la vue où il mène, sa bulle le dit dans la langue affichée.
func _poser_bascule() -> void:
	var dossier := Source.dossier_de_section(navigation.ici)
	_bascule.visible = not vue_retirees and mode == "dossier" and dossier != "" and source.a_des_sections(dossier)
	var cle := "vue_en_dossiers" if vue_sections else "vue_en_sections"
	_bascule.tooltip_text = Langues.t(cle)
	_bascule.set_meta("cle", cle)
	var dessin := _bascule.get_child(0) as _IconeVue
	dessin.en_dossiers = vue_sections
	dessin.queue_redraw()


## Passe d'une vue à l'autre, le retient sur le poste et dit la nouvelle vue. Dans une section (vue
## dossiers), revenir à la vue sections ramène à son dossier : la section y est un sous-titre.
func basculer_vue() -> void:
	var cle := String(_bascule.get_meta("cle", "vue_en_dossiers"))
	vue_sections = not vue_sections
	PinConfig.ecrire_option("v2", "vue_sections", vue_sections)
	if vue_sections and Source.est_section(navigation.ici):
		var parler := dire_en_ouvrant
		dire_en_ouvrant = false
		ouvrir_sur(Source.dossier_de_section(navigation.ici))
		dire_en_ouvrant = parler
	else:
		_rafraichir()
	if dire_en_ouvrant:
		Langues.dire(self, Langues.t(cle))


func _vider(noeud: Node) -> void:
	for enfant in noeud.get_children():
		noeud.remove_child(enfant)
		enfant.queue_free()


## L'icône de la bascule, dessinée : la vue où mène le bouton.
##   en_dossiers  quatre petits dossiers à onglet, deux par deux ;
##   sinon        une page : deux sous-titres (un trait épais), chacun suivi d'une rangée de carrés.
class _IconeVue extends Control:
	var en_dossiers := true

	func _draw() -> void:
		var couleur := Style.ENCRE
		var c := size / 2.0
		var u := minf(size.x, size.y) * 0.16
		if en_dossiers:
			for i in 4:
				var coin := c + Vector2((i % 2) * u * 1.5 - u * 1.45, (1 if i >= 2 else 0) * u * 1.4 - u * 1.25)
				var corps := Rect2(coin + Vector2(0, u * 0.25), Vector2(u * 1.3, u * 0.95))
				draw_rect(Rect2(coin, Vector2(u * 0.6, u * 0.3)), couleur, true)  # l'onglet
				draw_rect(corps, couleur, true)
			return
		for ligne in 2:
			var y := c.y - u * 1.45 + ligne * u * 1.55
			draw_line(Vector2(c.x - u * 1.5, y), Vector2(c.x + u * 0.4, y), couleur, 4.0, true)
			for k in 3:
				draw_rect(Rect2(Vector2(c.x - u * 1.5 + k * u * 1.05, y + u * 0.35), Vector2(u * 0.8, u * 0.8)), couleur, true)


## Les trois flèches, dessinées (pas de glyphe qui manquerait à la police).
class _IconeFleche extends Control:
	enum { RETOUR, SUIVANT, MONTER, MAISON }
	var sens := RETOUR

	func _draw() -> void:
		var parent_ := get_parent() as Button
		var couleur := Style.ENCRE if parent_ == null or not parent_.disabled else Color(Style.ENCRE, 0.25)
		var c := size / 2.0
		var u := minf(size.x, size.y) * 0.2
		if sens == MAISON:
			# Un toit, des murs, une porte : la maison de l'accueil.
			var toit := c + Vector2(0, -u * 1.15)
			var gauche := c + Vector2(-u * 1.2, -u * 0.1)
			var droite := c + Vector2(u * 1.2, -u * 0.1)
			draw_polyline(PackedVector2Array([gauche, toit, droite]), couleur, 4.0, true)
			var bas := c.y + u * 1.05
			draw_polyline(PackedVector2Array([Vector2(c.x - u * 0.85, c.y - u * 0.35), Vector2(c.x - u * 0.85, bas),
				Vector2(c.x + u * 0.85, bas), Vector2(c.x + u * 0.85, c.y - u * 0.35)]), couleur, 4.0, true)
			draw_rect(Rect2(c.x - u * 0.25, c.y + u * 0.3, u * 0.5, u * 0.75), couleur, true)
			return
		var dir := Vector2.LEFT
		if sens == SUIVANT:
			dir = Vector2.RIGHT
		elif sens == MONTER:
			dir = Vector2.UP
		var cote := Vector2(-dir.y, dir.x)
		var pointe := c + dir * u
		draw_line(c - dir * u, pointe, couleur, 4.0, true)
		draw_line(pointe, pointe - dir * u * 0.9 + cote * u * 0.9, couleur, 4.0, true)
		draw_line(pointe, pointe - dir * u * 0.9 - cote * u * 0.9, couleur, 4.0, true)
