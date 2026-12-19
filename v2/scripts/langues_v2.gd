## CoccOs V2 — les mots de la bibliothèque dans les trois langues (FR | EN | ES).
## Chaque vignette est unique et porte sa traduction (Freddy, 06/12) : l'image et
## sa place ne bougent jamais, seul le mot écrit dessous — et la voix — changent.
##
## Les traductions viennent de pictOthèque (coccos.org), exportées dans
##   res://classeur/bibliotheque/langues/mots.csv        id ; fr ; en ; es
##   res://classeur/bibliotheque/langues/categories.csv  tag ; fr ; en ; es ; tag_en ; tag_es
##   res://classeur/bibliotheque/langues/motscles.csv    fr ; en ; es
##   user://pictotheque/langues/sections.csv            tag ; fr ; en ; es  (titres de section venus du
##                                                      catalogue ; en local, ce sont les mots-clés)
## Un mot sans traduction s'écrit en français : rien ne disparaît.
extends RefCounted

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Voix := preload("res://scripts/voix.gd")
const Lang := preload("res://scripts/lang.gd")

const LANGUES := ["fr", "en", "es"]
const DOSSIER := "res://classeur/bibliotheque/langues"

## Les textes de l'interface V2 (premier jet : ici ; plus tard, dans lang/<code>/textes.xml).
const TEXTES := {
	# Les noms des jeux et des dossiers de la V1 (lang/fr/textes.xml ne les a qu'en français).
	"bureau_app_tele": {"fr": "Ma télé", "en": "My TV", "es": "Mi tele"},
	"bureau_categorie_clavier": {"fr": "Le clavier", "en": "The keyboard", "es": "El teclado"},
	"bureau_categorie_souris": {"fr": "La souris", "en": "The mouse", "es": "El ratón"},
	"bureau_jeu_ballons": {"fr": "Les ballons", "en": "Balloons", "es": "Los globos"},
	"bureau_jeu_ballons_mots": {"fr": "Les ballons-mots", "en": "Word balloons", "es": "Globos de palabras"},
	"bureau_jeu_chasse": {"fr": "La chasse", "en": "The hunt", "es": "La caza"},
	"bureau_jeu_decouverte": {"fr": "Découverte", "en": "Discovery", "es": "Descubrir"},
	"bureau_jeu_lettres": {"fr": "Les lettres", "en": "Letters", "es": "Las letras"},
	"bureau_jeu_mots": {"fr": "Les mots", "en": "Words", "es": "Las palabras"},
	"bureau_jeu_pousse": {"fr": "Pousse-Pollen", "en": "Pollen Push", "es": "Empuja-Polen"},
	"bureau_jeu_puzzle": {"fr": "Le jeu du puzzle", "en": "Puzzle game", "es": "El puzle"},
	"pictos": {"fr": "Pictos", "en": "Pictures", "es": "Pictos"},
	"jeux": {"fr": "Jeux", "en": "Games", "es": "Juegos"},
	"videos": {"fr": "Vidéos", "en": "Videos", "es": "Vídeos"},
	"ecris": {"fr": "Écris un mot…", "en": "Type a word…", "es": "Escribe una palabra…"},
	"bibliotheque": {"fr": "Pictos", "en": "Pictures", "es": "Pictos"},
	"autres_langues": {"fr": "Dans les autres langues", "en": "In the other languages", "es": "En los otros idiomas"},
	"categories": {"fr": "Ses dossiers", "en": "Its folders", "es": "Sus carpetas"},
	"associes": {"fr": "Mots associés", "en": "Related words", "es": "Palabras relacionadas"},
	"rien": {"fr": "Rien ici pour l'instant.", "en": "Nothing here yet.", "es": "Aquí no hay nada por ahora."},
	"aucun": {"fr": "Pas de vignette pour ce mot.", "en": "No picture for this word.", "es": "Ninguna viñeta para esta palabra."},
	"pas_de_video": {"fr": "Pas encore de vidéo : l'adulte en ajoute dans les réglages.",
		"en": "No video yet: a grown-up adds them in the settings.",
		"es": "Todavía no hay vídeos: un adulto los añade en los ajustes."},
	# Les fenêtres (marche 1)
	"fenetre_fermer": {"fr": "Fermer", "en": "Close", "es": "Cerrar"},
	"fenetre_agrandir": {"fr": "Agrandir", "en": "Maximise", "es": "Maximizar"},
	"fenetre_reduire": {"fr": "Réduire", "en": "Minimise", "es": "Minimizar"},
	"fenetre_rendre_taille": {"fr": "Rendre sa taille", "en": "Restore size", "es": "Restaurar el tamaño"},
	"fenetre_taille": {"fr": "Changer la taille", "en": "Resize", "es": "Cambiar el tamaño"},
	# L'explorateur (marche 2)
	"retour": {"fr": "Revenir", "en": "Back", "es": "Atrás"},
	"suivant": {"fr": "Avancer", "en": "Forward", "es": "Adelante"},
	"parent": {"fr": "Dossier du dessus", "en": "Up one folder", "es": "Carpeta de arriba"},
	"accueil": {"fr": "Accueil", "en": "Home", "es": "Inicio"},
	"cherche": {"fr": "Cherche un mot…", "en": "Look for a word…", "es": "Busca una palabra…"},
	"effacer": {"fr": "Effacer", "en": "Clear", "es": "Borrar"},
	"vide": {"fr": "Ce dossier est vide pour l'instant.", "en": "This folder is empty for now.",
		"es": "Esta carpeta está vacía por ahora."},
	"rien_ici": {"fr": "Rien ici ne correspond. Appuie sur Entrée pour chercher partout.",
		"en": "Nothing here matches. Press Enter to look everywhere.",
		"es": "Aquí no hay nada que coincida. Pulsa Intro para buscar en todas partes."},
	"partout": {"fr": "Dans tous les dossiers", "en": "In every folder", "es": "En todas las carpetas"},
	"rien_partout": {"fr": "Rien trouvé.", "en": "Nothing found.", "es": "No se encontró nada."},
	"tape_plus": {"fr": "Tape plus de lettres pour affiner.", "en": "Type more letters to narrow it down.",
		"es": "Escribe más letras para afinar."},
	"deux_lettres": {"fr": "Tape au moins deux lettres pour chercher partout.",
		"en": "Type at least two letters to look everywhere.",
		"es": "Escribe al menos dos letras para buscar en todas partes."},
	"ecouter": {"fr": "Écouter", "en": "Listen", "es": "Escuchar"},
	"precedente": {"fr": "Précédente", "en": "Previous", "es": "Anterior"},
	"suivante": {"fr": "Suivante", "en": "Next", "es": "Siguiente"},
	"ses_dossiers": {"fr": "Ses dossiers", "en": "Its folders", "es": "Sus carpetas"},
	# Les réglages de l'adulte et le thème (marche 3)
	"reglages": {"fr": "Réglages", "en": "Settings", "es": "Ajustes"},
	"code_adulte": {"fr": "Le code de l'adulte", "en": "The grown-up's code", "es": "El código del adulto"},
	"code_faux": {"fr": "Ce n'est pas le bon code.", "en": "That is not the right code.",
		"es": "Ese no es el código correcto."},
	"valider": {"fr": "Valider", "en": "OK", "es": "Aceptar"},
	"theme": {"fr": "Le thème", "en": "Theme", "es": "El tema"},
	"theme_aide": {"fr": "Les couleurs du bureau. Les vignettes gardent leur papier.",
		"en": "The colours of the desktop. Pictures keep their paper.",
		"es": "Los colores del escritorio. Las viñetas conservan su papel."},
	"theme_clair": {"fr": "Jour", "en": "Day", "es": "Día"},
	"theme_sombre": {"fr": "Nuit", "en": "Night", "es": "Noche"},
	"theme_coccos": {"fr": "CoccOs", "en": "CoccOs", "es": "CoccOs"},
	"relief": {"fr": "Relief et mouvements", "en": "Depth and motion", "es": "Relieve y movimiento"},
	"relief_aide": {"fr": "Les ombres, le halo de la fenêtre active, les icônes qui se soulèvent.",
		"en": "Shadows, the glow of the active window, icons that lift.",
		"es": "Las sombras, el halo de la ventana activa, los iconos que se elevan."},
	"relief_complet": {"fr": "Complet", "en": "Full", "es": "Completo"},
	"relief_doux": {"fr": "Doux", "en": "Gentle", "es": "Suave"},
	"relief_coupe": {"fr": "Coupé", "en": "Off", "es": "Apagado"},
	# Le panneau de configuration (07/12)
	"panneau_titre": {"fr": "Panneau de configuration", "en": "Control panel", "es": "Panel de configuración"},
	"panneau_aide": {"fr": "Chaque réglage s'ouvre dans sa fenêtre et s'applique tout de suite.",
		"en": "Each setting opens in its own window and applies right away.",
		"es": "Cada ajuste se abre en su ventana y se aplica enseguida."},
	"panneau_theme": {"fr": "Thème", "en": "Theme", "es": "Tema"},
	"panneau_souris": {"fr": "Souris", "en": "Mouse", "es": "Ratón"},
	"panneau_clavier": {"fr": "Clavier", "en": "Keyboard", "es": "Teclado"},
	"panneau_bureau": {"fr": "Bureau", "en": "Desktop", "es": "Escritorio"},
	"panneau_applis": {"fr": "Logithèque", "en": "Apps", "es": "Aplicaciones"},
	"panneau_tele": {"fr": "Télé", "en": "TV", "es": "Tele"},
	"panneau_espace": {"fr": "Espace famille", "en": "Family space", "es": "Espacio familiar"},
	"panneau_langue": {"fr": "Langue", "en": "Language", "es": "Idioma"},
	"panneau_code": {"fr": "Sécurité", "en": "Security", "es": "Seguridad"},
	"oui": {"fr": "Oui", "en": "Yes", "es": "Sí"},
	"non": {"fr": "Non", "en": "No", "es": "No"},
	# Le bureau (marche 5)
	"lanceur": {"fr": "Toutes les apps", "en": "All apps", "es": "Todas las apps"},
	"vue_familles": {"fr": "Par familles", "en": "By family", "es": "Por familias"},
	"vue_az": {"fr": "De A à Z", "en": "A to Z", "es": "De la A a la Z"},
	"famille_communiquer": {"fr": "Communiquer", "en": "Communicate", "es": "Comunicar"},
	"famille_souris": {"fr": "Jeux de souris", "en": "Mouse games", "es": "Juegos de ratón"},
	"famille_clavier": {"fr": "Jeux de clavier", "en": "Keyboard games", "es": "Juegos de teclado"},
	"famille_regarder": {"fr": "Regarder", "en": "Watch", "es": "Mirar"},
	"famille_autres": {"fr": "Autres", "en": "Others", "es": "Otros"},
	"dossier_vide": {"fr": "Ce dossier est vide. Glisse un jeu dessus pour l'y ranger.",
		"en": "This folder is empty. Drag a game onto it to put it away.",
		"es": "Esta carpeta está vacía. Arrastra un juego encima para guardarlo."},
	"volume": {"fr": "Volume", "en": "Volume", "es": "Volumen"},
	"eteindre": {"fr": "Éteindre", "en": "Shut down", "es": "Apagar"},
	# La langue dans la barre, les réglages en icône (lot A, 07/12)
	"changer_langue": {"fr": "Changer de langue", "en": "Change language", "es": "Cambiar de idioma"},
	"famille_reglages": {"fr": "Pour l'adulte", "en": "For grown-ups", "es": "Para el adulto"},
	# Le mode parent (09/12/2026, DOCS/CDC_mode_parent_pictos.md)
	"parent_bandeau": {"fr": "Mode parent · se referme dans %d min", "en": "Parent mode · closes in %d min",
		"es": "Modo padres · se cierra en %d min"},
	"code_defaut": {"fr": "Code par défaut : %s — pensez à le changer dans Réglages › Sécurité",
		"en": "Default code: %s — remember to change it in Settings › Security",
		"es": "Código por defecto: %s — recuerde cambiarlo en Ajustes › Seguridad"},
	"ses_motscles": {"fr": "Mots-clés", "en": "Keywords", "es": "Palabras clave"},
	"barre_ecrire": {"fr": "Écrire…", "en": "Write…", "es": "Escribir…"},
	"parent_terminer": {"fr": "Terminer", "en": "Finish", "es": "Terminar"},
	"parent_choisir": {"fr": "Choisir", "en": "Choose", "es": "Elegir"},
	"parent_fin_choix": {"fr": "Fini", "en": "Done", "es": "Listo"},
	"parent_retirer": {"fr": "Retirer du jeu (%d)", "en": "Remove from play (%d)", "es": "Quitar del juego (%d)"},
	"parent_remettre": {"fr": "Remettre dans le jeu (%d)", "en": "Put back in play (%d)", "es": "Devolver al juego (%d)"},
	"parent_supprimer": {"fr": "Supprimer nos fiches (%d)", "en": "Delete our cards (%d)", "es": "Borrar nuestras fichas (%d)"},
	"parent_retirees": {"fr": "Pictos retirées (%d)", "en": "Removed pictures (%d)", "es": "Pictos quitados (%d)"},
	"parent_retour_pictos": {"fr": "Retour aux pictos", "en": "Back to pictures", "es": "Volver a los pictos"},
	"parent_vue_retirees": {"fr": "Les pictos retirées du jeu. « Choisir » pour en remettre.",
		"en": "Pictures removed from play. “Choose” to put some back.", "es": "Pictos quitados del juego. «Elegir» para devolverlos."},
	"parent_aucune_retiree": {"fr": "Aucune picto n'est retirée du jeu.", "en": "No picture is removed from play.",
		"es": "Ningún picto está quitado del juego."},
	"fiche_creer": {"fr": "Créer une fiche", "en": "Create a card", "es": "Crear una ficha"},
	"fiche_image": {"fr": "Choisir une image", "en": "Choose a picture", "es": "Elegir una imagen"},
	"fiche_nature": {"fr": "Nature", "en": "Kind", "es": "Naturaleza"},
	"fiche_titre": {"fr": "Titre", "en": "Title", "es": "Título"},
	"fiche_titre_aide": {"fr": "Le mot, tel que la famille le dit", "en": "The word, as the family says it", "es": "La palabra, como la dice la familia"},
	"fiche_categorie": {"fr": "Catégories (une ou plusieurs ; sans, elle va dans « Nos pictos »)",
		"en": "Categories (one or more; with none, it goes to “Our pictures”)", "es": "Categorías (una o varias; sin ninguna, va a «Nuestros pictos»)"},
	"fiche_motscles": {"fr": "Mots-clés", "en": "Keywords", "es": "Palabras clave"},
	"fiche_motscles_aide": {"fr": "Séparés par des virgules : mamie, famille…", "en": "Separated by commas: granny, family…", "es": "Separadas por comas: abuela, familia…"},
	"nature_chose": {"fr": "une chose", "en": "a thing", "es": "una cosa"},
	"nature_action": {"fr": "une action", "en": "an action", "es": "una acción"},
	"nature_ressenti": {"fr": "un ressenti", "en": "a feeling", "es": "un sentimiento"},
	"nature_personne": {"fr": "une personne", "en": "a person", "es": "una persona"},
	"nature_lieu": {"fr": "un lieu", "en": "a place", "es": "un lugar"},
	"nature_petit_mot": {"fr": "un petit mot", "en": "a little word", "es": "una palabrita"},
	"fiche_enregistrer": {"fr": "Enregistrer", "en": "Save", "es": "Guardar"},
	"fiche_annuler": {"fr": "Fermer", "en": "Close", "es": "Cerrar"},
	"fiche_manque_image": {"fr": "Choisissez d'abord une image.", "en": "Choose a picture first.", "es": "Elija primero una imagen."},
	"fiche_manque_mot": {"fr": "Écrivez le mot en français.", "en": "Write the word in French.", "es": "Escriba la palabra en francés."},
	"fiche_echec": {"fr": "La fiche n'a pas pu être enregistrée.", "en": "The card could not be saved.", "es": "No se pudo guardar la ficha."},
	"fiche_image_illisible": {"fr": "Cette image ne se lit pas.", "en": "This picture cannot be read.", "es": "Esta imagen no se puede leer."},
	"obtenir_titre": {"fr": "Obtenir des pictos", "en": "Get pictures", "es": "Obtener pictos"},
	"obtenir_aide": {"fr": "Depuis la pictOthèque (coccos.org) : libre, gratuite, sans compte. Rien n'est envoyé.",
		"en": "From the pictOthèque (coccos.org): free, no account. Nothing is sent.", "es": "Desde la pictOthèque (coccos.org): libre, gratuita, sin cuenta. No se envía nada."},
	"obtenir_lecture": {"fr": "Lecture du catalogue…", "en": "Reading the catalogue…", "es": "Leyendo el catálogo…"},
	"obtenir_hors_ligne": {"fr": "La pictOthèque ne répond pas (pas de réseau ?). Rien n'est perdu ; réessayez plus tard.",
		"en": "The pictOthèque does not answer (no network?). Nothing is lost; try again later.", "es": "La pictOthèque no responde (¿sin red?). No se pierde nada; vuelva a intentarlo más tarde."},
	"obtenir_rien": {"fr": "Vous avez déjà toutes les pictos de la pictOthèque.", "en": "You already have every picture of the pictOthèque.",
		"es": "Ya tiene todos los pictos de la pictOthèque."},
	"obtenir_nombre": {"fr": "%d picto(s)", "en": "%d picture(s)", "es": "%d picto(s)"},
	"obtenir_telecharger": {"fr": "Télécharger", "en": "Download", "es": "Descargar"},
	"obtenir_progression": {"fr": "Téléchargement : %d / %d", "en": "Downloading: %d / %d", "es": "Descargando: %d / %d"},
	"obtenir_fait": {"fr": "%d picto(s) ajoutée(s).", "en": "%d picture(s) added.", "es": "%d picto(s) añadido(s)."},
	"obtenir_echecs": {"fr": "%d n'ont pas pu venir.", "en": "%d could not come.", "es": "%d no pudieron llegar."},
	"parent_reinit": {"fr": "Réinitialiser le dossier", "en": "Reset the folder", "es": "Reiniciar la carpeta"},
	"parent_reinit_confirmer": {"fr": "Sûr ? Appuyer encore", "en": "Sure? Press again", "es": "¿Seguro? Pulse otra vez"},
	"parent_verrouiller": {"fr": "Verrouiller les icônes", "en": "Lock the icons", "es": "Bloquear los iconos"},
	"parent_deverrouiller": {"fr": "Déverrouiller les icônes", "en": "Unlock the icons", "es": "Desbloquear los iconos"},
	# Les sections d'un dossier (19/12/2026, DOCS/CDC_sections_pictos.md) : le bouton de bascule.
	"vue_en_dossiers": {"fr": "Ranger en dossiers", "en": "Show as folders", "es": "Ver en carpetas"},
	"vue_en_sections": {"fr": "Tout sur une page", "en": "All on one page", "es": "Todo en una página"},
}

