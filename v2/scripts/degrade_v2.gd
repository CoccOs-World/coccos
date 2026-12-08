## CoccOs V2 — un rectangle à coins ronds peint d'un dégradé (v2/shaders/degrade.gdshader).
## Il ne prend jamais la souris. Sa taille suit le rectangle du nœud (le shader en a besoin
## pour arrondir les coins juste).
extends ColorRect

const SHADER := preload("res://v2/shaders/degrade.gdshader")


func _init() -> void:
	color = Color.WHITE  # donnée : le shader remplace la couleur, elle ne sert qu'à porter l'alpha
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = SHADER
	resized.connect(func() -> void: material.set_shader_parameter("taille", size))


## Les deux couleurs, l'angle (convention CSS) et l'étendue (où l'arrivée est atteinte).
func peindre(depart: Color, arrivee: Color, angle := 180.0, etendue := 1.0) -> void:
	material.set_shader_parameter("depart", depart)
	material.set_shader_parameter("arrivee", arrivee)
	material.set_shader_parameter("angle", angle)
	material.set_shader_parameter("etendue", etendue)
	material.set_shader_parameter("taille", size)


func arrondir(haut: float, bas: float) -> void:
	material.set_shader_parameter("rayon_haut", haut)
	material.set_shader_parameter("rayon_bas", bas)


func reflet(couleur: Color) -> void:
	material.set_shader_parameter("reflet", couleur)


func filet(couleur: Color, epaisseur: float) -> void:
	material.set_shader_parameter("filet", couleur)
	material.set_shader_parameter("epaisseur_filet", epaisseur)


func parametre(nom: String) -> Variant:
	return material.get_shader_parameter(nom)
