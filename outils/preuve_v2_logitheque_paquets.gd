## Preuve des jeux en paquets de la logithèque V2 (DOCS/CDC_logitheque_paquets.md), SANS réseau.
##
## Un petit paquet d'essai est fabriqué sur place (PCKPacker : une scène, son script, sous
## res://jeux_integres/essai_paquet/) et servi par un petit serveur HTTP local (127.0.0.1), avec un
## catalogue d'essai : le vrai chemin du bureau (HTTPRequest, fichier partiel, vérification, renommage).
##   - hors mode parent, rien de plus dans la logithèque ; en mode parent, « Obtenir des jeux » ;
##   - le catalogue lu, les fiches dangereuses écartées (chemin qui sort, scène hors de son dossier) ;
##   - installer par l'écran : progression, fichiers posés, jeu au registre et sur le bureau, scène
##     instanciable, noms dans les trois langues, tuile du poste ;
##   - empreinte fausse refusée, taille fausse refusée, moteur incompatible refusé : rien d'installé ;
##   - annuler un téléchargement : rien d'installé, pas de fichier partiel ;
##   - un paquet installé incompatible ou abîmé : ignoré au démarrage, signalé en mode parent ;
##   - une entrée du registre sans scène n'apparaît pas sur le bureau ;
##   - mise à jour, puis désinstallation (confirmée) : l'icône quitte le bureau tout de suite ;
##   - hors ligne : la liste dit qu'il faut le réseau, le jeu installé reste montré ;
##   - si le réseau répond : le vrai catalogue de coccos.org se lit et ses fiches sont valides.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_logitheque_paquets.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Registre := preload("res://scripts/registre_jeux.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const Paquets := preload("res://v2/scripts/logitheque_paquets.gd")
const Distante := preload("res://v2/scripts/logitheque_distante.gd")
const ObtenirJeux := preload("res://v2/scripts/reglages/obtenir_jeux_v2.gd")
const PANNEAU := "res://v2/scripts/reglages/panneau_applis_v2.gd"
const ID := "essai_paquet"
const SCENE := "res://jeux_integres/essai_paquet/scenes/essai.tscn"


