## Vérifie un paquet de la logithèque sur un bureau SANS le dossier du jeu (DOCS/CDC_logitheque_paquets.md).
## Lancé par fabriquer_paquet.sh dans une copie du bureau d'où res://jeux_integres/<id>/ est retiré :
##   godot --headless --path <copie> --script res://outils/logitheque/verifier_paquet.gd -- <paquet.pck> <id> <scène>
## ① le contenu du .pck (son répertoire) ; ② chargé, ses .import pointent dans le paquet ; ③ chaque image,
## son et vidéo du jeu se charge ; ④ la scène se charge, s'instancie, vit 30 images, sans erreur.
## Code de sortie 0 = tout vert.
extends SceneTree

const Controle := preload("res://outils/logitheque/controle_paquet.gd")


class Compteur extends Logger:
	var erreurs: Array[String] = []

	func _log_error(_fonction: String, fichier: String, ligne: int, code: String, raison: String, _editeur: bool,
			_genre: int, _pile: Array[ScriptBacktrace]) -> void:
		erreurs.append("%s:%d %s %s" % [fichier, ligne, code, raison])

	func _log_message(_message: String, _erreur: bool) -> void:
		pass


var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		print("Usage : -- <paquet.pck> <id> <scène>")
		quit(2)
		return
	var pck: String = args[0]
	var id: String = args[1]
	var scene: String = args[2]
	print("=== VÉRIFICATION DU PAQUET « %s » (%s) ===" % [id, pck.get_file()])
	_verifier(not ResourceLoader.exists(scene), "le bureau de vérification n'a pas le jeu en source (%s absent)" % scene)

	var chemins := Controle.repertoire(pck)
	for r in Controle.contenu(chemins, id):
		_verifier(r[0], r[1])
	var compteur := Compteur.new()
	OS.add_logger(compteur)
	_verifier(ProjectSettings.load_resource_pack(pck, true), "le paquet se charge (load_resource_pack)")
	for r in Controle.remaps(chemins):
		_verifier(r[0], r[1])
	var bilan := Controle.ressources(chemins, id)
	_verifier((bilan["echecs"] as Array).is_empty() and bilan["images"] > 0,
		"chaque ressource du jeu se charge : %d images, %d sons, %d vidéos%s" % [bilan["images"], bilan["sons"], bilan["videos"],
		"" if (bilan["echecs"] as Array).is_empty() else " — échecs : " + str((bilan["echecs"] as Array).slice(0, 5))])

	var paquet: PackedScene = ResourceLoader.load(scene, "PackedScene") if ResourceLoader.exists(scene) else null
	_verifier(paquet != null, "la scène se charge : " + scene)
	if paquet != null:
		var noeud := paquet.instantiate()
		_verifier(noeud != null, "la scène s'instancie")
		if noeud != null:
			root.add_child(noeud)
			for i in 30:
				await process_frame
			var medias := Controle.noeuds_medias(noeud)
			_verifier(medias["textures"] > 0, "la scène vivante porte ses images : %d textures, %d sons" % [medias["textures"], medias["sons"]])
			noeud.queue_free()
			await process_frame
	OS.remove_logger(compteur)
	_verifier(compteur.erreurs.is_empty(), "aucune erreur pendant le chargement et la vie de la scène%s" % (
		"" if compteur.erreurs.is_empty() else " : " + str(compteur.erreurs.slice(0, 5))))
	print("TOUT VERT" if _echecs == 0 else "=== %d ÉCHEC(S) ===" % _echecs)
	quit(0 if _echecs == 0 else 1)
