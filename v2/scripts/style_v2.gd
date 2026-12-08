## CoccOs V2 — le thème par rôles (v2/PLAN_V2.md, marche 3).
##
## « Aucune règle d'habillage n'écrit une couleur. Elle écrit un RÔLE ; un thème est un jeu de
## valeurs pour ces rôles, et rien d'autre » (DesktOop, RES du 07/12, §5.1). Les treize rôles de
## DesktOop, plus ceux que CoccOs a en propre (la face des vignettes, le jaune des dossiers, la
## croix rouge, le focus jaune de la V1, l'ombre). Un thème de plus = une table de plus.
##
## Ailleurs dans v2/, on n'écrit que Style.<RÔLE>. Seules exceptions : les couleurs qui sont des
## DONNÉES, pas de l'habillage (un drapeau, la couleur propre d'une app, la nature d'un mot) ; elles
## portent la marque « # donnée » sur leur ligne (la preuve de la marche 3 y veille).
##
## Le thème se choisit dans les réglages adulte du bureau ; il s'applique sur-le-champ : le bureau se
## reconstruit et rouvre ses fenêtres là où elles étaient (comme DesktOop recharge sa page).
## Le relief (marche 4) aussi : ombres, halo, soulèvements, dosés « complet / doux / coupé ».
extends RefCounted

const PinConfig := preload("res://scripts/pin_config.gd")

## À l'écran : Jour, Nuit, CoccOs (Freddy, 07/12). « coccos » garde l'allure de la V1 : la prairie,
## les barres de titre dans la couleur de chaque app, titres blancs, la barre des tâches bleu nuit.
const THEMES := ["clair", "sombre", "coccos"]
const DEFAUT := "clair"

## Les rôles, et ce qu'ils habillent.
const ROLES := {
	"BARRE": "barre de titre d'une fenêtre de derrière (chrome)",
	"BARRE_VIVE": "barre de titre de la fenêtre active (chrome-hi)",
	"SURFACE": "corps de fenêtre, panneaux",
	"SURFACE_2": "fond secondaire, en retrait, survol, bouton grisé",
	"TRAIT": "bordures",
	"TRAIT_DOUX": "filets",
	"ENCRE": "texte",
	"ENCRE_2": "texte secondaire, icônes de boutons",
	"ENCRE_3": "légendes, indications",
	"ACCENT": "UN SEUL accent : c'est ici que ça se passe (active, choisi)",
	"SUR_ACCENT": "texte posé sur l'accent",
	"OK": "fait, réussi",
	"ALERTE": "attention",
	# CoccOs
	"BOUTON": "face d'un bouton, d'un champ",
	"CARTE": "face d'une vignette — reste du papier, même au sombre (les dessins sont faits pour)",
	"ENCRE_CARTE": "le mot écrit sur une vignette",
	"DOSSIER": "le jaune des dossiers",
	"FERMER": "la croix rouge des fenêtres (celle de la V1)",
	"SUR_FERMER": "le trait de la croix",
	"FOCUS": "le focus clavier, jaune et épais (celui de la V1, pour notre public)",
	"OMBRE": "la teinte des ombres et des voiles (jamais un gris)",
	"ENCRE_BARRE": "le titre écrit sur une barre de fenêtre",
	"BARRE_TACHES": "la barre des tâches, en bas",
	"ENCRE_TACHES": "l'heure et les noms sur la barre des tâches",
}

