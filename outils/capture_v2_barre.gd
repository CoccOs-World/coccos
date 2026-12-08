## Captures pour Freddy (07/12) : la barre sur les quatre côtés, les onglets de Pictos et de la télé,
## les catégories de Pictos avec et sans la petite icône de dossier. Fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_barre.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Style := preload("res://v2/scripts/style_v2.gd")
const Carte := preload("res://v2/scripts/carte_v2.gd")


func _photo(nom: String) -> void:
	for i in 25:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR") + "/" + nom + ".png")


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	Style.appliquer("clair")
	Langues.langue = "fr"
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	# Les icônes : les onglets de Pictos et de la télé.
	await _photo("barre_icones")
	# Pictos sur ses catégories, avec la petite icône de dossier.
	bureau.ouvrir("pictos")
	bureau.ouvrir("dossier_souris")
	bureau.couche.mettre_devant(bureau.couche.fenetre("pictos"))
	await _photo("barre_pictos_avec_marque")
	# La même, sans la petite icône (le bord coloré seul).
	Carte.marque_dossier = false
	bureau.couche.fermer("pictos")
	await process_frame
	bureau.ouvrir("pictos")
	await _photo("barre_pictos_sans_marque")
	Carte.marque_dossier = true
	bureau.couche.fermer("pictos")
	await process_frame
	bureau.ouvrir("pictos")
	# La barre sur chaque côté, deux fenêtres ouvertes, puis le lanceur.
	for place in ["gauche", "droite", "haut", "bas"]:
		PinConfig.ecrire_option("v2_bureau", "barre", place)
		bureau._reconstruire()
		await _photo("barre_" + place)
		bureau.basculer_lanceur()
		await _photo("barre_" + place + "_lanceur")
		bureau.fermer_lanceur()
	PinConfig.effacer_option("v2_bureau", "barre")
	quit(0)
