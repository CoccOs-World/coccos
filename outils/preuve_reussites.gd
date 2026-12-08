# Preuve du JOURNAL DES REUSSITES (scripts/commun/reussites.gd, spec-competences) :
#   ① une reussite s'ecrit dans user://reussites.cfg, a la date du jour ;
#   ② plusieurs reussites du meme couple jeu|competence se COMPTENT, le palier garde le plus haut ;
#   ③ total(competence) additionne tous les jeux ;
#   ④ un appel sans jeu ou sans competence n'ecrit rien ;
#   ⑤ le fichier ne contient QUE des jeux, des competences, des nombres (jamais un texte d'enfant) ;
#   ⑥ effacer() retire le journal.
# Lancement (user:// ISOLE) :
#   XDG_DATA_HOME=$(mktemp -d) Godot_v4.7.2 --headless --path . --script res://outils/preuve_reussites.gd
# Code de sortie 0 = tout vert, 1 = au moins un echec.
extends SceneTree

const Reussites := preload("res://scripts/commun/reussites.gd")

var _echecs := 0


func _verifier(libelle: String, vrai: bool, detail: String = "") -> void:
	print("  %s %s%s" % ["ok   " if vrai else "ECHEC", libelle, (" — " + detail) if detail != "" else ""])
	if not vrai:
		_echecs += 1


func _initialize() -> void:
	Reussites.effacer()
	_verifier("journal vide au depart", Reussites.lire().is_empty())

	Reussites.noter("ballons_mots", "lire", 2)
	var jour := Time.get_date_string_from_system()
	var journal := Reussites.lire()
	_verifier("① la reussite est ecrite a la date du jour", journal.has(jour), str(journal.keys()))
	_verifier("① sous la cle jeu|competence",
		journal.get(jour, {}).has("ballons_mots|lire"), str(journal.get(jour, {}).keys()))

	Reussites.noter("ballons_mots", "lire", 3)
	Reussites.noter("ballons_mots", "lire", 1)
	var ligne: Dictionary = Reussites.lire()[jour]["ballons_mots|lire"]
	_verifier("② trois reussites comptees", int(ligne["n"]) == 3, str(ligne))
	_verifier("② le palier garde le plus haut (3)", int(ligne["palier"]) == 3, str(ligne))

	Reussites.noter("bureau", "lire", 1)
	Reussites.noter("bureau", "demander", 1)
	_verifier("③ total(lire) additionne les jeux (4)", Reussites.total("lire") == 4, str(Reussites.total("lire")))
	_verifier("③ total(demander) = 1", Reussites.total("demander") == 1)
	_verifier("③ total d'une competence jamais notee = 0", Reussites.total("repeter") == 0)

	var avant := str(Reussites.lire())
	Reussites.noter("", "lire", 1)
	Reussites.noter("bureau", "  ", 1)
	_verifier("④ sans jeu ou sans competence : rien n'est ecrit", str(Reussites.lire()) == avant)

	var cfg := ConfigFile.new()
	cfg.load(Reussites.CHEMIN)
	var seulement_attendu := true
	for jour_lu in cfg.get_sections():
		for cle in cfg.get_section_keys(jour_lu):
			var valeur: Variant = cfg.get_value(jour_lu, cle)
			if not cle in ["ballons_mots|lire", "bureau|lire", "bureau|demander"] \
					or not (valeur is Dictionary) or (valeur as Dictionary).keys() != ["n", "palier"] \
					or not (valeur["n"] is int and valeur["palier"] is int):
				seulement_attendu = false
	_verifier("⑤ le fichier ne porte que des couples jeu|competence, un nombre et un palier", seulement_attendu,
		FileAccess.get_file_as_string(Reussites.CHEMIN))

	Reussites.effacer()
	_verifier("⑥ effacer() retire le journal", Reussites.lire().is_empty() and not FileAccess.file_exists(Reussites.CHEMIN))

	print("\n%s — %d echec(s)" % ["TOUT VERT" if _echecs == 0 else "ECHECS", _echecs])
	quit(1 if _echecs > 0 else 0)
