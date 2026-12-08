# Preuve des BALLONS-MOTS (jeux_integres/ballons_mots, spec-ballons-mots) — monte le VRAI jeu, avec le
# VRAI classeur (planches livrees importees dans un user:// isole) :
#   ① le vocabulaire vient du classeur : des vignettes avec image ET mot ;
#   ② une manche pose 2 ballons au depart, dont UN SEUL porte la cible ;
#   ③ palier 1 : les ballons portent des images, le modele ecrit le mot et le dit ;
#   ④ un MAUVAIS ballon s'en va : aucune reussite notee, la manche continue ;
#   ⑤ le BON ballon : reussite ; du premier coup → le journal note « comprendre » ;
#      apres un mauvais ballon → le journal ne note RIEN ;
#   ⑥ quatre reussites du premier coup de suite → un ballon de plus (2 → 3) ;
#   ⑦ deux manches de suite ou il a fallu chercher → un ballon de moins, jamais sous 2 ;
#   ⑧ palier 2 : les ballons portent des MOTS ECRITS, le modele montre l'image ;
#      palier 3 : le modele est le MOT ECRIT, le journal note « lire » ;
#   ⑨ la progression est retenue (user://ballons_mots.cfg) ;
#   ⑩ Echap revient au bureau.
# Lancement (user:// ISOLE) :
#   XDG_DATA_HOME=$(mktemp -d) Godot_v4.7.2 --headless --path . --script res://outils/preuve_ballons_mots.gd
# Code de sortie 0 = tout vert, 1 = au moins un echec.
extends SceneTree

const Reussites := preload("res://scripts/commun/reussites.gd")
const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const SCENE := "res://jeux_integres/ballons_mots/scenes/ballons_mots.tscn"

var _echecs := 0
var _jeu: Control


func _verifier(libelle: String, vrai: bool, detail: String = "") -> void:
	print("  %s %s%s" % ["ok   " if vrai else "ECHEC", libelle, (" — " + detail) if detail != "" else ""])
	if not vrai:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


func _trames(n: int) -> void:
	for i in n:
		await process_frame


func _monter() -> void:
	if _jeu != null and is_instance_valid(_jeu):
		_jeu.queue_free()
		await _trames(2)
	_jeu = load(SCENE).instantiate()
	root.add_child(_jeu)
	current_scene = _jeu
	await _trames(4)
	_jeu._nouvelle_manche()  # sans attendre la minuterie d'ouverture
	await _trames(3)


func _ballon(bon: bool) -> Node2D:
	for ballon in _jeu._ballons:
		if (ballon.fiche["id"] == _jeu._cible["id"]) == bon:
			return ballon
	return null


## Eclate le bon ballon (apres `mauvais` mauvais ballons), puis ouvre la manche suivante.
func _jouer_manche(mauvais: int = 0) -> void:
	for i in mauvais:
		var autre := _ballon(false)
		if autre != null:
			_jeu._clic_gauche(autre.position)
			await _trames(1)
	_jeu._clic_gauche(_ballon(true).position)
	await _trames(2)
	_jeu._nouvelle_manche()
	await _trames(3)


