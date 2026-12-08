## Journal des réussites — la trace de ce que l'enfant a ACQUIS (spec :
## DOCS/specs/spec-competences.md). Un service commun : tous les jeux et le
## bureau l'appellent d'une ligne —
##     Reussites.noter("ballons_mots", "lire", 2)
## Il note une RÉUSSITE, jamais une erreur ni une durée. Il ne note JAMAIS ce
## que l'enfant a écrit ou dit : « un mot composé », pas le mot.
##
## Stockage : user://reussites.cfg — une section par JOUR (AAAA-MM-JJ), une clé
## par couple « jeu|compétence », valeur {n: nombre de réussites du jour,
## palier: plus haut palier atteint ce jour-là}. Le fichier reste sur l'appareil :
## l'Espace famille ne le fait pas voyager (il n'emporte que config.cfg,
## classeur/ et lang/). Lecture et effacement sont des gestes d'adulte.
##
## Rien n'est affiché à l'enfant ici : le journal accumule, les jauges viendront.
extends RefCounted

const CHEMIN := "user://reussites.cfg"

## Les sept familles du langage et de la communication (les autres domaines
## — geste, nombres, logique — auront les leurs : tout identifiant est accepté).
const FAMILLES_LANGAGE := ["comprendre", "demander", "nommer", "repeter",
	"sons_lettres", "lire", "ecrire"]


## Note une réussite : un jeu, une compétence, le palier atteint dans ce jeu.
static func noter(jeu: String, competence: String, palier: int = 1) -> void:
	jeu = jeu.strip_edges()
	competence = competence.strip_edges()
	if jeu == "" or competence == "":
		return
	var cfg := ConfigFile.new()
	cfg.load(CHEMIN)  # absent au premier appel : on part d'un journal vide
	var jour := Time.get_date_string_from_system()
	var cle := jeu + "|" + competence
	var ligne: Dictionary = cfg.get_value(jour, cle, {"n": 0, "palier": 0})
	ligne["n"] = int(ligne.get("n", 0)) + 1
	ligne["palier"] = maxi(int(ligne.get("palier", 0)), palier)
	cfg.set_value(jour, cle, ligne)
	cfg.save(CHEMIN)


## Tout le journal : { "AAAA-MM-JJ": { "jeu|compétence": {n, palier} } }.
static func lire() -> Dictionary:
	var cfg := ConfigFile.new()
	var journal := {}
	if cfg.load(CHEMIN) != OK:
		return journal
	for jour in cfg.get_sections():
		var lignes := {}
		for cle in cfg.get_section_keys(jour):
			lignes[cle] = cfg.get_value(jour, cle)
		journal[jour] = lignes
	return journal


## Le nombre de réussites d'une compétence, tous jeux et tous jours confondus.
static func total(competence: String) -> int:
	var somme := 0
	var journal := lire()
	for jour in journal:
		for cle in journal[jour]:
			if String(cle).get_slice("|", 1) == competence:
				somme += int(journal[jour][cle].get("n", 0))
	return somme


## Efface tout le journal (geste d'adulte).
static func effacer() -> void:
	if FileAccess.file_exists(CHEMIN):
		DirAccess.remove_absolute(CHEMIN)
