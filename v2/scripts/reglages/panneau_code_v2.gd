## CoccOs V2 — la fenêtre de réglage « Code adulte » (panneau de configuration, 07/12).
##
## Reprend scripts/change_pin.gd (V1, scène scenes/change_pin.tscn), avec les mêmes vérifications :
##   1. saisir le nouveau code ; « Valider » exige 4 chiffres ;
##   2. le confirmer ; s'il est identique, PinConfig.ecrire_pin() l'enregistre (le PIN partagé avec la
##      V1 : [adulte] pin) ; sinon « les deux codes ne correspondent pas » et tout recommence.
## L'ancien code n'est pas redemandé (comme en V1 : on n'arrive ici qu'après l'avoir tapé).
## Saisie au doigt sur le pavé de la fenêtre (le pavé du verrou des réglages) ou au clavier physique :
## chiffres (rangée du haut, même sans Maj sur AZERTY, ou pavé numérique), retour arrière, Entrée.
## Après un succès, la fenêtre reste ouverte, prête pour un autre changement.
##
## (09/12/2026, DOCS/CDC_mode_parent_pictos.md) La fenêtre devient « Sécurité » : en haut, « Passer en
## mode parent » (les boutons d'administration apparaissent sur les écrans de l'enfant ; il se referme
## seul après 10 minutes sans geste) ; dessous, le changement du code.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const LONGUEUR_CODE := 4

const TEXTES := {
	"mode_parent": {"fr": "Mode parent", "en": "Parent mode", "es": "Modo padres"},
	"mode_parent_aide": {"fr": "Les boutons de l'adulte apparaissent sur les écrans de l'enfant : choisir et retirer des pictos, créer une fiche, obtenir des pictos de la pictOthèque, réinitialiser ou verrouiller un dossier. Il se referme tout seul après 10 minutes sans geste.",
		"en": "The grown-up's buttons appear on the child's screens: choose and remove pictures, create a card, get pictures from the pictOthèque, reset or lock a folder. It closes by itself after 10 minutes without a touch.",
		"es": "Los botones del adulto aparecen en las pantallas del niño: elegir y retirar pictos, crear una ficha, obtener pictos de la pictOthèque, reiniciar o bloquear una carpeta. Se cierra solo tras 10 minutos sin tocar nada."},
	"passer_parent": {"fr": "Passer en mode parent", "en": "Switch to parent mode", "es": "Pasar al modo padres"},
	"terminer_parent": {"fr": "Terminer le mode parent", "en": "End parent mode", "es": "Terminar el modo padres"},
	"parent_ouvert": {"fr": "Le mode parent est ouvert.", "en": "Parent mode is on.", "es": "El modo padres está activado."},
	"changer_code": {"fr": "Changer le code PIN", "en": "Change the PIN code", "es": "Cambiar el código PIN"},
	"nouveau": {"fr": "Choisissez un nouveau code", "en": "Choose a new code", "es": "Elija un código nuevo"},
	"confirme": {"fr": "Confirmez le nouveau code", "en": "Confirm the new code", "es": "Confirme el código nuevo"},
	"aide": {"fr": "4 chiffres. Ce code ouvre les réglages de l'adulte.",
		"en": "4 digits. This code opens the grown-up's settings.",
		"es": "4 cifras. Este código abre los ajustes del adulto."},
	"aide_confirme": {"fr": "Tapez-le une seconde fois.", "en": "Type it a second time.",
		"es": "Escríbalo una segunda vez."},
	"quatre_chiffres": {"fr": "Le code doit faire 4 chiffres.", "en": "The code must have 4 digits.",
		"es": "El código debe tener 4 cifras."},
	"differents": {"fr": "Les deux codes ne correspondent pas. Recommencez.",
		"en": "The two codes do not match. Start again.",
		"es": "Los dos códigos no coinciden. Empiece de nuevo."},
	"succes": {"fr": "Code modifié !", "en": "Code changed!", "es": "¡Código cambiado!"},
	"recommencer": {"fr": "Recommencer", "en": "Start again", "es": "Empezar de nuevo"},
}

## 1 : saisir le nouveau code ; 2 : le confirmer.
var phase := 1
var _saisie := ""
var _code_phase1 := ""
var _titre: Label
var _aide: Label
var _points: Label
var _message: Label
var _etat_parent: Label


## Ouvre le mode parent, ou le termine s'il est ouvert.
func basculer_mode_parent() -> void:
	if ModeParent.actif():
		ModeParent.fermer()
	else:
		ModeParent.ouvrir()


func _sur_mode_parent(_actif: bool) -> void:
	if is_inside_tree():
		_montrer_mode_parent()


func _montrer_mode_parent() -> void:
	var b := contenu.find_child("mode_parent", true, false) as Button
	if b == null:
		return
	var ouvert := ModeParent.actif()
	b.text = t("terminer_parent") if ouvert else t("passer_parent")
	dire(_etat_parent, t("parent_ouvert") if ouvert else "")


