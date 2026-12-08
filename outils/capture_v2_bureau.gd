## Captures de la marche 5 (le bureau V2) pour Freddy — fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_bureau.gd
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
	PinConfig.effacer_option("v2", "theme")
	Style.appliquer("clair")
	Langues.langue = "fr"
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	await _photo("b0_jour_vide")
	var pictos: Control = bureau.ouvrir("pictos")
	pictos.corps.get_child(0).ouvrir_sur("habits")
	bureau.ouvrir("dossier_souris")
	await _photo("b1_jour_fenetres")
	bureau.basculer_lanceur()
	await _photo("b2_jour_lanceur")
	bureau.lanceur.montrer("az")
	await _photo("b3_jour_lanceur_az")
	bureau.fermer_lanceur()
	bureau.changer_theme("sombre")
	await _photo("b4_nuit_fenetres")
	bureau.changer_theme("coccos")
	await _photo("b5_coccos_fenetres")
	bureau.couche.reduire("dossier_souris")
	await _photo("b6_coccos_reduite")
	bureau.basculer_lanceur()
	await _photo("b7_coccos_lanceur")
	bureau.fermer_lanceur()
	bureau.changer_theme("clair")
	PinConfig.effacer_option("v2", "theme")
	quit(0)
