## Preuve de la fenêtre de réglage « Espace famille » (v2/scripts/reglages/panneau_espace_v2.gd).
##
## - Se construit seule, dans les trois thèmes et les trois langues ; boutons au doigt.
## - Pas d'espace : créer tire un code (clé V1 [famille] code) ; rejoindre nettoie le code tapé, un
##   champ vide est refusé et dit.
## - Espace rejoint (clé posée comme la V1) : le code en grand, wifi, en ligne, oublier.
## - Les actions en deux temps : « Confirmer » apparaît, « Annuler » referme, rien ne part au premier
##   appui ; oublier, confirmé, efface la clé et ramène « créer / rejoindre ».
## - L'adresse en ligne : enregistrée à la clé V1 [famille] url.
## - Après une récupération, le bureau est prévenu (bureau_change) et le message revient.
## AUCUN appel réseau : ni envoi, ni récupération, ni synchro wifi ne sont confirmés.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_espace.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Espace := preload("res://scripts/espace_famille.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_espace_v2.gd"
const PAS_SET := "<pas posé>"

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _nouvelle(cible: Variant = null) -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(800, 600)
	root.add_child(p)
	if cible != null:
		p.recevoir_cible(cible)
	await process_frame
	return p


func _jeter(p: Control) -> void:
	root.remove_child(p)
	p.free()


func _a(p: Control, nom: String) -> Node:
	return p.find_child(nom, true, false)


func _appuyer(p: Control, nom: String) -> void:
	var b := _a(p, nom) as Button
	if b:
		b.pressed.emit()


func _texte(p: Control, nom: String) -> String:
	var n := _a(p, nom)
	return String(n.text) if n else "<absent>"


func _code() -> String:
	return String(PinConfig.lire_option("famille", "code", ""))