## Un petit serveur HTTP local : chemin → octets ; les chemins « lents » partent par petits morceaux.
class ServeurLocal extends Node:
	var fichiers := {}
	var lents := {}
	var port := 0
	var _tcp := TCPServer.new()
	var _clients := []

	func demarrer() -> bool:
		for p in range(18680, 18780):
			if _tcp.listen(p, "127.0.0.1") == OK:
				port = p
				return true
		return false

	func adresse() -> String:
		return "http://127.0.0.1:%d/" % port

	func _process(_delta: float) -> void:
		while _tcp.is_connection_available():
			_clients.append({"peer": _tcp.take_connection(), "req": "", "corps": null, "pos": 0, "lent": false})
		for c: Dictionary in _clients.duplicate():
			var peer: StreamPeerTCP = c["peer"]
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_clients.erase(c)
				continue
			if c["corps"] == null:
				var n := peer.get_available_bytes()
				if n > 0:
					c["req"] += peer.get_utf8_string(n)
				if String(c["req"]).contains("\r\n\r\n"):
					var chemin := String(c["req"]).split(" ")[1].trim_prefix("/")
					var corps: PackedByteArray = fichiers.get(chemin, "introuvable".to_utf8_buffer())
					var statut := "200 OK" if fichiers.has(chemin) else "404 Not Found"
					peer.put_data(("HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [statut, corps.size()]).to_utf8_buffer())
					c["corps"] = corps
					c["lent"] = lents.has(chemin)
			else:
				var corps: PackedByteArray = c["corps"]
				var fin := mini(int(c["pos"]) + (16 * 1024 if c["lent"] else corps.size()), corps.size())
				if fin > int(c["pos"]):
					peer.put_data(corps.slice(int(c["pos"]), fin))
					c["pos"] = fin
				if int(c["pos"]) >= corps.size():
					peer.disconnect_from_host()
					_clients.erase(c)


var _echecs := 0
var _serveur: ServeurLocal
var _signaux := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _attendre(condition: Callable, images := 2000) -> bool:
	for i in images:
		if condition.call():
			return true
		await process_frame
	return condition.call()


## Un paquet d'essai : une scène et son script sous res://jeux_integres/<id>/ (PCKPacker).
func _fabriquer(id: String, message: String) -> PackedByteArray:
	var src := "user://essai_src"
	DirAccess.make_dir_recursive_absolute(src)
	var gd := FileAccess.open(src + "/essai.gd", FileAccess.WRITE)
	gd.store_string("extends Node2D\n\nfunc bonjour() -> String:\n\treturn \"%s\"\n" % message)
	gd.close()
	var tscn := FileAccess.open(src + "/essai.tscn", FileAccess.WRITE)
	tscn.store_string("[gd_scene load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"res://jeux_integres/%s/scripts/essai.gd\" id=\"1\"]\n\n[node name=\"Essai\" type=\"Node2D\"]\nscript = ExtResource(\"1\")\n" % id)
	tscn.close()
	var p := PCKPacker.new()
	var pck := src + "/%s.pck" % id
	p.pck_start(pck)
	p.add_file("res://jeux_integres/%s/scripts/essai.gd" % id, src + "/essai.gd")
	p.add_file("res://jeux_integres/%s/scenes/essai.tscn" % id, src + "/essai.tscn")
	p.flush()
	return FileAccess.get_file_as_bytes(pck)


func _fiche(id: String, version: String, octets: PackedByteArray, autre := {}) -> Dictionary:
	var f := {"id": id, "version": version, "godot": Paquets.moteur(),
		"nom": {"fr": "Le jeu d'essai", "en": "Test game", "es": "El juego de prueba"},
		"description": {"fr": "Un paquet fabriqué par la preuve", "en": "A package made by the proof", "es": "Un paquete hecho por la prueba"},
		"categorie": "souris", "etiquettes": ["souris", "essai"], "couleur": "#3080c0",
		"scene": "res://jeux_integres/%s/scenes/essai.tscn" % id, "icone": "%s/icone.png" % id,
		"paquet": "%s/%s-%s.pck" % [id, id, version], "taille": octets.size(),
		"sha256": _sha(octets)}
	f.merge(autre, true)
	return f


func _sha(octets: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(octets)
	return h.finish().hex_encode()


func _publier(fiches: Array, paquets: Dictionary) -> void:
	_serveur.fichiers["catalogue.json"] = JSON.stringify({"version": 1, "jeux": fiches}).to_utf8_buffer()
	for chemin in paquets:
		_serveur.fichiers[chemin] = paquets[chemin]


func _nouveau_panneau() -> Control:
	var p: Control = load(PANNEAU).new()
	p.size = Vector2(900, 640)
	root.add_child(p)
	p.bureau_change.connect(func() -> void: _signaux += 1)
	await process_frame
	return p


func _obtenir(p: Control) -> Control:
	return p.find_child("obtenir_jeux", true, false)


func _ouvrir_obtenir(p: Control) -> Control:
	Distante.dernier_catalogue = {}
	(p.find_child("voir_jeux", true, false) as Button).pressed.emit()
	var o := _obtenir(p)
	if o:
		o.distante.serveur = _serveur.adresse()  # avant la lecture (différée) du catalogue
	return o


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	Langues.langue = "fr"
	Style.appliquer("clair")
	ModeParent.fermer()
	_serveur = ServeurLocal.new()
	root.add_child(_serveur)
	_verifier(_serveur.demarrer(), "serveur local d'essai sur 127.0.0.1:%d" % _serveur.port)

	var icone := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	icone.fill(Color(0.2, 0.5, 0.75))
	var png := icone.save_png_to_buffer()
	var v1 := _fabriquer(ID, "bonjour du paquet")
	var fiche_v1 := _fiche(ID, "1.0.0", v1)
	var faux := _fiche("essai_faux", "1.0.0", v1, {"sha256": "0".repeat(64)})
	var trop := _fiche("essai_trop", "1.0.0", v1, {"taille": v1.size() - 10})
	var vieux := _fiche("essai_vieux", "1.0.0", v1, {"godot": "3.5"})
	var lent := PackedByteArray()
	lent.resize(4 * 1000 * 1000)
	var fiche_lente := _fiche("essai_lent", "1.0.0", lent)
	var dangereuses := [_fiche("essai_sort", "1.0.0", v1, {"paquet": "../ailleurs.pck"}),
		_fiche("essai_scene", "1.0.0", v1, {"scene": "res://scenes/bureau.tscn"}),
		_fiche("essai_url", "1.0.0", v1, {"icone": "https://ailleurs.example/x.png"})]
	_publier([fiche_v1, faux, trop, vieux, fiche_lente] + dangereuses, {
		ID + "/icone.png": png, ID + "/essai_paquet-1.0.0.pck": v1,
		"essai_faux/icone.png": png, "essai_faux/essai_faux-1.0.0.pck": v1,
		"essai_trop/icone.png": png, "essai_trop/essai_trop-1.0.0.pck": v1,
		"essai_vieux/icone.png": png, "essai_vieux/essai_vieux-1.0.0.pck": v1,
		"essai_lent/icone.png": png, "essai_lent/essai_lent-1.0.0.pck": lent})
	_serveur.lents["essai_lent/essai_lent-1.0.0.pck"] = true

	# 1. Une entrée du registre sans scène n'apparaît pas ; le jeu d'essai n'est pas encore là.
	Registre.greffer({"id": "fantome", "nom_cle": "fantome", "couleur": Color.WHITE, "categorie": "souris",
		"scene": "res://jeux_integres/fantome/scenes/rien.tscn"})
	var ids := func(liste: Array) -> Array: return liste.map(func(a: Dictionary) -> String: return a["id"])
	_verifier(Registre.appli("fantome").is_empty() and not ids.call(Apps.du_dossier("souris")).has("fantome")
		and not ids.call(Apps.lancables()).has("fantome"), "une entrée sans scène (ni source ni paquet) n'apparaît nulle part")
	_verifier((not Registre.appli("puzzle").is_empty()) == ResourceLoader.exists(Registre.APPLIS.filter(
		func(a: Dictionary) -> bool: return a["id"] == "puzzle")[0]["scene"]),
		"le puzzle n'est au registre que si sa scène existe (en source ici : %s)" % ResourceLoader.exists("res://jeux_integres/puzzle/scenes/accueil.tscn"))
	_verifier(Registre.appli(ID).is_empty() and not ResourceLoader.exists(SCENE), "avant : le jeu d'essai n'existe pas")

	# 2. Hors mode parent : rien de plus. En mode parent : « Obtenir des jeux ».
	var p := await _nouveau_panneau()
	_verifier(p.find_child("voir_jeux", true, false) == null, "hors mode parent : pas d'« Obtenir des jeux »")
	ModeParent.ouvrir()
	await process_frame
	var b := p.find_child("voir_jeux", true, false) as Button
	_verifier(b != null and b.is_in_group(&"au_doigt") and b.custom_minimum_size.y >= 56, "en mode parent : « Obtenir des jeux » apparaît (au doigt)")

	# 3. Le catalogue : une carte par fiche sûre ; les dangereuses écartées.
	var o := _ouvrir_obtenir(p)
	_verifier(o != null, "l'écran « Obtenir des jeux » s'ouvre")
	var jeux: Node = o.find_child("jeux", true, false) if o else null
	await _attendre(func() -> bool: return jeux != null and jeux.get_child_count() > 0)
	var cartes: Array = jeux.get_children().map(func(n: Node) -> String: return String(n.name)) if jeux else []
	_verifier(cartes.size() == 5 and cartes.has("jeu_" + ID) and not cartes.has("jeu_essai_sort") and not cartes.has("jeu_essai_scene")
		and not cartes.has("jeu_essai_url"), "5 cartes ; écartées : paquet hors du dossier, scène hors du jeu, adresse étrangère : %s" % [cartes])
	var carte: Node = jeux.find_child("jeu_" + ID, false, false)
	var etat: Label = carte.find_child("etat_" + ID, true, false)
	_verifier(carte.get_meta("etat") == "a_installer" and etat.text.contains("À installer") and etat.text.contains("ko"),
		"la carte : poids lisible et état (« %s »)" % etat.text)
	_verifier(carte.find_child("image", true, false) != null, "la carte a sa tuile")
	var carte_vieux: Node = jeux.find_child("jeu_essai_vieux", false, false)
	_verifier(carte_vieux.get_meta("etat") == "incompatible" and carte_vieux.find_child("installer_essai_vieux", true, false) == null
		and (carte_vieux.find_child("etat_essai_vieux", true, false) as Label).text.contains("Incompatible"),
		"moteur 3.5 : « Incompatible avec cette version de CoccOs », pas de bouton Installer")

	# 4. Installer par l'écran.
	var progressions := []
	o.distante.progression.connect(func(r: int, t: int) -> void: progressions.append([r, t]))
	_signaux = 0
	(carte.find_child("installer_" + ID, true, false) as Button).pressed.emit()
	var ok := await _attendre(func() -> bool: return _signaux > 0 or (jeux.find_child("message_" + ID, true, false) as Label).text != "")
	var message: Label = jeux.find_child("message_" + ID, true, false)
	_verifier(ok and message.text == "Installé : le jeu est sur le bureau." and _signaux == 1,
		"installé par l'écran : « %s », bureau_change émis" % message.text)
	_verifier(not progressions.is_empty() and progressions[-1] == [v1.size(), v1.size()], "la progression va jusqu'au bout : %s" % [progressions.back()])
	var dossier := Paquets.dossier(ID)
	_verifier(FileAccess.file_exists(dossier + "/fiche.json") and FileAccess.file_exists(dossier + "/paquet.pck")
		and FileAccess.file_exists(dossier + "/icone.png") and not FileAccess.file_exists(dossier + "/paquet.pck.part"),
		"user://jeux/%s/ : fiche.json, paquet.pck, icone.png ; plus de fichier partiel" % ID)
	_verifier(FileAccess.get_sha256(dossier + "/paquet.pck") == fiche_v1["sha256"], "le paquet posé a l'empreinte du catalogue")
	_verifier(not Registre.appli(ID).is_empty() and ids.call(Apps.du_dossier("souris")).has(ID) and ids.call(Apps.lancables()).has(ID),
		"au registre, dans le dossier « souris » du bureau, dans le lanceur")
	var app := Apps.par_id(ID)
	_verifier(app.get("icone", "") == dossier + "/icone.png" and Apps.texture(app["icone"]) != null, "sa tuile vient du poste (user://)")
	var noms := []
	for l in ["fr", "en", "es"]:
		Langues.langue = l
		noms.append(Apps.nom(app))
	Langues.langue = "fr"
	_verifier(noms == ["Le jeu d'essai", "Test game", "El juego de prueba"], "son nom dans les trois langues : %s" % [noms])
	var scene: PackedScene = load(SCENE)
	var noeud: Node = scene.instantiate() if scene else null
	_verifier(noeud != null and noeud.bonjour() == "bonjour du paquet", "sa scène se charge, s'instancie, son script répond")
	if noeud:
		noeud.free()
	scene = null
	Registre.activer(ID, false)
	_verifier(not ids.call(Apps.du_dossier("souris")).has(ID), "désactivable comme un jeu intégré ([logitheque] %s)" % ID)
	Registre.activer(ID, true)
	_verifier(jeux.find_child("jeu_" + ID, false, false).get_meta("etat") == "installe"
		and jeux.find_child("desinstaller_" + ID, true, false) != null, "la carte dit « Installé », avec « Désinstaller »")

	# 5. Empreinte fausse, taille fausse, moteur incompatible : refusés, rien d'installé.
	var d: Node = o.distante
	for cas in [["essai_faux", faux, "abime", "empreinte SHA-256 fausse"], ["essai_trop", trop, "abime", "taille fausse"],
			["essai_vieux", vieux, "incompatible", "moteur 3.5"]]:
		var raison: String = await d.installer(cas[1])
		_verifier(raison == cas[2] and not DirAccess.dir_exists_absolute(Paquets.dossier(cas[0])) and Registre.appli(cas[0]).is_empty(),
			"%s : refusé (« %s »), rien d'installé" % [cas[3], raison])
	(jeux.find_child("installer_essai_faux", true, false) as Button).pressed.emit()
	await _attendre(func() -> bool: return (jeux.find_child("message_essai_faux", true, false) != null
		and (jeux.find_child("message_essai_faux", true, false) as Label).text != ""))
	var m_faux: Label = jeux.find_child("message_essai_faux", true, false)
	_verifier(m_faux.text == "Le fichier reçu est abîmé : rien n'est installé. Réessayez.", "l'écran le dit simplement : « %s »" % m_faux.text)

	# 6. Annuler un téléchargement (lent) : rien d'installé.
	(jeux.find_child("installer_essai_lent", true, false) as Button).pressed.emit()
	var barre: ProgressBar = jeux.find_child("progression_essai_lent", true, false)
	await _attendre(func() -> bool: return barre.value > 0)
	_verifier(barre.value > 0 and barre.value < barre.max_value and (barre.get_parent() as Control).visible,
		"pendant le téléchargement : la barre avance (%d / %d)" % [barre.value, barre.max_value])
	_verifier((jeux.find_child("desinstaller_" + ID, true, false) as Button).disabled
		and (jeux.find_child("installer_essai_faux", true, false) as Button).disabled, "un seul téléchargement à la fois (les autres boutons attendent)")
	var recu: Label = jeux.find_child("recu_essai_lent", true, false)
	_verifier(recu.text.begins_with("Téléchargement : "), "ce qui est reçu s'écrit : « %s »" % recu.text)
	(jeux.find_child("annuler_essai_lent", true, false) as Button).pressed.emit()
	await _attendre(func() -> bool: return (jeux.find_child("message_essai_lent", true, false) != null
		and (jeux.find_child("message_essai_lent", true, false) as Label).text != ""))
	_verifier((jeux.find_child("message_essai_lent", true, false) as Label).text == "Téléchargement annulé : rien n'est installé."
		and not DirAccess.dir_exists_absolute(Paquets.dossier("essai_lent")), "Annuler : rien d'installé, pas de fichier partiel")

	# 7. Mise à jour : le catalogue a plus récent.
	var v2 := _fabriquer(ID, "bonjour de la version 2")
	var fiche_v2 := _fiche(ID, "1.1.0", v2)
	_publier([fiche_v2], {ID + "/essai_paquet-1.1.0.pck": v2})
	await o._lire()
	var c2: Node = jeux.find_child("jeu_" + ID, false, false)
	_verifier(c2.get_meta("etat") == "mise_a_jour" and (c2.find_child("installer_" + ID, true, false) as Button).text == "Mettre à jour",
		"version 1.1.0 au catalogue : « Mise à jour disponible », bouton « Mettre à jour »")
	(c2.find_child("installer_" + ID, true, false) as Button).pressed.emit()
	await _attendre(func() -> bool: return Paquets.installe(ID).get("version", "") == "1.1.0" and o._en_cours == "")
	var neuf: PackedScene = ResourceLoader.load(SCENE, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var n2: Node = neuf.instantiate() if neuf else null
	_verifier(Paquets.installe(ID)["version"] == "1.1.0" and n2 != null and n2.bonjour() == "bonjour de la version 2",
		"mis à jour : fiche 1.1.0, le nouveau paquet répond (« %s »)" % (n2.bonjour() if n2 else "rien"))
	if n2:
		n2.free()

	# 8. Au démarrage : un paquet installé incompatible ou abîmé est ignoré, et signalé en mode parent.
	for cas in [["essai_ancien", {"godot": "3.5"}], ["essai_casse", {}]]:
		var dir := Paquets.dossier(cas[0])
		DirAccess.make_dir_recursive_absolute(dir)
		var garbage := "pas un paquet".to_utf8_buffer()
		var fp := FileAccess.open(dir + "/paquet.pck", FileAccess.WRITE)
		fp.store_buffer(garbage)
		fp.close()
		var ff := FileAccess.open(dir + "/fiche.json", FileAccess.WRITE)
		ff.store_string(JSON.stringify(_fiche(cas[0], "1.0.0", garbage, cas[1])))
		ff.close()
	Paquets.charger_tous()
	Paquets.charger_tous()  # deux fois : un paquet ne se charge et ne se greffe qu'une fois
	_verifier(Paquets.signales.get("essai_ancien", "") == "incompatible" and Paquets.signales.get("essai_casse", "") == "abime"
		and Registre.appli("essai_ancien").is_empty() and Registre.appli("essai_casse").is_empty(),
		"au démarrage : incompatible et abîmé ignorés, retenus pour l'adulte : %s" % [Paquets.signales])
	_verifier(Registre.applis().filter(func(a: Dictionary) -> bool: return a["id"] == ID).size() == 1, "chargé deux fois : une seule entrée")
	(p.find_child("retour_liste", true, false) as Button).pressed.emit()
	await process_frame
	_verifier(p.find_child("obtenir_souci", true, false) != null, "la logithèque le signale en mode parent")
	o = _ouvrir_obtenir(p)
	jeux = o.find_child("jeux", true, false)
	_publier([fiche_v2], {})
	await _attendre(func() -> bool: return jeux.get_child_count() >= 3)
	var c_casse: Node = jeux.find_child("jeu_essai_casse", false, false)
	_verifier(c_casse != null and c_casse.get_meta("etat") == "abime" and c_casse.find_child("desinstaller_essai_casse", true, false) != null,
		"le jeu abîmé a sa carte (« abîmé ») et « Désinstaller »")
	Paquets.desinstaller("essai_casse")
	Paquets.desinstaller("essai_ancien")

	# 9. Désinstaller, confirmé : l'icône quitte le bureau tout de suite.
	o.montrer()
	var c3: Node = jeux.find_child("jeu_" + ID, false, false)
	(c3.find_child("desinstaller_" + ID, true, false) as Button).pressed.emit()
	var question: Control = c3.find_child("question_" + ID, true, false)
	_verifier(question.visible and DirAccess.dir_exists_absolute(Paquets.dossier(ID)), "« Désinstaller » demande confirmation (rien n'est encore supprimé)")
	_signaux = 0
	(question.find_child("confirmer_" + ID, true, false) as Button).pressed.emit()
	await process_frame
	_verifier(not DirAccess.dir_exists_absolute(Paquets.dossier(ID)) and Registre.appli(ID).is_empty()
		and not ids.call(Apps.du_dossier("souris")).has(ID) and _signaux == 1,
		"désinstallé : fichiers supprimés, hors du registre et du bureau, bureau_change émis")
	_verifier((jeux.find_child("message_" + ID, true, false) as Label).text == "Désinstallé : le jeu a quitté le bureau."
		and jeux.find_child("jeu_" + ID, false, false).get_meta("etat") == "a_installer", "la carte redevient « À installer »")

	# 10. Hors ligne : la liste dit qu'il faut le réseau ; un jeu installé reste montré.
	var redo: String = await o.distante.installer(fiche_v2)
	_verifier(redo == "" and not Registre.appli(ID).is_empty(), "réinstallé dans la même session : il revient au registre")
	_serveur._tcp.stop()
	Distante.dernier_catalogue = {}
	await o._lire()
	var etat_ecran: Label = o.find_child("etat", true, false)
	_verifier(etat_ecran.text.begins_with("La logithèque ne répond pas") and jeux.find_child("jeu_" + ID, false, false) != null
		and jeux.find_child("desinstaller_" + ID, true, false) != null, "hors ligne : « %s » ; le jeu installé reste, avec Désinstaller" % etat_ecran.text)

	# 11. Trois langues ; le mode parent se ferme : retour à la liste, rien de plus.
	for l in [["en", "Get games", "MB"], ["es", "Obtener juegos", "MB"]]:
		Langues.langue = l[0]
		var titre := ObtenirJeux.new()
		_verifier(titre.t("titre") == l[1] and Paquets.poids(119000000).ends_with(l[2]), "%s : « %s », « %s »" % [l[0], titre.t("titre"), Paquets.poids(119000000)])
		titre.free()
	Langues.langue = "fr"
	_verifier(Paquets.poids(119314068) == "119 Mo", "le poids du puzzle s'écrit « %s »" % Paquets.poids(119314068))
	ModeParent.fermer()
	await process_frame
	_verifier(_obtenir(p) == null and p.find_child("voir_jeux", true, false) == null, "mode parent fermé : l'écran se ferme, plus d'« Obtenir des jeux »")
	Paquets.desinstaller(ID)

	# 12. Si le réseau répond : le vrai catalogue de coccos.org.
	var vraie: Node = Distante.new()
	root.add_child(vraie)
	var catalogue: Dictionary = await vraie.lire_catalogue()
	if catalogue.is_empty():
		print("  (réseau absent : le vrai catalogue n'est pas relu)")
	else:
		var brut := (catalogue["jeux"] as Array)
		_verifier(brut.all(func(f: Dictionary) -> bool: return Paquets.fiche_valide(f)),
			"le vrai catalogue (%s) se lit : %s" % [Distante.SERVEUR, brut.map(func(f: Dictionary) -> String: return "%s %s (Godot %s)" % [f["id"], f["version"], f["godot"]])])
	print("TOUT VERT" if _echecs == 0 else "=== %d ÉCHEC(S) ===" % _echecs)
	quit(0 if _echecs == 0 else 1)
