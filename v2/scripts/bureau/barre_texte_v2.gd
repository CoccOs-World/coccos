## CoccOs V2 — la barre de texte du bureau : écrire pour demander (Freddy, 03/12 ; portée en V2 le
## 09/12/2026). Reprend la barre de la V1 (scripts/barre/barre_bureau.gd, laissée telle quelle).
##
## Freddy, 09/12 : la bande en haut du bureau « fait un bloc trop massif » → elle est INTÉGRÉE À LA
## BARRE DES TÂCHES : un champ discret « ⌨ Écrire… » (le `champ`, que la barre des tâches pose après
## son bouton ⠿). Dès qu'une lettre est tapée, une BULLE s'ouvre du côté du bureau, collée au champ :
## ce qui est écrit, 🔊 et ✕, puis les vignettes. La bulle se referme quand le texte est vide.
## Toucher la vignette d'un picto ouvre sa fiche (une fenêtre-document) ; la barre n'ouvre rien
## elle-même : elle signale (`demandee`), le bureau donne.
##
##   - rien ne correspond → pas de vignette ; Entrée → la première, sinon la voix lit le texte
##   - 🔊 → la voix lit ce qui est écrit ; ✕ ou Échap → tout effacer
extends Node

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

const LONGUEUR_MAX := 24
const COTE_CARTE := 96
const LARGEUR_CHAMP := 240.0
const LARGEUR_BULLE := 760.0
const ECART := 8.0

## Rend l'index des vignettes (voir index_barre.gd) ; appelé à la première lettre seulement.
var fournisseur := Callable()
## Rend la zone du bureau (Rect2) : la bulle y tient.
var zone := Callable()
## "bas", "haut", "gauche", "droite" : le côté de la barre des tâches (la bulle s'ouvre à l'opposé).
var place := "bas"
## Sur une barre de côté, le champ n'est qu'un bouton ⌨ (la colonne est étroite).
var etroit := false
var cote := 56.0
var texte := ""

## Le champ, posé dans la barre des tâches.
var champ: Button
## La bulle des vignettes, posée sur le bureau (cachée tant que rien n'est écrit).
var bulle: PanelContainer

var _vignettes: Array = []
var _index_charge := false
var _propositions: Array = []
var _texte_champ: Label
var _texte_bulle: Label
var _rangee: HFlowContainer
var _cartes: Array = []
var _voix_lettres := true


## La barre est-elle voulue ? (réglage « Bureau » ; oui sur ordinateur, non sur Android par défaut)
static func voulue() -> bool:
	return bool(PinConfig.lire_option("interface", "barre_bureau", not OS.has_feature("android")))


func _init() -> void:
	name = "barre_texte"


## Construit le champ et la bulle (avant de les poser : le champ dans la barre des tâches,
## la bulle sur le bureau).
func construire() -> void:
	_voix_lettres = bool(PinConfig.lire_option("interface", "barre_voix_lettres", true))
	champ = Button.new()
	champ.name = "champ_texte"
	champ.focus_mode = Control.FOCUS_NONE
	champ.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	champ.tooltip_text = Langues.t("barre_ecrire")
	champ.custom_minimum_size = Vector2(cote if etroit else LARGEUR_CHAMP, cote)
	champ.add_theme_stylebox_override("normal", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 10))
	champ.add_theme_stylebox_override("hover", Style.boite(Style.BOUTON, Style.ACCENT, 2, Style.RAYON_PETIT, 10))
	champ.add_theme_stylebox_override("pressed", Style.boite(Style.BOUTON, Style.ACCENT, 2, Style.RAYON_PETIT, 10))
	champ.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	champ.add_to_group(&"au_doigt")
	champ.pressed.connect(func() -> void: touchee.emit())
	var dans := HBoxContainer.new()
	dans.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dans.offset_left = 10
	dans.offset_right = -10
	dans.add_theme_constant_override("separation", 8)
	dans.mouse_filter = Control.MOUSE_FILTER_IGNORE
	champ.add_child(dans)
	var signe := Style.libelle("⌨", 26, Style.ENCRE_2, false)
	signe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	signe.size_flags_horizontal = Control.SIZE_EXPAND_FILL if etroit else Control.SIZE_FILL
	dans.add_child(signe)
	_texte_champ = Style.libelle("", 22, Style.ENCRE_3, false)
	_texte_champ.name = "texte_champ"
	_texte_champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texte_champ.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_texte_champ.clip_text = true
	_texte_champ.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texte_champ.visible = not etroit
	dans.add_child(_texte_champ)

	bulle = PanelContainer.new()
	bulle.name = "bulle_texte"
	bulle.visible = false
	bulle.mouse_filter = Control.MOUSE_FILTER_STOP
	bulle.add_theme_stylebox_override("panel", Style.ombre(Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 12), "flottant", 1))
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	bulle.add_child(colonne)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)
	colonne.add_child(ligne)
	_texte_bulle = Style.libelle("", 32, Style.ENCRE)
	_texte_bulle.name = "texte"
	_texte_bulle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texte_bulle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_texte_bulle.clip_text = true
	ligne.add_child(_texte_bulle)
	ligne.add_child(_bouton("dire", "🔊", dire_le_texte, true))
	ligne.add_child(_bouton("effacer", "✕", vider, false))
	_rangee = HFlowContainer.new()
	_rangee.name = "vignettes"
	_rangee.add_theme_constant_override("h_separation", 10)
	_rangee.add_theme_constant_override("v_separation", 10)
	_rangee.visible = false
	colonne.add_child(_rangee)
	_rafraichir()


