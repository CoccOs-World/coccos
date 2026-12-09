## CoccOs V2 — la fenêtre de réglage « Bureau » (panneau de configuration, 07/12).
##
## Portée de l'écran V1 « Réglages de l'interface » (scripts/reglages_interface.gd), aux MÊMES clés
## PinConfig : la barre de texte du bureau et sa voix, la barre des tâches (sa place — propre à la
## V2 —, le bouton de volume, éteindre sous code), les fenêtres et le menu du bureau, l'écran (plein écran, mode tactile),
## et sur Android le bureau du téléphone. Chaque oui / non s'applique et s'enregistre sur-le-champ.
## Propre à la V2 : l'icône Réglages sur le bureau ([v2_bureau] icone_reglages, oui par défaut) ;
## retirée, elle reste dans « Toutes les apps » (sinon plus d'accès aux réglages).
##
## Pas repris : les couleurs des fenêtres et le fond du bureau de la V1 — en V2, c'est la fenêtre
## « Thème » (Jour / Nuit / CoccOs) qui les remplace.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const TailleInterface := preload("res://v2/scripts/taille_interface.gd")
const Tactile := preload("res://scripts/tactile.gd")
const Android := preload("res://scripts/android.gd")

const TEXTES := {
	"barre_titre": {
		"fr": "La barre de texte du bureau",
		"en": "The desktop text bar",
		"es": "La barra de texto del escritorio",
	},
	"barre_aide": {
		"fr": "L'enfant écrit un mot, les vignettes qui vont avec arrivent.",
		"en": "The child types a word and the matching pictures appear.",
		"es": "El niño escribe una palabra y aparecen las imágenes que le corresponden.",
	},
	"barre_bureau": {
		"fr": "Montrer la barre de texte",
		"en": "Show the text bar",
		"es": "Mostrar la barra de texto",
	},
	"barre_voix_lettres": {
		"fr": "La voix dit chaque lettre tapée",
		"en": "The voice says each letter typed",
		"es": "La voz dice cada letra escrita",
	},
	"taches_titre": {
		"fr": "La barre des tâches",
		"en": "The taskbar",
		"es": "La barra de tareas",
	},
	"taches_aide": {
		"fr": "Où elle se pose, et ce que l'enfant y trouve.",
		"en": "Where it sits, and what the child finds on it.",
		"es": "Dónde se coloca y lo que el niño encuentra en ella.",
	},
	"place_barre": {
		"fr": "Place de la barre",
		"en": "Taskbar position",
		"es": "Posición de la barra",
	},
	"place_aide": {
		"fr": "Sur un côté, les fenêtres ouvertes n'y montrent que leur icône ; le nom vient au survol.",
		"en": "On a side, open windows show only their icon; the name appears on hover.",
		"es": "En un lado, las ventanas abiertas solo muestran su icono; el nombre aparece al pasar el ratón.",
	},
	"taille_interface": {"fr": "Taille de l'interface", "en": "Interface size", "es": "Tamaño de la interfaz"},
	"taille_grande": {"fr": "Grande", "en": "Large", "es": "Grande"},
	"taille_compacte": {"fr": "Compacte", "en": "Compact", "es": "Compacta"},
	"taille_aide": {
		"fr": "Grande : l'interface de l'enfant, pour le doigt et les petits écrans. Compacte : tout un peu plus petit, plus de place pour les fenêtres.",
		"en": "Large: the child's interface, for fingers and small screens. Compact: everything a little smaller, more room for windows.",
		"es": "Grande: la interfaz del niño, para el dedo y las pantallas pequeñas. Compacta: todo un poco más pequeño, más espacio para las ventanas.",
	},
	"place_bas": {"fr": "En bas", "en": "Bottom", "es": "Abajo"},
	"place_haut": {"fr": "En haut", "en": "Top", "es": "Arriba"},
	"place_gauche": {"fr": "À gauche", "en": "Left", "es": "Izquierda"},
	"place_droite": {"fr": "À droite", "en": "Right", "es": "Derecha"},
	"bouton_volume": {
		"fr": "Bouton de volume pour l'enfant",
		"en": "Volume button for the child",
		"es": "Botón de volumen para el niño",
	},
	"eteindre_sous_pin": {
		"fr": "Le bouton Éteindre demande le code",
		"en": "The Shut down button asks for the code",
		"es": "El botón Apagar pide el código",
	},
	"icones_titre": {
		"fr": "Les icônes du bureau",
		"en": "The desktop icons",
		"es": "Los iconos del escritorio",
	},
	"icone_reglages": {
		"fr": "Icône Réglages sur le bureau",
		"en": "Settings icon on the desktop",
		"es": "Icono de Ajustes en el escritorio",
	},
	"icone_reglages_aide": {
		"fr": "Retirée du bureau, elle reste dans « Toutes les apps ».",
		"en": "Removed from the desktop, it stays in “All apps”.",
		"es": "Quitada del escritorio, sigue en «Todas las apps».",
	},
	"fenetres_titre": {
		"fr": "Les fenêtres et le menu",
		"en": "Windows and menu",
		"es": "Las ventanas y el menú",
	},
	"fenetres_aide": {
		"fr": "Ce que l'enfant peut faire des fenêtres et du bureau.",
		"en": "What the child can do with windows and the desktop.",
		"es": "Lo que el niño puede hacer con las ventanas y el escritorio.",
	},
	"fenetres_deplacables": {
		"fr": "Fenêtres déplaçables par l'enfant",
		"en": "The child can move windows",
		"es": "El niño puede mover las ventanas",
	},
	"menu_contextuel_bureau": {
		"fr": "Menu du bureau (appui long à côté des icônes, en mode tactile)",
		"en": "Desktop menu (long press next to the icons, in touch mode)",
		"es": "Menú del escritorio (pulsación larga junto a los iconos, en modo táctil)",
	},
	"ecran_titre": {
		"fr": "L'écran",
		"en": "The screen",
		"es": "La pantalla",
	},
	"ecran_aide": {
		"fr": "Comment CoccOs occupe l'écran et répond au doigt.",
		"en": "How CoccOs fills the screen and responds to touch.",
		"es": "Cómo CoccOs ocupa la pantalla y responde al dedo.",
	},
	"plein_ecran": {
		"fr": "Plein écran (maintenant et au lancement)",
		"en": "Full screen (now and at startup)",
		"es": "Pantalla completa (ahora y al iniciar)",
	},
	"mode_tactile": {
		"fr": "Mode écran tactile (appui long = clic droit, clavier à l'écran)",
		"en": "Touch screen mode (long press = right click, on-screen keyboard)",
		"es": "Modo pantalla táctil (pulsación larga = clic derecho, teclado en pantalla)",
	},
	"telephone_titre": {
		"fr": "Le téléphone",
		"en": "The phone",
		"es": "El teléfono",
	},
	"telephone_aide": {
		"fr": "Faire de CoccOs le bureau du téléphone (mode kiosque), ou revenir au bureau d'origine.",
		"en": "Make CoccOs the phone's home screen (kiosk mode), or go back to the original one.",
		"es": "Hacer de CoccOs la pantalla de inicio del teléfono (modo quiosco), o volver a la original.",
	},
	"telephone_bouton": {
		"fr": "Choisir le bureau du téléphone…",
		"en": "Choose the phone's home screen…",
		"es": "Elegir la pantalla de inicio del teléfono…",
	},
	"telephone_echec": {
		"fr": "Le réglage du téléphone n'a pas pu s'ouvrir.",
		"en": "The phone setting could not be opened.",
		"es": "No se pudo abrir el ajuste del teléfono.",
	},
}


