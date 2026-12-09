## CoccOs V2 — une fiche comme un DOCUMENT, dans sa propre fenêtre du bureau (Freddy, 09/12/2026 :
## « j'aimerais que les fiches aient leur objet autonome, comme un document »).
##
## La barre de texte, une carte de Pictos ou une fiche créée ouvrent ici, sans passer par Pictos.
## Une fenêtre par fiche (id « fiche:<id> ») ; précédente / suivante feuillettent la liste d'où l'on
## vient, dans la même fenêtre, qui prend le nom de la fiche montrée. « Ses dossiers » ouvre Pictos.
extends Control

const Fiche := preload("res://v2/scripts/explorateur/fiche_v2.gd")
const Source := preload("res://v2/scripts/explorateur/source_pictos.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")

## Un dossier de la fiche est demandé : le bureau ouvre Pictos dessus.
signal aller_dossier(tag: String)
## La fenêtre montre une autre fiche : le bureau change son titre.
signal titre_change(titre: String)

var id := ""
var liste: Array = []
var dire: bool = PinConfig.lire_option("v2", "dire_en_ouvrant", true)
var fiche: Control = null
var _source


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_source = Source.new()
	# Posée au tour suivant : le bureau passe d'abord sa cible (liste, silence) juste après l'ajout.
	_poser.call_deferred()


func _poser() -> void:
	if fiche:
		remove_child(fiche)
		fiche.queue_free()
	fiche = Fiche.new()
	fiche.document = true
	fiche.preparer(_source, id, liste if liste.has(id) else [id], dire)
	fiche.aller_dossier.connect(func(tag: String) -> void: aller_dossier.emit(tag))
	fiche.autre_fiche.connect(montrer)
	add_child(fiche)


## Montre une autre fiche dans cette fenêtre (précédente / suivante).
func montrer(autre: String, silence := false) -> void:
	if Bibliotheque.vignette(autre).is_empty():
		return
	id = autre
	dire = not silence and PinConfig.lire_option("v2", "dire_en_ouvrant", true)
	if fiche != null:
		_poser()
	titre_change.emit(Langues.mot(id))


## Le bureau (barre de texte, Pictos, retour d'un jeu) : {"fiche": id, "liste": [...], "silence": bool}.
func recevoir_cible(cible: Variant) -> void:
	if not cible is Dictionary:
		return
	var nouvelle: Array = (cible.get("liste", liste) as Array).duplicate()
	var autre := String(cible.get("fiche", id))
	var silence: bool = cible.get("silence", false)
	if fiche == null:  # pas encore posée : elle le sera avec ceci
		liste = nouvelle
		if silence:
			dire = false
		if autre != id and not Bibliotheque.vignette(autre).is_empty():
			id = autre
			titre_change.emit(Langues.mot(id))
		return
	if autre == id:
		if nouvelle != liste:
			liste = nouvelle
			var parler := dire
			dire = false
			_poser()
			dire = parler
		return
	liste = nouvelle
	montrer(autre, silence)


func ce_que_je_montre() -> Dictionary:
	return {"fiche": id, "liste": liste.duplicate()}
