## Preuve de la fenêtre de réglage « Télé » (v2/scripts/reglages/panneau_tele_v2.gd).
##
## - Se construit seule, dans les trois thèmes et les trois langues ; boutons au doigt.
## - La liste : vide dans un dossier de données jetable ; un .ogv (fichier vide, pas une vraie vidéo)
##   s'ajoute par copie directe, sans conversion ; l'ordre est alphabétique (celui du mur).
## - Renommer sur place (Entrée), un nom déjà pris est refusé et dit ; supprimer en deux temps.
## - Le suivi d'une conversion (sans ffmpeg lancé) : repris après reconstruction, il conclut.
## - L'ajout selon la plateforme (ffmpeg présent ou non) et les filtres du sélecteur.
## Aucune vraie conversion, aucun téléchargement.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_tele.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Videotheque := preload("res://scripts/tele/videotheque.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_tele_v2.gd"
const ESSAI := "user://essai_tele"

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


func _appuyer(p: Control, nom: String) -> bool:
	var b := p.find_child(nom, true, false) as Button
	if b == null:
		return false
	b.pressed.emit()
	return true


func _texte(p: Control, nom: String) -> String:
	var n := p.find_child(nom, true, false)
	return String(n.text) if n else "<absent>"


func _noms_du_mur() -> Array:
	return Videotheque.lister().map(func(v: Dictionary) -> String: return v["nom"])


