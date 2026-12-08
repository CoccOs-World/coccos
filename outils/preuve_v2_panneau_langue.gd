## Preuve de la fenêtre de réglage « Langue » (v2/scripts/reglages/panneau_langue_v2.gd).
##
## - La langue de CoccOs : la MÊME clé que la V1 ([langue] code), écrite sur-le-champ, l'accent suit,
##   la note « au prochain lancement » paraît.
## - L'éditeur, dans la fenêtre : un code invalide est refusé (2 à 5 lettres minuscules, comme la V1) ;
##   un code valide ouvre un champ par texte français ; « Enregistrer » écrit user://lang/<code>/textes.xml
##   (seuls les textes traduits), et la nouvelle langue paraît parmi les choix.
## - Restauration : l'éditeur revient ouvert avec ce qui était tapé. Au doigt ; les trois thèmes.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_langue.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_langue_v2.gd"
const ESSAI := "zz"  # une langue d'essai, effacée à la fin

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _ouvrir() -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(800, 600)
	root.add_child(p)
	await process_frame
	return p


func _bouton(p: Control, nom: String) -> Button:
	return p.find_child(nom, true, false) as Button


func _accent(b: Button) -> bool:
	var s: StyleBoxFlat = b.get_theme_stylebox("normal") as StyleBoxFlat if b else null
	return s != null and s.bg_color == Style.ACCENT


func _nombre_de_textes_fr() -> int:
	var n := 0
	var xml := XMLParser.new()
	xml.open("res://lang/fr/textes.xml")
	var cle := ""
	while xml.read() == OK:
		if xml.get_node_type() == XMLParser.NODE_ELEMENT:
			cle = xml.get_named_attribute_value_safe("cle") if xml.get_node_name() == "texte" else ""
		elif xml.get_node_type() == XMLParser.NODE_TEXT and cle != "" and xml.get_node_data().strip_edges() != "":
			n += 1
			cle = ""
		else:
			cle = ""
	return n


