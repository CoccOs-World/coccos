## CoccOs V2 — la fenêtre de réglage « Langue » (panneau de configuration, 07/12).
##
## Reprend scripts/reglages_langue.gd (V1), en deux parties, toutes deux DANS la fenêtre :
##   1. La langue de CoccOs : une langue embarquée (res://lang/<code>/) ou créée dans l'appli
##      (user://lang/<code>/). Même clé que la V1 : [langue] code. Enregistrée sur-le-champ, elle
##      s'applique au prochain lancement (lang.gd lit sa langue une fois, comme en V1).
##   2. Créer ou traduire une langue : un code (« en », « de »…) ouvre, plus bas dans la fenêtre, la
##      liste des textes de CoccOs, le français en référence, un champ par texte ; « Enregistrer »
##      écrit user://lang/<code>/textes.xml exactement comme la V1 (champ vide = le français reste).
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const REFERENCE := "res://lang/fr/textes.xml"
## Le nom d'une langue dans sa propre langue (une donnée : il ne se traduit pas).
const NOMS := {"fr": "Français", "en": "English", "es": "Español", "de": "Deutsch", "it": "Italiano",
	"pt": "Português", "nl": "Nederlands", "ar": "العربية", "br": "Brezhoneg", "oc": "Occitan"}

const TEXTES := {
	"langue": {"fr": "La langue de CoccOs", "en": "CoccOs language", "es": "El idioma de CoccOs"},
	"langue_aide": {"fr": "La langue des textes de CoccOs. Les voix enregistrées suivent la même langue.",
		"en": "The language of CoccOs texts. Recorded voices follow the same language.",
		"es": "El idioma de los textos de CoccOs. Las voces grabadas siguen el mismo idioma."},
	"relance": {"fr": "La nouvelle langue s'applique au prochain lancement de CoccOs.",
		"en": "The new language applies the next time CoccOs starts.",
		"es": "El nuevo idioma se aplica la próxima vez que se inicie CoccOs."},
	"creer": {"fr": "Créer ou traduire une langue", "en": "Create or translate a language",
		"es": "Crear o traducir un idioma"},
	"creer_aide": {"fr": "Une langue se crée ici, texte par texte, sans toucher un fichier.",
		"en": "A language is created here, text by text, without touching a file.",
		"es": "Un idioma se crea aquí, texto por texto, sin tocar ningún archivo."},
	"code_indice": {"fr": "Code de la langue (ex : en)", "en": "Language code (e.g. en)",
		"es": "Código del idioma (ej.: en)"},
	"editer": {"fr": "Créer / modifier", "en": "Create / edit", "es": "Crear / editar"},
	"code_invalide": {"fr": "Code invalide : 2 à 5 lettres minuscules (ex : en, es, de).",
		"en": "Invalid code: 2 to 5 lowercase letters (e.g. en, es, de).",
		"es": "Código no válido: de 2 a 5 letras minúsculas (ej.: en, es, de)."},
	"editeur": {"fr": "Traduire en « %s »", "en": "Translate into « %s »", "es": "Traducir al « %s »"},
	"editeur_aide": {"fr": "Traduisez chaque texte. Un champ laissé vide garde le français.",
		"en": "Translate each text. A field left empty keeps the French.",
		"es": "Traduzca cada texto. Un campo vacío conserva el francés."},
	"enregistrer": {"fr": "Enregistrer la langue", "en": "Save the language", "es": "Guardar el idioma"},
	"fermer": {"fr": "Fermer", "en": "Close", "es": "Cerrar"},
	"enregistree": {"fr": "Langue enregistrée (%d textes traduits). Choisissez-la plus haut.",
		"en": "Language saved (%d texts translated). Choose it above.",
		"es": "Idioma guardado (%d textos traducidos). Elíjalo más arriba."},
	"echec": {"fr": "Impossible d'enregistrer la langue.", "en": "The language could not be saved.",
		"es": "No se pudo guardar el idioma."},
}

## Le code de la langue ouverte dans l'éditeur ("" : éditeur fermé).
var code_edite := ""
## cle → LineEdit de l'éditeur.
var champs := {}
var _note: Label
var _message: Label
var _texte_note := ""
var _texte_message := ""
var _message_souci := false
var _saisies_a_rendre := {}  # ce qui était tapé dans l'éditeur, rendu après un redessin
var _code_a_rendre := ""


func construire() -> void:
	# --- 1. La langue de CoccOs ---
	section(t("langue"), t("langue_aide"))
	var actif: String = PinConfig.lire_option("langue", "code", "fr")
	var options := codes_disponibles().map(func(c: String) -> Array:
		return [c, "%s (%s)" % [NOMS[c], c] if NOMS.has(c) else c])
	choix("langue", options, actif, choisir)
	_note = message("note")
	_note.text = _texte_note

	# --- 2. Créer ou traduire une langue ---
	separateur()
	section(t("creer"), t("creer_aide"))
	var r := rangee()
	var code := champ("code", t("code_indice"), r)
	code.max_length = 5
	code.add_to_group(&"au_doigt")
	code.text = _code_a_rendre if _code_a_rendre != "" else code_edite
	_code_a_rendre = ""
	code.text_submitted.connect(func(_texte: String) -> void: ouvrir_editeur(code.text))
	bouton("editer", t("editer"), func() -> void: ouvrir_editeur(code.text), true, r)
	_message = message()
	dire(_message, _texte_message, _message_souci)
	champs.clear()
	if code_edite != "":
		_construire_editeur()


## Les codes des langues présentes (embarquées et créées), triés.
func codes_disponibles() -> Array:
	var codes := {}
	for base in ["res://lang", "user://lang"]:
		var dossier := DirAccess.open(base)
		if dossier != null:
			for sous in dossier.get_directories():
				if FileAccess.file_exists("%s/%s/textes.xml" % [base, sous]):
					codes[sous] = true
	var liste := codes.keys()
	liste.sort()
	return liste


