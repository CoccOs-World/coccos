## Les contrôles d'un paquet de la logithèque (DOCS/CDC_logitheque_paquets.md), partagés par
## verifier_paquet.gd (lancé par fabriquer_paquet.sh) et les preuves.
##
##   repertoire(pck)            les chemins du .pck, lus dans son répertoire (sans le charger)
##   contenu(chemins, id)       [[ok, libellé], …] : tout sous res://jeux_integres/<id>/, plus les ressources
##                              importées et les trois fichiers techniques que Godot met dans tout paquet ;
##                              aucun original d'image ou de son, seulement les importés
##   remaps(chemins)            [[ok, libellé], …] : chaque .import pointe vers un fichier présent dans le paquet
##                              (paquet déjà chargé)
##   ressources(chemins, id)    {images, sons, videos, echecs} : chaque image, son et vidéo du jeu se charge
##   noeuds_medias(noeud)       {textures, sons} : ce que porte la scène instanciée
extends RefCounted

## Les fichiers que Godot ajoute à tout paquet exporté (relus au chargement : classes, UID).
const TECHNIQUES := [".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin", "project.binary"]
const ORIGINAUX := ["png", "jpg", "jpeg", "webp", "svg", "mp3", "wav", "ogg"]


## Les chemins (sans « res:// ») d'un .pck Godot 4, lus dans son répertoire. [] s'il ne se lit pas.
static func repertoire(pck: String) -> Array:
	var f := FileAccess.open(pck, FileAccess.READ)
	if f == null or f.get_32() != 0x43504447:  # « GDPC »
		return []
	var version := f.get_32()
	f.get_32()  # majeur
	f.get_32()  # mineur
	f.get_32()  # correctif
	f.get_32()  # drapeaux
	f.get_64()  # base des fichiers
	if version >= 3:
		f.seek(f.get_64())  # le répertoire est à la fin
	else:
		for i in 16:
			f.get_32()  # réservé
	var n := f.get_32()
	var chemins := []
	for i in n:
		var longueur := f.get_32()
		var octets := f.get_buffer(longueur)
		if octets.find(0) >= 0:
			octets = octets.slice(0, octets.find(0))  # le chemin est complété de zéros
		var chemin := octets.get_string_from_utf8()
		f.get_64()  # position
		f.get_64()  # taille
		f.get_buffer(16)  # md5
		f.get_32()  # drapeaux
		chemins.append(chemin.trim_prefix("res://"))
	return chemins


static func contenu(chemins: Array, id: String) -> Array:
	var r := []
	var dedans := "jeux_integres/%s/" % id
	var ailleurs := chemins.filter(func(c: String) -> bool:
		return not c.begins_with(dedans) and not c.begins_with(".godot/imported/") \
			and not c.begins_with(".godot/exported/") and not TECHNIQUES.has(c))
	r.append([not chemins.is_empty(), "le répertoire du paquet se lit : %d fichiers" % chemins.size()])
	r.append([ailleurs.is_empty(), "rien hors de res://%s (sauf importés et fichiers techniques)%s" % [dedans,
		"" if ailleurs.is_empty() else " : " + str(ailleurs.slice(0, 5))]])
	var du_jeu := chemins.filter(func(c: String) -> bool: return c.begins_with(dedans))
	r.append([du_jeu.any(func(c: String) -> bool: return c.ends_with(".import")),
		"les ressources du jeu y sont importées (%d .import)" % du_jeu.filter(func(c: String) -> bool: return c.ends_with(".import")).size()])
	var originaux := du_jeu.filter(func(c: String) -> bool: return ORIGINAUX.has(c.get_extension().to_lower()))
	r.append([originaux.is_empty(), "aucun original d'image ou de son (seulement les importés)%s" % (
		"" if originaux.is_empty() else " : " + str(originaux.slice(0, 5)))])
	return r


## Chaque .import du jeu (paquet chargé) pointe vers des fichiers importés présents dans le paquet.
static func remaps(chemins: Array) -> Array:
	var presents := {}
	for c in chemins:
		presents[c] = true
	var manquants := []
	var n := 0
	for c: String in chemins:
		if not c.ends_with(".import") or not c.begins_with("jeux_integres/"):
			continue
		var cfg := ConfigFile.new()
		if cfg.parse(FileAccess.get_file_as_string("res://" + c)) != OK or not cfg.has_section("remap"):
			manquants.append(c)
			continue
		for cle in cfg.get_section_keys("remap"):
			if cle.begins_with("path"):
				n += 1
				var cible := String(cfg.get_value("remap", cle)).trim_prefix("res://")
				if not presents.has(cible):
					manquants.append(cible)
	return [[manquants.is_empty() and n > 0, "%d fichiers importés désignés par les .import, tous dans le paquet%s" % [n,
		"" if manquants.is_empty() else " — manquent : " + str(manquants.slice(0, 5))]]]


## Charge chaque image, son et vidéo du jeu (depuis le paquet chargé).
static func ressources(chemins: Array, id: String) -> Dictionary:
	var bilan := {"images": 0, "sons": 0, "videos": 0, "echecs": []}
	for c: String in chemins:
		if not c.begins_with("jeux_integres/%s/" % id):
			continue
		var source := ""
		if c.ends_with(".import"):
			source = "res://" + c.trim_suffix(".import")
		elif c.get_extension() == "ogv":
			source = "res://" + c
		else:
			continue
		var res := ResourceLoader.load(source, "", ResourceLoader.CACHE_MODE_REUSE)
		if res is Texture2D:
			bilan["images"] += 1
		elif res is AudioStream:
			bilan["sons"] += 1
		elif res is VideoStream:
			bilan["videos"] += 1
		elif res == null:
			bilan["echecs"].append(source)
	return bilan


## Les textures et les sons portés par les nœuds d'une scène instanciée.
static func noeuds_medias(noeud: Node) -> Dictionary:
	var compte := {"textures": 0, "sons": 0}
	var pile: Array[Node] = [noeud]
	while not pile.is_empty():
		var n: Node = pile.pop_back()
		pile.append_array(n.get_children())
		for p in ["texture", "texture_normal", "icon"]:
			if p in n and n.get(p) is Texture2D:
				compte["textures"] += 1
		if "stream" in n and n.get("stream") is AudioStream:
			compte["sons"] += 1
	return compte