func _initialize() -> void:
	var theme_avant := Style.theme
	var code_avant: Variant = PinConfig.lire_option("famille", "code", PAS_SET)
	var url_avant: Variant = PinConfig.lire_option("famille", "url", PAS_SET)
	# Par sûreté : même par erreur, aucune requête ne partirait vers un vrai serveur.
	Espace.url_base_test = "http://127.0.0.1:9/preuve/"
	Langues.langue = "fr"
	Style.appliquer("clair")
	PinConfig.effacer_option("famille", "code")

	# 1. Pas d'espace : créer ou rejoindre.
	var p: Control = await _nouvelle()
	_verifier((p.contenu.get_child(0) as Label).text == "Espace famille", "la fenêtre se construit, titrée")
	_verifier(not (p._sync as Node).is_processing(), "la synchro wifi est au repos (pas de chrono qui court)")
	_verifier(_a(p, "creer") is Button and _a(p, "code_saisi") is LineEdit and _a(p, "rejoindre") is Button,
		"sans espace : « Créer » et « Rejoindre » avec son champ")
	_verifier(_a(p, "cadre_code") == null and _a(p, "envoyer") == null and _a(p, "oublier") == null,
		"sans espace : ni code, ni envoi, ni « oublier »")
	_appuyer(p, "rejoindre")
	_verifier(_code() == "" and _texte(p, "statut") == "Taper d'abord le code famille.", "rejoindre sans code est refusé et dit")
	(_a(p, "code_saisi") as LineEdit).text = "  Lapin  Soleil-Pomme velo-42 "
	_appuyer(p, "rejoindre")
	await process_frame
	_verifier(_code() == "lapin-soleil-pomme-velo-42", "rejoindre enregistre le code nettoyé (%s)" % _code())
	_verifier(_texte(p, "code_famille") == "lapin-soleil-pomme-velo-42", "le code s'affiche en grand")
	_verifier(_texte(p, "statut") == "", "la ligne d'état s'est vidée")

	# 2. Espace rejoint : toutes les actions.
	for nom in ["wifi_envoyer", "wifi_recuperer", "envoyer", "recuperer", "oublier", "garder_url"]:
		_verifier(_a(p, nom) is Button, "espace rejoint : bouton « %s »" % nom)
	_verifier(_a(p, "creer") == null, "espace rejoint : plus de « Créer »")

	# 3. Deux temps, sans réseau : la question apparaît, rien ne part.
	for nom in ["envoyer", "recuperer", "wifi_envoyer", "wifi_recuperer"]:
		_appuyer(p, nom)
		await process_frame
		_verifier(_a(p, "confirmer_" + nom) is Button and _a(p, "question_" + nom) != null,
			"« %s » : la question et « Confirmer » apparaissent" % nom)
		_verifier(p._requete == "" and not p._wifi_en_cours and not (p._sync as Node).is_processing()
			and (p._http as HTTPRequest).get_http_client_status() == HTTPClient.STATUS_DISCONNECTED,
			"« %s » : rien n'est parti au premier appui" % nom)
		_appuyer(p, "annuler_" + nom)
		await process_frame
		_verifier(_a(p, "confirmer_" + nom) == null, "« %s » : « Annuler » referme la question" % nom)
	# Une seule question à la fois.
	_appuyer(p, "envoyer")
	await process_frame
	_appuyer(p, "recuperer")
	await process_frame
	_verifier(_a(p, "confirmer_envoyer") == null and _a(p, "confirmer_recuperer") is Button, "une seule question à la fois")
	# Pendant une opération, les actions sont grisées et sans effet.
	p._requete = "envoi"
	p.dessiner()
	_verifier((_a(p, "envoyer") as Button).disabled and (_a(p, "wifi_recuperer") as Button).disabled, "pendant un envoi, les actions sont grisées")
	_appuyer(p, "envoyer")
	await process_frame
	_verifier(_a(p, "confirmer_envoyer") == null, "… et ne posent pas de question")
	p._requete = ""
	_appuyer(p, "annuler_recuperer")
	await process_frame

	# 4. Un message qui revient (après récupération, le bureau est prévenu).
	var prevenu := [false]
	p.bureau_change.connect(func() -> void: prevenu[0] = true)
	p._terminer("espace_recupere")
	await process_frame
	_verifier(prevenu[0], "après une récupération, le bureau est prévenu (bureau_change)")
	_verifier(_texte(p, "statut").begins_with("Récupéré"), "la ligne d'état le dit (%s)" % _texte(p, "statut"))
	p._terminer("espace_echec_reseau")
	await process_frame
	var statut := _a(p, "statut") as Label
	_verifier(statut.get_theme_color("font_color") == Style.ALERTE, "un échec est dit en couleur d'alerte")
	p._terminer("espace_recupere")
	await process_frame
	_appuyer(p, "oublier")
	await process_frame
	var cible: Dictionary = p.ce_que_je_montre()
	var q: Control = await _nouvelle(cible)
	_verifier(_texte(q, "statut").begins_with("Récupéré") and _a(q, "confirmer_oublier") is Button,
		"après reconstruction : le message et la question en attente reviennent")
	_jeter(q)
	var en_cours: Control = await _nouvelle({"message": "espace_envoi_en_cours"})
	_verifier(_texte(en_cours, "statut") == "", "un « envoi en cours » ne survit pas à la reconstruction")
	_jeter(en_cours)

	# 5. Oublier, confirmé.
	_verifier(_code() != "", "« oublier » au premier appui ne touche pas au code")
	_appuyer(p, "confirmer_oublier")
	await process_frame
	_verifier(_code() == "", "« Confirmer » oublie le code (clé [famille] code vide)")
	_verifier(_a(p, "creer") is Button and _a(p, "cadre_code") == null, "la fenêtre revient à « créer / rejoindre »")

	# 6. Créer.
	_appuyer(p, "creer")
	await process_frame
	var forme := RegEx.create_from_string("^([a-z]+-){4}[1-9][0-9]$")
	_verifier(forme.search(_code()) != null, "« Créer » tire un code famille (%s)" % _code())
	_verifier(_texte(p, "code_famille") == _code(), "et l'affiche en grand")

	# 7. L'adresse en ligne (clé V1 [famille] url).
	Espace.url_base_test = ""
	p.dessiner()
	var champ_url := _a(p, "url") as LineEdit
	_verifier(champ_url.text == Espace.url_base(), "le champ montre l'adresse en place (%s)" % champ_url.text)
	champ_url.text = "https://nas.exemple.test/espace/"
	_appuyer(p, "garder_url")
	_verifier(String(PinConfig.lire_option("famille", "url", "")) == "https://nas.exemple.test/espace/",
		"« Enregistrer » écrit l'adresse à la clé V1")
	_verifier(_texte(p, "message_url") == "Adresse enregistrée.", "et le dit")
	champ_url.text = "https://autre.exemple.test/dav"
	champ_url.text_submitted.emit(champ_url.text)
	_verifier(Espace.url_base() == "https://autre.exemple.test/dav/", "Entrée l'enregistre aussi (lue par la V1 : %s)" % Espace.url_base())
	Espace.url_base_test = "http://127.0.0.1:9/preuve/"

	# 8. Au doigt.
	var boutons: Array = p.contenu.find_children("*", "Button", true, false)
	var petits: Array = boutons.filter(func(b: Button) -> bool: return b.custom_minimum_size.y < 56 or not b.is_in_group(&"au_doigt"))
	_verifier(not boutons.is_empty() and petits.is_empty(), "tous les boutons sont au doigt (%d) %s" % [boutons.size(), petits.map(func(b: Button) -> String: return b.name)])
	_jeter(p)

	# 9. Les trois langues : chaque texte est traduit.
	var textes: Dictionary = load(CHEMIN).get_script_constant_map()["TEXTES"]
	var manquants: Array = textes.keys().filter(func(k: String) -> bool:
		return ["fr", "en", "es"].any(func(l: String) -> bool: return String(textes[k].get(l, "")) == ""))
	_verifier(manquants.is_empty(), "chaque texte a fr, en, es %s" % [manquants])
	for l in ["en", "es"]:
		Langues.langue = l
		var pl: Control = await _nouvelle()
		_verifier((pl.contenu.get_child(0) as Label).text == textes["espace_titre"][l]
			and _texte(pl, "oublier") == textes["espace_btn_oublier"][l], "en « %s », la fenêtre parle %s" % [l, l])
		_jeter(pl)
	Langues.langue = "fr"

	# 10. Les trois thèmes, dans les deux états.
	for nom in Style.THEMES:
		Style.appliquer(nom)
		for code in ["", "abeille-arbre-avion-ballon-12"]:
			PinConfig.ecrire_option("famille", "code", code)
			var pt: Control = await _nouvelle()
			_verifier(pt.contenu.get_child_count() > 0, "thème « %s », %s : la fenêtre se construit" % [nom, "espace rejoint" if code != "" else "sans espace"])
			_jeter(pt)

	# Remise en état.
	Style.appliquer(theme_avant)
	Espace.url_base_test = ""
	for paire in [["code", code_avant], ["url", url_avant]]:
		if paire[1] is String and paire[1] == PAS_SET:
			PinConfig.effacer_option("famille", paire[0])
		else:
			PinConfig.ecrire_option("famille", paire[0], paire[1])
	_verifier(PinConfig.lire_option("famille", "code", PAS_SET) == code_avant
		and PinConfig.lire_option("famille", "url", PAS_SET) == url_avant, "les clés [famille] sont remises comme avant")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
