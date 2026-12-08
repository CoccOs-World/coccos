## Captures pour Freddy (07/12, lot A et B) : le bureau avec l'icône Réglages et le drapeau, la bulle
## des langues ouverte, le bureau en anglais, la barre à gauche avec la bulle ouverte, le curseur
## coccinelle. Fenêtre réelle, pas headless.
## XDG_DATA_HOME=$(mktemp -d) CAPTURE_DIR=/chemin godot --path . --resolution 1280x720 --script res://outils/capture_v2_langue.gd
extends SceneTree

const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const Style := preload("res://v2/scripts/style_v2.gd")

var bureau: Control


func _photo(nom: String) -> void:
	for i in 25:
		await process_frame
	# La vraie souris est peut-être hors de la fenêtre : on pose le curseur à un endroit parlant.
	_poser_curseur(Vector2(560, 300))
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR") + "/" + nom + ".png")


func _poser_curseur(p: Vector2) -> void:
	bureau.souris_reelle = true
	bureau._souris_dans_fenetre = true
	bureau._point_curseur = p
	if bureau.curseur:
		bureau.curseur.position = p
	bureau._montrer_curseur()


func _initialize() -> void:
	PinConfig.ecrire_option("v2", "dire_en_ouvrant", false)
	PinConfig.effacer_option("v2", "theme")
	PinConfig.effacer_option("v2", "langue")
	PinConfig.effacer_option("v2_bureau", "barre")
	Style.appliquer("clair")
	bureau = load("res://v2/scenes/bureau_v2.tscn").instantiate()
	root.add_child(bureau)
	await process_frame
	print("mode du pointeur système : ", Input.mouse_mode, " (1 = masqué)")
	await _photo("v2_langue_bureau")
	bureau.barre.basculer_langues()
	await _photo("v2_langue_bulle")
	bureau.barre.fermer_bulles()
	bureau.ouvrir("pictos")
	bureau.changer_langue("en")
	await _photo("v2_langue_anglais")
	bureau.couche.fermer("pictos")
	bureau.changer_langue("fr")
	PinConfig.ecrire_option("v2_bureau", "barre", "gauche")
	bureau._reconstruire()
	await process_frame
	bureau.barre.basculer_langues()
	await _photo("v2_langue_gauche_bulle")
	bureau.barre.fermer_bulles()
	PinConfig.effacer_option("v2_bureau", "barre")
	bureau._reconstruire()
	bureau.ouvrir("pictos")
	await _photo("v2_curseur_coccinelle")
	print("mode du pointeur système : ", Input.mouse_mode, " (1 = masqué)")
	PinConfig.effacer_option("v2", "langue")
	quit(0)