static var langue := "fr"
## (19/12/2026) Les noms et descriptifs des jeux en paquets (fiche du catalogue : {fr, en, es}),
## posés par v2/scripts/logitheque_paquets.gd sous les clés « paquet_nom_<id> » / « paquet_desc_<id> ».
static var textes_paquets := {}
static var _mots := {}        # id → {fr, en, es}
static var _categories := {}  # tag → {fr, en, es, tag_en, tag_es}
static var _motscles := {}    # mot fr → {fr, en, es}
static var _sections := {}    # tag → {fr, en, es} (titres de section du catalogue)
static var _charge := false


## Un code de langue connu de la V2, sinon le français (une valeur enregistrée abîmée ne casse rien).
static func valide(code: Variant) -> String:
	return String(code) if LANGUES.has(String(code)) else "fr"


## Le texte d'interface dans la langue choisie.
static func t(cle: String) -> String:
	return TEXTES.get(cle, {}).get(langue, cle)


## Le nom d'un jeu ou d'un dossier de la V1 (sa clé nom_cle) dans la langue affichée ; à défaut, le
## texte français de la V1.
static func nom_v1(cle: String) -> String:
	if textes_paquets.has(cle):
		var e: Dictionary = textes_paquets[cle]
		return String(e.get(langue, e.get("fr", cle)))
	return t(cle) if TEXTES.has(cle) else Lang.t(cle)


