## CoccOs V2 — le panneau de configuration : la liste de ses fenêtres de réglage (07/12).
##
## Chaque entrée est une icône du panneau et une petite fenêtre du bureau (id « reglage_<id> »),
## dans le style de la fenêtre du thème (panneau_base_v2.gd). Elles remplacent l'ancien écran de
## réglages de la V1 ; les clés enregistrées restent celles de la V1 (réglages partagés).
## Une entrée sans script (pas encore écrit) n'est pas montrée.
extends RefCounted

## picto : un dessin de pictogramme.gd ; glyphe : quelques caractères quand il n'y a pas de dessin.
const PANNEAUX := [
	{"id": "theme", "picto": "etoile", "couleur": Color(0.85, 0.45, 0.30), "taille": Vector2(820, 640)},  # donnée
	{"id": "souris", "picto": "souris", "couleur": Color(0.25, 0.45, 0.75), "taille": Vector2(760, 600)},  # donnée
	{"id": "clavier", "picto": "clavier", "couleur": Color(0.25, 0.60, 0.40), "taille": Vector2(760, 600)},  # donnée
	{"id": "bureau", "picto": "engrenage", "couleur": Color(0.45, 0.35, 0.70), "taille": Vector2(820, 640)},  # donnée
	{"id": "applis", "picto": "puzzles", "couleur": Color(0.20, 0.60, 0.55), "taille": Vector2(900, 640)},  # donnée
	{"id": "classeur", "picto": "classeur", "couleur": Color(0.75, 0.35, 0.40), "taille": Vector2(900, 640)},  # donnée
	{"id": "tele", "picto": "tele", "couleur": Color(0.45, 0.40, 0.85), "taille": Vector2(820, 640)},  # donnée
	{"id": "espace", "glyphe": "↑↓", "couleur": Color(0.60, 0.45, 0.20), "taille": Vector2(780, 620)},  # donnée
	{"id": "langue", "glyphe": "Aa", "couleur": Color(0.35, 0.55, 0.30), "taille": Vector2(760, 600)},  # donnée
	{"id": "code", "glyphe": "123", "couleur": Color(0.55, 0.35, 0.10), "taille": Vector2(560, 600)},  # donnée
]


static func chemin(id: String) -> String:
	return "res://v2/scripts/reglages/panneau_%s_v2.gd" % id


## Les fenêtres de réglage écrites (celles dont le script existe), dans l'ordre du panneau.
static func presents() -> Array:
	return PANNEAUX.filter(func(p: Dictionary) -> bool: return ResourceLoader.exists(chemin(p["id"])))


## L'entrée d'une fenêtre de réglage par son id de fenêtre (« reglage_souris »), vide si inconnue.
static func par_fenetre(id_fenetre: String) -> Dictionary:
	if not id_fenetre.begins_with("reglage_"):
		return {}
	var id := id_fenetre.trim_prefix("reglage_")
	for p in PANNEAUX:
		if p["id"] == id and ResourceLoader.exists(chemin(id)):
			var e: Dictionary = p.duplicate()
			e["id"] = id_fenetre
			e["panneau"] = id
			e["genre"] = "reglage"
			return e
	return {}
