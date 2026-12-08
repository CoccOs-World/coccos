## Preuve du premier jet V2 (la future app de parole) : la scène se charge sans erreur, la colonne porte
## les douze mots essentiels, la langue change les mots, la recherche trouve dans les trois
## langues, toucher une vignette l'ajoute à la phrase, la fiche s'ouvre et se ferme.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_parole_v2.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	var bureau: Control = load("res://v2/scenes/parole_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	await process_frame
	_verifier(bureau._colonne.get_child_count() == 12, "la colonne porte les 12 mots essentiels (%d)" % bureau._colonne.get_child_count())
	_verifier(Langues.mot("pomme") == "pomme", "pomme en français")
	bureau._choisir_langue("es")
	await process_frame
	_verifier(Langues.mot("pomme") == "manzana", "pomme en espagnol : %s" % Langues.mot("pomme"))
	_verifier(Langues.categorie("repas") == "La comida", "le dossier repas en espagnol")
	_verifier(Langues.chercher("manz").any(func(v: Dictionary) -> bool: return v["id"] == "pomme"), "« manz » trouve la pomme")
	_verifier(Langues.chercher("pom").any(func(v: Dictionary) -> bool: return v["id"] == "pomme"), "« pom » (français) trouve aussi la pomme")
	bureau._choisir_langue("fr")
	bureau._ouvrir_dossier("repas")
	await process_frame
	_verifier(bureau._centre.get_child_count() > 0, "le dossier « repas » s'ouvre")
	bureau._toucher_vignette("je")
	bureau._toucher_vignette("veux")
	bureau._toucher_vignette("pomme")
	await process_frame
	_verifier(bureau._phrase == ["je", "veux", "pomme"], "la phrase : je veux pomme")
	bureau._effacer_dernier()
	_verifier(bureau._phrase == ["je", "veux"], "effacer retire le dernier mot")
	bureau._ouvrir_fiche("pomme")
	await process_frame
	_verifier(bureau._fiche != null, "la fiche de la pomme s'ouvre")
	_verifier(not bureau._associes("pomme").is_empty(), "la pomme a des mots associés : %s" % [bureau._associes("pomme")])
	bureau._fermer_fiche()
	_verifier(bureau._fiche == null, "la fiche se ferme")
	bureau._recherche.text = "fr"
	bureau._remplir_centre()
	await process_frame
	_verifier(bureau._centre.get_child_count() > 0, "la recherche « fr » ouvre le panneau")
	bureau._choisir_vue("jeux")
	await process_frame
	_verifier(bureau._centre.get_child_count() > 0, "la vue Jeux montre les jeux")
	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