## Le mot d'une vignette dans cette langue (par défaut : la langue choisie).
static func mot(id: String, code := "") -> String:
	_charger()
	var l := code if code != "" else langue
	var traduit: String = _mots.get(id, {}).get(l, "")
	if traduit != "":
		return traduit
	return String(Bibliotheque.vignette(id).get("mot", id))


## Le nom affiché d'une catégorie (« Le repas », « Meals », « La comida »).
static func categorie(tag: String) -> String:
	_charger()
	var nom: String = _categories.get(tag, {}).get(langue, "")
	if nom != "":
		return nom
	for c in Bibliotheque.categories():
		if c["tag"] == tag:
			return c["nom"]
	return tag


## Un mot-clé (un tag qui n'est pas une catégorie) dans la langue choisie.
static func motcle(tag_fr: String) -> String:
	_charger()
	var traduit: String = _motscles.get(tag_fr, {}).get(langue, "")
	return traduit if traduit != "" else tag_fr


## (19/12/2026) Le titre d'une section qui n'est pas une catégorie : celui que le catalogue a donné, sinon
## le mot-clé traduit ; toujours avec la première lettre en capitale (« Ustensiles », « Utensils »).
static func titre_section(tag: String) -> String:
	_charger()
	var titre: String = _sections.get(tag, {}).get(langue, "")
	if titre == "":
		titre = motcle(tag)
	return titre.substr(0, 1).to_upper() + titre.substr(1)


