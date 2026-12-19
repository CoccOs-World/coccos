## CoccOs V2 — la pictOthèque distante : obtenir des pictos depuis coccos.org (DOCS/CDC_mode_parent_pictos.md).
##
## Sans compte, sans rien envoyer : on lit le catalogue public, puis on télécharge les images voulues
## (un dossier entier, un mot-clé entier, ou quelques fiches). Tout s'écrit dans user://pictotheque/,
## de la même forme que res://classeur/bibliotheque/ : la Bibliotheque et les Langues le lisent ensuite
## comme leur deuxième source. Rien n'est jamais supprimé sur la pictOthèque.
##
## Usage (un nœud dans l'arbre, pour HTTPRequest) :
##   var d := PictothequeDistante.new(); add_child(d)
##   var catalogue: Dictionary = await d.lire_catalogue()          # {} si le réseau manque
##   var ids := PictothequeDistante.manquantes(catalogue, {"dossier": "repas"})
##   var bilan: Dictionary = await d.telecharger(catalogue, ids)  # {ok, echecs}
## La partie « écrire sur le disque » (ecrire) ne touche pas au réseau : les preuves la passent seule.
extends Node

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")

const SERVEUR := "https://coccos.org"
const CATALOGUE := "/pictotheque/catalogue.json"
const DELAI := 20.0
const COLONNES := ["id", "image", "mot", "tags", "nature", "paquet", "auteur", "licence"]

signal progression(faites: int, total: int)

## Le serveur lu (les preuves peuvent le changer).
var serveur := SERVEUR


## Le catalogue de la pictOthèque ({} si le réseau ou le serveur manque).
func lire_catalogue() -> Dictionary:
	var corps: PackedByteArray = await _telecharger_url(serveur + CATALOGUE)
	if corps.is_empty():
		return {}
	var donnees: Variant = JSON.parse_string(corps.get_string_from_utf8())
	if not (donnees is Dictionary) or not (donnees as Dictionary).has("vignettes"):
		return {}
	return donnees


## Télécharge les images de ces ids, puis écrit tout dans user://pictotheque/. Une image qui
## échoue n'empêche pas les autres ; on peut relancer.
func telecharger(catalogue: Dictionary, ids: Array) -> Dictionary:
	var images := {}
	var echecs := []
	var modele: String = catalogue.get("image", "/pictotheque/image/{id}/512.webp")
	for i in ids.size():
		var id: String = ids[i]
		var octets: PackedByteArray = await _telecharger_url(serveur + modele.replace("{id}", id.uri_encode()))
		if octets.size() > 12 and octets.slice(0, 4).get_string_from_ascii() == "RIFF":
			images[id] = octets
		else:
			echecs.append(id)
		progression.emit(i + 1, ids.size())
	ecrire(catalogue, images)
	return {"ok": images.size(), "echecs": echecs}


## Ce qu'un dossier ou un mot-clé apporterait que le poste n'a pas encore.
## filtre : {"dossier": tag} (ses sous-dossiers compris), {"motcle": mot}, ou {} pour tout.
static func manquantes(catalogue: Dictionary, filtre: Dictionary = {}) -> Array:
	var tags_voulus := {}
	if filtre.has("dossier"):
		tags_voulus[filtre["dossier"]] = true
		var ajoute := true
		while ajoute:  # les sous-dossiers, à toute profondeur
			ajoute = false
			for d: Dictionary in catalogue.get("dossiers", []):
				if tags_voulus.has(d.get("parent", "")) and not tags_voulus.has(d["tag"]):
					tags_voulus[d["tag"]] = true
					ajoute = true
	elif filtre.has("motcle"):
		tags_voulus[filtre["motcle"]] = true
	var ids := []
	for v: Dictionary in catalogue.get("vignettes", []):
		if not Bibliotheque.vignette(String(v["id"])).is_empty():
			continue  # déjà sur le poste (embarquée, téléchargée ou retirée du jeu)
		if tags_voulus.is_empty() or (v.get("tags", []) as Array).any(func(t: String) -> bool: return tags_voulus.has(t)):
			ids.append(String(v["id"]))
	return ids


## Les dossiers et mots-clés à proposer, avec ce qu'ils apporteraient : [{genre, tag, nom, nombre}].
static func propositions(catalogue: Dictionary, langue := "fr") -> Array:
	var liste := []
	for d: Dictionary in catalogue.get("dossiers", []):
		var n := manquantes(catalogue, {"dossier": d["tag"]}).size()
		if n > 0:
			var nom: String = d.get(langue, "")
			liste.append({"genre": "dossier", "tag": d["tag"], "nom": nom if nom != "" else String(d.get("fr", d["tag"])), "nombre": n})
	for m: Dictionary in catalogue.get("motscles", []):
		var n := manquantes(catalogue, {"motcle": m["fr"]}).size()
		if n > 0:
			var nom: String = m.get(langue, "")
			liste.append({"genre": "motcle", "tag": m["fr"], "nom": nom if nom != "" else String(m["fr"]), "nombre": n})
	return liste