func _initialize() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	print("Preuve — fenêtre de réglage Langue (V2)")
	var origine: Variant = PinConfig.lire_option("langue", "code", null)
	var theme_origine: String = Style.theme
	var deja_la := FileAccess.file_exists("user://lang/%s/textes.xml" % ESSAI)
	_verifier(not deja_la, "pas de langue « %s » avant l'essai" % ESSAI)

	var p: Control = await _ouvrir()
	# --- La langue de CoccOs ---
	var fr := _bouton(p, "langue_fr")
	_verifier(fr != null and fr.text.contains("Français"), "le français (embarqué) est proposé : « %s »" % (fr.text if fr else "?"))
	_verifier(_accent(fr), "sans réglage, le français porte l'accent")
	fr.pressed.emit()
	_verifier(PinConfig.lire_option("langue", "code", "") == "fr", "Français → [langue] code = fr")
	var note := p.find_child("note", true, false) as Label
	_verifier(note != null and note.text.contains("prochain lancement"), "la note « prochain lancement » paraît")

	# --- L'éditeur : code invalide ---
	var code := p.find_child("code", true, false) as LineEdit
	code.text = "E1"
	_bouton(p, "editer").pressed.emit()
	var msg := p.find_child("message", true, false) as Label
	_verifier(p.code_edite == "" and msg.text.contains("invalide"), "« E1 » est refusé : « %s »" % msg.text)
	_verifier(msg.get_theme_color("font_color") == Style.ALERTE, "le refus est écrit en ALERTE")

	# --- L'éditeur : un code valide ouvre un champ par texte ---
	code = p.find_child("code", true, false) as LineEdit
	code.text = " ZZ "
	_bouton(p, "editer").pressed.emit()
	_verifier(p.code_edite == ESSAI, "« ZZ » ouvre l'éditeur sur « zz » (minuscules, comme la V1)")
	var attendus := _nombre_de_textes_fr()
	_verifier(p.champs.size() == attendus and attendus > 100, "un champ par texte français (%d / %d)" % [p.champs.size(), attendus])
	var c1 := p.find_child("texte_pin_effacer", true, false) as LineEdit
	var c2 := p.find_child("texte_chpin_succes", true, false) as LineEdit
	_verifier(c1 != null and c2 != null and c1.placeholder_text == "Effacer", "le français sert de référence (champ « pin_effacer »)")
	c1.text = "Wipe"
	c2.text = "Code <changed> & done"

	# --- Restauration (changement de thème) avant l'enregistrement ---
	var etat: Dictionary = p.ce_que_je_montre()
	p.queue_free()
	await process_frame
	p = await _ouvrir()
	p.recevoir_cible(etat)
	_verifier(p.code_edite == ESSAI, "rouverte : l'éditeur revient ouvert sur « zz »")
	c1 = p.find_child("texte_pin_effacer", true, false) as LineEdit
	_verifier(c1 != null and c1.text == "Wipe", "rouverte : ce qui était tapé est rendu")

	# --- Enregistrer ---
	_bouton(p, "enregistrer").pressed.emit()
	var chemin := "user://lang/%s/textes.xml" % ESSAI
	_verifier(FileAccess.file_exists(chemin), "« Enregistrer » écrit %s" % chemin)
	_verifier(DirAccess.dir_exists_absolute("user://lang/%s/voix" % ESSAI), "et son dossier voix/ (comme la V1)")
	var lu: Dictionary = p._lire_xml(chemin)
	_verifier(lu.size() == 2 and lu.get("pin_effacer", "") == "Wipe" and lu.get("chpin_succes", "") == "Code <changed> & done",
		"seuls les deux textes traduits sont écrits, échappés et relus : %s" % [lu])
	msg = p.find_child("message", true, false) as Label
	_verifier(msg.text.contains("2"), "le message compte les textes traduits : « %s »" % msg.text)
	_verifier(p.code_edite == ESSAI and (p.find_child("texte_pin_effacer", true, false) as LineEdit).text == "Wipe",
		"l'éditeur reste ouvert, relu depuis le fichier")
	var zz := _bouton(p, "langue_zz")
	_verifier(zz != null, "la nouvelle langue « zz » paraît parmi les choix")
	zz.pressed.emit()
	_verifier(PinConfig.lire_option("langue", "code", "") == ESSAI, "zz → [langue] code = zz")
	_verifier(_accent(zz) and not _accent(_bouton(p, "langue_fr")), "l'accent est passé sur « zz »")

	# --- Fermer l'éditeur ---
	_bouton(p, "fermer_editeur").pressed.emit()
	_verifier(p.code_edite == "" and p.find_child("textes", true, false) == null, "« Fermer » referme l'éditeur")

	# --- Au doigt ---
	var tous_au_doigt := true
	for b in p.find_children("*", "Button", true, false):
		if not (b as Button).is_in_group(&"au_doigt") or (b as Button).custom_minimum_size.y < 56:
			tous_au_doigt = false
	_verifier(tous_au_doigt, "tous les boutons sont au doigt (groupe au_doigt, 56 px et plus)")
	p.queue_free()
	await process_frame

	# --- Les trois thèmes ---
	for th in Style.THEMES:
		Style.appliquer(th)
		var q: Control = await _ouvrir()
		_verifier(_accent(_bouton(q, "editer")), "thème « %s » : la fenêtre se construit, l'accent est du thème" % th)
		q.queue_free()
		await process_frame
	Style.appliquer(theme_origine)

	# --- On remet tout comme avant ---
	if origine == null:
		PinConfig.effacer_option("langue", "code")
	else:
		PinConfig.ecrire_option("langue", "code", origine)
	DirAccess.remove_absolute(chemin)
	DirAccess.remove_absolute("user://lang/%s/voix" % ESSAI)
	DirAccess.remove_absolute("user://lang/%s" % ESSAI)
	_verifier(not DirAccess.dir_exists_absolute("user://lang/%s" % ESSAI), "la langue d'essai est effacée")
	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