## Les vignettes qui répondent à ce début de mot, dans la langue affichée ET en
## français : le mot lui-même d'abord, puis ses catégories et ses mots-clés.
static func chercher(texte: String) -> Array:
	_charger()
	var q := plat(texte)
	if q == "":
		return []
	var debut := []
	var dedans := []
	var par_tag := []
	for v in Bibliotheque.vignettes():
		var id: String = v["id"]
		var noms := [plat(mot(id)), plat(mot(id, "fr"))]
		if noms.any(func(n: String) -> bool: return n.begins_with(q)):
			debut.append(v)
		elif noms.any(func(n: String) -> bool: return n.contains(q)):
			dedans.append(v)
		else:
			for tag in v["tags"]:
				if plat(categorie(tag)).contains(q) or plat(motcle(tag)).begins_with(q) or plat(tag).begins_with(q):
					par_tag.append(v)
					break
	return debut + dedans + par_tag


## Les catégories dont le nom répond à la recherche (pour les bulles).
static func categories_qui_repondent(texte: String) -> Array:
	var q := plat(texte)
	var trouvees := []
	if q == "":
		return trouvees
	for c in Bibliotheque.categories():
		if plat(categorie(c["tag"])).contains(q) or plat(c["tag"]).begins_with(q):
			trouvees.append(c["tag"])
	return trouvees


