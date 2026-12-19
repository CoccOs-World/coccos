## CoccOs V2 — les jeux en paquets, sur le poste (DOCS/CDC_logitheque_paquets.md, Freddy 19/12/2026).
##
## Un gros jeu ne voyage plus dans l'installeur : c'est un paquet (.pck Godot) que l'adulte installe
## depuis la logithèque (Réglages › Logithèque, mode parent). Un jeu installé vit dans user://jeux/<id>/ :
##   fiche.json   son entrée du catalogue, écrite EN DERNIER : c'est elle qui dit « installé » ;
##   paquet.pck   ses fichiers, tous sous res://jeux_integres/<id>/ (et leurs ressources importées) ;
##   icone.png    sa tuile.
## Au démarrage du bureau V2 (charger_tous), chaque jeu installé dont le moteur (majeur.mineur) est
## celui du bureau est chargé (ProjectSettings.load_resource_pack), puis greffé au registre des
## applications : il se comporte comme un jeu intégré. Un paquet incompatible ou abîmé est ignoré sans
## rien montrer à l'enfant ; la logithèque le signale à l'adulte (signales).
## Un .pck ne se décharge pas : désinstallé, le jeu quitte le registre jusqu'au prochain démarrage.
##
## Rien ici ne touche au réseau (logitheque_distante.gd le fait) : les preuves passent cette partie seule.
extends RefCounted

const Registre := preload("res://scripts/registre_jeux.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")

const RACINE := "user://jeux"
const FICHE := "fiche.json"
const PAQUET := "paquet.pck"
const ICONE := "icone.png"
## Le téléchargement s'écrit sous ce nom, puis est renommé PAQUET une fois vérifié.
const PARTIEL := "paquet.pck.part"

## id → fiche des paquets chargés pendant cette session (un même .pck ne se charge qu'une fois).
static var charges := {}
## id → raison (« incompatible », « abime ») des jeux installés que le bureau n'a pas pu charger.
static var signales := {}


## Le moteur du bureau, comme le champ « godot » d'une fiche : « 4.7 ».
static func moteur() -> String:
	var v := Engine.get_version_info()
	return "%d.%d" % [v["major"], v["minor"]]


static func compatible(fiche: Dictionary) -> bool:
	return String(fiche.get("godot", "")) == moteur()


static func dossier(id: String) -> String:
	return "%s/%s" % [RACINE, id]


# --- Les fiches -------------------------------------------------------------------------------------

## Une fiche (entrée du catalogue) est-elle sûre et complète ? Un id simple, une scène DANS
## res://jeux_integres/<id>/, des chemins relatifs au catalogue qui ne sortent pas de son dossier
## (le paquet vient toujours du serveur de la logithèque), une taille, une empreinte SHA-256.
static func fiche_valide(f: Variant) -> bool:
	if not (f is Dictionary):
		return false
	var d: Dictionary = f
	var id := String(d.get("id", ""))
	if id == "" or not id.is_valid_ascii_identifier() or id != id.to_lower():
		return false
	var scene := String(d.get("scene", ""))
	if not scene.begins_with("res://jeux_integres/%s/" % id) or scene.contains(".."):
		return false
	for cle in ["version", "godot"]:
		if String(d.get(cle, "")).strip_edges() == "":
			return false
	for cle in ["paquet", "icone"]:
		if not chemin_relatif_sur(String(d.get(cle, ""))):
			return false
	if not (d.get("nom", null) is Dictionary) or String((d["nom"] as Dictionary).get("fr", "")) == "":
		return false
	var taille: Variant = d.get("taille", 0)
	if not (taille is int or taille is float) or int(taille) <= 0:
		return false
	var sha := String(d.get("sha256", "")).to_lower()
	return sha.length() == 64 and sha.is_valid_hex_number()


## Un chemin relatif au catalogue, qui n'en sort pas : « puzzle/puzzle-1.0.0.pck ».
static func chemin_relatif_sur(chemin: String) -> bool:
	if chemin == "" or chemin.begins_with("/") or chemin.contains("://") or chemin.contains("\\"):
		return false
	return not chemin.split("/").has("..")


