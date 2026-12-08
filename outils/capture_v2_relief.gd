## Captures de la marche 4 (le relief) pour Freddy — fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_relief.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Style := preload("res://v2/scripts/style_v2.gd")


func _photo(nom: String) -> void:
	for i in 25:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR") + "/" + nom + ".png")


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_section("v2_fenetres")
	PinConfig.effacer_section("v2_lieux")
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "relief")
	Style.appliquer("clair")
	Style.appliquer_relief("complet")
	Langues.langue = "fr"
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	var pictos: Control = bureau.ouvrir("pictos")
	pictos.corps.get_child(0).ouvrir_sur("habits")
	bureau.ouvrir("reglages")
	bureau.couche.fenetre("reglages").corps.get_child(0).recevoir_cible({"ouvert": true})
	var tuile: Control = bureau.icone("pictos").tuile
	bureau.souris_reelle = true
	tuile.get_parent().soulever(true)
	await _photo("r1_clair_complet")
	bureau.changer_theme("sombre")
	tuile = bureau.icone("pictos").tuile
	tuile.get_parent().soulever(true)
	await _photo("r2_sombre_complet")
	bureau.changer_relief("coupe")
	await _photo("r3_sombre_coupe")
	bureau.changer_theme("clair")
	await _photo("r4_clair_coupe")
	bureau.changer_relief("complet")
	bureau.couche.fermer("reglages")
	await _photo("r5_clair_habits")
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "relief")
	quit(0)
