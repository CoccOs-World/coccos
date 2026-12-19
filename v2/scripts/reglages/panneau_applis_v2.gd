## CoccOs V2 — la fenêtre de réglage « Logithèque » (panneau de configuration, 07/12).
##
## Portée de l'écran V1 scripts/reglages_applis.gd : toutes les applications ensemble (jeux CoccOs,
## applications externes, applis du téléphone), une recherche (nom + descriptif), un filtre par
## étiquette, et pour chacune sa tuile, son nom, son descriptif et son oui / non « Sur le bureau ».
## « Détails » ouvre sa fiche : le même oui / non (ou l'installation d'une externe), l'icône sur
## l'appareil, ses étiquettes (celles d'origine restent, l'adulte ajoute et retire les siennes).
## En bas : remettre le rangement par défaut (confirmé dans la fenêtre).
## (19/12/2026) En mode parent, en haut : « Obtenir des jeux » (obtenir_jeux_v2.gd), les jeux en paquets
## de la logithèque de coccos.org (DOCS/CDC_logitheque_paquets.md). Hors mode parent : rien de plus.
##
## Mêmes clés que la V1 (rien n'est réécrit ailleurs) :
##   [logitheque] <id>             jeux CoccOs actifs (Registre.est_active / activer)
##   [applis_externes] <id>        externes cochées (AppliExternes.est_active)
##   [logitheque] android_bureau   applis du téléphone choisies (Android.choisies / choisir)
##   [logitheque_etiquettes] <id>  étiquettes ajoutées (Registre.ajouter_etiquette / retirer_etiquette)
##   [bureau_rangement]            rangement de l'enfant (Registre.reinitialiser_rangement)
## Tout ce qui change le bureau émet `bureau_change` ; la fenêtre revient telle quelle
## (fiche ouverte, recherche, étiquette, défilement : ce_que_je_montre / recevoir_cible).
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const Registre := preload("res://scripts/registre_jeux.gd")
const AppliExternes := preload("res://scripts/applis_externes.gd")
const Android := preload("res://scripts/android.gd")
const Raccourcis := preload("res://scripts/raccourcis.gd")
const Pictogramme := preload("res://scripts/pictogramme.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const Paquets := preload("res://v2/scripts/logitheque_paquets.gd")
const ObtenirJeux := preload("res://v2/scripts/reglages/obtenir_jeux_v2.gd")

const COULEUR_TELEPHONE := Color(0.35, 0.45, 0.60)  # donnée : la plaque d'une appli du téléphone (celle de la V1)

const TEXTES := {
	"applis_titre": {"fr": "Les applications", "en": "Apps", "es": "Las aplicaciones"},
	"applis_aide": {"fr": "Choisissez ce que l'enfant trouve sur son bureau. Chaque choix s'applique tout de suite.",
		"en": "Choose what the child finds on the desktop. Each choice applies right away.",
		"es": "Elija lo que el niño encuentra en su escritorio. Cada elección se aplica enseguida."},
	"recherche": {"fr": "Rechercher une application…", "en": "Search for an app…", "es": "Buscar una aplicación…"},
	"etiquettes": {"fr": "Étiquettes", "en": "Labels", "es": "Etiquetas"},
	"toutes": {"fr": "Toutes", "en": "All", "es": "Todas"},
	"aucun_resultat": {"fr": "Aucune application ne correspond.", "en": "No app matches.",
		"es": "Ninguna aplicación coincide."},
	"sur_bureau": {"fr": "Sur le bureau", "en": "On the desktop", "es": "En el escritorio"},
	"details": {"fr": "Détails", "en": "Details", "es": "Detalles"},
	"retour_liste": {"fr": "←  Retour à la logithèque", "en": "←  Back to the apps", "es": "←  Volver a las aplicaciones"},
	"type_coccos": {"fr": "Jeu CoccOs", "en": "CoccOs game", "es": "Juego CoccOs"},
	"type_externe": {"fr": "Application externe", "en": "External app", "es": "Aplicación externa"},
	"type_telephone": {"fr": "Application du téléphone", "en": "Phone app", "es": "Aplicación del teléfono"},
	"note_classeur": {"fr": "Sur ce bureau, Pictos le remplace.", "en": "On this desktop, Pictures replaces it.",
		"es": "En este escritorio, Pictos lo sustituye."},
	"non_installee": {"fr": "Pas encore installée", "en": "Not installed yet", "es": "Aún no instalada"},
	"installer": {"fr": "Installer", "en": "Install", "es": "Instalar"},
	"statut_logitheque": {"fr": "La logithèque du système est ouverte : revenez ici après l'installation.",
		"en": "The system's software centre is open: come back here after installing.",
		"es": "El centro de software del sistema está abierto: vuelva aquí después de instalar."},
	"statut_play_store": {"fr": "La fiche Play Store est ouverte : revenez ici après l'installation.",
		"en": "The Play Store page is open: come back here after installing.",
		"es": "La ficha de Play Store está abierta: vuelva aquí después de instalar."},
	"statut_en_cours": {"fr": "Installation en cours…", "en": "Installing…", "es": "Instalando…"},
	"statut_echec": {"fr": "L'installation n'est pas allée au bout.", "en": "The installation did not finish.",
		"es": "La instalación no terminó."},
	"raccourci": {"fr": "Icône sur l'appareil", "en": "Icon on the device", "es": "Icono en el dispositivo"},
	"raccourci_aide": {"fr": "Pour lancer ce jeu tout droit, depuis le menu de l'appareil ou l'écran d'accueil du téléphone.",
		"en": "To start this game directly from the device menu or the phone's home screen.",
		"es": "Para abrir este juego directamente desde el menú del dispositivo o la pantalla de inicio del teléfono."},
	"raccourci_creer": {"fr": "Créer l'icône", "en": "Create the icon", "es": "Crear el icono"},
	"raccourci_cree": {"fr": "Icône créée : elle est dans le menu des applications.",
		"en": "Icon created: it is in the apps menu.", "es": "Icono creado: está en el menú de aplicaciones."},
	"raccourci_echec": {"fr": "Impossible de créer l'icône.", "en": "The icon could not be created.",
		"es": "No se pudo crear el icono."},
	"raccourci_impossible": {"fr": "Pas possible sur cet appareil.", "en": "Not possible on this device.",
		"es": "No es posible en este dispositivo."},
	"raccourci_android": {"fr": "Confirmez l'ajout sur l'écran du téléphone.",
		"en": "Confirm the addition on the phone's screen.", "es": "Confirme la adición en la pantalla del teléfono."},
	"etiquettes_aide": {"fr": "Elles rangent l'application dans la logithèque. Ajoutez les vôtres ; celles d'origine restent.",
		"en": "They sort the app in this list. Add your own; the original ones stay.",
		"es": "Ordenan la aplicación en esta lista. Añada las suyas; las de origen se quedan."},
	"nouvelle_etiquette": {"fr": "Nouvelle étiquette…", "en": "New label…", "es": "Nueva etiqueta…"},
	"ajouter": {"fr": "Ajouter", "en": "Add", "es": "Añadir"},
	"retirer": {"fr": "Retirer", "en": "Remove", "es": "Quitar"},
	"rangement": {"fr": "Le rangement des jeux", "en": "Where the games are", "es": "El orden de los juegos"},
	"rangement_aide": {"fr": "L'enfant peut glisser un jeu dans un dossier ou l'en sortir. Ceci remet chaque jeu à sa place d'origine.",
		"en": "The child can drag a game into a folder or out of it. This puts every game back in its original place.",
		"es": "El niño puede arrastrar un juego a una carpeta o sacarlo. Esto devuelve cada juego a su sitio original."},
	"rangement_remettre": {"fr": "Remettre le rangement par défaut", "en": "Restore the default layout",
		"es": "Restablecer el orden por defecto"},
	"obtenir_jeux": {"fr": "Obtenir des jeux", "en": "Get games", "es": "Obtener juegos"},
	"obtenir_jeux_aide": {"fr": "Installer d'autres jeux depuis la logithèque de coccos.org, ou retirer ceux installés.",
		"en": "Install more games from the coccos.org library, or remove installed ones.",
		"es": "Instalar más juegos desde la logiteca de coccos.org, o quitar los instalados."},
	"obtenir_jeux_voir": {"fr": "Voir les jeux de la logithèque", "en": "See the library's games", "es": "Ver los juegos de la logiteca"},
	"obtenir_jeux_souci": {"fr": "Un jeu installé n'a pas pu s'ouvrir : voyez la logithèque.",
		"en": "An installed game could not open: see the library.", "es": "Un juego instalado no pudo abrirse: vea la logiteca."},
	"confirmer": {"fr": "Confirmer", "en": "Confirm", "es": "Confirmar"},
	"annuler": {"fr": "Annuler", "en": "Cancel", "es": "Cancelar"},
	"rangement_fait": {"fr": "Rangement par défaut remis.", "en": "Default layout restored.",
		"es": "Orden por defecto restablecido."},
	# Les descriptifs (ceux de la V1, sans le nom qui est déjà écrit au-dessus)
	"desc_pointeur": {"fr": "Explorer la souris librement", "en": "Explore the mouse freely",
		"es": "Explorar el ratón libremente"},
	"desc_ballons": {"fr": "Viser, cliquer, compter", "en": "Aim, click, count", "es": "Apuntar, hacer clic, contar"},
	"desc_ballons_mots": {"fr": "Écouter un mot, trouver son image, puis le lire",
		"en": "Hear a word, find its picture, then read it", "es": "Escuchar una palabra, encontrar su imagen y luego leerla"},
	"desc_lettres": {"fr": "Taper, voir et entendre les lettres", "en": "Type, see and hear the letters",
		"es": "Teclear, ver y oír las letras"},
	"desc_mots": {"fr": "Taper le mot de la vignette", "en": "Type the word of the picture",
		"es": "Escribir la palabra de la viñeta"},
	"desc_chasse": {"fr": "Attraper les lettres au clavier ou à la souris", "en": "Catch the letters with the keyboard or the mouse",
		"es": "Atrapar las letras con el teclado o el ratón"},
	"desc_pousse": {"fr": "Pousser et tirer le pollen vers les bonnes lettres (conçu par Fabrice)",
		"en": "Push and pull the pollen to the right letters (designed by Fabrice)",
		"es": "Empujar y tirar del polen hacia las letras correctas (diseñado por Fabrice)"},
	"desc_puzzle": {"fr": "Reconstituer l'image, pièce après pièce (conçu par Fabrice)",
		"en": "Put the picture back together, piece by piece (designed by Fabrice)",
		"es": "Reconstruir la imagen, pieza a pieza (diseñado por Fabrice)"},
	"desc_tele": {"fr": "Les vidéos choisies par les parents", "en": "Videos chosen by the parents",
		"es": "Los vídeos elegidos por los padres"},
	"desc_tuxpaint": {"fr": "Dessin pour enfants", "en": "Drawing for children", "es": "Dibujo para niños"},
	"desc_gcompris": {"fr": "Activités éducatives", "en": "Educational activities", "es": "Actividades educativas"},
	"desc_tuxmath": {"fr": "Calcul mental", "en": "Mental arithmetic", "es": "Cálculo mental"},
}

## L'état montré (restauré après une reconstruction du bureau).
var _fiche := ""         # id de l'appli dont la fiche est ouverte ("" = la liste)
var _recherche := ""
var _etiquette := ""     # étiquette filtrante ("" = toutes)
var _defile_liste := 0   # le défilement de la liste, retrouvé en revenant d'une fiche
var _annonce := ""       # un message à redire après la reconstruction (clé de TEXTES)
var _vue := ""           # "obtenir" : « Obtenir des jeux » (mode parent) ; "" : la liste ou la fiche

var _applis: Array = []  # les fiches unifiées, relues à chaque dessin
var _liste: VBoxContainer


# --- Le modèle : toutes les applications, toutes familles confondues (comme la V1) -------------

## Fiches unifiées {type, id, nom, description, couleur, picto, etiquettes, installee…}, de A à Z.
func _toutes_les_applis() -> Array:
	var liste := []
	for a in Registre.applis():
		if Registre.existe_ici(a):
			liste.append({"type": "coccos", "id": a["id"], "nom": Apps.nom(a),
				"description": _description(a), "couleur": a["couleur"],
				"picto": a.get("picto", a["id"]), "categorie": a.get("categorie", ""), "icone": a.get("icone", ""),
				"etiquettes": Registre.etiquettes_de(a["id"])})
	for a in AppliExternes.catalogue_plateforme():
		liste.append({"type": "externe", "id": a["id"], "nom": Langues.nom_v1(a["nom_cle"]),
			"description": _description(a), "couleur": a["couleur"], "picto": a.get("picto", a["id"]),
			"etiquettes": Registre.etiquettes_de(a["id"], ["externes"]),
			"catalogue": a, "installee": AppliExternes.est_installee(a)})
	if Android.disponible():
		for entree in Android.applis_lancables():
			var id: String = "tel:" + entree["paquet"]
			liste.append({"type": "telephone", "id": id, "paquet": entree["paquet"],
				"nom": entree["nom"], "description": entree["paquet"], "couleur": COULEUR_TELEPHONE,
				"picto": "", "etiquettes": Registre.etiquettes_de(id, ["téléphone"])})
	liste.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _cle_tri(x["nom"]) < _cle_tri(y["nom"]))
	return liste


