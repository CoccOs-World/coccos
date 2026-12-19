## Preuve « le puzzle réel, depuis le vrai catalogue » (DOCS/CDC_logitheque_paquets.md). RÉSEAU REQUIS
## (~120 Mo téléchargés) : hors de outils/preuves_v2.sh. À lancer sur une copie du bureau SANS
## res://jeux_integres/puzzle/ (comme le .deb et l'APK V2), avec un XDG_DATA_HOME neuf, en deux temps :
##   godot --headless --path <copie> --script res://outils/preuve_v2_logitheque_puzzle_reel.gd -- installer
##       le bureau n'a pas le puzzle ; installé depuis https://coccos.org/logitheque/ ; son paquet vérifié ;
##       chaque image, son et vidéo se charge ; la scène s'instancie et vit, sans erreur.
##   godot --headless --path <copie> --script res://outils/preuve_v2_logitheque_puzzle_reel.gd -- demarrer
##       (même XDG_DATA_HOME) un « redémarrage » : le VRAI bureau V2 se lance, charge le paquet, montre le
##       puzzle dans le dossier « souris » et le lance ; puis désinstallation : il quitte le bureau.
extends SceneTree

const Registre := preload("res://scripts/registre_jeux.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Paquets := preload("res://v2/scripts/logitheque_paquets.gd")
const Distante := preload("res://v2/scripts/logitheque_distante.gd")
const Controle := preload("res://outils/logitheque/controle_paquet.gd")
const ID := "puzzle"
const SCENE := "res://jeux_integres/puzzle/scenes/accueil.tscn"


class Compteur extends Logger:
	var erreurs: Array[String] = []

	func _log_error(_fonction: String, fichier: String, ligne: int, code: String, raison: String, _editeur: bool,
			_genre: int, _pile: Array[ScriptBacktrace]) -> void:
		erreurs.append("%s:%d %s %s" % [fichier, ligne, code, raison])

	func _log_message(_message: String, _erreur: bool) -> void:
		pass


var _echecs := 0
var _compteur := Compteur.new()


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _dans_souris() -> bool:
	return Apps.du_dossier("souris").any(func(a: Dictionary) -> bool: return a["id"] == ID)


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	OS.add_logger(_compteur)
	await process_frame  # l'arbre est prêt (HTTPRequest en a besoin)
	var temps: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "installer"
	if temps == "demarrer":
		await _demarrer()
	else:
		await _installer()
	OS.remove_logger(_compteur)
	var erreurs := _compteur.erreurs.filter(func(e: String) -> bool: return not e.contains("piper"))
	_verifier(erreurs.is_empty(), "aucune erreur pendant tout cela%s" % ("" if erreurs.is_empty() else " : " + str(erreurs.slice(0, 5))))
	print("TOUT VERT" if _echecs == 0 else "=== %d ÉCHEC(S) ===" % _echecs)
	quit(0 if _echecs == 0 else 1)


func _installer() -> void:
	print("=== LE PUZZLE RÉEL, DEPUIS LE VRAI CATALOGUE ===")
	_verifier(not DirAccess.dir_exists_absolute("res://jeux_integres/puzzle") and not ResourceLoader.exists(SCENE),
		"ce bureau n'a pas res://jeux_integres/puzzle/ (comme le .deb et l'APK V2)")
	_verifier(Registre.appli(ID).is_empty() and not _dans_souris(), "avant : pas de puzzle au registre ni dans le dossier « souris »")
	_verifier(Paquets.installes().is_empty(), "avant : user://jeux/ est vide (XDG_DATA_HOME neuf)")

	var d: Node = Distante.new()
	root.add_child(d)
	var catalogue: Dictionary = await d.lire_catalogue()
	var fiches: Array = (catalogue.get("jeux", []) as Array).filter(func(f: Dictionary) -> bool: return f["id"] == ID)
	_verifier(fiches.size() == 1, "le vrai catalogue (%s) a le puzzle" % Distante.SERVEUR)
	if fiches.is_empty():
		return
	var fiche: Dictionary = fiches[0]
	print("       %s %s, Godot %s, %d octets (%s), SHA-256 %s" % [fiche["id"], fiche["version"], fiche["godot"],
		fiche["taille"], Paquets.poids(int(fiche["taille"])), fiche["sha256"]])
	_verifier(Paquets.etat(fiche) == "a_installer", "état : à installer")

	var pas := [0]
	d.progression.connect(func(_r: int, _t: int) -> void: pas[0] += 1)
	var debut := Time.get_ticks_msec()
	var raison: String = await d.installer(fiche)
	_verifier(raison == "", "installé depuis %s en %.1f s (%d mesures de progression)%s" % [Distante.SERVEUR,
		(Time.get_ticks_msec() - debut) / 1000.0, pas[0], "" if raison == "" else " — raison : " + raison])
	var pck := Paquets.dossier(ID) + "/paquet.pck"
	_verifier(FileAccess.get_sha256(pck) == fiche["sha256"] and FileAccess.file_exists(Paquets.dossier(ID) + "/icone.png")
		and FileAccess.file_exists(Paquets.dossier(ID) + "/fiche.json"), "user://jeux/puzzle/ : paquet (empreinte relue), icône, fiche")
	_verifier(Paquets.etat(fiche) == "installe" and not Registre.appli(ID).is_empty() and _dans_souris(),
		"au registre, dans le dossier « souris » du bureau, sans redémarrer")

	var chemins := Controle.repertoire(ProjectSettings.globalize_path(pck))
	for r in Controle.contenu(chemins, ID):
		_verifier(r[0], r[1])
	for r in Controle.remaps(chemins):
		_verifier(r[0], r[1])
	var bilan := Controle.ressources(chemins, ID)
	_verifier((bilan["echecs"] as Array).is_empty() and bilan["images"] > 200 and bilan["sons"] > 0 and bilan["videos"] > 0,
		"chaque ressource se charge depuis le paquet : %d images, %d sons, %d vidéos%s" % [bilan["images"], bilan["sons"], bilan["videos"],
		"" if (bilan["echecs"] as Array).is_empty() else " — échecs : " + str((bilan["echecs"] as Array).slice(0, 5))])
	var scene: PackedScene = load(SCENE)
	_verifier(scene != null, "la scène du puzzle se charge : " + SCENE)
	if scene == null:
		return
	var noeud := scene.instantiate()
	_verifier(noeud != null, "elle s'instancie")
	root.add_child(noeud)
	for i in 60:
		await process_frame
	var medias := Controle.noeuds_medias(noeud)
	_verifier(medias["textures"] > 0 and medias["sons"] > 0, "vivante 60 images : %d textures, %d sons portés par ses nœuds" % [medias["textures"], medias["sons"]])
	var sons_en_cours := noeud.find_children("*", "AudioStreamPlayer", true, false).filter(
		func(n: Node) -> bool: return (n as AudioStreamPlayer).playing)
	print("       (sons en lecture : %d)" % sons_en_cours.size())
	noeud.queue_free()
	await process_frame


func _demarrer() -> void:
	print("=== REDÉMARRAGE : LE VRAI BUREAU V2 CHARGE LE PUZZLE INSTALLÉ ===")
	_verifier(not ResourceLoader.exists(SCENE) and Registre.appli(ID).is_empty(), "au lancement, avant le bureau : pas de puzzle")
	var bureau: Node = (load("res://v2/scenes/bureau_v2.tscn") as PackedScene).instantiate()
	root.add_child(bureau)
	current_scene = bureau
	for i in 10:
		await process_frame
	_verifier(ResourceLoader.exists(SCENE) and Paquets.charges.has(ID) and Paquets.signales.is_empty(),
		"le bureau V2 a chargé le paquet au démarrage (charger_tous)")
	_verifier(not Registre.appli(ID).is_empty() and _dans_souris(), "le puzzle est dans le dossier « souris » du bureau")
	var app := Apps.par_id(ID)
	var noms := []
	for l in ["fr", "en", "es"]:
		Langues.langue = l
		noms.append(Apps.nom(app))
	Langues.langue = "fr"
	_verifier(noms == ["Le jeu du puzzle", "Puzzle game", "El puzle"] and Apps.texture(app["icone"]) != null,
		"son nom (%s) et sa plaque (%s)" % [noms, app["icone"]])
	bureau.ouvrir(ID)
	for i in 60:
		await process_frame
	var courante := current_scene
	_verifier(courante != null and courante.scene_file_path == SCENE,
		"le bureau le lance : la scène courante est %s" % (courante.scene_file_path if courante else "rien"))
	Paquets.desinstaller(ID)
	_verifier(not DirAccess.dir_exists_absolute(Paquets.dossier(ID)) and Registre.appli(ID).is_empty() and not _dans_souris(),
		"désinstallé : fichiers supprimés, hors du registre et du dossier « souris »")
	if courante:
		courante.queue_free()
	await process_frame