func _poser_ogv(dossier: String, nom: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	var f := FileAccess.open(dossier + "/" + nom + ".ogv", FileAccess.WRITE)
	f.store_string("")
	f.close()


func _initialize() -> void:
	var theme_avant := Style.theme
	Langues.langue = "fr"
	Style.appliquer("clair")
	var au_depart := _noms_du_mur()
	_verifier(au_depart.is_empty(), "la vidéothèque jetable est vide au départ %s" % [au_depart])

	# 1. Construction, liste vide.
	var p: Control = await _nouvelle()
	_verifier(p.contenu != null and p.contenu.get_child_count() > 0, "la fenêtre se construit")
	_verifier(p.find_child("liste_vide", true, false) != null, "la liste vide le dit")
	_verifier(p.find_child("video_0", true, false) == null, "aucune ligne de vidéo")
	var titre: Label = p.contenu.get_child(0)
	_verifier(titre.text == "Les vidéos de la télé", "la section porte son titre (%s)" % titre.text)

	# 2. L'ajout selon la plateforme, et le sélecteur (non ouvert).
	_verifier(p.find_child("importer", true, false) is Button, "un bouton pour ajouter une vidéo")
	var ffmpeg := Videotheque.chemin_ffmpeg()
	var filtres: PackedStringArray = p._dialogue().filters
	if ffmpeg != "":
		_verifier(_texte(p, "importer") == "Importer une vidéo", "ffmpeg présent : « Importer une vidéo »")
		_verifier(filtres.size() == 1 and filtres[0].contains("*.mp4") and filtres[0].contains("*.ogv"),
			"ffmpeg présent : le sélecteur prend mp4, mkv… et ogv %s" % [filtres])
		_verifier(p.find_child("ffmpeg_absent", true, false) == null, "pas de message « ffmpeg absent »")
	else:
		_verifier(p.find_child("ffmpeg_absent", true, false) != null, "ffmpeg absent : le message le dit")
		_verifier(p.find_child("installer_ffmpeg", true, false) is Button, "ffmpeg absent : bouton d'installation (Linux)")
		_verifier(filtres.size() == 1 and filtres[0].begins_with("*.ogv ;"), "ffmpeg absent : le sélecteur ne prend que les .ogv %s" % [filtres])
	var dialogue: FileDialog = p._dialogue()
	_verifier(dialogue.use_native_dialog and dialogue.file_mode == FileDialog.FILE_MODE_OPEN_FILE
		and dialogue.access == FileDialog.ACCESS_FILESYSTEM and not dialogue.visible,
		"le sélecteur est celui de la V1 (natif, un fichier, tout le disque), fermé")

	# 3. Un .ogv choisi : copié tel quel (aucune conversion), la ligne d'état le dit.
	_poser_ogv(ESSAI, "Ma vidéo")
	p._video_choisie(ProjectSettings.globalize_path(ESSAI + "/Ma vidéo.ogv"))
	_verifier(p._etape == "" and p._pid == -1, "un .ogv ne lance aucune conversion")
	await process_frame
	_verifier(_noms_du_mur() == ["Ma vidéo"], "la vidéo est sur le mur %s" % [_noms_du_mur()])
	_verifier(_texte(p, "statut") == "« Ma vidéo » est sur la télé.", "la ligne d'état le dit (%s)" % _texte(p, "statut"))
	_verifier(p.find_child("liste_vide", true, false) == null and _texte(p, "nom_0") == "Ma vidéo",
		"la liste montre la vidéo, son nom modifiable")
	# Une seconde, déposée à la main : l'ordre du mur est alphabétique.
	_poser_ogv(Videotheque.DOSSIER, "01 Début")
	p.dessiner()
	_verifier(_texte(p, "nom_0") == "01 Début" and _texte(p, "nom_1") == "Ma vidéo", "l'ordre alphabétique fait l'ordre de la liste")
	_verifier(p.find_child("video_1", true, false).get_child(0) is PanelContainer, "sans vignette : une case neutre")

	# 4. Renommer sur place (Entrée).
	var champ1 := p.find_child("nom_1", true, false) as LineEdit
	champ1.text = "02 Ma vidéo"
	champ1.text_submitted.emit(champ1.text)
	await process_frame
	_verifier(_noms_du_mur() == ["01 Début", "02 Ma vidéo"], "renommée : le fichier suit %s" % [_noms_du_mur()])
	_verifier(_texte(p, "nom_1") == "02 Ma vidéo", "la liste suit")
	champ1 = p.find_child("nom_1", true, false) as LineEdit
	champ1.text = "01 Début"
	champ1.text_submitted.emit(champ1.text)
	await process_frame
	_verifier(_noms_du_mur() == ["01 Début", "02 Ma vidéo"], "un nom déjà pris est refusé")
	_verifier(champ1.text == "02 Ma vidéo" and _texte(p, "statut").begins_with("Ce nom est déjà pris"),
		"le champ revient et la ligne d'état le dit (%s)" % _texte(p, "statut"))

	# 5. Supprimer en deux temps.
	_verifier(p.find_child("confirmer_0", true, false) == null, "pas de « Confirmer » avant d'avoir demandé")
	_appuyer(p, "supprimer_0")
	await process_frame
	_verifier(p.find_child("confirmer_0", true, false) is Button, "« Supprimer » fait apparaître « Confirmer »")
	_verifier(_noms_du_mur().size() == 2, "rien n'est retiré au premier appui")
	_appuyer(p, "annuler_0")
	await process_frame
	_verifier(p.find_child("confirmer_0", true, false) == null and _noms_du_mur().size() == 2, "« Annuler » referme la question")
	_appuyer(p, "supprimer_0")
	await process_frame
	# La demande en attente revient après une reconstruction (changement de thème).
	var cible: Dictionary = p.ce_que_je_montre()
	var q: Control = await _nouvelle(cible)
	_verifier(q.find_child("confirmer_0", true, false) is Button, "la question en attente revient après reconstruction")
	_jeter(q)
	_appuyer(p, "confirmer_0")
	await process_frame
	_verifier(_noms_du_mur() == ["02 Ma vidéo"], "« Confirmer » retire la vidéo %s" % [_noms_du_mur()])
	_verifier(p.find_child("confirmer_0", true, false) == null and _texte(p, "nom_0") == "02 Ma vidéo", "la liste suit")

	# 6. Le suivi d'une conversion, repris après reconstruction (sans ffmpeg : un PID éteint).
	# Un petit programme qui finit tout de suite tient lieu de ffmpeg (aucune conversion lancée).
	var pid := OS.create_process("true", [])
	var suivi := {"etape": "conversion", "pid": pid, "nom": "pas là", "message": ["tele_conversion", "pas là", false]}
	var s: Control = await _nouvelle(suivi)
	_verifier(s._etape == "conversion" and not s.find_child("minuterie", true, false).is_stopped(),
		"la surveillance reprend (minuterie en marche)")
	_verifier((s.find_child("importer", true, false) as Button).disabled, "pendant une conversion, l'ajout est grisé")
	_verifier(_texte(s, "statut") == "Conversion en cours : pas là…", "la ligne d'état le dit (%s)" % _texte(s, "statut"))
	while OS.is_process_running(pid):
		await process_frame
	s._suivre()
	_verifier(s._etape == "" and s.find_child("minuterie", true, false).is_stopped(), "le programme fini, la surveillance s'arrête")
	_verifier(_texte(s, "statut") == "Import non abouti : vérifier le fichier.", "fichier absent : l'échec est dit")
	_verifier(not (s.find_child("importer", true, false) as Button).disabled, "l'ajout se rouvre")
	_jeter(s)

	# 7. Au doigt.
	var boutons: Array = p.contenu.find_children("*", "Button", true, false)
	var petits: Array = boutons.filter(func(b: Button) -> bool: return b.custom_minimum_size.y < 56 or not b.is_in_group(&"au_doigt"))
	_verifier(not boutons.is_empty() and petits.is_empty(), "tous les boutons sont au doigt (%d) %s" % [boutons.size(), petits.map(func(b: Button) -> String: return b.name)])
	_jeter(p)

	# 8. Les trois langues : chaque texte est traduit.
	var textes: Dictionary = load(CHEMIN).get_script_constant_map()["TEXTES"]
	var manquants := textes.keys().filter(func(k: String) -> bool:
		return ["fr", "en", "es"].any(func(l: String) -> bool: return String(textes[k].get(l, "")) == ""))
	_verifier(manquants.is_empty(), "chaque texte a fr, en, es %s" % [manquants])
	for l in ["en", "es"]:
		Langues.langue = l
		var pl: Control = await _nouvelle()
		_verifier((pl.contenu.get_child(0) as Label).text == textes["tele_titre"][l], "en « %s », la fenêtre parle %s" % [l, l])
		_jeter(pl)
	Langues.langue = "fr"

	# 9. Les trois thèmes.
	for nom in Style.THEMES:
		Style.appliquer(nom)
		var pt: Control = await _nouvelle()
		_verifier(pt.contenu.get_child_count() > 0, "thème « %s » : la fenêtre se construit" % nom)
		_jeter(pt)

	# Remise en état.
	Style.appliquer(theme_avant)
	for v in _noms_du_mur():
		Videotheque.retirer(v)
	DirAccess.remove_absolute(ESSAI + "/Ma vidéo.ogv")
	DirAccess.remove_absolute(ESSAI)
	_verifier(_noms_du_mur().is_empty(), "la vidéothèque jetable est remise à vide")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
