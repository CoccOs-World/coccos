## CoccOs V2 — la fenêtre de réglage « Souris » (panneau de configuration, 07/12).
##
## Reprend scripts/reglages_souris.gd (V1) pour ce qui vaut pour TOUT l'OS (les jeux lancés depuis le
## bureau) : la FORME du pointeur (avec son aperçu, dessiné par le curseur de la V1), sa TAILLE et sa
## VITESSE. Mêmes clés que la V1 : [souris] forme_curseur, taille_curseur, vitesse_curseur.
## Enregistré sur-le-champ ; le pointeur le lit à l'ouverture de chaque jeu (curseur.gd), et le
## curseur du bureau V2 le relit tout de suite (« souris_changee » : le bureau refait son curseur).
## Les quatre cases « retours sensoriels du bureau » de la V1 (traînée, fleurs, étoiles, sons des
## clics) ne sont pas reprises : elles ne règlent que le bureau V1, le bureau V2 n'a pas ces effets.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const CurseurOS := preload("res://scripts/effets/curseur.gd")

const FORMES := ["fleche", "main", "abeille", "coccinelle"]
const TAILLES := ["petit", "moyen", "grand"]
const FORME_DEFAUT := "coccinelle"
const VITESSE_MIN := 0.3
const VITESSE_MAX := 1.5

## Un réglage du pointeur a changé : le bureau V2 refait son curseur (sans se reconstruire).
signal souris_changee

const TEXTES := {
	"forme": {"fr": "Forme du pointeur", "en": "Pointer shape", "es": "Forma del puntero"},
	"forme_aide": {"fr": "Pour le bureau et les jeux.", "en": "For the desktop and the games.",
		"es": "Para el escritorio y los juegos."},
	"forme_fleche": {"fr": "Flèche", "en": "Arrow", "es": "Flecha"},
	"forme_main": {"fr": "Main", "en": "Hand", "es": "Mano"},
	"forme_abeille": {"fr": "Abeille", "en": "Bee", "es": "Abeja"},
	"forme_coccinelle": {"fr": "Coccinelle", "en": "Ladybird", "es": "Mariquita"},
	"taille": {"fr": "Taille du pointeur", "en": "Pointer size", "es": "Tamaño del puntero"},
	"taille_aide": {"fr": "Un grand pointeur se suit mieux des yeux.", "en": "A big pointer is easier to follow.",
		"es": "Un puntero grande se sigue mejor con la vista."},
	"taille_petit": {"fr": "Petit", "en": "Small", "es": "Pequeño"},
	"taille_moyen": {"fr": "Moyen", "en": "Medium", "es": "Mediano"},
	"taille_grand": {"fr": "Grand", "en": "Large", "es": "Grande"},
	"vitesse": {"fr": "Vitesse du pointeur", "en": "Pointer speed", "es": "Velocidad del puntero"},
	"vitesse_aide": {"fr": "Ralentir la souris aide les petites mains qui apprennent. 100 % : la vitesse normale de l'ordinateur.",
		"en": "Slowing the mouse helps little hands that are learning. 100 %: the computer's normal speed.",
		"es": "Ralentizar el ratón ayuda a las manos pequeñas que aprenden. 100 %: la velocidad normal del ordenador."},
	"vitesse_web": {"fr": "Sans effet sur la version web.", "en": "No effect on the web version.",
		"es": "Sin efecto en la versión web."},
}


func construire() -> void:
	# --- La forme, chaque bouton montre son pointeur ---
	section(t("forme"), t("forme_aide"))
	var forme: String = PinConfig.lire_option("souris", "forme_curseur", FORME_DEFAUT)
	var options := FORMES.map(func(f: String) -> Array: return [f, t("forme_" + f)])
	var rang := choix("forme", options, forme, func(v: Variant) -> void:
		PinConfig.ecrire_option("souris", "forme_curseur", String(v))
		souris_changee.emit())
	for b: Button in rang.get_children():
		_poser_apercu(b, String(b.get_meta("valeur")))

	# --- La taille (sans réglage : « petit » sur Android, « moyen » sur PC, comme le pointeur) ---
	section(t("taille"), t("taille_aide"))
	var taille: String = PinConfig.lire_option("souris", "taille_curseur",
		CurseurOS.taille_par_defaut(OS.has_feature("android")))
	choix("taille", TAILLES.map(func(x: String) -> Array: return [x, t("taille_" + x)]), taille,
		func(v: Variant) -> void:
			PinConfig.ecrire_option("souris", "taille_curseur", String(v))
			souris_changee.emit())

	# --- La vitesse : de 30 % à 150 % ---
	section(t("vitesse"), t("vitesse_aide"))
	var r := rangee()
	var glissiere := HSlider.new()
	glissiere.name = "vitesse"
	glissiere.min_value = VITESSE_MIN
	glissiere.max_value = VITESSE_MAX
	glissiere.step = 0.05
	glissiere.value = float(PinConfig.lire_option("souris", "vitesse_curseur", 1.0))
	glissiere.custom_minimum_size = Vector2(320, 56)
	glissiere.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glissiere.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glissiere.add_to_group(&"au_doigt")
	r.add_child(glissiere)
	var valeur := Style.libelle(_pourcent(glissiere.value), 22, Style.ENCRE)
	valeur.name = "vitesse_valeur"
	valeur.custom_minimum_size.x = 96
	r.add_child(valeur)
	glissiere.value_changed.connect(func(v: float) -> void:
		valeur.text = _pourcent(v)
		PinConfig.ecrire_option("souris", "vitesse_curseur", v)
		souris_changee.emit())
	aide(t("vitesse_web")).add_theme_color_override("font_color", Style.ENCRE_3)


func _pourcent(v: float) -> String:
	return "%d %%" % roundi(v * 100.0)


## Le pointeur dessiné au-dessus du nom : le curseur de la V1 en aperçu (forme imposée, sans effet
## sur la souris). Une place vide en guise d'icône pousse le nom sous l'aperçu.
func _poser_apercu(b: Button, forme: String) -> void:
	b.custom_minimum_size = Vector2(150, 132)
	var place := Image.create_empty(48, 56, false, Image.FORMAT_RGBA8)
	b.icon = ImageTexture.create_from_image(place)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	var cadre := Control.new()
	cadre.name = "apercu"
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.anchor_left = 0.5
	cadre.anchor_right = 0.5
	cadre.offset_left = -24
	cadre.offset_right = 24
	cadre.offset_top = 12
	cadre.offset_bottom = 68
	b.add_child(cadre)
	var mini: Node2D = CurseurOS.new()
	mini.forme_forcee = forme
	mini.position = Vector2(14, 4)
	mini.scale = Vector2.ONE * 0.62  # taille d'aperçu (comme la V1)
	cadre.add_child(mini)
