## CoccOs V2 — la fenêtre de réglage « Clavier » (panneau de configuration, 07/12).
##
## Reprend scripts/reglages_clavier.gd (V1) : la liste des MOTS À APPRENDRE du jeu « Les mots ».
## Même clé que la V1 : [clavier] mots (PackedStringArray, mots en majuscules, sans doublon).
## Ajouter : le champ et « Ajouter » (ou Entrée). Retirer : chaque mot a son bouton « Retirer »,
## qui demande une confirmation dans la fenêtre (un second appui sur « Confirmer »).
## Enregistré sur-le-champ, comme la V1.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

## Les mots montrés quand l'adulte n'a encore rien enregistré (ceux de la V1).
const MOTS_DEFAUT := ["ISABELLA", "PAPA", "MAMAN"]

const TEXTES := {
	"mots": {"fr": "Mots à apprendre", "en": "Words to learn", "es": "Palabras para aprender"},
	"mots_aide": {"fr": "Les mots que l'enfant tape dans le jeu « Les mots ».",
		"en": "The words the child types in the “Words” game.",
		"es": "Las palabras que el niño escribe en el juego « Las palabras »."},
	"aucun_mot": {"fr": "La liste est vide : ajoutez un premier mot.", "en": "The list is empty: add a first word.",
		"es": "La lista está vacía: añada una primera palabra."},
	"ajouter_titre": {"fr": "Ajouter un mot", "en": "Add a word", "es": "Añadir una palabra"},
	"nouveau_mot": {"fr": "Nouveau mot…", "en": "New word…", "es": "Palabra nueva…"},
	"ajouter": {"fr": "Ajouter", "en": "Add", "es": "Añadir"},
	"retirer": {"fr": "Retirer", "en": "Remove", "es": "Quitar"},
	"confirmer": {"fr": "Confirmer", "en": "Confirm", "es": "Confirmar"},
	"annuler": {"fr": "Annuler", "en": "Cancel", "es": "Cancelar"},
	"deja_la": {"fr": "« %s » est déjà dans la liste.", "en": "« %s » is already in the list.",
		"es": "« %s » ya está en la lista."},
	"ajoute": {"fr": "« %s » est ajouté.", "en": "« %s » has been added.", "es": "« %s » se ha añadido."},
	"retire": {"fr": "« %s » est retiré.", "en": "« %s » has been removed.", "es": "« %s » se ha quitado."},
}

## Le mot dont le retrait attend sa confirmation ("" : aucun).
var a_retirer := ""
var _saisie: LineEdit
var _message: Label
var _dernier_message := ""
var _tape_a_rendre := ""  # ce qui était tapé dans le champ, rendu après un redessin


func construire() -> void:
	section(t("mots"), t("mots_aide"))
	var mots := lire_mots()
	if mots.is_empty():
		aide(t("aucun_mot"))
	var liste := VBoxContainer.new()
	liste.name = "liste"
	liste.add_theme_constant_override("separation", 10)
	contenu.add_child(liste)
	for mot in mots:
		_ligne_mot(liste, mot)

	section(t("ajouter_titre"))
	var r := rangee()
	_saisie = champ("saisie", t("nouveau_mot"), r)
	_saisie.add_to_group(&"au_doigt")
	_saisie.text = _tape_a_rendre
	_tape_a_rendre = ""
	_saisie.text_submitted.connect(func(_texte: String) -> void: ajouter())
	bouton("ajouter", t("ajouter"), ajouter, true, r)
	_message = message()
	_message.text = _dernier_message


## Une ligne de la liste : le mot, puis « Retirer » (ou « Confirmer » / « Annuler » s'il est désigné).
func _ligne_mot(liste: VBoxContainer, mot: String) -> void:
	var ligne := HBoxContainer.new()
	ligne.name = "mot_" + mot
	ligne.add_theme_constant_override("separation", 12)
	liste.add_child(ligne)
	var nom := Style.libelle(mot, 24, Style.ENCRE)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.clip_text = true
	ligne.add_child(nom)
	if mot == a_retirer:
		bouton("confirmer_" + mot, t("confirmer"), retirer.bind(mot), true, ligne)
		bouton("annuler_" + mot, t("annuler"), designer.bind(""), false, ligne)
	else:
		bouton("retirer_" + mot, t("retirer"), designer.bind(mot), false, ligne)


## Désigne le mot à retirer (« Confirmer » apparaît sur sa ligne) ; "" : plus aucun.
func designer(mot: String) -> void:
	a_retirer = mot
	_dernier_message = ""
	_redessiner_en_gardant_la_saisie()


## La liste enregistrée (celle de la V1), ou les mots par défaut.
func lire_mots() -> PackedStringArray:
	var lus: Variant = PinConfig.lire_option("clavier", "mots", PackedStringArray(MOTS_DEFAUT))
	var mots := PackedStringArray()
	for m in lus:
		mots.append(String(m))
	return mots


## Ajoute le mot du champ (en majuscules ; un doublon est signalé, pas ajouté).
func ajouter() -> void:
	var mot := _saisie.text.strip_edges().to_upper()
	if mot == "":
		return
	var mots := lire_mots()
	a_retirer = ""
	if mots.has(mot):
		_dernier_message = t("deja_la") % mot
	else:
		mots.append(mot)
		PinConfig.ecrire_option("clavier", "mots", mots)
		_dernier_message = t("ajoute") % mot
	dessiner()
	_reprendre_la_main.call_deferred()


## Le curseur revient dans le champ (le nouveau, après le redessin), prêt pour le mot suivant.
func _reprendre_la_main() -> void:
	if _saisie and _saisie.is_inside_tree():
		_saisie.grab_focus()


## Retire un mot (après confirmation) et enregistre.
func retirer(mot: String) -> void:
	var mots := lire_mots()
	var i := mots.find(mot)
	if i >= 0:
		mots.remove_at(i)
		PinConfig.ecrire_option("clavier", "mots", mots)
		_dernier_message = t("retire") % mot
	a_retirer = ""
	_redessiner_en_gardant_la_saisie()


func _redessiner_en_gardant_la_saisie() -> void:
	_tape_a_rendre = _saisie.text if _saisie else ""
	dessiner()


# --- Le bureau se reconstruit : le mot désigné et la saisie reviennent ----------------------------

func ce_que_je_montre() -> Dictionary:
	var d := super()
	d["a_retirer"] = a_retirer
	d["saisie"] = _saisie.text if _saisie else ""
	return d


func recevoir_cible(cible: Variant) -> void:
	if cible is Dictionary:
		a_retirer = String(cible.get("a_retirer", ""))
		_tape_a_rendre = String(cible.get("saisie", ""))
		dessiner()
	super(cible)
