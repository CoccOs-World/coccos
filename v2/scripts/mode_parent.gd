## CoccOs V2 — le MODE PARENT (DOCS/CDC_mode_parent_pictos.md, Freddy 09/12/2026).
##
## L'adulte administre CoccOs sur les écrans de l'enfant : en mode parent, chaque écran montre des
## boutons en plus (Pictos : choisir, retirer du jeu, créer une fiche, obtenir des pictos ; dossiers
## du bureau : réinitialiser, verrouiller). On y entre par Réglages › Sécurité (les réglages ont
## déjà demandé le code).
##
## Il se referme TOUT SEUL après DUREE secondes sans geste, et il n'est jamais enregistré : un
## redémarrage le referme aussi. Un enfant n'hérite jamais d'un mode parent resté ouvert.
##
## Usage :
##   ModeParent.ouvrir() / ModeParent.fermer() / ModeParent.actif()
##   ModeParent.geste()                      # un geste de l'adulte : le délai repart
##   noeud.add_to_group(ModeParent.GROUPE)   # le nœud reçoit _sur_mode_parent(actif: bool)
##   ModeParent.verifier()                   # à appeler souvent (le bureau le fait chaque seconde)
extends RefCounted

## 10 minutes sans geste (choix, CDC).
const DUREE := 600.0


## Les écrans qui suivent le mode parent sont dans ce groupe ; ils reçoivent _sur_mode_parent(actif).
## (Un groupe plutôt qu'un signal porté par un objet statique : rien à libérer à la fermeture de Godot.)
const GROUPE := &"mode_parent"

static var _actif := false
static var _dernier_geste := 0.0
## Les preuves avancent l'horloge.
static var horloge_test := -1.0


static func ouvrir() -> void:
	_dernier_geste = _maintenant()
	if not _actif:
		_actif = true
		_prevenir(true)


static func fermer() -> void:
	if _actif:
		_actif = false
		_prevenir(false)


static func actif() -> bool:
	verifier()
	return _actif


## Un geste de l'adulte (toucher, cliquer, taper) : le délai repart.
static func geste() -> void:
	if _actif:
		_dernier_geste = _maintenant()


## Les secondes avant la fermeture automatique (0 si fermé).
static func restant() -> float:
	if not _actif:
		return 0.0
	return maxf(0.0, DUREE - (_maintenant() - _dernier_geste))


## Referme le mode s'il a dépassé son délai.
static func verifier() -> void:
	if _actif and _maintenant() - _dernier_geste >= DUREE:
		fermer()


static func _prevenir(actif_: bool) -> void:
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre != null:
		arbre.call_group(GROUPE, "_sur_mode_parent", actif_)


static func _maintenant() -> float:
	return horloge_test if horloge_test >= 0.0 else Time.get_ticks_msec() / 1000.0