## « 1.2.0 » est-elle plus récente que « 1.1.9 » ? (nombres séparés par des points)
static func plus_recente(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var u := int(x[i]) if i < x.size() else 0
		var v := int(y[i]) if i < y.size() else 0
		if u != v:
			return u > v
	return false


static func lire_fiche(chemin: String) -> Dictionary:
	if not FileAccess.file_exists(chemin):
		return {}
	var donnees: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	return donnees if fiche_valide(donnees) else {}


## Les jeux installés : id → fiche (une fiche lisible et son paquet présent).
static func installes() -> Dictionary:
	var liste := {}
	var d := DirAccess.open(RACINE)
	if d == null:
		return liste
	for id in d.get_directories():
		var f := installe(id)
		if not f.is_empty():
			liste[id] = f
	return liste


## La fiche du jeu installé ({} s'il ne l'est pas).
static func installe(id: String) -> Dictionary:
	var f := lire_fiche("%s/%s" % [dossier(id), FICHE])
	if f.is_empty() or f["id"] != id or not FileAccess.file_exists("%s/%s" % [dossier(id), PAQUET]):
		return {}
	return f


## L'état d'un jeu du catalogue sur ce poste : « incompatible » (pas pour ce moteur), « a_installer »,
## « mise_a_jour » (le catalogue a plus récent, ou le jeu installé n'est plus pour ce moteur),
## « abime » (installé mais pas chargeable) ou « installe ».
static func etat(fiche: Dictionary) -> String:
	if not compatible(fiche):
		return "incompatible"
	var i := installe(String(fiche["id"]))
	if i.is_empty():
		return "a_installer"
	if plus_recente(String(fiche["version"]), String(i["version"])) or not compatible(i):
		return "mise_a_jour"
	if signales.has(fiche["id"]):
		return "abime"
	return "installe"


# --- Charger au démarrage, greffer au registre ------------------------------------------------------

## Au démarrage du bureau V2 : chaque jeu installé est chargé et greffé (sans rien dire à l'enfant).
static func charger_tous() -> void:
	if OS.has_feature("web"):
		return  # pas de logithèque de paquets dans le navigateur
	var d := DirAccess.open(RACINE)
	if d == null:
		return
	for id in d.get_directories():
		if FileAccess.file_exists("%s/%s/%s" % [RACINE, id, FICHE]):
			charger(id)


## Charge un jeu installé et le greffe au registre. Rend "" si c'est fait, sinon la raison
## (« incompatible », « abime »), aussi retenue dans `signales` pour la logithèque.
static func charger(id: String) -> String:
	var raison := _charger(id)
	if raison == "":
		signales.erase(id)
	else:
		signales[id] = raison
	return raison


static func _charger(id: String) -> String:
	var f := lire_fiche("%s/%s" % [dossier(id), FICHE])
	if f.is_empty() or f["id"] != id:
		return "abime"
	if not compatible(f):
		return "incompatible"
	var pck := "%s/%s" % [dossier(id), PAQUET]
	var fichier := FileAccess.open(pck, FileAccess.READ)
	if fichier == null or fichier.get_length() != int(f["taille"]):
		return "abime"
	fichier.close()
	var deja: Dictionary = charges.get(id, {})
	if deja.get("version", "") != f["version"] or deja.get("sha256", "") != f["sha256"]:
		# replace_files : le paquet apporte aussi la liste des classes (class_name) et des UID de ses
		# scripts et ressources, que Godot relit à ce moment-là.
		if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(pck), true):
			return "abime"
	if not ResourceLoader.exists(String(f["scene"])):
		return "abime"
	charges[id] = f
	greffer(f)
	return ""


## Le jeu entre au registre (comme un jeu intégré) ; ses noms et son descriptif, aux Langues.
static func greffer(fiche: Dictionary) -> void:
	var id := String(fiche["id"])
	Langues.textes_paquets["paquet_nom_" + id] = fiche.get("nom", {})
	Langues.textes_paquets["paquet_desc_" + id] = fiche.get("description", {})
	Apps.oublier_images()
	Registre.greffer(entree(fiche))


## L'entrée du registre d'un jeu en paquet. (Le puzzle garde celle du manifeste, qui prime.)
static func entree(fiche: Dictionary) -> Dictionary:
	var id := String(fiche["id"])
	var categorie := String(fiche.get("categorie", ""))
	if categorie != "" and not Registre.CATEGORIES.has(categorie):
		categorie = ""
	var couleur := String(fiche.get("couleur", ""))
	return {"id": id, "nom_cle": "paquet_nom_" + id, "description_cle": "paquet_desc_" + id,
		"couleur": Color.html(couleur) if Color.html_is_valid(couleur) else Color(0.5, 0.5, 0.5),  # donnée : gris faute de couleur
		"scene": String(fiche["scene"]), "categorie": categorie, "web": false,
		"etiquettes": (fiche.get("etiquettes", []) as Array).duplicate() if fiche.get("etiquettes", []) is Array else [],
		"icone": "%s/%s" % [dossier(id), ICONE], "paquet": true}


