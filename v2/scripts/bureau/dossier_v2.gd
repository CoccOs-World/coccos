## CoccOs V2 — le contenu de la fenêtre d'un dossier du bureau (souris, clavier…) (marche 5).
## Les jeux du dossier, en tuiles ; un appui lance le jeu, un glissé hors de la fenêtre le ressort sur
## le bureau (comme en V1). Un dossier vidé le dit (il reste une cible pour y reglisser un jeu).
extends VBoxContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Icone := preload("res://v2/scripts/bureau/icone_v2.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")

signal lancer(id: String)
## Un jeu glissé hors de la fenêtre : le bureau le ressort (ou le range dans un autre dossier).
signal sortir(id: String, point: Vector2)
## Un jeu du dossier en train d'être glissé (pour la case montrée sur le bureau).
signal glisse(id: String, coin: Vector2, fini: bool)
## (mode parent) Le dossier a été remis comme au départ : le bureau repose ses icônes.
signal rangement_change

var categorie := ""
## Là où une icône prise est portée pendant le glissé (le bureau le donne), au-dessus des fenêtres.
var porteur: Control = null


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_to_group(ModeParent.GROUPE)
	redessiner()


func _sur_mode_parent(_actif: bool) -> void:
	if is_inside_tree():
		redessiner()


## (mode parent) « Réinitialiser le dossier » : un premier appui demande confirmation, le second agit.
func reinitialiser(bouton: Button = null) -> void:
	if bouton != null and not bouton.has_meta("confirme"):
		bouton.set_meta("confirme", true)
		bouton.text = Langues.t("parent_reinit_confirmer")
		return
	Registre.reinitialiser_dossier(categorie)
	rangement_change.emit()
	redessiner()


## (mode parent) Verrouille ou déverrouille les icônes du dossier.
func basculer_verrou() -> void:
	Registre.verrouiller(categorie, not Registre.est_verrouille(categorie))
	redessiner()


func redessiner() -> void:
	for enfant in get_children():
		remove_child(enfant)  # les nouvelles icônes gardent leur nom
		enfant.queue_free()
	if ModeParent.actif():
		_poser_barre_parent()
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
		ic.deplacable = not Registre.est_verrouille(categorie)
		ic.porteur = porteur
		ic.lancee.connect(func(id: String) -> void: lancer.emit(id))
		ic.glisse.connect(func(id: String, coin: Vector2, fini: bool) -> void: glisse.emit(id, coin, fini))
		ic.lachee.connect(func(id: String, point: Vector2) -> void:
			if get_global_rect().has_point(point):
				redessiner()  # lâché dans sa propre fenêtre : il reprend sa place
			else:
				sortir.emit(id, point))
		grille.add_child(ic)


## La rangée de l'adulte, en haut de la fenêtre (mode parent seulement).
func _poser_barre_parent() -> void:
	var rangee := HFlowContainer.new()
	rangee.name = "barre_parent"
	rangee.add_theme_constant_override("h_separation", 10)
	add_child(rangee)
	var reinit := Style.bouton(Langues.t("parent_reinit"), 18)
	reinit.name = "reinitialiser"
	reinit.add_to_group(&"au_doigt")
	reinit.pressed.connect(func() -> void: reinitialiser(reinit))
	rangee.add_child(reinit)
	var verrou := Style.bouton(Langues.t("parent_deverrouiller") if Registre.est_verrouille(categorie) else Langues.t("parent_verrouiller"), 18)
	verrou.name = "verrou"
	verrou.add_to_group(&"au_doigt")
	verrou.pressed.connect(basculer_verrou)
	rangee.add_child(verrou)


func ce_que_je_montre() -> Dictionary:
	return {}
