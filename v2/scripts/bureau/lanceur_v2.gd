## CoccOs V2 — le lanceur : tout ce qui se lance, au-dessus du bouton ⠿ de la barre (marche 5).
##
## Deux vues, un choix segmenté en haut : « Par familles » (les familles naissent des apps présentes :
## une famille sans app ne se montre pas) et « De A à Z ». Un appui lance et ferme le lanceur ;
## Échap ou un appui ailleurs le ferme. Il flotte : l'ombre « flottant ».
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Icone := preload("res://v2/scripts/bureau/icone_v2.gd")

signal lancer(id: String)
signal fermeture

const LARGEUR := 620
const HAUTEUR_MAX := 620

var vue := "familles"
## Le côté de la barre : en bas, le lanceur monte du coin bas-gauche ; en haut ou à gauche, il
## descend du coin haut-gauche ; à droite, du coin haut-droit (là où est le bouton ⠿).
var coin := "bas"
## Le bouton qui l'ouvre : un appui dessus ne compte pas comme « ailleurs ».
var bouton_lanceur: Control
var _contenu: VBoxContainer
var _segments := {}


func _ready() -> void:
	name = "lanceur_ouvert"
	add_theme_stylebox_override("panel", Style.ombre(Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 18), "flottant", 1))
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	add_child(pile)
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 8)
	pile.add_child(tete)
	var titre := Style.libelle(Langues.t("lanceur"), 24)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(titre)
	for v in ["familles", "az"]:
		var b := Style.bouton(Langues.t("vue_" + v), 20, v == vue)
		b.name = "vue_" + v
		b.custom_minimum_size = Vector2(0, 48)
		b.add_to_group(&"au_doigt")
		b.pressed.connect(montrer.bind(v))
		tete.add_child(b)
		_segments[v] = b
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.custom_minimum_size = Vector2(LARGEUR, 0)
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(defile)
	_contenu = VBoxContainer.new()
	_contenu.add_theme_constant_override("separation", 16)
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defile.add_child(_contenu)
	montrer(vue)


func montrer(v: String) -> void:
	vue = v
	for cle in _segments:
		Style.habiller(_segments[cle], cle == v)
	for enfant in _contenu.get_children():
		_contenu.remove_child(enfant)
		enfant.queue_free()
	var apps := Apps.lancables()
	if v == "az":
		apps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return Langues.plat(Apps.nom(a)).naturalnocasecmp_to(Langues.plat(Apps.nom(b))) < 0)
		_contenu.add_child(_rangee(apps))
	else:
		for famille in Apps.FAMILLES:
			var siennes := apps.filter(func(a: Dictionary) -> bool: return a["famille"] == famille)
			if siennes.is_empty():
				continue
			var t := Style.libelle(Langues.t("famille_" + famille).to_upper(), 16, Style.ENCRE_3)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_contenu.add_child(t)
			_contenu.add_child(_rangee(siennes))
	_ajuster_taille.call_deferred()


func familles_montrees() -> Array:
	var liste := []
	for f in Apps.FAMILLES:
		if Apps.lancables().any(func(a: Dictionary) -> bool: return a["famille"] == f):
			liste.append(f)
	return liste


func _rangee(apps: Array) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 6)
	r.add_theme_constant_override("v_separation", 10)
	for a in apps:
		var ic: Control = Icone.new()
		ic.preparer(a, Apps.nom(a), 64, 16, false)
		ic.lancee.connect(func(id: String) -> void: lancer.emit(id))
		r.add_child(ic)
	return r


func _ajuster_taille() -> void:
	# Assez haut pour tout montrer (le contenu + l'en-tête et les marges), sans dépasser l'écran.
	var voulue := _contenu.get_combined_minimum_size().y + 36 + 14 + 48
	var dispo: float = get_parent().size.y - 16 if get_parent() is Control else HAUTEUR_MAX
	size = Vector2(LARGEUR + 36, minf(maxf(voulue, 300), minf(HAUTEUR_MAX, dispo)))
	position.y = dispo - size.y - 8 if coin == "bas" else 8.0
	if coin == "droite" and get_parent() is Control:
		position.x = get_parent().size.x - size.x - 10


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		fermeture.emit()
		get_viewport().set_input_as_handled()
		return
	var b := event as InputEventMouseButton
	if b and b.pressed and not get_global_rect().has_point(b.global_position):
		if bouton_lanceur and bouton_lanceur.get_global_rect().has_point(b.global_position):
			return  # le bouton ⠿ referme lui-même
		fermeture.emit()