func _description(a: Dictionary) -> String:
	var cle: String = "desc_" + a["id"]
	return t(cle) if TEXTES.has(cle) else Langues.nom_v1(a.get("description_cle", ""))  # (un jeu en paquet : sa fiche)


## Clé de tri d'un nom (la règle du bureau V1, scripts/bureau.gd) : minuscules, accents aplanis,
## article initial ignoré.
static func _cle_tri(nom: String) -> String:
	var bas := _normaliser(nom).strip_edges()
	if bas.begins_with("l'") or bas.begins_with("l’"):
		return bas.substr(2)
	var premier := bas.get_slice(" ", 0)
	if bas.contains(" ") and premier in ["le", "la", "les", "un", "une", "des", "mon", "ma", "mes"]:
		return bas.substr(premier.length() + 1)
	return bas


## Texte normalisé pour la recherche : minuscules, accents aplanis.
static func _normaliser(texte: String) -> String:
	const ACCENTS := {"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a", "ä": "a", "î": "i",
		"ï": "i", "ô": "o", "ö": "o", "ù": "u", "û": "u", "ü": "u", "ç": "c", "œ": "oe"}
	var bas := texte.to_lower()
	for accent in ACCENTS:
		bas = bas.replace(accent, ACCENTS[accent])
	return bas