func _bouton(nom: String, signe: String, action: Callable, plein: bool) -> Button:
	var b := Style.bouton(signe, 22, plein)
	b.name = nom
	b.custom_minimum_size = Vector2(52, 52)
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
	if champ == null:
		return
	_texte_champ.text = texte if texte != "" else Langues.t("barre_ecrire")
	_texte_champ.add_theme_color_override("font_color", Style.ENCRE if texte != "" else Style.ENCRE_3)
	_texte_bulle.text = texte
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
	bulle.visible = texte != ""
	if bulle.visible:
		_placer_bulle.call_deferred()


## La bulle s'ouvre du côté du bureau, collée au champ, et tient dans la zone du bureau.
func _placer_bulle() -> void:
	if bulle == null or not bulle.is_inside_tree() or not champ.is_inside_tree():
		return
	var z: Rect2 = zone.call() if zone.is_valid() else bulle.get_parent_area_size()
	var largeur := minf(LARGEUR_BULLE, z.size.x - 2.0 * ECART)
	bulle.custom_minimum_size.x = largeur
	bulle.size = Vector2(largeur, 0)
	bulle.reset_size()
	bulle.size.x = largeur
	var s := bulle.get_combined_minimum_size()
	var r := champ.get_global_rect()
	var p := Vector2.ZERO
	match place:
		"haut":
			p = Vector2(r.position.x, z.position.y + ECART)
		"gauche":
			p = Vector2(z.position.x + ECART, r.position.y)
		"droite":
			p = Vector2(z.end.x - ECART - largeur, r.position.y)
		_:
			p = Vector2(r.position.x, z.end.y - ECART - s.y)
	p.x = clampf(p.x, z.position.x + ECART, maxf(z.position.x + ECART, z.end.x - ECART - largeur))
	p.y = clampf(p.y, z.position.y + ECART, maxf(z.position.y + ECART, z.end.y - ECART - s.y))
	bulle.position = p


## Une application ou un dossier garde son icône du bureau ; un picto ou une vidéo est une carte
## (image et mot). La première — celle qu'Entrée prendra — porte le liseré de l'accent.
func _carte(fiche: Dictionary, rang: int) -> Control:
	var carte: Control
	if fiche["type"] == "appli":
		var ic: Control = Icone.new()
		ic.preparer(fiche["app"], fiche["nom"], COTE_CARTE - 12, 16, false)
		ic.lancee.connect(func(_id: String) -> void: choisir(rang))
		carte = ic
	else:
		var c: Carte = Carte.new()
		var image: Texture2D = fiche.get("texture")
		var couleur := Style.TRAIT
		if fiche.has("vignette"):
			image = Bibliotheque.texture(fiche["vignette"])
			couleur = Bibliotheque.couleur(fiche["vignette"])
		c.preparer(image, fiche["nom"], couleur, COTE_CARTE, 16, 4)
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
		souligne.custom_minimum_size = Vector2(0, 5)
		souligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre.add_child(souligne)
		return cadre
	return carte


## L'enfant prend la vignette de ce rang : la barre se vide et le bureau donne.
func choisir(rang: int) -> void:
	if rang < 0 or rang >= _propositions.size():
		return
	var fiche: Dictionary = _propositions[rang]
	var complet := Index.est_exact(Index.normaliser(texte), fiche)
	texte = ""
	_rafraichir()
	demandee.emit(fiche, complet)