## Choisit la langue de CoccOs (enregistrée tout de suite, appliquée au prochain lancement).
func choisir(code: Variant) -> void:
	PinConfig.ecrire_option("langue", "code", String(code))
	_texte_note = t("relance")
	dire(_note, _texte_note)


# --- L'éditeur de traduction ----------------------------------------------------------------------

## Ouvre l'éditeur sur un code (2 à 5 lettres minuscules, comme la V1).
func ouvrir_editeur(texte: String) -> void:
	var code := texte.strip_edges().to_lower()
	var valide := code.length() >= 2 and code.length() <= 5
	for lettre in code:
		if not (lettre >= "a" and lettre <= "z"):
			valide = false
	if not valide:
		_texte_message = t("code_invalide")
		_message_souci = true
		dire(_message, _texte_message, true)
		return
	code_edite = code
	_texte_message = ""
	_message_souci = false
	_saisies_a_rendre.clear()
	dessiner()


func fermer_editeur() -> void:
	code_edite = ""
	_texte_message = ""
	dessiner()


func _construire_editeur() -> void:
	section(t("editeur") % code_edite, t("editeur_aide"))
	var existant := _lire_xml("user://lang/%s/textes.xml" % code_edite)
	if existant.is_empty():
		existant = _lire_xml("res://lang/%s/textes.xml" % code_edite)
	var liste := VBoxContainer.new()
	liste.name = "textes"
	liste.add_theme_constant_override("separation", 14)
	contenu.add_child(liste)
	for entree in _lire_xml_ordonne(REFERENCE):
		var cle: String = entree["cle"]
		var rang := VBoxContainer.new()
		rang.add_theme_constant_override("separation", 4)
		liste.add_child(rang)
		var reference := Style.libelle(entree["texte"], 18, Style.ENCRE_2, false)
		reference.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		reference.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rang.add_child(reference)
		var c := champ("texte_" + cle, entree["texte"], rang)
		c.text = _saisies_a_rendre.get(cle, existant.get(cle, ""))
		champs[cle] = c
	_saisies_a_rendre.clear()
	var r := rangee()
	bouton("enregistrer", t("enregistrer"), enregistrer, true, r)
	bouton("fermer_editeur", t("fermer"), fermer_editeur, false, r)


## Écrit user://lang/<code>/textes.xml, comme la V1 : seules les clés traduites sont posées
## (lang.gd complète avec le français).
func enregistrer() -> void:
	var code := code_edite
	if code == "":
		return
	DirAccess.make_dir_recursive_absolute("user://lang/%s/voix" % code)
	var fichier := FileAccess.open("user://lang/%s/textes.xml" % code, FileAccess.WRITE)
	if fichier == null:
		_texte_message = t("echec")
		_message_souci = true
		dire(_message, _texte_message, true)
		return
	fichier.store_line('<?xml version="1.0" encoding="UTF-8"?>')
	fichier.store_line('<!-- Langue créée dans CoccOs (Réglages → Langue). -->')
	fichier.store_line('<langue code="%s">' % code)
	var traduites := 0
	for cle in champs:
		var valeur: String = (champs[cle] as LineEdit).text.strip_edges()
		if valeur != "":
			fichier.store_line('\t<texte cle="%s">%s</texte>' % [cle, valeur.xml_escape()])
			traduites += 1
	fichier.store_line('</langue>')
	fichier.close()
	_texte_message = t("enregistree") % traduites
	_message_souci = false
	# Redessiner : la nouvelle langue paraît parmi les choix ; l'éditeur se rouvre sur le fichier écrit.
	var y := _defile.scroll_vertical if _defile else 0
	dessiner()
	recevoir_cible({"defile": y})


# --- Le bureau se reconstruit : l'éditeur revient ouvert, avec ce qui était tapé ----------------

func ce_que_je_montre() -> Dictionary:
	var d := super()
	d["code_edite"] = code_edite
	var saisies := {}
	for cle in champs:
		var c: LineEdit = champs[cle]
		if is_instance_valid(c):
			saisies[cle] = c.text
	d["saisies"] = saisies
	var code: LineEdit = null
	if contenu:
		code = contenu.find_child("code", true, false) as LineEdit
	d["code"] = code.text if code else ""
	return d


func recevoir_cible(cible: Variant) -> void:
	if cible is Dictionary and cible.has("code_edite"):
		code_edite = String(cible["code_edite"])
		_saisies_a_rendre = (cible.get("saisies", {}) as Dictionary).duplicate()
		_code_a_rendre = String(cible.get("code", ""))
		dessiner()
	super(cible)


# --- Lire un fichier de textes (comme la V1) --------------------------------------------------------

func _lire_xml(chemin: String) -> Dictionary:
	var resultat := {}
	for entree in _lire_xml_ordonne(chemin):
		resultat[entree["cle"]] = entree["texte"]
	return resultat


func _lire_xml_ordonne(chemin: String) -> Array:
	var entrees := []
	if not FileAccess.file_exists(chemin):
		return entrees
	var xml := XMLParser.new()
	if xml.open(chemin) != OK:
		return entrees
	var cle_courante := ""
	while xml.read() == OK:
		match xml.get_node_type():
			XMLParser.NODE_ELEMENT:
				cle_courante = xml.get_named_attribute_value_safe("cle") \
						if xml.get_node_name() == "texte" else ""
			XMLParser.NODE_TEXT:
				if cle_courante != "":
					var valeur := xml.get_node_data().strip_edges()
					if valeur != "":
						entrees.append({"cle": cle_courante, "texte": valeur})
			_:
				cle_courante = ""
	return entrees
