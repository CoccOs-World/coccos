# Preuve de la BARRE DE TEXTE DU BUREAU (scripts/barre/, spec-barre-du-bureau) — « ecrire pour demander ».
# A. L'INDEX seul (regles de recherche) :
#   A1 majuscules et accents ne comptent pas ; A2 le pluriel non plus (jeux ↔ jeu, lettres ↔ lettre) ;
#   A3 les articles ne sont pas des cles ; A4 une etiquette ou un mot de la langue fait venir la vignette ;
#   A5 le mot EXACT passe devant, puis applications, mots, videos ; A6 six propositions au plus ;
#   A7 rien d'ecrit ou rien qui corresponde → aucune proposition.
# B. Le VRAI bureau (scenes/bureau.tscn), touches injectees comme un clavier (Input.parse_input_event) :
#   B1 la barre est la, les icones commencent dessous ; B2 les lettres tapees s'y ecrivent en capitales ;
#   B3 « BAL » fait venir Les ballons ET Les ballons-mots, DANS la barre ; B4 « JEUX » et « LETTRE » ;
#   B5 retour arriere efface une lettre, Echap vide tout ; B6 un mot du classeur arrive avec son image ;
#   B7 le prendre : la demande est signalee, le journal note « ecrire » — jamais le mot ; la barre se vide ;
#   B8 rien ne correspond : aucune vignette, le texte reste ; Entree le fait lire par la voix ;
#   B9 une barre VIDE laisse Entree et Echap au bureau ; B10 le journal ne contient jamais le texte tape ;
#   B11 la video par defaut arrive par son nom ; B12 Entree sur « BALLONS » ouvre Les ballons ;
#   B13 reglage coupe : plus de barre, les icones retrouvent leur place d'origine.
# Lancement (user:// ISOLE) :
#   XDG_DATA_HOME=$(mktemp -d) Godot_v4.7.2 --headless --path . --script res://outils/preuve_barre_bureau.gd
# Code de sortie 0 = tout vert, 1 = au moins un echec.
extends SceneTree

