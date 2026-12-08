## Captures de la marche 3 (thème par rôles) pour Freddy — fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_theme.gd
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
	Style.appliquer("clair")
	Langues.langue = "fr"
	var bureau: Control = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	var pictos: Control = bureau.ouvrir("pictos")
	var e: Control = pictos.corps.get_child(0)
	e.ouvrir_sur("habits")
	bureau.ouvrir("reglages")
	var r: Control = bureau.couche.fenetre("reglages").corps.get_child(0)
	await _photo("t0_code")
	r.recevoir_cible({"ouvert": true})
	await _photo("t1_clair_reglages")
	bureau.changer_theme("sombre")
	await _photo("t2_sombre_reglages")
	bureau.couche.fermer("reglages")
	await _photo("t3_sombre_habits")
	var e2: Control = bureau.couche.fenetre("pictos").corps.get_child(0)
	e2.ouvrir_fiche("bonnet")
	await _photo("t4_sombre_fiche")
	e2.fermer_fiche()
	e2.ouvrir_sur("")
	await _photo("t5_sombre_racine")
	bureau.changer_theme("clair")
	PinConfig.effacer_option("v2", "theme")
	quit(0)