func _visible_au_filtre(appli: Dictionary) -> bool:
	if _etiquette != "" and not (appli["etiquettes"] as Array).has(_etiquette):
		return false
	if _recherche != "":
		var aiguille := _normaliser(_recherche.strip_edges())
		if not _normaliser(appli["nom"]).contains(aiguille) and not _normaliser(appli["description"]).contains(aiguille):
			return false
	return true


## L'appli est-elle sur le bureau de l'enfant ? (selon sa famille)
func _est_sur_bureau(appli: Dictionary) -> bool:
	match appli["type"]:
		"coccos":
			return Registre.est_active(appli["id"])
		"externe":
			return AppliExternes.est_active(appli["id"])
		"telephone":
			return Android.choisies().has(appli["paquet"])
	return false


## Mettre / ôter du bureau : la clé de la V1 de sa famille, puis le bureau se reconstruit.
func _mettre_sur_bureau(appli: Dictionary, actif: bool) -> void:
	match appli["type"]:
		"coccos":
			Registre.activer(appli["id"], actif)
		"externe":
			PinConfig.ecrire_option("applis_externes", appli["id"], actif)
		"telephone":
			Android.choisir(appli["paquet"], appli["nom"], actif)
	bureau_change.emit()


## Une externe pas encore installée n'a pas de oui / non : elle a « Installer ».
func _a_installer(appli: Dictionary) -> bool:
	return appli["type"] == "externe" and not appli.get("installee", false)