func construire() -> void:
	# --- La barre de texte du bureau (V1 : scripts/barre/barre_bureau.gd) ---
	section(t("barre_titre"), t("barre_aide"))
	_oui_non("interface", "barre_bureau", not OS.has_feature("android"), true)  # le bureau V2 pose ou retire la barre
	_oui_non("interface", "barre_voix_lettres", true)

	# --- La barre des tâches : le bureau V2 se reconstruit (le bouton apparaît / disparaît) ---
	section(t("taches_titre"), t("taches_aide"))
	_place_barre()
	_oui_non("interface", "bouton_volume", true, true)
	_oui_non("interface", "eteindre_sous_pin", false, true)

	# --- Les icônes du bureau (V2) : l'icône Réglages, que le bureau pose ou retire ---
	section(t("icones_titre"))
	_oui_non("v2_bureau", "icone_reglages", true, true)
	aide(t("icone_reglages_aide"))

	# --- Les fenêtres et le menu du bureau ---
	section(t("fenetres_titre"), t("fenetres_aide"))
	_oui_non("bureau", "fenetres_deplacables", false, true)  # les fenêtres ouvertes suivent (le bureau se reconstruit)
	_oui_non("interface", "menu_contextuel_bureau", false)

	# --- L'écran ---
	section(t("ecran_titre"), t("ecran_aide"))
	_taille_interface()
	_oui_non("interface", "plein_ecran", false, false, _appliquer_plein_ecran)
	_oui_non("interface", "mode_tactile", Tactile.par_defaut())

	# --- Le téléphone (Android seulement) : le réglage système du lanceur par défaut ---
	if Android.disponible():
		section(t("telephone_titre"), t("telephone_aide"))
		bouton("bureau_telephone", t("telephone_bouton"), func() -> void:
			if not Android.ouvrir_reglage_bureau():
				dire(contenu.get_node("message_telephone") as Label, t("telephone_echec"), true))
		message("message_telephone")


