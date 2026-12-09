## CoccOs V2 — la taille de l'interface (Freddy, 09/12/2026 : « ça ressemble à du 800x600, bien pour un
## petit écran ou un enfant, mais j'aimerais avoir plus de place à l'écran dans certains cas »).
##
## Un réglage de l'adulte (Réglages › Bureau › L'écran) : « Grande » (par défaut, l'interface de
## l'enfant) ou « Compacte » (tout un peu plus petit : plus de place pour les fenêtres). Elle agit sur
## toute la V2 d'un coup, par le facteur d'échelle de la fenêtre de Godot ; un jeu de la V1 lancé depuis
## le bureau retrouve sa taille d'origine (`neutre`), le bureau remet la sienne à son retour.
extends RefCounted

const PinConfig := preload("res://scripts/pin_config.gd")

const SECTION := "v2"
const CLE := "taille_interface"
const TAILLES := {"grande": 1.0, "compacte": 0.8}
const DEFAUT := "grande"


static func choisie() -> String:
	var t := String(PinConfig.lire_option(SECTION, CLE, DEFAUT))
	return t if TAILLES.has(t) else DEFAUT


static func facteur() -> float:
	return TAILLES[choisie()]


static func choisir(taille: String) -> void:
	if TAILLES.has(taille):
		PinConfig.ecrire_option(SECTION, CLE, taille)
		appliquer()


## Pose le facteur de la taille choisie sur la fenêtre du jeu.
static func appliquer() -> void:
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre:
		arbre.root.content_scale_factor = facteur()


## Avant un jeu de la V1 : la taille d'origine.
static func neutre() -> void:
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre:
		arbre.root.content_scale_factor = 1.0