const _VALEURS := {
	"clair": {
		"BARRE": "#F3EEDC", "BARRE_VIVE": "#F8EAE0", "SURFACE": "#FAF7EB", "SURFACE_2": "#F3EEDC",
		"TRAIT": "#E6DCC4", "TRAIT_DOUX": "#EFE8D6",
		"ENCRE": "#3D2B1F", "ENCRE_2": "#7A6656", "ENCRE_3": "#8A7766",
		"ACCENT": "#C0392B", "SUR_ACCENT": "#FFFFFF", "OK": "#2E8B57", "ALERTE": "#B4541A",
		"BOUTON": "#FFFDF7", "CARTE": "#FFFDF7", "ENCRE_CARTE": "#3D2B1F", "DOSSIER": "#F2C46D",
		"FERMER": "#D94D40", "SUR_FERMER": "#FFFFFF", "FOCUS": "#FFFF33", "OMBRE": "#3D2B1F",
		"ENCRE_BARRE": "#3D2B1F", "BARRE_TACHES": "#FFFDF7", "ENCRE_TACHES": "#3D2B1F",
	},
	# Sombre (« soir » jusqu'au 07/12) : un brun chaud et sombre (pas un bleu nuit : CoccOs reste du papier et de la terre).
	# Les vignettes gardent leur papier, à peine tamisé ; l'accent s'éclaircit et son encre devient sombre.
	"sombre": {
		"BARRE": "#231C19", "BARRE_VIVE": "#45302B", "SURFACE": "#2B2320", "SURFACE_2": "#362C27",
		"TRAIT": "#54463C", "TRAIT_DOUX": "#3C322C",
		"ENCRE": "#F3EBDD", "ENCRE_2": "#D2C4B3", "ENCRE_3": "#AE9E8F",
		"ACCENT": "#F06A5C", "SUR_ACCENT": "#1E1715", "OK": "#5CC495", "ALERTE": "#E08A4A",
		"BOUTON": "#3A302A", "CARTE": "#F1EADB", "ENCRE_CARTE": "#3D2B1F", "DOSSIER": "#E0B45E",
		"FERMER": "#D9534A", "SUR_FERMER": "#FFFFFF", "FOCUS": "#FFFF33", "OMBRE": "#000000",
		"ENCRE_BARRE": "#F3EBDD", "BARRE_TACHES": "#1A1412", "ENCRE_TACHES": "#F3EBDD",
	},
	# CoccOs : les couleurs de la V1 (fenetre.gd, ui_style.gd, bureau.gd). Les barres de titre prennent la
	# couleur de l'app (BARRE_DE_L_APP) ; BARRE et BARRE_VIVE ne servent qu'à défaut de couleur.
	"coccos": {
		"BARRE": "#7C8597", "BARRE_VIVE": "#5D6987", "SURFACE": "#FAF8ED", "SURFACE_2": "#F1EEE2",
		"TRAIT": "#E2DCCB", "TRAIT_DOUX": "#ECE8DB",
		"ENCRE": "#33302B", "ENCRE_2": "#6B655B", "ENCRE_3": "#857E72",
		"ACCENT": "#C0392B", "SUR_ACCENT": "#FFFFFF", "OK": "#2E8B57", "ALERTE": "#B4541A",
		"BOUTON": "#FFFFFF", "CARTE": "#FFFDF7", "ENCRE_CARTE": "#3D2B1F", "DOSSIER": "#F2C46D",
		"FERMER": "#D94D40", "SUR_FERMER": "#FFFFFF", "FOCUS": "#FFFF33", "OMBRE": "#000000",
		"ENCRE_BARRE": "#FFFFFF", "BARRE_TACHES": "#212B47", "ENCRE_TACHES": "#FFFFFF",
	},
}
## Les thèmes dont la barre de titre prend la couleur de l'app.
const BARRE_APP := ["coccos"]

## Le fond d'écran déclare trois choses (DesktOop §5.2) : lui-même, l'encre des libellés d'icônes
## posés dessus et leur ombre. L'encre d'un libellé dépend DU FOND, pas du thème.
## « auto » (le seul pour l'instant) prend le fond qui va avec le thème.
## Un fond peut aussi être une image (« image »), posée en mode couvrir sur sa couleur de repli.
const FONDS := {
	"papier": {"fond": "#F0EDE1", "encre": "#3D2B1F", "ombre": "#FFFDF7"},
	"soiree": {"fond": "#1F1916", "encre": "#F3EBDD", "ombre": "#000000"},
	"prairie": {"fond": "#E6F0DB", "encre": "#FFFFFF", "ombre": "#1A1F1A",
		"image": "res://assets/backgrounds/fond_prairie.png"},
}
const FOND_DU_THEME := {"clair": "papier", "sombre": "soiree", "coccos": "prairie"}

const RAYON := 22
const RAYON_PETIT := 14

## Le relief et les mouvements (marche 4) : une stimulation, que l'adulte dose ou coupe.
##   complet : les trois ombres, le halo de la fenêtre active, les tuiles qui se soulèvent ;
##   doux    : ombres et soulèvements de moitié, halo discret ;
##   coupe   : à plat — aucune ombre, aucun halo, rien ne bouge.
## Ce qui DIT quelque chose reste dans les trois : la bordure et le voile de la fenêtre active.
const RELIEFS := ["complet", "doux", "coupe"]
const RELIEF_DEFAUT := "complet"
const _FORCE_RELIEF := {"complet": 1.0, "doux": 0.5, "coupe": 0.0}
## Les trois ombres, chacune en deux couches (DesktOop §5.3) : [flou, décalage, opacité au clair].
## La courte et nette se pose sur l'objet ; la longue et diffuse sur un panneau derrière lui.
const OMBRES := {
	"tuile": [[3, Vector2(0, 1), 0.12], [12, Vector2(0, 6), 0.16]],
	"flottant": [[6, Vector2(0, 2), 0.16], [34, Vector2(0, 16), 0.24]],
	"fenetre": [[10, Vector2(0, 4), 0.20], [42, Vector2(0, 18), 0.30]],
}
## Le halo d'accent de la fenêtre active : [flou, opacité].
const HALO := [12, 0.30]
## Tout ce qui se soulève ou bascule : 0,15 s, sans rebond.
const DUREE := 0.15