func construire() -> void:
	contenu.add_theme_constant_override("separation", 12)  # le pavé tient dans la petite fenêtre
	section(t("mode_parent"), t("mode_parent_aide"))
	var r_parent := rangee()
	bouton("mode_parent", "", basculer_mode_parent, true, r_parent)
	_etat_parent = message("etat_parent")
	_montrer_mode_parent()
	add_to_group(ModeParent.GROUPE)
	separateur()
	section(t("changer_code"))
	_titre = Style.libelle("", 26)
	_titre.name = "titre"
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenu.add_child(_titre)
	_aide = aide("")
	_points = Style.libelle("", 40, Style.ENCRE)
	_points.name = "points"
	_points.custom_minimum_size.y = 52
	contenu.add_child(_points)
	_message = message()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pave := GridContainer.new()
	pave.name = "pave"
	pave.columns = 3
	pave.add_theme_constant_override("h_separation", 12)
	pave.add_theme_constant_override("v_separation", 12)
	pave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	contenu.add_child(pave)
	for touche in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "✓"]:
		var b := Style.bouton(touche, 30, touche == "✓")
		b.custom_minimum_size = Vector2(84, 64)
		b.add_to_group(&"au_doigt")
		b.name = "touche_" + {"⌫": "effacer", "✓": "valider"}.get(touche, touche)
		b.tooltip_text = t("effacer") if touche == "⌫" else (t("valider") if touche == "✓" else "")
		b.pressed.connect(touche_appuyee.bind(touche))
		pave.add_child(b)
	var r := rangee()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	bouton("recommencer", t("recommencer"), recommencer, false, r)
	_montrer()


## Une touche du pavé (ou du clavier) : un chiffre, « ⌫ » (effacer), « ✓ » (valider).
func touche_appuyee(touche: String) -> void:
	match touche:
		"⌫":
			_saisie = _saisie.left(-1)
			dire(_message, "")
		"✓":
			valider()
			return
		_:
			if _saisie.length() >= LONGUEUR_CODE:
				return
			_saisie += touche
			dire(_message, "")
	_montrer()


## Valide la phase en cours (les vérifications de la V1).
func valider() -> void:
	if _saisie.length() != LONGUEUR_CODE:
		dire(_message, t("quatre_chiffres"), true)
		return
	if phase == 1:
		_code_phase1 = _saisie
		_saisie = ""
		phase = 2
		dire(_message, "")
	elif _saisie == _code_phase1:
		PinConfig.ecrire_pin(_saisie)
		_reinitialiser()
		dire(_message, t("succes"))
		_message.add_theme_color_override("font_color", Style.OK)
	else:
		_reinitialiser()
		dire(_message, t("differents"), true)
	_montrer()


## « Recommencer » : la saisie se vide, on revient au nouveau code (rien n'est enregistré).
func recommencer() -> void:
	_reinitialiser()
	dire(_message, "")
	_montrer()


func _reinitialiser() -> void:
	_saisie = ""
	_code_phase1 = ""
	phase = 1


func _montrer() -> void:
	if _titre == null:
		return
	_titre.text = t("nouveau") if phase == 1 else t("confirme")
	_aide.text = t("aide") if phase == 1 else t("aide_confirme")
	_points.text = " ".join(PackedStringArray(range(LONGUEUR_CODE).map(
		func(i: int) -> String: return "●" if i < _saisie.length() else "○")))


# --- Le clavier physique ---------------------------------------------------------------------------

## Chiffres, retour arrière, Entrée — seulement si la fenêtre est visible et devant (la fenêtre active
## du bureau) : un chiffre tapé ailleurs ne vient pas se glisser dans le code.
func _unhandled_key_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if touche == null or not touche.pressed or touche.echo or not is_visible_in_tree() or not _devant():
		return
	var chiffre := chiffre_de_touche(touche)
	if chiffre != "":
		touche_appuyee(chiffre)
	elif touche.keycode == KEY_BACKSPACE:
		touche_appuyee("⌫")
	elif touche.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		touche_appuyee("✓")
	else:
		return
	get_viewport().set_input_as_handled()


## Le chiffre porté par la touche, ou "" (comme la V1) : la position physique prime (sur AZERTY, la
## rangée du haut donne le chiffre sans Maj), pavé numérique avec ou sans verrouillage, puis le
## caractère tapé.
static func chiffre_de_touche(event: InputEventKey) -> String:
	for code in [event.physical_keycode, event.keycode]:
		if code >= KEY_0 and code <= KEY_9:
			return str(code - KEY_0)
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			return str(code - KEY_KP_0)
	if event.unicode >= 48 and event.unicode <= 57:
		return str(event.unicode - 48)
	return ""


## La fenêtre du bureau qui me porte est-elle la fenêtre active ? (Seul, hors bureau : oui.)
func _devant() -> bool:
	var n := get_parent()
	while n != null:
		if "active" in n and n.get("active") is bool:
			return n.get("active")
		n = n.get_parent()
	return true

# Le bureau se reconstruit (changement de thème) : la fenêtre revient au début, sans les chiffres
# tapés — un code à moitié saisi ne se garde nulle part.
