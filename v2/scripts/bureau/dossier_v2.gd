## CoccOs V2 — le contenu de la fenêtre d'un dossier du bureau (souris, clavier…) (marche 5).
## Les jeux du dossier, en tuiles ; un appui lance le jeu, un glissé hors de la fenêtre le ressort sur
## le bureau (comme en V1). Un dossier vidé le dit (il reste une cible pour y reglisser un jeu).
extends VBoxContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Icone := preload("res://v2/scripts/bureau/icone_v2.gd")

signal lancer(id: String)
## Un jeu glissé hors de la fenêtre : le bureau le ressort (ou le range dans un autre dossier).
signal sortir(id: String, point: Vector2)
## Un jeu du dossier en train d'être glissé (pour la case montrée sur le bureau).
signal glisse(id: String, coin: Vector2, fini: bool)

var categorie := ""
## Là où une icône prise est portée pendant le glissé (le bureau le donne), au-dessus des fenêtres.
var porteur: Control = null


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	redessiner()


func redessiner() -> void:
	for enfant in get_children():
		remove_child(enfant)  # les nouvelles icônes gardent leur nom
		enfant.queue_free()
	var jeux := Apps.du_dossier(categorie)
	if jeux.is_empty():
		var vide := Style.libelle(Langues.t("dossier_vide"), 22, Style.ENCRE_2)
		vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(vide)
		return
	var grille := HFlowContainer.new()
	grille.add_theme_constant_override("h_separation", 12)
	grille.add_theme_constant_override("v_separation", 16)
	add_child(grille)
	for a in jeux:
		var ic: Control = Icone.new()
		ic.preparer(a, Apps.nom(a), 96, 20, false)
		ic.deplacable = true
		ic.porteur = porteur
		ic.lancee.connect(func(id: String) -> void: lancer.emit(id))
		ic.glisse.connect(func(id: String, coin: Vector2, fini: bool) -> void: glisse.emit(id, coin, fini))
		ic.lachee.connect(func(id: String, point: Vector2) -> void:
			if get_global_rect().has_point(point):
				redessiner()  # lâché dans sa propre fenêtre : il reprend sa place
			else:
				sortir.emit(id, point))
		grille.add_child(ic)


func ce_que_je_montre() -> Dictionary:
	return {}
