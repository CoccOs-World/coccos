## CoccOs V2 — la logithèque distante : les jeux en paquets de coccos.org (DOCS/CDC_logitheque_paquets.md).
##
## Sans compte, sans rien envoyer : on lit le catalogue public (https://coccos.org/logitheque/catalogue.json),
## puis on télécharge le paquet d'un jeu et son icône. Confiance : tout vient du dossier du catalogue, par
## HTTPS (les chemins de la fiche sont relatifs et n'en sortent pas, logitheque_paquets.gd le vérifie),
## et l'empreinte SHA-256 du paquet est vérifiée avant de l'installer.
## Le paquet s'écrit sous un nom temporaire (user://jeux/<id>/paquet.pck.part), puis il est vérifié et
## renommé (logitheque_paquets.gd, installer_fichiers) : en cas d'échec ou d'annulation, rien n'est installé.
##
## Usage (un nœud dans l'arbre, pour HTTPRequest) :
##   var d := LogithequeDistante.new(); add_child(d)
##   var catalogue: Dictionary = await d.lire_catalogue()     # {} si le réseau manque
##   d.progression.connect(func(recus, total): …)
##   var raison: String = await d.installer(fiche)           # "" = installé ; sinon « reseau », « place »,
##                                                           # « abime », « incompatible », « annule »
##   d.annuler()                                             # pendant un téléchargement
extends Node

const Paquets := preload("res://v2/scripts/logitheque_paquets.gd")

const SERVEUR := "https://coccos.org/logitheque/"
const CATALOGUE := "catalogue.json"
const DELAI := 20.0
## Ce qu'il faut de place en plus du paquet (l'ancien reste là le temps de la mise à jour).
const MARGE := 20 * 1000 * 1000

signal progression(recus: int, total: int)

## Le dossier du catalogue (les preuves le changent pour un serveur local).
var serveur := SERVEUR
## Le dernier catalogue lu : la fenêtre, reconstruite avec le bureau, le retrouve sans relire le réseau.
static var dernier_catalogue := {}

var _requete: HTTPRequest = null
var _resultat: Array = []
var _annule := false
var _id_en_cours := ""


## Le catalogue de la logithèque : {"version": 1, "jeux": [fiches valides]} ; {} si le réseau ou le
## serveur manque. Une fiche abîmée est écartée, les autres restent.
func lire_catalogue() -> Dictionary:
	var corps: PackedByteArray = await _telecharger_url(serveur + CATALOGUE)
	if corps.is_empty():
		return {}
	var donnees: Variant = JSON.parse_string(corps.get_string_from_utf8())
	if not (donnees is Dictionary) or not ((donnees as Dictionary).get("jeux", null) is Array):
		return {}
	var jeux := []
	for f: Variant in donnees["jeux"]:
		if Paquets.fiche_valide(f):
			jeux.append(f)
	dernier_catalogue = {"version": int(donnees.get("version", 1)), "jeux": jeux}
	return dernier_catalogue


## L'icône d'une fiche (les octets du PNG ; vide si le réseau manque).
func lire_icone(fiche: Dictionary) -> PackedByteArray:
	return await _telecharger_url(serveur + String(fiche["icone"]))


## Télécharge, vérifie et installe le jeu de cette fiche, puis le charge (il arrive au registre).
## Rend "" si c'est fait, sinon la raison, en un mot que l'écran traduit.
func installer(fiche: Dictionary) -> String:
	if not Paquets.fiche_valide(fiche):
		return "abime"
	if not Paquets.compatible(fiche):
		return "incompatible"
	var id := String(fiche["id"])
	var taille := int(fiche["taille"])
	var poste := DirAccess.open("user://")
	# 0 : la plateforme ne sait pas dire ; on essaie, l'écriture dira s'il manque de la place.
	if poste != null and poste.get_space_left() > 0 and poste.get_space_left() < taille + MARGE:
		return "place"
	DirAccess.make_dir_recursive_absolute(Paquets.dossier(id))
	var partiel := "%s/%s" % [Paquets.dossier(id), Paquets.PARTIEL]
	DirAccess.remove_absolute(partiel)
	_annule = false
	_id_en_cours = id
	var icone: PackedByteArray = await _telecharger_url(serveur + String(fiche["icone"]))
	if _annule:
		return _fin(id, "annule")
	if icone.is_empty():
		return _fin(id, "reseau")
	# Le paquet : écrit directement sur le disque, sous son nom temporaire.
	_requete = HTTPRequest.new()
	_requete.timeout = 0.0  # un gros paquet peut prendre du temps : c'est l'adulte qui annule
	# Sans fil d'exécution : « Annuler » répond tout de suite, même si le réseau cale (un fil bloqué
	# dans sa lecture ferait attendre l'écran). Jusqu'à 512 Kio lus par image : ~30 Mo/s à 60 images/s.
	_requete.use_threads = false
	_requete.download_chunk_size = 512 * 1024
	_requete.download_file = partiel
	_requete.body_size_limit = taille + 1  # plus gros que prévu : abîmé, on s'arrête là
	add_child(_requete)
	_resultat = []
	_requete.request_completed.connect(func(r: int, code: int, _e: PackedStringArray, _c: PackedByteArray) -> void:
		_resultat = [r, code])
	if _requete.request(serveur + String(fiche["paquet"]), ["User-Agent: CoccOs"]) != OK:
		return _fin(id, "reseau")
	progression.emit(0, taille)
	while _resultat.is_empty() and not _annule and is_inside_tree():
		await get_tree().process_frame
		if is_instance_valid(_requete):
			progression.emit(_requete.get_downloaded_bytes(), taille)
	if _annule or _resultat.is_empty():
		return _fin(id, "annule")
	var r: int = _resultat[0]
	var code: int = _resultat[1]
	_liberer_requete()
	if r == HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN or r == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
		return _fin(id, "place")
	if r == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
		return _fin(id, "abime")
	if r != HTTPRequest.RESULT_SUCCESS or code != 200:
		return _fin(id, "reseau")
	progression.emit(taille, taille)
	_id_en_cours = ""
	return Paquets.installer_fichiers(fiche, icone)


## Arrête le téléchargement en cours : rien n'est installé.
func annuler() -> void:
	_annule = true
	if is_instance_valid(_requete):
		_requete.cancel_request()


func en_cours() -> bool:
	return _id_en_cours != ""


func _fin(id: String, raison: String) -> String:
	_liberer_requete()
	Paquets.nettoyer(id)
	_id_en_cours = ""
	return raison


func _liberer_requete() -> void:
	if is_instance_valid(_requete):
		_requete.cancel_request()
		_requete.queue_free()
	_requete = null


## La fenêtre se ferme pendant un téléchargement : on l'arrête, et le fichier partiel part.
func _exit_tree() -> void:
	if _id_en_cours != "":
		var id := _id_en_cours
		annuler()
		_liberer_requete()
		Paquets.nettoyer(id)
		_id_en_cours = ""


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