## Écrit dans user://pictotheque/ : les images reçues, leurs lignes de vignettes.csv et de
## langues/mots.csv (ajoutées à celles déjà là), puis l'arbre et les noms du catalogue entier.
static func ecrire(catalogue: Dictionary, images: Dictionary, racine := Bibliotheque.TELECHARGEE) -> void:
	DirAccess.make_dir_recursive_absolute(racine + "/images")
	DirAccess.make_dir_recursive_absolute(racine + "/langues")
	var lignes := _lire_lignes(racine + "/vignettes.csv")
	var mots := _lire_lignes(racine + "/langues/mots.csv")
	for v: Dictionary in catalogue.get("vignettes", []):
		var id := String(v["id"])
		if not images.has(id):
			continue
		var f := FileAccess.open("%s/images/%s.webp" % [racine, id], FileAccess.WRITE)
		if f == null:
			continue
		f.store_buffer(images[id])
		f.close()
		var mot: Dictionary = v.get("mot", {})
		lignes[id] = [id, id, String(mot.get("fr", id)), ", ".join(PackedStringArray(v.get("tags", []))),
			String(v.get("nature", "")), String(v.get("paquet", "")), String(v.get("auteur", "")), String(v.get("licence", ""))]
		mots[id] = [id, String(mot.get("fr", "")), String(mot.get("en", "")), String(mot.get("es", ""))]
	_ecrire_csv(racine + "/vignettes.csv", COLONNES, lignes.values())
	_ecrire_csv(racine + "/langues/mots.csv", ["id", "fr", "en", "es"], mots.values())
	var arbre := []
	var categories := []
	var titres := {}  # tag de section → [tag, fr, en, es]
	for d: Dictionary in catalogue.get("dossiers", []):
		# (19/12/2026) Les sections du dossier : la liste de tags dans l'arbre, leurs titres à part.
		# Absentes (un catalogue d'avant), ou abîmées : pas de sections, rien ne casse.
		var sections := []
		var recues: Variant = d.get("sections", [])
		for s: Variant in (recues if recues is Array else []):
			if s is Dictionary and String(s.get("tag", "")).strip_edges() != "":
				var t := String(s["tag"]).strip_edges()
				sections.append(t)
				if not titres.has(t):
					titres[t] = [t, String(s.get("fr", "")), String(s.get("en", "")), String(s.get("es", ""))]
		arbre.append([d["tag"], d.get("parent", ""), str(d.get("ordre", 10)), d.get("couverture", ""),
			d.get("fr", ""), d.get("en", ""), d.get("es", ""), d.get("tag_en", ""), d.get("tag_es", ""), ", ".join(PackedStringArray(sections))])
		categories.append([d["tag"], d.get("fr", ""), d.get("en", ""), d.get("es", ""), d.get("tag_en", ""), d.get("tag_es", "")])
	_ecrire_csv(racine + "/arbre.csv", ["tag", "parent", "ordre", "couverture", "fr", "en", "es", "tag_en", "tag_es", "sections"], arbre)
	_ecrire_csv(racine + "/langues/categories.csv", ["tag", "fr", "en", "es", "tag_en", "tag_es"], categories)
	_ecrire_csv(racine + "/langues/sections.csv", ["tag", "fr", "en", "es"], titres.values())
	var motscles := []
	for m: Dictionary in catalogue.get("motscles", []):
		motscles.append([m["fr"], m.get("en", ""), m.get("es", "")])
	_ecrire_csv(racine + "/langues/motscles.csv", ["fr", "en", "es"], motscles)
	Bibliotheque.oublier()
	Langues.oublier()


## Retire du poste des pictos téléchargés (l'image et sa ligne) ; la pictOthèque les garde.
static func retirer_du_poste(ids: Array, racine := Bibliotheque.TELECHARGEE) -> void:
	var lignes := _lire_lignes(racine + "/vignettes.csv")
	var mots := _lire_lignes(racine + "/langues/mots.csv")
	for id in ids:
		lignes.erase(id)
		mots.erase(id)
		DirAccess.remove_absolute("%s/images/%s.webp" % [racine, id])
	_ecrire_csv(racine + "/vignettes.csv", COLONNES, lignes.values())
	_ecrire_csv(racine + "/langues/mots.csv", ["id", "fr", "en", "es"], mots.values())
	Bibliotheque.oublier()
	Langues.oublier()


func _telecharger_url(url: String) -> PackedByteArray:
	var requete := HTTPRequest.new()
	requete.timeout = DELAI
	add_child(requete)
	if requete.request(url, ["User-Agent: CoccOs"]) != OK:
		requete.queue_free()
		return PackedByteArray()
	var reponse: Array = await requete.request_completed
	requete.queue_free()
	if int(reponse[0]) != HTTPRequest.RESULT_SUCCESS or int(reponse[1]) != 200:
		return PackedByteArray()
	return reponse[3]


## id → valeurs (les lignes d'un CSV déjà écrit ; {} s'il n'existe pas).
static func _lire_lignes(chemin: String) -> Dictionary:
	var lignes := {}
	var f := FileAccess.open(chemin, FileAccess.READ)
	if f == null:
		return lignes
	f.get_csv_line(";")
	while not f.eof_reached():
		var valeurs := f.get_csv_line(";")
		if valeurs.size() >= 2 and valeurs[0].strip_edges() != "":
			lignes[valeurs[0]] = Array(valeurs)
	return lignes


static func _ecrire_csv(chemin: String, colonnes: Array, lignes: Array) -> void:
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f == null:
		push_warning("pictOthèque distante : écriture impossible — " + chemin)
		return
	f.store_csv_line(PackedStringArray(colonnes), ";")
	for ligne in lignes:
		f.store_csv_line(PackedStringArray(ligne), ";")
	f.close()