func _appli(id: String) -> Dictionary:
	for a in _applis:
		if a["id"] == id:
			return a
	return {}


static func _nom_noeud(id: String) -> String:
	return id.validate_node_name().replace(".", "_")


# --- Le dessin --------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group(ModeParent.GROUPE)
	super()


## Le mode parent s'ouvre ou se ferme : « Obtenir des jeux » apparaît ou s'en va.
func _sur_mode_parent(actif: bool) -> void:
	if not actif:
		_vue = ""
	if contenu:
		dessiner()


func construire() -> void:
	if _vue == "obtenir" and _obtenir_possible():
		_construire_obtenir()
		return
	_vue = ""
	_applis = _toutes_les_applis()
	if _fiche != "" and _appli(_fiche).is_empty():
		_fiche = ""
	if _fiche != "":
		_construire_fiche(_appli(_fiche))
	else:
		_construire_liste()


func _construire_liste() -> void:
	section(t("applis_titre"), t("applis_aide"))
	if _obtenir_possible():
		_section_obtenir()
	var champ_ := champ("recherche", t("recherche"))
	champ_.text = _recherche
	champ_.text_changed.connect(func(texte: String) -> void:
		_recherche = texte
		_remplir_liste())

	# Le filtre par étiquette : celles réellement en usage, avec leur nombre.
	var comptes := {}
	for appli in _applis:
		for e in appli["etiquettes"]:
			comptes[e] = comptes.get(e, 0) + 1
	if _etiquette != "" and not comptes.has(_etiquette):
		_etiquette = ""
	var noms: Array = comptes.keys()
	noms.sort()
	var options := [["", t("toutes")]]
	for e in noms:
		options.append([e, "%s (%d)" % [e, comptes[e]]])
	aide(t("etiquettes"))
	var rang := choix("etiquette", options, _etiquette, func(v: Variant) -> void:
		_etiquette = String(v)
		_remplir_liste())
	for b in rang.get_children():
		b.custom_minimum_size = Vector2(0, 56)
		b.name = "etiquette_" + (_nom_noeud(String(b.get_meta("valeur"))) if b.get_meta("valeur") != "" else "toutes")

	_liste = VBoxContainer.new()
	_liste.name = "liste"
	_liste.add_theme_constant_override("separation", 12)
	contenu.add_child(_liste)
	_remplir_liste()

	separateur()
	_section_rangement()