static var theme := DEFAUT
static var relief := RELIEF_DEFAUT

static var BARRE: Color
static var BARRE_VIVE: Color
static var SURFACE: Color
static var SURFACE_2: Color
static var TRAIT: Color
static var TRAIT_DOUX: Color
static var ENCRE: Color
static var ENCRE_2: Color
static var ENCRE_3: Color
static var ACCENT: Color
static var SUR_ACCENT: Color
static var OK: Color
static var ALERTE: Color
static var BOUTON: Color
static var CARTE: Color
static var ENCRE_CARTE: Color
static var DOSSIER: Color
static var FERMER: Color
static var SUR_FERMER: Color
static var FOCUS: Color
static var OMBRE: Color

static var ENCRE_BARRE: Color
static var BARRE_TACHES: Color
static var ENCRE_TACHES: Color
static var BARRE_DE_L_APP := false

static var FOND_ECRAN: Color
static var FOND_IMAGE := ""
static var ENCRE_ICONE: Color
static var OMBRE_ICONE: Color

static var _pose := false


## Dès que le script est chargé, les rôles ont leurs valeurs (le thème enregistré).
static func _static_init() -> void:
	poser()


## Le thème enregistré par l'adulte (ou le défaut).
static func theme_enregistre() -> String:
	var t: String = PinConfig.lire_option("v2", "theme", DEFAUT)
	if t == "soir":
		t = "sombre"  # le nom du 07/12 matin
	return t if THEMES.has(t) else DEFAUT


## Pose les valeurs d'un thème dans les rôles. N'enregistre rien (c'est le bureau qui le fait).
static func appliquer(nom: String) -> void:
	if not THEMES.has(nom):
		push_warning("Style V2 : thème inconnu « %s », on garde « %s »." % [nom, DEFAUT])
		nom = DEFAUT
	theme = nom
	var table: Dictionary = _VALEURS[nom]
	BARRE = Color(table["BARRE"])
	BARRE_VIVE = Color(table["BARRE_VIVE"])
	SURFACE = Color(table["SURFACE"])
	SURFACE_2 = Color(table["SURFACE_2"])
	TRAIT = Color(table["TRAIT"])
	TRAIT_DOUX = Color(table["TRAIT_DOUX"])
	ENCRE = Color(table["ENCRE"])
	ENCRE_2 = Color(table["ENCRE_2"])
	ENCRE_3 = Color(table["ENCRE_3"])
	ACCENT = Color(table["ACCENT"])
	SUR_ACCENT = Color(table["SUR_ACCENT"])
	OK = Color(table["OK"])
	ALERTE = Color(table["ALERTE"])
	BOUTON = Color(table["BOUTON"])
	CARTE = Color(table["CARTE"])
	ENCRE_CARTE = Color(table["ENCRE_CARTE"])
	DOSSIER = Color(table["DOSSIER"])
	FERMER = Color(table["FERMER"])
	SUR_FERMER = Color(table["SUR_FERMER"])
	FOCUS = Color(table["FOCUS"])
	OMBRE = Color(table["OMBRE"])
	ENCRE_BARRE = Color(table["ENCRE_BARRE"])
	BARRE_TACHES = Color(table["BARRE_TACHES"])
	ENCRE_TACHES = Color(table["ENCRE_TACHES"])
	BARRE_DE_L_APP = BARRE_APP.has(nom)
	var fond: Dictionary = FONDS[FOND_DU_THEME[nom]]
	FOND_IMAGE = fond.get("image", "")
	FOND_ECRAN = Color(fond["fond"])
	ENCRE_ICONE = Color(fond["encre"])
	OMBRE_ICONE = Color(fond["ombre"])
	_pose = true


## À l'ouverture : le thème et le relief enregistrés, une seule fois.
static func poser() -> void:
	if not _pose:
		appliquer(theme_enregistre())
		appliquer_relief(relief_enregistre())


