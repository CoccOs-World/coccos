## Preuve des TROIS SOURCES de pictos (DOCS/CDC_mode_parent_pictos.md, 09/12/2026).
##
## ① Retirer du jeu : une vignette masquée sort de vignettes(), du_tag(), du jeu des mots et de
##   l'explorateur ; vignette(id) et toutes() la gardent ; demasquer la fait revenir. Le fichier est
##   dans user://famille/ (il voyage avec le code famille).
## ② Téléchargement (sans réseau : PictothequeDistante.ecrire avec le catalogue d'exemple) : les pictos
##   absentes arrivent dans user://pictotheque/, avec leur image, leurs mots en trois langues, leurs
##   dossiers ; manquantes() par dossier et par mot-clé ; une picto embarquée n'est jamais remplacée ;
##   retirer_du_poste les enlève.
## ③ Fiches de la famille : créer (image redimensionnée à 512, mot dans les trois langues, dossier
##   « Nos pictos ») ; l'explorateur la montre ; supprimer l'efface pour de bon ; une picto de la
##   pictOthèque ne se supprime pas.
## ④ (si le réseau répond) le vrai catalogue de coccos.org se lit.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_pictos_sources.gd
extends SceneTree

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Distante := preload("res://v2/scripts/pictotheque_distante.gd")
const Famille := preload("res://v2/scripts/fiches_famille.gd")
const Source := preload("res://v2/scripts/explorateur/source_pictos.gd")
const EXEMPLE := "res://outils/donnees/catalogue_pictotheque_exemple.json"

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


func _derouler() -> void:
	print("=== PREUVE PICTOS : TROIS SOURCES ===")
	print("  user:// = %s" % OS.get_user_data_dir())
	Bibliotheque.oublier()
	Langues.oublier()
	_masquer()
	_telecharger()
	_famille()
	await _reseau()
	print("=== %s (%d échec(s)) ===" % ["TOUT VERT" if _echecs == 0 else "ROUGE", _echecs])
	quit(1 if _echecs > 0 else 0)


func _ids(liste: Array) -> Array:
	return liste.map(func(v: Dictionary) -> String: return v["id"])


func _masquer() -> void:
	print("--- ① retirer du jeu ---")
	var avant := Bibliotheque.vignettes().size()
	_verifier(avant >= 100 and Bibliotheque.source_de("pomme") == "embarquee", "%d vignettes embarquées, pomme vient du paquet de départ" % avant)
	Bibliotheque.masquer(["pomme", "banane"])
	_verifier(FileAccess.file_exists(Bibliotheque.MASQUEES) and Bibliotheque.MASQUEES.begins_with("user://famille/"),
		"la liste des retirées est dans l'espace famille : %s" % Bibliotheque.MASQUEES)
	var ids := _ids(Bibliotheque.vignettes())
	_verifier(not ids.has("pomme") and not ids.has("banane") and ids.size() == avant - 2, "pomme et banane sortent du jeu")
	_verifier(not _ids(Bibliotheque.du_tag("fruits")).has("pomme"), "… et de leur dossier (du_tag)")
	_verifier(not Source.new().fiches_de("fruits").has("pomme") or not Source.new().existe("fruits"), "… et de l'explorateur")
	_verifier(Bibliotheque.vignette("pomme").get("mot", "") == "pomme" and _ids(Bibliotheque.toutes()).has("pomme")
		and Bibliotheque.est_masquee("pomme"), "l'adulte la connaît encore (vignette, toutes, est_masquee)")
	Bibliotheque.oublier()
	_verifier(Bibliotheque.est_masquee("banane"), "le retrait survit à une relecture (fichier)")
	Bibliotheque.demasquer(["pomme", "banane"])
	_verifier(Bibliotheque.vignettes().size() == avant and not Bibliotheque.est_masquee("pomme"), "demasquer les fait revenir")


func _catalogue_essai() -> Dictionary:
	var catalogue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EXEMPLE))
	# Deux pictos que le poste n'a pas, dans un dossier connu et sous un mot-clé ; et une embarquée modifiée.
	catalogue["vignettes"].append({"id": "essai-melon", "mot": {"fr": "melon", "en": "melon", "es": "melón"},
		"tags": ["repas", "fruits"], "nature": "chose", "paquet": "repas", "auteur": "essai", "licence": "CC BY 4.0", "maj": 1})
	catalogue["vignettes"].append({"id": "essai-toupie", "mot": {"fr": "toupie", "en": "spinning top", "es": "peonza"},
		"tags": ["jouets"], "nature": "chose", "paquet": "jeux", "auteur": "essai", "licence": "CC BY 4.0", "maj": 1})
	catalogue["dossiers"].append({"tag": "jouets", "parent": "", "ordre": 50, "couverture": "", "fr": "Les jouets",
		"en": "Toys", "es": "Los juguetes", "tag_en": "toys", "tag_es": "juguetes"})
	catalogue["motscles"].append({"fr": "jouets", "en": "toys", "es": "juguetes"})
	for v: Dictionary in catalogue["vignettes"]:
		if v["id"] == "pomme":
			v["mot"] = {"fr": "POMME DU SERVEUR", "en": "x", "es": "x"}
	return catalogue