func _remplir_liste() -> void:
	if _liste == null:
		return
	for enfant in _liste.get_children():
		_liste.remove_child(enfant)
		enfant.queue_free()
	var visibles := 0
	for appli in _applis:
		if _visible_au_filtre(appli):
			_liste.add_child(_carte(appli))
			visibles += 1
	if visibles == 0:
		var vide := Style.libelle(t("aucun_resultat"), 20, Style.ENCRE_2, false)
		vide.name = "aucun"
		vide.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_liste.add_child(vide)


## Une carte : la tuile, le nom, le descriptif ; à droite le oui / non « Sur le bureau » (ou
## « Installer ») et « Détails ».
func _carte(appli: Dictionary) -> Control:
	var sid := _nom_noeud(appli["id"])
	var carte := PanelContainer.new()
	carte.name = "appli_" + sid
	carte.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE_2, Style.TRAIT, 2, Style.RAYON_PETIT, 14))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	carte.add_child(ligne)
	var tuile := _tuile(appli, 72)
	tuile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(tuile)

	var textes := VBoxContainer.new()
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.alignment = BoxContainer.ALIGNMENT_CENTER
	textes.add_theme_constant_override("separation", 4)
	ligne.add_child(textes)
	var nom := Style.libelle(appli["nom"], 24, Style.ENCRE)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textes.add_child(nom)
	var desc := Style.libelle(appli["description"], 18, Style.ENCRE_2, false)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textes.add_child(desc)
	var note := _note(appli)
	if note:
		textes.add_child(note)

	var droite := VBoxContainer.new()
	droite.alignment = BoxContainer.ALIGNMENT_CENTER
	droite.add_theme_constant_override("separation", 8)
	ligne.add_child(droite)
	if _a_installer(appli):
		var b := bouton("installer_" + sid, t("installer"), func() -> void: pass, true, droite)
		b.size_flags_horizontal = Control.SIZE_FILL
		var statut := note if note else Style.libelle("", 16, Style.ALERTE, false)
		b.pressed.connect(_installer.bind(appli["catalogue"], statut, b))
	else:
		var titre := Style.libelle(t("sur_bureau"), 16, Style.ENCRE_2, false)
		droite.add_child(titre)
		var rang := choix("bureau_" + sid, [[true, t("oui")], [false, t("non")]], _est_sur_bureau(appli),
			func(v: Variant) -> void: _mettre_sur_bureau(appli, bool(v)), droite)
		for b in rang.get_children():
			b.custom_minimum_size = Vector2(96, 56)
		rang.custom_minimum_size.x = 96 * 2 + 12  # Oui et Non côte à côte, jamais l'un sous l'autre
	var details := bouton("fiche_" + sid, t("details"), _ouvrir_fiche.bind(appli["id"]), false, droite)
	details.size_flags_horizontal = Control.SIZE_FILL
	details.custom_minimum_size = Vector2(0, 56)
	return carte


