## CoccOs V2 — la barre de texte du bureau : écrire pour demander (Freddy, 03/12 ; portée en V2 le
## 09/12/2026). Reprend la barre de la V1 (scripts/barre/barre_bureau.gd, laissée telle quelle) dans
## les couleurs du thème V2, avec une différence voulue par Freddy : toucher la vignette d'un MOT
## ouvre sa fiche dans Pictos (la V1 se contentait de la dire).
##
## L'enfant tape : les lettres s'écrivent en capitales, la voix les dit, et les vignettes dont le mot
## commence ainsi arrivent dans la barre — applications, dossiers, pictos, vidéos.
##   - rien ne correspond → rien ne s'affiche ; Entrée → la première vignette, sinon la voix lit le texte
##   - haut-parleur → la voix lit ce qui est écrit ; croix ou Échap → tout effacer
## La barre n'ouvre rien elle-même : elle signale (`demandee`), le bureau donne.
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Index := preload("res://scripts/barre/index_barre.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Carte := preload("res://v2/scripts/carte_v2.gd")
const Icone := preload("res://v2/scripts/bureau/icone_v2.gd")

## Une vignette a été choisie. `mot_complet` : ce qui était écrit était son mot entier.
signal demandee(fiche: Dictionary, mot_complet: bool)
## Le champ a été touché (le bureau y fait monter le clavier dessiné, au doigt).
signal touchee

const HAUTEUR_CHAMP := 64.0
const MARGE := 16.0
const LONGUEUR_MAX := 24
const COTE_CARTE := 104
## La place prise en haut du bureau au repos : les icônes commencent dessous ; les vignettes,
## elles, passent par-dessus.
const HAUTEUR_REPOS := 96.0

## Rend l'index des vignettes (voir index_barre.gd) ; appelé à la première lettre seulement.
var fournisseur := Callable()
var texte := ""

var _vignettes: Array = []
var _index_charge := false
var _propositions: Array = []
var _label: Label
var _rangee: HFlowContainer
var _cartes: Array = []
var _voix_lettres := true


## La barre est-elle voulue ? (réglage « Bureau » ; oui sur ordinateur, non sur Android par défaut)
static func voulue() -> bool:
	return bool(PinConfig.lire_option("interface", "barre_bureau", not OS.has_feature("android")))


func _ready() -> void:
	name = "barre_texte"
	_voix_lettres = bool(PinConfig.lire_option("interface", "barre_voix_lettres", true))
	add_theme_stylebox_override("panel", Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 10))
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	add_child(colonne)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	colonne.add_child(ligne)
	var champ := PanelContainer.new()
	champ.name = "champ"
	champ.custom_minimum_size = Vector2(0, HAUTEUR_CHAMP)
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ.add_theme_stylebox_override("panel", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 14))
	champ.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			touchee.emit())
	ligne.add_child(champ)
	var dans := HBoxContainer.new()
	dans.add_theme_constant_override("separation", 12)
	dans.mouse_filter = Control.MOUSE_FILTER_IGNORE
	champ.add_child(dans)
	var invite := Style.libelle("⌨", 34, Style.ENCRE_3, false)
	invite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dans.add_child(invite)
	_label = Style.libelle("", 40, Style.ENCRE)
	_label.name = "texte"
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.clip_text = true
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dans.add_child(_label)
	ligne.add_child(_bouton("dire", "🔊", dire_le_texte, true))
	ligne.add_child(_bouton("effacer", "✕", vider, false))
	_rangee = HFlowContainer.new()
	_rangee.name = "vignettes"
	_rangee.alignment = FlowContainer.ALIGNMENT_CENTER
	_rangee.add_theme_constant_override("h_separation", 12)
	_rangee.add_theme_constant_override("v_separation", 12)
	_rangee.visible = false
	colonne.add_child(_rangee)
	minimum_size_changed.connect(func() -> void: _ajuster_hauteur.call_deferred())


func _bouton(nom: String, signe: String, action: Callable, plein: bool) -> Button:
	var b := Style.bouton(signe, 28, plein)
	b.name = nom
	b.custom_minimum_size = Vector2(HAUTEUR_CHAMP, HAUTEUR_CHAMP)
	b.add_to_group(&"au_doigt")
	b.pressed.connect(action)
	return b


# --- Saisie -------------------------------------------------------------------------------------