## La place de la barre (propre à la V2 : [v2_bureau] barre). Boutons « barre_bas », « barre_haut »…
## Le bureau se reconstruit : la barre change de côté, les fenêtres restent ouvertes.
func _place_barre() -> void:
	var l := Style.libelle(t("place_barre"), 20, Style.ENCRE, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	contenu.add_child(l)
	var actuelle := String(PinConfig.lire_option("v2_bureau", "barre", "bas"))
	var options := []
	for p in ["bas", "haut", "gauche", "droite"]:
		options.append([p, t("place_" + p)])
	choix("barre", options, actuelle, func(v: Variant) -> void:
		PinConfig.ecrire_option("v2_bureau", "barre", String(v))
		bureau_change.emit())
	aide(t("place_aide"))


## (09/12/2026) La taille de l'interface : grande (l'enfant) ou compacte (plus de place).
func _taille_interface() -> void:
	var l := Style.libelle(t("taille_interface"), 20, Style.ENCRE, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	contenu.add_child(l)
	choix("taille_interface", [["grande", t("taille_grande")], ["compacte", t("taille_compacte")]], TailleInterface.choisie(),
		func(v: Variant) -> void:
			TailleInterface.choisir(String(v))
			bureau_change.emit())
	aide(t("taille_aide"))


## Un oui / non sur une clé PinConfig de la V1 : le libellé porte le nom de la clé, les boutons
## « <cle>_true » / « <cle>_false ». `au_bureau` : le bureau V2 doit se reconstruire.
## `ensuite` : une action immédiate de plus (le plein écran).
func _oui_non(section_: String, cle: String, defaut: bool, au_bureau := false, ensuite := Callable()) -> void:
	var actuel := bool(PinConfig.lire_option(section_, cle, defaut))
	interrupteur(cle, t(cle), actuel, func(v: Variant) -> void:
		PinConfig.ecrire_option(section_, cle, bool(v))
		if ensuite.is_valid():
			ensuite.call(bool(v))
		if au_bureau:
			bureau_change.emit())


## Comme la V1 : le plein écran s'applique tout de suite (pas en headless, pour les preuves).
func _appliquer_plein_ecran(actif: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if actif else DisplayServer.WINDOW_MODE_WINDOWED)