## La petite ligne sous le descriptif : « Pas encore installée », ou le classeur remplacé.
func _note(appli: Dictionary) -> Label:
	var texte := ""
	var couleur := Style.ENCRE_3
	if _a_installer(appli):
		texte = t("non_installee")
		couleur = Style.ALERTE
	elif Apps.REMPLACES.has(appli["id"]):
		texte = t("note_classeur")
	if texte == "":
		return null
	var l := Style.libelle(texte, 16, couleur, false)
	l.name = "note"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## La tuile d'une appli : son image livrée (res://assets/icones/<picto ou id>.png, comme le bureau),
## l'icône du téléphone si elle a été extraite, sinon une plaque à sa couleur avec son dessin
## (ou son initiale).
func _tuile(appli: Dictionary, taille: int) -> Control:
	var cadre := PanelContainer.new()
	cadre.name = "tuile"
	cadre.custom_minimum_size = Vector2(taille, taille)
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texture: Texture2D = null
	var chemin: String = appli.get("icone", "")
	if chemin == "":
		chemin = "res://assets/icones/%s.png" % appli["picto"]
	if appli["type"] == "coccos" and Apps.texture(chemin) != null:
		texture = Apps.texture(chemin)  # (un jeu en paquet : sa tuile du poste, user://)
	elif appli["type"] == "telephone" and FileAccess.file_exists(Android.chemin_icone(appli["paquet"])):
		var image := Image.load_from_file(Android.chemin_icone(appli["paquet"]))
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	if texture:
		cadre.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var image_ := TextureRect.new()
		image_.name = "image"
		image_.texture = texture
		image_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre.add_child(image_)
		return cadre
	var couleur: Color = appli["couleur"]
	cadre.add_theme_stylebox_override("panel", Style.boite(couleur, couleur.darkened(0.25), 2, int(taille / 4.0), 0))
	if appli["type"] == "telephone" or appli["picto"] == "":
		var initiale := Style.libelle(String(appli["nom"]).left(1).to_upper(), int(taille * 0.5), Color.WHITE)  # donnée : blanc sur la couleur de l'app
		initiale.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre.add_child(initiale)
	else:
		var dessin: Control = Pictogramme.new()
		dessin.id = appli["picto"]
		dessin.couleur = Color.WHITE  # donnée : le dessin blanc sur la couleur de l'app
		dessin.couleur_creux = couleur.darkened(0.25)
		dessin.custom_minimum_size = Vector2(taille * 0.7, taille * 0.7)
		dessin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dessin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cadre.add_child(dessin)
	return cadre


## « Obtenir des jeux » : en mode parent, et pas dans le navigateur (pas de paquets sur le Web).
func _obtenir_possible() -> bool:
	return ModeParent.actif() and not OS.has_feature("web")


## « Obtenir des jeux » (mode parent seulement) : l'entrée de la logithèque de coccos.org.
func _section_obtenir() -> void:
	section(t("obtenir_jeux"), t("obtenir_jeux_aide"))
	if not Paquets.signales.is_empty():
		var m := message("obtenir_souci")
		dire(m, t("obtenir_jeux_souci"), true)
	bouton("voir_jeux", t("obtenir_jeux_voir"), func() -> void:
		_defile_liste = _defile.scroll_vertical if _defile else 0
		_vue = "obtenir"
		dessiner()
		_defiler_a(0), true)
	separateur()


func _construire_obtenir() -> void:
	bouton("retour_liste", t("retour_liste"), func() -> void:
		_vue = ""
		dessiner()
		_defiler_a(_defile_liste))
	var o: Control = ObtenirJeux.new()
	o.bureau_change.connect(func() -> void: bureau_change.emit())
	contenu.add_child(o)