## Une touche (clavier physique ou dessiné). Vrai si la barre l'a prise. Une barre VIDE laisse passer
## Entrée, Échap, retour arrière et l'espace : ils gardent leur rôle sur le bureau.
func saisir(event: InputEventKey) -> bool:
	if not event.pressed or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return false
	match event.keycode:
		KEY_BACKSPACE:
			if texte == "":
				return false
			texte = texte.substr(0, texte.length() - 1)
			_rafraichir()
			return true
		KEY_ESCAPE:
			if texte == "":
				return false
			vider()
			return true
		KEY_ENTER, KEY_KP_ENTER:
			if texte == "" or event.echo:
				return texte != ""
			valider()
			return true
	if event.unicode == 0 or event.echo:
		return false
	var caractere := char(event.unicode)
	if caractere == " ":
		if texte == "" or texte.ends_with(" "):
			return texte != ""
	elif not _ecrivable(caractere):
		return false
	if texte.length() >= LONGUEUR_MAX:
		return true
	caractere = caractere.to_upper()
	texte += caractere
	if _voix_lettres and caractere != " ":
		Langues.dire(self, caractere, "chiffres" if caractere.is_valid_int() else "lettres")
	_rafraichir()
	return true


static func _ecrivable(caractere: String) -> bool:
	if caractere.to_upper() != caractere.to_lower():
		return true
	return caractere.is_valid_int() or caractere in ["'", "’", "-"]


## Entrée : la première vignette ; sans vignette, la voix lit le texte.
func valider() -> void:
	if not _propositions.is_empty():
		choisir(0)
	else:
		dire_le_texte()


func dire_le_texte() -> void:
	var a_dire := texte.strip_edges()
	if a_dire != "":
		Langues.dire(self, a_dire.to_lower(), "phrases")


func vider() -> void:
	texte = ""
	_rafraichir()


## L'index sera relu à la prochaine lettre (le bureau a changé).
func oublier_l_index() -> void:
	_index_charge = false
	_vignettes = []


# --- Vignettes ----------------------------------------------------------------------------------

func propositions() -> Array:
	return _propositions


func _rafraichir() -> void:
	_label.text = texte
	if texte.strip_edges() == "":
		_propositions = []
	else:
		if not _index_charge:
			_index_charge = true
			_vignettes = fournisseur.call() if fournisseur.is_valid() else []
		_propositions = Index.chercher(texte, _vignettes)
	for carte in _cartes:
		_rangee.remove_child(carte)
		carte.queue_free()
	_cartes = []
	for i in _propositions.size():
		var carte := _carte(_propositions[i], i)
		_rangee.add_child(carte)
		_cartes.append(carte)
	_rangee.visible = not _propositions.is_empty()
	_ajuster_hauteur.call_deferred()


## La bande reprend sa hauteur naturelle (sa largeur tient aux bords du bureau).
func _ajuster_hauteur() -> void:
	size.y = get_combined_minimum_size().y


## Une application ou un dossier garde son icône du bureau ; un picto ou une vidéo est une carte
## (image et mot). La première — celle qu'Entrée prendra — porte le liseré de l'accent.
func _carte(fiche: Dictionary, rang: int) -> Control:
	var carte: Control
	if fiche["type"] == "appli":
		var ic: Control = Icone.new()
		ic.preparer(fiche["app"], fiche["nom"], COTE_CARTE - 8, 18, false)
		ic.lancee.connect(func(_id: String) -> void: choisir(rang))
		carte = ic
	else:
		var c: Carte = Carte.new()
		var image: Texture2D = fiche.get("texture")
		var couleur := Style.TRAIT
		if fiche.has("vignette"):
			image = Bibliotheque.texture(fiche["vignette"])
			couleur = Bibliotheque.couleur(fiche["vignette"])
		c.preparer(image, fiche["nom"], couleur, COTE_CARTE, 18, 5)
		c.touchee.connect(func() -> void: choisir(rang))
		c.gardee.connect(func() -> void: choisir(rang))
		carte = c
	carte.name = "vignette_%d" % rang
	carte.add_to_group(&"au_doigt")
	if rang == 0:
		var cadre := VBoxContainer.new()
		cadre.name = "premiere"
		cadre.add_theme_constant_override("separation", 4)
		cadre.add_child(carte)
		var souligne := ColorRect.new()
		souligne.color = Style.ACCENT
		souligne.custom_minimum_size = Vector2(0, 6)
		souligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre.add_child(souligne)
		return cadre
	return carte


## L'enfant prend la vignette de ce rang : la barre se vide et le bureau donne (un picto : sa fiche
## s'ouvre dans Pictos, et c'est la fiche qui dit le mot).
func choisir(rang: int) -> void:
	if rang < 0 or rang >= _propositions.size():
		return
	var fiche: Dictionary = _propositions[rang]
	var complet := Index.est_exact(Index.normaliser(texte), fiche)
	texte = ""
	_rafraichir()
	demandee.emit(fiche, complet)