## Fait dire le texte dans la langue choisie. Le français passe par la voix de
## CoccOs (enregistrements, puis Piper) ; l'anglais et l'espagnol par la synthèse
## du système dans leur langue — la voix française lirait « apple » à la française.
## `code` : dire dans une autre langue que celle affichée (la bulle « EN trousers » d'une fiche).
static func dire(noeud: Node, texte: String, categorie_voix := "mots", code := "") -> void:
	var dans := code if code != "" else langue
	if dans == "fr":
		Voix.dire(noeud, texte, categorie_voix)
		return
	var voix := DisplayServer.tts_get_voices_for_language(dans)
	if voix.is_empty():
		Voix.dire(noeud, texte, categorie_voix)
		return
	Voix.arreter(noeud)
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(texte, voix[0], Voix.volume() / 2)


## Minuscules, sans accent : « Fraisé » et « fraise » se retrouvent.
static func plat(texte: String) -> String:
	var s := texte.strip_edges().to_lower()
	const ACCENTS := {"à": "a", "â": "a", "ä": "a", "á": "a", "ç": "c", "é": "e", "è": "e", "ê": "e",
		"ë": "e", "î": "i", "ï": "i", "í": "i", "ô": "o", "ö": "o", "ó": "o", "ù": "u", "û": "u",
		"ü": "u", "ú": "u", "ñ": "n", "œ": "oe", "'": " ", "’": " "}
	for a in ACCENTS:
		s = s.replace(a, ACCENTS[a])
	return s