## Un téléchargement est-il en cours ? (la fenêtre ne se redessine pas pendant)
func _telechargement_en_cours() -> bool:
	var o := contenu.get_node_or_null("obtenir_jeux") if contenu else null
	return o != null and o.en_cours()


## Le rangement : un geste de l'adulte, confirmé dans la fenêtre.
func _section_rangement() -> void:
	section(t("rangement"), t("rangement_aide"))
	var r := rangee()
	var remettre := bouton("rangement", t("rangement_remettre"), func() -> void: pass, false, r)
	var confirmer := bouton("rangement_confirmer", t("confirmer"), func() -> void: pass, true, r)
	var annuler := bouton("rangement_annuler", t("annuler"), func() -> void: pass, false, r)
	confirmer.visible = false
	annuler.visible = false
	var m := message("rangement_message")
	remettre.pressed.connect(func() -> void:
		confirmer.visible = true
		annuler.visible = true
		dire(m, ""))
	annuler.pressed.connect(func() -> void:
		confirmer.visible = false
		annuler.visible = false)
	confirmer.pressed.connect(func() -> void:
		Registre.reinitialiser_rangement()
		confirmer.visible = false
		annuler.visible = false
		dire(m, t("rangement_fait"))
		_annonce = "rangement_fait"
		bureau_change.emit())
	if _annonce == "rangement_fait":
		dire(m, t("rangement_fait"))
		_annonce = ""


# --- La fiche d'une application -----------------------------------------------------------------

func _ouvrir_fiche(id: String) -> void:
	_defile_liste = _defile.scroll_vertical if _defile else 0
	_fiche = id
	dessiner()
	_defiler_a(0)


func _fermer_fiche() -> void:
	_fiche = ""
	dessiner()
	_defiler_a(_defile_liste)


func _defiler_a(y: int) -> void:
	if _defile:
		(func() -> void: _defile.scroll_vertical = y).call_deferred()


func _construire_fiche(appli: Dictionary) -> void:
	var sid := _nom_noeud(appli["id"])
	bouton("retour_liste", t("retour_liste"), _fermer_fiche)

	var entete := rangee()
	entete.name = "fiche_" + sid
	entete.add_theme_constant_override("separation", 20)
	entete.add_child(_tuile(appli, 110))
	var titres := VBoxContainer.new()
	titres.alignment = BoxContainer.ALIGNMENT_CENTER
	titres.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titres)
	var nom := Style.libelle(appli["nom"], 30, Style.ENCRE)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	titres.add_child(nom)
	var genre := t("type_" + appli["type"])
	if appli["type"] == "coccos" and appli.get("categorie", "") != "":
		genre += " · " + Langues.t("famille_" + appli["categorie"])
	var g := Style.libelle(genre, 18, Style.ENCRE_2, false)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	titres.add_child(g)
	var desc := aide(appli["description"])
	desc.add_theme_font_size_override("font_size", 20)
	desc.add_theme_color_override("font_color", Style.ENCRE)

	# Sur le bureau (ou l'installation d'une externe).
	if _a_installer(appli):
		section(t("non_installee"))
		var statut := message("statut")
		var b := bouton("installer_" + sid, t("installer"), func() -> void: pass, true)
		b.pressed.connect(_installer.bind(appli["catalogue"], statut, b))
	else:
		section(t("sur_bureau"), t("note_classeur") if Apps.REMPLACES.has(appli["id"]) else "")
		choix("bureau_" + sid, [[true, t("oui")], [false, t("non")]], _est_sur_bureau(appli),
			func(v: Variant) -> void: _mettre_sur_bureau(appli, bool(v)))

	# L'icône sur l'appareil (jeux CoccOs, là où c'est possible).
	if appli["type"] == "coccos" and Raccourcis.possible():
		section(t("raccourci"), t("raccourci_aide"))
		var id: String = appli["id"]
		var nom_appli: String = appli["nom"]
		var creer := bouton("raccourci", t("raccourci_creer"), func() -> void: pass)
		var m := message("raccourci_message")
		creer.pressed.connect(func() -> void:
			var cle := String(Raccourcis.creer(id, nom_appli)).trim_prefix("logitheque_")
			dire(m, t(cle), cle != "raccourci_cree" and cle != "raccourci_android"))

	# Les étiquettes : celles d'origine (fixes), celles de l'adulte (retirables), et en ajouter.
	section(t("etiquettes"), t("etiquettes_aide"))
	var rang := HFlowContainer.new()
	rang.name = "etiquettes"
	rang.add_theme_constant_override("h_separation", 10)
	rang.add_theme_constant_override("v_separation", 10)
	contenu.add_child(rang)
	var ajouts: Array = Registre.etiquettes_ajoutees(appli["id"])
	for e in appli["etiquettes"]:
		if ajouts.has(e):
			var b := Style.bouton(e + "  ✕", 20, false)
			b.name = "retirer_" + _nom_noeud(e)
			b.tooltip_text = t("retirer")
			b.custom_minimum_size = Vector2(0, 56)
			b.add_to_group(&"au_doigt")
			b.pressed.connect(func() -> void:
				Registre.retirer_etiquette(appli["id"], e)
				_redessiner())
			rang.add_child(b)
		else:
			var l := Style.libelle(e, 20, Style.ENCRE_2, false)
			l.name = "etiquette_" + _nom_noeud(e)
			l.custom_minimum_size = Vector2(0, 56)
			l.add_theme_stylebox_override("normal", Style.boite(Style.SURFACE_2, Style.TRAIT_DOUX, 1, Style.RAYON, 14))
			rang.add_child(l)
	var r := rangee()
	var saisie := champ("nouvelle_etiquette", t("nouvelle_etiquette"), r)
	var ajouter := func() -> void:
		if saisie.text.strip_edges() == "":
			return
		Registre.ajouter_etiquette(appli["id"], saisie.text)
		_redessiner()
	bouton("ajouter_etiquette", t("ajouter"), ajouter, true, r)
	saisie.text_submitted.connect(func(_texte: String) -> void: ajouter.call())