const Index := preload("res://scripts/barre/index_barre.gd")
const BarreBureau := preload("res://scripts/barre/barre_bureau.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Reussites := preload("res://scripts/commun/reussites.gd")
const Banque := preload("res://scripts/classeur/banque.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")

var _echecs := 0
var _bureau: Control
var _barre: PanelContainer
var _demandes: Array = []
var _lectures := 0


func _verifier(libelle: String, vrai: bool, detail: String = "") -> void:
	print("  %s %s%s" % ["ok   " if vrai else "ECHEC", libelle, (" — " + detail) if detail != "" else ""])
	if not vrai:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


func _trames(n: int) -> void:
	for i in n:
		await process_frame


func _touche(code: Key, caractere: String = "") -> void:
	var pression := InputEventKey.new()
	pression.pressed = true
	pression.keycode = code
	if caractere != "":
		pression.unicode = caractere.unicode_at(0)
	Input.parse_input_event(pression)
	var relachement: InputEventKey = pression.duplicate()
	relachement.pressed = false
	Input.parse_input_event(relachement)
	await _trames(2)


func _clic_souris(ou: Vector2) -> void:
	for etape in ["mouvement", "appui", "relache"]:
		var ev: InputEventMouse
		if etape == "mouvement":
			ev = InputEventMouseMotion.new()
		else:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = etape == "appui"
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT if ev.pressed else 0
		ev.position = ou
		ev.global_position = ou
		root.push_input(ev, true)
		await _trames(2)


func _taper(texte: String) -> void:
	for i in texte.length():
		await _touche(KEY_NONE, texte[i])


func _monter_bureau() -> void:
	if _bureau != null and is_instance_valid(_bureau):
		_bureau.queue_free()
		await _trames(2)
	_bureau = load("res://scenes/bureau.tscn").instantiate()
	root.add_child(_bureau)
	current_scene = _bureau
	await _trames(6)
	_barre = _bureau._barre
	if _barre != null:
		_barre.demandee.connect(func(fiche: Dictionary, complet: bool) -> void:
			_demandes.append({"fiche": fiche, "complet": complet}))
		_barre.texte_dit.connect(func() -> void: _lectures += 1)


func _ids() -> Array:
	return _barre.propositions().map(func(f: Dictionary) -> String: return f["id"])


func _derouler() -> void:
	# ---------- A. L'index seul ----------
	var v := [
		Index.vignette("appli", "lettres", "Les lettres", ["clavier", "lecture", "jeu", "écrire"]),
		Index.vignette("appli", "tele", "Ma télé", ["vidéo"]),
		Index.vignette("mot", "mot:1", "jeu"),
		Index.vignette("mot", "mot:2", "le chat"),
		Index.vignette("video", "video:x", "Les jeux de Tom"),
	]
	var cherche := func(texte: String) -> Array:
		return Index.chercher(texte, v).map(func(f: Dictionary) -> String: return f["id"])
	_verifier("A1 majuscules et accents ne comptent pas (TELE → Ma télé)", cherche.call("TELE") == ["tele"], str(cherche.call("TELE")))
	_verifier("A1 un accent tape trouve aussi (télé)", cherche.call("télé") == ["tele"])
	_verifier("A2 le pluriel ne compte pas (LETTRE et LETTRES → Les lettres)",
		cherche.call("LETTRE") == ["lettres"] and cherche.call("LETTRES") == ["lettres"])
	_verifier("A2 JEUX trouve ce qui repond a « jeu »",
		cherche.call("JEUX").has("lettres") and cherche.call("JEUX").has("mot:1"), str(cherche.call("JEUX")))
	_verifier("A3 les articles ne sont pas des cles (LES ne fait venir personne par l'article)",
		not Index.cles_du_nom("Les lettres").has("les") and Index.cles_du_nom("Les lettres").has("lettres"))
	_verifier("A3 le mot apres l'article repond (CHAT → le chat)", cherche.call("CHAT") == ["mot:2"])
	_verifier("A4 une etiquette fait venir l'application (CLAV → Les lettres)", cherche.call("CLAV") == ["lettres"])
	_verifier("A5 le mot exact passe devant (JEU → le mot « jeu » d'abord)",
		cherche.call("JEU")[0] == "mot:1", str(cherche.call("JEU")))
	_verifier("A5 le NOM passe avant les autres mots (JE → le mot et la video, puis l'application par son etiquette)",
		cherche.call("JE") == ["mot:1", "video:x", "lettres"], str(cherche.call("JE")))
	var trois := [Index.vignette("video", "v", "Jazz"), Index.vignette("mot", "m", "jambe"), Index.vignette("appli", "a", "Le jardin")]
	var ordre: Array = Index.chercher("JA", trois).map(func(f: Dictionary) -> String: return f["id"])
	_verifier("A5 a rang egal : applications, puis mots, puis videos", ordre == ["a", "m", "v"], str(ordre))
	var beaucoup := []
	for i in 10:
		beaucoup.append(Index.vignette("mot", "m%d" % i, "ballon %d" % i))
	for i in 10:
		beaucoup.append(Index.vignette("mot", "n%d" % i, "balle %d" % i))
	_verifier("A6 douze propositions au plus (deux rangees)", Index.chercher("BAL", beaucoup).size() == Index.MAX_PROPOSITIONS and Index.MAX_PROPOSITIONS == 12)
	_verifier("A7 rien d'ecrit → aucune proposition", cherche.call("") == [] and cherche.call("  ") == [])
	_verifier("A7 rien ne correspond → aucune proposition", cherche.call("ZZZ") == [])

	# ---------- B. Le vrai bureau ----------
	Reussites.effacer()
	await _monter_bureau()
	_verifier("B1 la barre de texte est sur le bureau", _barre != null and _barre.is_visible_in_tree())
	if _barre == null:
		quit(1)
		return
	var bas_barre: float = _barre.get_global_rect().end.y
	var haut_icones := 9999.0
	for icone in _bureau._icones:
		haut_icones = minf(haut_icones, icone.get_global_rect().position.y)
	_verifier("B1 les icones commencent sous la barre", haut_icones >= bas_barre,
		"bas de la barre %.0f, haut des icones %.0f" % [bas_barre, haut_icones])
	var bas_icones := 0.0
	for icone in _bureau._icones:
		bas_icones = maxf(bas_icones, icone.get_global_rect().end.y)
	# (hauteur de reference du projet : 720 — la fenetre sans ecran des preuves n'a pas cette taille)
	var haut_taches: float = float(ProjectSettings.get_setting("display/window/size/viewport_height")) - _bureau.hauteur_barre
	_verifier("B1 … et tiennent au-dessus de la barre des taches", bas_icones <= haut_taches,
		"bas des icones %.0f, barre des taches a %.0f" % [bas_icones, haut_taches])

	await _taper("bal")
	_verifier("B2 les lettres s'ecrivent en capitales", _barre.texte == "BAL" and _barre._label.text == "BAL", _barre.texte)
	_verifier("B3 « BAL » fait venir Les ballons et Les ballons-mots",
		_ids().has("ballons") and _ids().has("ballons_mots"), str(_ids()))
	_verifier("B3 la barre garde toute sa largeur avec ses vignettes",
		_barre.size.x >= root.get_visible_rect().size.x - 40.0, "barre %.0f px" % _barre.size.x)
	_verifier("B3 les vignettes sont DANS la barre (rangee visible, une carte par proposition)",
		_barre._rangee.visible and _barre._rangee.is_ancestor_of(_barre._cartes[0])
		and _barre._cartes.size() == _barre.propositions().size())

	await _touche(KEY_BACKSPACE)
	_verifier("B5 retour arriere efface une lettre", _barre.texte == "BA", _barre.texte)
	await _touche(KEY_ESCAPE)
	_verifier("B5 Echap vide la barre et range les vignettes", _barre.texte == "" and not _barre._rangee.visible)

	await _taper("jeux")
	var jeux := _ids()
	_verifier("B4 « JEUX » fait venir TOUS les jeux, et pas les dossiers",
		["pointeur", "ballons", "ballons_mots", "lettres", "mots", "chasse", "pousse", "puzzle"].all(func(id: String) -> bool: return jeux.has(id))
		and not jeux.has("souris") and not jeux.has("clavier"), str(jeux))
	_verifier("B4 … celui dont c'est le nom en tete (Le jeu du puzzle)", jeux[0] == "puzzle", str(jeux))
	await _touche(KEY_ESCAPE)
	await _taper("lettre")
	_verifier("B4 « LETTRE » fait venir Les lettres EN TETE (son nom), puis La chasse (son etiquette)",
		_ids().size() >= 2 and _ids()[0] == "lettres" and _ids().has("chasse"), str(_ids()))
	await _touche(KEY_ESCAPE)

	# B6-B7 un mot du classeur : le premier mot simple de la banque (≥ 3 lettres, sans espace)
	var banque: RefCounted = Banque.charger()
	var mot_classeur := ""
	for id in banque.ids_vignettes():
		var m: String = banque.mot(id).strip_edges()
		if m.length() >= 3 and not m.contains(" ") and not m.contains("'") and banque.texture(id) != null \
				and Index.normaliser(m) == m.to_lower() and Bibliotheque.du_tag(m).is_empty() \
				and not Bibliotheque.vignettes().any(func(v: Dictionary) -> bool: return Index.normaliser(v["mot"]) == m.to_lower()):
			mot_classeur = m
			break
	_verifier("B6 le classeur personnel fournit un mot que la bibliotheque n'a pas", mot_classeur != "", mot_classeur)
	await _taper(mot_classeur)
	var premier: Dictionary = _barre.propositions()[0] if not _barre.propositions().is_empty() else {}
	_verifier("B6 le mot ecrit en entier arrive en tete, avec son image",
		premier.get("type", "") == "mot" and Index.normaliser(premier.get("nom", "")) == mot_classeur.to_lower()
		and premier["banque"].texture(premier["banque_id"]) != null, str(premier.get("nom", "?")))
	_demandes.clear()
	await _touche(KEY_ENTER)
	_verifier("B7 Entree le prend : la demande est signalee, mot complet",
		_demandes.size() == 1 and _demandes[0]["fiche"]["type"] == "mot" and _demandes[0]["complet"])
	_verifier("B7 le journal note « ecrire » au palier 2 (mot entier)",
		Reussites.total("ecrire") == 1 and int(Reussites.lire().values()[0]["bureau|ecrire"]["palier"]) == 2,
		str(Reussites.lire()))
	_verifier("B7 un mot dit n'est pas une chose obtenue : « demander » n'est pas note", Reussites.total("demander") == 0)
	await create_timer(BarreBureau.DELAI_MOT + 0.3).timeout
	await _trames(2)
	_verifier("B7 la barre se vide apres le mot", _barre.texte == "" and not _barre._rangee.visible, _barre.texte)

	# B6 bis — la BIBLIOTHEQUE : son mot, son image, sa bordure ; et un tag fait venir tout son ensemble
	await _taper("fraise")
	var fraise: Dictionary = _barre.propositions()[0] if not _barre.propositions().is_empty() else {}
	_verifier("B6b « FRAISE » : la vignette de la bibliotheque en tete, avec son image",
		fraise.get("id", "") == "mot:fraise" and Bibliotheque.texture("fraise") != null, str(_ids()))
	await _touche(KEY_ESCAPE)
	await _taper("fruits")
	_verifier("B6b le tag « FRUITS » fait venir les fruits de la bibliotheque",
		_ids().has("mot:pomme") and _ids().has("mot:fraise") and _ids().has("mot:banane"), str(_ids()))
	await _touche(KEY_ESCAPE)
	await _taper("emotion")
	_verifier("B6b « EMOTION » (au singulier) fait venir les emotions",
		_ids().has("mot:content") and _ids().has("mot:colere") and _ids().has("mot:calme"), str(_ids()))
	await _touche(KEY_ESCAPE)

	# B8 rien ne correspond
	await _taper("zzqx")
	_verifier("B8 rien ne correspond : aucune vignette, le texte reste",
		_barre.propositions().is_empty() and not _barre._rangee.visible and _barre.texte == "ZZQX")
	var largeur_ecran: float = root.get_visible_rect().size.x
	_verifier("B8 la barre garde TOUTE sa largeur quand rien ne correspond",
		_barre.size.x >= largeur_ecran - 40.0, "barre %.0f px, ecran %.0f px" % [_barre.size.x, largeur_ecran])
	_verifier("B8 les lettres ont leur place dans le champ (elles se voient)",
		_barre._label.size.x >= largeur_ecran * 0.5 and _barre._label.is_visible_in_tree(), "champ de %.0f px" % _barre._label.size.x)
	_verifier("B8 la barre est repliee a sa hauteur de repos", _barre.get_global_rect().end.y <= BarreBureau.HAUTEUR_REPOS + 2.0,
		"bas a %.0f" % _barre.get_global_rect().end.y)
	_lectures = 0
	_demandes.clear()
	await _touche(KEY_ENTER)
	_verifier("B8 Entree sans vignette : la voix lit le texte, qui reste ecrit",
		_lectures == 1 and _demandes.is_empty() and _barre.texte == "ZZQX")
	# … et les deux boutons repondent a la SOURIS (vrais evenements, comme un clic)
	var boutons: Array = _barre.find_children("*", "Button", true, false)
	_lectures = 0
	await _clic_souris(boutons[0].get_global_rect().get_center())
	_verifier("B8 clic sur le haut-parleur : la voix lit le texte", _lectures == 1, str(_lectures))
	await _clic_souris(boutons[1].get_global_rect().get_center())
	_verifier("B8 clic sur la croix : tout est efface", _barre.texte == "", _barre.texte)
	await _taper("zzqx")
	await _touche(KEY_ESCAPE)

	# B9 une barre vide laisse passer Entree et Echap
	var entree := InputEventKey.new()
	entree.pressed = true
	entree.keycode = KEY_ENTER
	var echap := InputEventKey.new()
	echap.pressed = true
	echap.keycode = KEY_ESCAPE
	var espace := InputEventKey.new()
	espace.pressed = true
	espace.unicode = " ".unicode_at(0)
	_verifier("B9 barre vide : Entree, Echap et l'espace restent au bureau",
		not _barre.saisir(entree) and not _barre.saisir(echap) and not _barre.saisir(espace) and _barre.texte == "")

	# B10 le journal ne contient jamais le texte tape
	var brut := FileAccess.get_file_as_string(Reussites.CHEMIN).to_lower()
	_verifier("B10 le journal ne contient ni le mot ecrit ni le texte libre",
		not brut.contains(mot_classeur.to_lower()) and not brut.contains("zzqx"), brut)

	# B11 la video par defaut
	await _taper("coccos")
	_verifier("B11 « COCCOS » fait venir la video CoccOs World", _ids().has("video:CoccOs World"), str(_ids()))
	await _touche(KEY_ESCAPE)

	# B13 (avant de quitter le bureau) reglage coupe : plus de barre
	PinConfig.ecrire_option("interface", "barre_bureau", false)
	await _monter_bureau()
	var haut_sans := 9999.0
	for icone in _bureau._icones:
		haut_sans = minf(haut_sans, icone.position.y)
	_verifier("B13 reglage coupe : plus de barre, les icones a leur place d'origine (y = 26)",
		_barre == null and is_equal_approx(haut_sans, 26.0), "barre %s, haut des icones %.0f" % [_barre, haut_sans])
	PinConfig.ecrire_option("interface", "barre_bureau", true)
	await _monter_bureau()

	# B12 Entree sur « BALLONS » ouvre Les ballons (en dernier : la scene change)
	await _taper("ballons")
	_verifier("B12 « BALLONS » : Les ballons en tete (mot exact)",
		not _barre.propositions().is_empty() and _barre.propositions()[0]["id"] == "ballons", str(_ids()))
	var demander_avant := Reussites.total("demander")
	await _touche(KEY_ENTER)
	await _trames(8)
	_verifier("B12 Entree ouvre Les ballons",
		current_scene != null and current_scene.scene_file_path == "res://scenes/ballons.tscn",
		current_scene.scene_file_path if current_scene else "aucune scene")
	_verifier("B12 une application obtenue : le journal note « demander »", Reussites.total("demander") == demander_avant + 1)

	print("\n%s — %d echec(s)" % ["TOUT VERT" if _echecs == 0 else "ECHECS", _echecs])
	quit(1 if _echecs > 0 else 0)
