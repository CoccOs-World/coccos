## CoccOs V2 — « Obtenir des pictos » (mode parent, DOCS/CDC_mode_parent_pictos.md).
##
## Par-dessus la grille de Pictos : CoccOs lit le catalogue public de la pictOthèque (coccos.org, sans
## compte), puis montre les dossiers et les mots-clés qui apporteraient des pictos que le poste n'a pas
## encore, avec leur nombre. Un appui télécharge tout le dossier (ou tout le mot-clé).
extends PanelContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Distante := preload("res://v2/scripts/pictotheque_distante.gd")

signal fini(nombre: int)
signal ferme

var distante: Node
var catalogue := {}
var _liste: VBoxContainer
var _etat: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", Style.boite(Style.SURFACE, Style.TRAIT, 2, Style.RAYON, 18))
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 10)
	add_child(pile)
	var haut := HBoxContainer.new()
	pile.add_child(haut)
	var titre := Style.libelle(Langues.t("obtenir_titre"), 28)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	haut.add_child(titre)
	var fermer := Style.bouton(Langues.t("fiche_annuler"), 20)
	fermer.name = "fermer"
	fermer.add_to_group(&"au_doigt")
	fermer.pressed.connect(func() -> void: ferme.emit())
	haut.add_child(fermer)
	var aide := Style.libelle(Langues.t("obtenir_aide"), 18, Style.ENCRE_2, false)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pile.add_child(aide)
	_etat = Style.libelle(Langues.t("obtenir_lecture"), 20, Style.ENCRE)
	_etat.name = "etat"
	_etat.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pile.add_child(_etat)
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pile.add_child(defile)
	_liste = VBoxContainer.new()
	_liste.name = "liste"
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 8)
	defile.add_child(_liste)
	distante = Distante.new()
	add_child(distante)
	distante.progression.connect(func(faites: int, total: int) -> void:
		_etat.text = Langues.t("obtenir_progression") % [faites, total])
	if catalogue.is_empty():
		_lire.call_deferred()
	else:
		montrer()


func _lire() -> void:
	catalogue = await distante.lire_catalogue()
	if not is_inside_tree():
		return
	if catalogue.is_empty():
		_etat.text = Langues.t("obtenir_hors_ligne")
		return
	montrer()


## La liste des dossiers et mots-clés qui apporteraient quelque chose.
func montrer() -> void:
	for enfant in _liste.get_children():
		enfant.queue_free()
	var propositions := Distante.propositions(catalogue, Langues.langue)
	_etat.text = Langues.t("obtenir_rien") if propositions.is_empty() else ""
	for p: Dictionary in propositions:
		var rangee := HBoxContainer.new()
		rangee.name = "%s_%s" % [p["genre"], p["tag"]]
		rangee.add_theme_constant_override("separation", 12)
		_liste.add_child(rangee)
		var nom := Style.libelle(("📁 " if p["genre"] == "dossier" else "# ") + String(p["nom"]), 22)
		nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rangee.add_child(nom)
		rangee.add_child(Style.libelle(Langues.t("obtenir_nombre") % p["nombre"], 20, Style.ENCRE_2, false))
		var b := Style.bouton(Langues.t("obtenir_telecharger"), 20, true)
		b.name = "telecharger"
		b.add_to_group(&"au_doigt")
		b.pressed.connect(telecharger.bind({p["genre"]: p["tag"]}))
		rangee.add_child(b)


## Télécharge ce que ce filtre apporterait ({"dossier": tag} ou {"motcle": mot}).
func telecharger(filtre: Dictionary) -> void:
	var ids := Distante.manquantes(catalogue, filtre)
	if ids.is_empty():
		return
	for b in _liste.find_children("telecharger", "Button", true, false):
		(b as Button).disabled = true
	var bilan: Dictionary = await distante.telecharger(catalogue, ids)
	if not is_inside_tree():
		return
	montrer()
	_etat.text = Langues.t("obtenir_fait") % bilan["ok"] + (
		"" if (bilan["echecs"] as Array).is_empty() else " " + Langues.t("obtenir_echecs") % (bilan["echecs"] as Array).size())
	fini.emit(int(bilan["ok"]))