## Redessine en gardant le défilement (une étiquette ajoutée ou retirée).
func _redessiner() -> void:
	var y := _defile.scroll_vertical if _defile else 0
	dessiner()
	_defiler_a(y)


# --- L'installation d'une externe (jamais de terminal : pkexec/apt, ou la fiche Play Store) -----

func _installer(catalogue: Dictionary, statut: Label, b: Button) -> void:
	var pid: int = AppliExternes.installer(catalogue)
	if pid == -1:
		dire(statut, t("statut_play_store" if OS.has_feature("android") else "statut_logitheque"))
		return
	b.disabled = true
	dire(statut, t("statut_en_cours"))
	while OS.is_process_running(pid):
		await get_tree().create_timer(2.0).timeout
		if not is_instance_valid(statut):
			return  # la fenêtre a été fermée pendant l'installation
	if not is_instance_valid(statut):
		return
	if AppliExternes.est_installee(catalogue):
		_redessiner()
		bureau_change.emit()
	else:
		dire(statut, t("statut_echec"), true)
		b.disabled = false


## Au retour du Play Store (Android) : le statut de l'appli fraîchement installée se met à jour.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_IN and OS.has_feature("android") and contenu \
			and not _telechargement_en_cours():
		_redessiner()


# --- Le bureau se reconstruit : la fenêtre revient telle quelle ---------------------------------

func ce_que_je_montre() -> Dictionary:
	var c := super.ce_que_je_montre()
	c["fiche"] = _fiche
	c["recherche"] = _recherche
	c["etiquette"] = _etiquette
	c["defile_liste"] = _defile_liste
	c["vue"] = _vue
	if _annonce != "":
		c["annonce"] = _annonce
	return c


func recevoir_cible(cible: Variant) -> void:
	if cible is Dictionary:
		_fiche = String(cible.get("fiche", _fiche))
		_recherche = String(cible.get("recherche", _recherche))
		_etiquette = String(cible.get("etiquette", _etiquette))
		_defile_liste = int(cible.get("defile_liste", _defile_liste))
		_annonce = String(cible.get("annonce", ""))
		_vue = String(cible.get("vue", _vue))
		dessiner()
	super.recevoir_cible(cible)
