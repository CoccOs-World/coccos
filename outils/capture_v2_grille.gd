## Capture pour Freddy (07/12) : la grille invisible du bureau — le contour de la case pendant qu'on
## fait glisser une icône, puis l'icône posée. Fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_grille.gd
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
	for i in 5:
		await process_frame
	# On prend « Ma télé » et on la tient, à mi-chemin entre deux cases.
	var ic: Control = bureau.icone("tele")
	var depart: Vector2 = ic.bouton.get_global_rect().get_center()
	var appui := InputEventMouseButton.new()
	appui.button_index = MOUSE_BUTTON_LEFT
	appui.pressed = true
	appui.global_position = depart
	ic._sur_bouton(appui)
	var tenu := depart + Vector2(430, -250)
	var mouvement := InputEventMouseMotion.new()
	mouvement.global_position = tenu
	ic._sur_bouton(mouvement)
	await _photo("grille_pendant")
	var lacher := InputEventMouseButton.new()
	lacher.button_index = MOUSE_BUTTON_LEFT
	lacher.pressed = false
	lacher.global_position = tenu
	ic._sur_bouton(lacher)
	await _photo("grille_posee")
	quit(0)
