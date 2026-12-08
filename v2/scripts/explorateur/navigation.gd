## CoccOs V2 — la navigation de l'explorateur, dans le socle et pas dans l'écran
## (DesktOop, piège n° 9 : chaque hôte avait réécrit la sienne).
##
## Trois flèches, trois sens — ne jamais les confondre :
##   ← retour   : l'historique, le lieu vu juste avant (même ailleurs dans l'arbre) ;
##   → suivant  : l'autre sens de l'historique ;
##   ↑ parent   : la hiérarchie, le dossier du dessus ; grisée à la racine.
## Aller quelque part empile le lieu qu'on quitte et vide les suivants ; aller là où l'on
## est déjà n'empile rien. « Parent » entre dans l'historique comme tout déplacement.
extends RefCounted

signal lieu_change(tag: String)

var ici := ""
var _source  # source_pictos.gd
var _precedents: Array = []
var _suivants: Array = []


func _init(source) -> void:
	_source = source


func aller(tag: String) -> void:
	if not _source.existe(tag):
		push_warning("Explorateur V2 : le dossier « %s » n'existe plus — retour à la racine." % tag)
		tag = ""
	if tag == ici:
		lieu_change.emit(ici)  # l'écran se remet en place (recherche effacée), sans empiler
		return
	_precedents.append(ici)
	_suivants.clear()
	ici = tag
	lieu_change.emit(ici)


func retour() -> void:
	if _precedents.is_empty():
		return
	_suivants.append(ici)
	ici = _precedents.pop_back()
	lieu_change.emit(ici)


func suivant() -> void:
	if _suivants.is_empty():
		return
	_precedents.append(ici)
	ici = _suivants.pop_back()
	lieu_change.emit(ici)


func monter() -> void:
	if ici != "":
		aller(_source.parent(ici))


func peut_retour() -> bool:
	return not _precedents.is_empty()


func peut_suivant() -> bool:
	return not _suivants.is_empty()


func peut_monter() -> bool:
	return ici != ""
