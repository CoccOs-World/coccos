## CoccOs V2 — les jeux de la V1 reviennent au bureau V2 (v2/PLAN_V2.md, marche 5).
##
## Chaque jeu de la V1 rentre par `change_scene_to_file("res://scenes/bureau.tscn")` (une constante
## dans chaque jeu, aucune aide commune). La V1 ne se modifie pas : ce gardien, posé sous la racine
## (il survit aux changements de scène), voit arriver le bureau V1 et le remplace aussitôt par la V2.
## Le bureau V1 est caché dès son entrée dans l'arbre : pas d'éclair de l'ancien bureau.
## Il n'existe que si la V2 a été lancée : la V1 seule ne le voit jamais.
##
## Il garde aussi l'état du bureau V2 pendant le jeu (fenêtres ouvertes, leur place, leur contenu) :
## au retour, tout est comme on l'a laissé.
extends Node

const BUREAU_V1 := "res://scenes/bureau.tscn"
const BUREAU_V2 := "res://v2/scenes/bureau_v2.tscn"
const NOM := "RetourV2"

## L'état du bureau V2 au moment de lancer un jeu (couche.instantane()), repris au retour.
static var etat: Array = []
## Combien de fois le gardien a ramené un jeu à la V2 (pour les preuves).
static var retours := 0


static func installer(arbre: SceneTree) -> Node:
	var deja := arbre.root.get_node_or_null(NOM)
	if deja:
		return deja
	var g: Node = load("res://v2/scripts/bureau/retour_v2.gd").new()
	g.name = NOM
	arbre.root.add_child.call_deferred(g)
	return g


func _ready() -> void:
	get_tree().node_added.connect(_sur_noeud)
	get_tree().scene_changed.connect(_sur_scene)


func _sur_noeud(noeud: Node) -> void:
	if noeud.get_parent() == get_tree().root and noeud.scene_file_path == BUREAU_V1 and noeud is CanvasItem:
		noeud.visible = false


func _sur_scene() -> void:
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path == BUREAU_V1:
		retours += 1
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file.call_deferred(BUREAU_V2)
