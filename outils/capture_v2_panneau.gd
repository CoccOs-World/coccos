## Captures du panneau de configuration V2 pour Freddy — fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_panneau.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Style := preload("res://v2/scripts/style_v2.gd")
const Panneaux := preload("res://v2/scripts/reglages/panneaux_v2.gd")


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
	var pictos: Control = bureau.ouvrir("pictos")
	pictos.corps.get_child(0).ouvrir_sur("habits")
	bureau.ouvrir("reglages")
	var r: Control = bureau.couche.fenetre("reglages").corps.get_child(0)
	r.recevoir_cible({"ouvert": true})
	await _photo("p0_panneau")
	for p in Panneaux.presents():
		var f: Control = bureau.ouvrir("reglage_" + p["id"])
		await _photo("p_" + p["id"])
		bureau.couche.fermer(f.id)
	bureau.changer_theme("sombre")
	bureau.ouvrir("reglage_souris")
	await _photo("p_nuit_souris")
	bureau.changer_theme("coccos")
	await _photo("p_coccos_souris")
	bureau.changer_theme("clair")
	PinConfig.effacer_option("v2", "theme")
	quit(0)