func _telecharger() -> void:
	print("--- ② télécharger (sans réseau) ---")
	var catalogue := _catalogue_essai()
	var tout := Distante.manquantes(catalogue)
	_verifier(tout.size() == 2 and tout.has("essai-melon") and tout.has("essai-toupie"), "manquantes() : seules les 2 pictos absentes du poste : %s" % [tout])
	_verifier(Distante.manquantes(catalogue, {"dossier": "repas"}) == ["essai-melon"], "par dossier (sous-dossiers compris) : repas → melon")
	_verifier(Distante.manquantes(catalogue, {"motcle": "jouets"}) == ["essai-toupie"], "par mot-clé : jouets → toupie")
	var props := Distante.propositions(catalogue, "es")
	_verifier(props.any(func(p: Dictionary) -> bool: return p["genre"] == "dossier" and p["tag"] == "jouets" and p["nom"] == "Los juguetes" and p["nombre"] == 1),
		"propositions() en espagnol : « Los juguetes » apporterait 1 picto")
	var octets := FileAccess.get_file_as_bytes("res://classeur/bibliotheque/images/pomme.webp")
	Distante.ecrire(catalogue, {"essai-melon": octets, "essai-toupie": octets, "pomme": octets})
	_verifier(Bibliotheque.source_de("essai-melon") == "telechargee" and Bibliotheque.texture("essai-melon") != null,
		"melon arrive dans user://pictotheque/, avec son image")
	_verifier(Langues.mot("essai-toupie", "es") == "peonza" and Langues.mot("essai-toupie", "en") == "spinning top", "ses mots en trois langues")
	_verifier(Bibliotheque.vignette("pomme").get("mot", "") == "pomme" and Bibliotheque.source_de("pomme") == "embarquee",
		"une picto embarquée n'est jamais remplacée par le serveur")
	var source = Source.new()
	_verifier(source.existe("jouets") and source.nom("jouets") == "Les jouets" and source.fiches_de("jouets") == ["essai-toupie"],
		"l'explorateur montre le nouveau dossier « Les jouets » et sa fiche")
	_verifier(source.fiches_de("fruits").has("essai-melon"), "… et range melon dans les fruits")
	Langues.langue = "en"
	_verifier(Source.new().nom("jouets") == "Toys", "le dossier téléchargé se nomme dans la langue du bureau (Toys)")
	Langues.langue = "fr"
	_verifier(Distante.manquantes(catalogue).is_empty(), "après téléchargement, plus rien ne manque")
	Distante.retirer_du_poste(["essai-melon"])
	_verifier(Bibliotheque.vignette("essai-melon").is_empty() and not FileAccess.file_exists("user://pictotheque/images/essai-melon.webp")
		and Bibliotheque.source_de("essai-toupie") == "telechargee", "retirer du poste : melon parti (image comprise), toupie reste")
	_verifier(Distante.manquantes(catalogue) == ["essai-melon"], "… et la pictOthèque le propose de nouveau")


func _famille() -> void:
	print("--- ③ fiches de la famille ---")
	var image := Image.create_empty(800, 400, false, Image.FORMAT_RGB8)
	image.fill(Color(0.2, 0.6, 0.9))
	var id := Famille.creer(image, {"fr": "Mamie Jo", "en": "Granny Jo"}, "personne", ["essentiels"])
	_verifier(id.begins_with("famille-") and Bibliotheque.source_de(id) == "famille", "fiche créée : %s (source famille)" % id)
	var tex := Bibliotheque.texture(id)
	_verifier(tex != null and tex.get_size() == Vector2(512, 512), "image mise au carré, 512 px : %s" % [tex.get_size() if tex else null])
	_verifier(Langues.mot(id, "fr") == "Mamie Jo" and Langues.mot(id, "en") == "Granny Jo" and Langues.mot(id, "es") == "Mamie Jo",
		"le mot : fr, en ; l'espagnol manquant retombe sur le français")
	_verifier(Bibliotheque.vignette(id)["nature"] == "personne" and Bibliotheque.couleur(id) == Bibliotheque.COULEURS_NATURE["personne"], "sa nature et sa couleur")
	var source = Source.new()
	_verifier(source.dossiers_de("").has("famille") and source.nom("famille") == "Nos pictos" and source.fiches_de("famille") == [id],
		"l'explorateur : le dossier « Nos pictos » à la racine, avec la fiche")
	_verifier(source.fiches_de("essentiels").has(id), "… et dans le dossier choisi en plus (essentiels)")
	_verifier(Bibliotheque.FAMILLE.begins_with("user://famille/"), "elle vit dans l'espace famille")
	var id2 := Famille.creer(image, {"fr": "Mamie Jo"})
	_verifier(id2 != id and id2.begins_with(id), "même mot : un autre id (%s)" % id2)
	_verifier(Famille.creer(image, {"fr": "  "}) == "" and Famille.creer(null, {"fr": "x"}) == "", "sans mot ou sans image : rien n'est créé")
	_verifier(not Famille.supprimer("pomme") and Bibliotheque.source_de("pomme") == "embarquee", "une picto de la pictOthèque ne se supprime pas")
	_verifier(Famille.supprimer(id) and Bibliotheque.vignette(id).is_empty() and not FileAccess.file_exists("user://famille/fiches/images/%s.webp" % id),
		"supprimer une fiche de la famille l'efface pour de bon")
	Famille.supprimer(id2)


func _reseau() -> void:
	print("--- ④ le vrai catalogue (si le réseau répond) ---")
	var d = Distante.new()
	root.add_child(d)
	var catalogue: Dictionary = await d.lire_catalogue()
	if catalogue.is_empty():
		print("  (pas de réseau ou serveur muet : étape sautée, ce n'est pas un échec)")
	else:
		_verifier(int(catalogue.get("version", 0)) == 1 and (catalogue["vignettes"] as Array).size() > 10 and catalogue.has("dossiers"),
			"coccos.org répond : %d vignettes, %d dossiers" % [(catalogue["vignettes"] as Array).size(), (catalogue["dossiers"] as Array).size()])
	d.queue_free()