static func _charger() -> void:
	if _charge:
		return
	_charge = true
	# (09/12/2026) Les mots des trois sources de la bibliothèque (paquet de départ, pictos
	# téléchargés, fiches de la famille) : chaque source a son dossier langues/ ; le premier gagne.
	for racine: String in Bibliotheque.sources:
		var dossier := racine + "/langues"
		if racine != Bibliotheque.RACINE and not DirAccess.dir_exists_absolute(dossier):
			continue
		for ligne in _lire(dossier + "/mots.csv"):
			if not _mots.has(ligne.get("id", "")):
				_mots[ligne.get("id", "")] = ligne
		for ligne in _lire(dossier + "/categories.csv"):
			if not _categories.has(ligne.get("tag", "")):
				_categories[ligne.get("tag", "")] = ligne
		for ligne in _lire(dossier + "/motscles.csv"):
			if not _motscles.has(ligne.get("fr", "")):
				_motscles[ligne.get("fr", "")] = ligne
		if racine != Bibliotheque.RACINE:  # le paquet de départ n'en a pas : ses titres sont ses mots-clés
			for ligne in _lire(dossier + "/sections.csv"):
				if not _sections.has(ligne.get("tag", "")):
					_sections[ligne.get("tag", "")] = ligne


## Relit les mots au prochain appel (après un téléchargement ou une fiche créée).
static func oublier() -> void:
	_charge = false
	_mots = {}
	_categories = {}
	_motscles = {}
	_sections = {}


static func _lire(chemin: String) -> Array:
	var lignes := []
	if not chemin.begins_with("res://") and not FileAccess.file_exists(chemin):
		return lignes  # une source facultative sans ce fichier
	var f := FileAccess.open(chemin, FileAccess.READ)
	if f == null:
		push_warning("Langues V2 : fichier illisible — " + chemin)
		return lignes
	var colonnes := f.get_csv_line(";")
	while not f.eof_reached():
		var valeurs := f.get_csv_line(";")
		if valeurs.size() < 2:
			continue
		var ligne := {}
		for i in mini(colonnes.size(), valeurs.size()):
			ligne[colonnes[i].strip_edges()] = valeurs[i].strip_edges()
		lignes.append(ligne)
	return lignes
