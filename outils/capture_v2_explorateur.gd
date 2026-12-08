## Captures de l'explorateur V2 pour Freddy (fenêtre réelle, pas headless).
## CAPTURE_DIR=/chemin godot --path . --script res://outils/capture_v2_explorateur.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")


func _photo(nom: String) -> void:
	for i in 25:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR") + "/" + nom + ".png")


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_section("v2_fenetres")
	PinConfig.effacer_section("v2_lieux")
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await _photo("0_bureau")
	bureau.ouvrir("pictos")
	var e: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	await _photo("1_racine")
	e.ouvrir_sur("habits")
	await _photo("2_habits")
	e.chercher("cha")
	await _photo("3_filtre_cha")
	e.effacer_recherche()
	e.ouvrir_sur("")
	e.chercher("manz", true)
	await _photo("4_partout_manz")
	e.effacer_recherche()
	e.ouvrir_sur("habits")
	e.choisir_langue("es")
	e.ouvrir_fiche("pantalon")
	await _photo("5_fiche_es")
	e.fermer_fiche()
	e.choisir_langue("fr")
	e.ouvrir_sur("action")
	await _photo("6_vide")
	e.ouvrir_sur("essentiels")
	bureau.couche.basculer_agrandie(bureau.couche.fenetre("pictos"))
	await _photo("7_agrandie_essentiels")
	quit()