func _derouler() -> void:
	Reussites.effacer()
	await _monter()

	var vocabulaire: Array = _jeu._vocabulaire
	var complet := vocabulaire.all(func(v: Dictionary) -> bool:
		return v["texture"] != null and String(v["mot"]) != "")
	_verifier("① le vocabulaire vient de la BIBLIOTHEQUE (ses vignettes, avec image et mot)",
		vocabulaire.size() == Bibliotheque.vignettes().size() and vocabulaire.size() >= 20 and complet,
		"%d vignettes" % vocabulaire.size())
	_verifier("① la fraise de la bibliotheque en fait partie",
		vocabulaire.any(func(v: Dictionary) -> bool: return String(v["id"]) == "fraise"))

	_verifier("② deux ballons au depart", _jeu._ballons.size() == 2, str(_jeu._ballons.size()))
	var porteurs: int = _jeu._ballons.filter(func(b: Node2D) -> bool:
		return b.fiche["id"] == _jeu._cible["id"]).size()
	_verifier("② un seul ballon porte la cible", porteurs == 1, str(porteurs))
	_verifier("③ palier 1 : les ballons portent des images",
		_jeu._palier == 1 and _jeu._ballons.all(func(b: Node2D) -> bool: return b.image != null and b.mot == ""))
	_verifier("③ palier 1 : le modele ECRIT le mot, avec le haut-parleur (sans image)",
		_jeu._modele_mot.visible and _jeu._modele_mot.text == _jeu._cible["mot"]
		and not _jeu._modele_image.visible and _jeu._modele_dire.visible)

	# ④ un mauvais ballon s'en va, la manche continue, rien n'est note
	var cible_avant = _jeu._cible["id"]
	_jeu._clic_gauche(_ballon(false).position)
	await _trames(1)
	_verifier("④ le mauvais ballon s'en va (il reste 1 ballon, la manche est ouverte)",
		_jeu._ballons.size() == 1 and _jeu._manche_ouverte and _jeu._cible["id"] == cible_avant)
	_verifier("④ aucune reussite notee", Reussites.lire().is_empty())
	# ⑤ le bon ballon apres un mauvais : reussite, mais rien au journal
	_jeu._clic_gauche(_ballon(true).position)
	await _trames(2)
	_verifier("⑤ le bon ballon ferme la manche et montre la vignette", not _jeu._manche_ouverte and _jeu._fete != null)
	_verifier("⑤ apres un mauvais ballon, le journal ne note rien", Reussites.lire().is_empty(), str(Reussites.lire()))
	_jeu._nouvelle_manche()
	await _trames(3)

	# ⑤ du premier coup : le journal note « comprendre »
	await _jouer_manche()
	_verifier("⑤ du premier coup, le journal note comprendre", Reussites.total("comprendre") == 1,
		str(Reussites.lire()))

	# ⑥ quatre du premier coup de suite → 3 ballons (une est deja faite)
	for i in 3:
		await _jouer_manche()
	_verifier("⑥ quatre reussites du premier coup → 3 ballons", _jeu._choix == 3 and _jeu._ballons.size() == 3,
		"choix %d, ballons %d" % [_jeu._choix, _jeu._ballons.size()])

	# ⑦ deux manches ou il a fallu chercher → un ballon de moins ; jamais sous 2
	await _jouer_manche(1)
	await _jouer_manche(1)
	_verifier("⑦ deux manches cherchees → retour a 2 ballons", _jeu._choix == 2, str(_jeu._choix))
	await _jouer_manche(1)
	await _jouer_manche(1)
	_verifier("⑦ jamais moins de 2 ballons", _jeu._choix == 2 and _jeu._ballons.size() == 2)
	_verifier("⑦ le palier n'a pas bouge", _jeu._palier == 1)

	# ⑧ monter jusqu'au palier 2 : 2→3→4 ballons puis palier (12 reussites du premier coup)
	for i in 12:
		await _jouer_manche()
	_verifier("⑧ douze reussites du premier coup → palier 2, retour a 2 ballons",
		_jeu._palier == 2 and _jeu._choix == 2, "palier %d, choix %d" % [_jeu._palier, _jeu._choix])
	_verifier("⑧ palier 2 : les ballons portent des MOTS ECRITS",
		_jeu._ballons.all(func(b: Node2D) -> bool: return b.image == null and b.mot != ""))
	_verifier("⑧ palier 2 : le modele montre l'image, sans mot ecrit",
		_jeu._modele_image.visible and not _jeu._modele_mot.visible and _jeu._modele_dire.visible)
	var lire_avant := Reussites.total("lire")
	await _jouer_manche()
	_verifier("⑧ au palier 2, le journal note lire", Reussites.total("lire") == lire_avant + 1)
	for i in 11:
		await _jouer_manche()
	_verifier("⑧ palier 3 atteint", _jeu._palier == 3, str(_jeu._palier))
	_verifier("⑧ palier 3 : le modele est le MOT ECRIT, sans haut-parleur ; ballons en images",
		_jeu._modele_mot.visible and _jeu._modele_mot.text == _jeu._cible["mot"] and not _jeu._modele_dire.visible
		and _jeu._ballons.all(func(b: Node2D) -> bool: return b.image != null))

	# ⑨ la progression est retenue
	await _monter()
	_verifier("⑨ jeu remonte : palier 3 retenu", _jeu._palier == 3, str(_jeu._palier))

	# ⑩ Echap revient au bureau
	var touche := InputEventKey.new()
	touche.keycode = KEY_ESCAPE
	touche.pressed = true
	Input.parse_input_event(touche)
	await _trames(8)
	_verifier("⑩ Echap revient au bureau",
		current_scene != null and current_scene.scene_file_path == "res://scenes/bureau.tscn",
		current_scene.scene_file_path if current_scene else "aucune scene")

	print("\n%s — %d echec(s)" % ["TOUT VERT" if _echecs == 0 else "ECHECS", _echecs])
	quit(1 if _echecs > 0 else 0)