static func relief_enregistre() -> String:
	var r: String = PinConfig.lire_option("v2", "relief", RELIEF_DEFAUT)
	return r if RELIEFS.has(r) else RELIEF_DEFAUT


static func appliquer_relief(nom: String) -> void:
	relief = nom if RELIEFS.has(nom) else RELIEF_DEFAUT


## 1 en relief complet, 0,5 en doux, 0 coupé.
static func force_relief() -> float:
	return _FORCE_RELIEF[relief]


## Pose une ombre (couche 0 : courte et nette ; 1 : longue et diffuse) sur une boîte.
## Teintée par le thème : brun au clair, vrai noir plus dense au sombre. Rien si le relief est coupé.
static func ombre(boite_: StyleBoxFlat, niveau: String, couche := 0) -> StyleBoxFlat:
	var f := force_relief()
	var def: Array = OMBRES[niveau][couche]
	if f <= 0.0:
		boite_.shadow_size = 0
		return boite_
	boite_.shadow_size = maxi(1, roundi(def[0] * f))
	boite_.shadow_offset = def[1] * f
	var opacite: float = def[2] * (1.8 if theme == "sombre" else (1.3 if theme == "coccos" else 1.0)) * (1.0 if f >= 1.0 else 0.75)
	boite_.shadow_color = Color(OMBRE, minf(opacite, 0.65))
	return boite_


## Le halo d'accent de la fenêtre active (flou 0 : pas de halo).
static func halo() -> Dictionary:
	var f := force_relief()
	return {"flou": roundi(HALO[0] * f), "couleur": Color(ACCENT, HALO[1] * (1.0 if f >= 1.0 else 0.7))}


## De combien se soulève ce qui est survolé à la souris (4 px pour une tuile, 2 pour un bouton).
static func soulevement(pixels: float) -> float:
	return pixels * force_relief()


## La valeur d'un rôle dans un thème donné (pour les preuves et l'aperçu des réglages).
static func valeur(nom_theme: String, role: String) -> Color:
	return Color(_VALEURS.get(nom_theme, {}).get(role, "#FF00FF"))


static func valeurs(nom_theme: String) -> Dictionary:
	return _VALEURS.get(nom_theme, {})


## Une boîte arrondie : fond, bord, rayon, marge intérieure.
static func boite(fond: Color, bord := Color.TRANSPARENT, epaisseur := 0, rayon := RAYON,
		marge := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	s.anti_aliasing = true
	return s


## Un libellé, à la taille voulue ; par défaut dans l'encre du thème.
static func libelle(texte: String, taille := 22, couleur: Variant = null, gras := true) -> Label:
	poser()
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur if couleur is Color else ENCRE)
	if gras:
		l.add_theme_constant_override("outline_size", 0)
		var police := SystemFont.new()
		police.font_names = PackedStringArray(["Nunito", "Quicksand", "Comfortaa", "Ubuntu", "sans-serif"])
		police.font_weight = 700
		l.add_theme_font_override("font", police)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Un bouton arrondi : plein (l'accent : le choix retenu) ou au repos.
static func bouton(texte: String, taille := 22, plein := false) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", taille)
	habiller(b, plein)
	return b


## Les états d'un bouton selon qu'il est « plein » (l'accent) ou au repos.
static func habiller(b: Button, plein: bool, rayon := RAYON) -> void:
	poser()
	var fond := ACCENT if plein else BOUTON
	var texte := SUR_ACCENT if plein else ENCRE
	b.add_theme_stylebox_override("normal", boite(fond, TRAIT if not plein else fond, 2, rayon, 12))
	b.add_theme_stylebox_override("hover", boite(fond.lerp(SURFACE_2, 0.5) if not plein else fond.lightened(0.06),
		ACCENT, 2, rayon, 12))
	b.add_theme_stylebox_override("pressed", boite(fond.lerp(TRAIT, 0.5) if not plein else fond.darkened(0.08),
		ACCENT, 3, rayon, 12))
	# Le focus clavier se voit toujours : le jaune épais de la V1.
	b.add_theme_stylebox_override("focus", boite(Color.TRANSPARENT, FOCUS, 4, rayon, 12))
	# Grisé : la même forme, plus pâle — pas le pavé gris du thème par défaut.
	b.add_theme_stylebox_override("disabled", boite(SURFACE_2, TRAIT, 2, rayon, 12))
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(etat, texte)
	b.add_theme_color_override("font_disabled_color", Color(ENCRE, 0.3))


## Le contraste entre deux couleurs (WCAG) : 4,5 pour un texte courant, 3 pour un grand.
static func contraste(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance()
	var lb := b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
