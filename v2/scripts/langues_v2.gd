## CoccOs V2 — les mots de la bibliothèque dans les trois langues (FR | EN | ES).
## Chaque vignette est unique et porte sa traduction (Freddy, 06/12) : l'image et
## sa place ne bougent jamais, seul le mot écrit dessous — et la voix — changent.
##
## Les traductions viennent de pictOthèque (coccos.org), exportées dans
##   res://classeur/bibliotheque/langues/mots.csv        id ; fr ; en ; es
##   res://classeur/bibliotheque/langues/categories.csv  tag ; fr ; en ; es ; tag_en ; tag_es
##   res://classeur/bibliotheque/langues/motscles.csv    fr ; en ; es
## Un mot sans traduction s'écrit en français : rien ne disparaît.
extends RefCounted

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Voix := preload("res://scripts/voix.gd")

const LANGUES := ["fr", "en", "es"]
const DOSSIER := "res://classeur/bibliotheque/langues"

## Les textes de l'interface V2 (premier jet : ici ; plus tard, dans lang/<code>/textes.xml).
const TEXTES := {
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
	"panneau_classeur": {"fr": "Classeur", "en": "Binder", "es": "Carpeta"},
	"panneau_tele": {"fr": "Télé", "en": "TV", "es": "Tele"},
	"panneau_espace": {"fr": "Espace famille", "en": "Family space", "es": "Espacio familiar"},
	"panneau_langue": {"fr": "Langue", "en": "Language", "es": "Idioma"},
	"panneau_code": {"fr": "Code adulte", "en": "Adult code", "es": "Código adulto"},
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
}

static var langue := "fr"
static var _mots := {}        # id → {fr, en, es}
static var _categories := {}  # tag → {fr, en, es, tag_en, tag_es}
static var _motscles := {}    # mot fr → {fr, en, es}
static var _charge := false


## Un code de langue connu de la V2, sinon le français (une valeur enregistrée abîmée ne casse rien).
static func valide(code: Variant) -> String:
	return String(code) if LANGUES.has(String(code)) else "fr"


## Le texte d'interface dans la langue choisie.
static func t(cle: String) -> String:
	return TEXTES.get(cle, {}).get(langue, cle)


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
	for ligne in _lire(DOSSIER + "/mots.csv"):
		_mots[ligne.get("id", "")] = ligne
	for ligne in _lire(DOSSIER + "/categories.csv"):
		_categories[ligne.get("tag", "")] = ligne
	for ligne in _lire(DOSSIER + "/motscles.csv"):
		_motscles[ligne.get("fr", "")] = ligne


static func _lire(chemin: String) -> Array:
	var lignes := []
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