# --- Installer (les fichiers déjà reçus), désinstaller -----------------------------------------------

## Le paquet téléchargé (dossier/PARTIEL) et l'icône reçue deviennent le jeu installé : taille et
## SHA-256 vérifiées, puis l'icône, le renommage du paquet, et la fiche en dernier ; puis le jeu est
## chargé. Rend "" ou la raison : « abime » (taille ou empreinte fausse), « place » (écriture
## impossible), « incompatible ». En cas d'échec, rien n'est installé (un jeu déjà là reste tel quel).
static func installer_fichiers(fiche: Dictionary, icone: PackedByteArray) -> String:
	var id := String(fiche["id"])
	var partiel := "%s/%s" % [dossier(id), PARTIEL]
	var raison := _verifier(fiche, partiel)
	if raison == "":
		raison = _poser(fiche, partiel, icone)
	if raison != "":
		nettoyer(id)
		return raison
	return charger(id)


static func _verifier(fiche: Dictionary, partiel: String) -> String:
	if not fiche_valide(fiche):
		return "abime"
	if not compatible(fiche):
		return "incompatible"
	var f := FileAccess.open(partiel, FileAccess.READ)
	if f == null:
		return "abime"
	var taille := f.get_length()
	f.close()
	if taille != int(fiche["taille"]):
		return "abime"
	if FileAccess.get_sha256(partiel) != String(fiche["sha256"]).to_lower():
		return "abime"
	return ""


static func _poser(fiche: Dictionary, partiel: String, icone: PackedByteArray) -> String:
	var dir := dossier(String(fiche["id"]))
	var image := Image.new()
	if icone.is_empty() or image.load_png_from_buffer(icone) != OK:
		return "abime"
	var fi := FileAccess.open("%s/%s" % [dir, ICONE], FileAccess.WRITE)
	if fi == null:
		return "place"
	fi.store_buffer(icone)
	fi.close()
	if DirAccess.rename_absolute(partiel, "%s/%s" % [dir, PAQUET]) != OK:
		return "place"
	var ff := FileAccess.open("%s/%s" % [dir, FICHE], FileAccess.WRITE)
	if ff == null:
		return "place"
	ff.store_string(JSON.stringify(fiche, "\t"))
	ff.close()
	return ""


## Après un échec : le fichier partiel part ; un dossier sans jeu installé aussi.
static func nettoyer(id: String) -> void:
	var dir := dossier(id)
	DirAccess.remove_absolute("%s/%s" % [dir, PARTIEL])
	if not FileAccess.file_exists("%s/%s" % [dir, FICHE]):
		for nom in [PAQUET, ICONE]:
			DirAccess.remove_absolute("%s/%s" % [dir, nom])
		DirAccess.remove_absolute(dir)


## Désinstalle : les fichiers du poste sont supprimés, le jeu quitte le registre tout de suite.
## (Le .pck reste chargé jusqu'au prochain démarrage : Godot ne sait pas le décharger.)
static func desinstaller(id: String) -> void:
	var dir := dossier(id)
	for nom in [FICHE, PAQUET, ICONE, PARTIEL]:
		DirAccess.remove_absolute("%s/%s" % [dir, nom])
	DirAccess.remove_absolute(dir)
	signales.erase(id)
	Apps.oublier_images()
	Registre.retirer(id)


# --- Pour l'écran -------------------------------------------------------------------------------------

## Un poids lisible : « 102 Mo » (« 102 MB » en anglais et en espagnol).
static func poids(octets: int) -> String:
	var unite_mo := "Mo" if Langues.langue == "fr" else "MB"
	var unite_ko := "ko" if Langues.langue == "fr" else "kB"
	if octets >= 1000 * 1000:
		return "%d %s" % [roundi(octets / 1000000.0), unite_mo]
	return "%d %s" % [maxi(1, roundi(octets / 1000.0)), unite_ko]
