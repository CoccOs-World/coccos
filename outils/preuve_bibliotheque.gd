# Preuve de la BIBLIOTHEQUE DE VIGNETTES (scripts/commun/bibliotheque.gd, DOCS/CDC_classeur.md) — le VRAI
# contenu de res://classeur/bibliotheque/ :
#   ① le fichier se charge : des vignettes, chacune avec un id, un mot et une image ;
#   ② les ids sont uniques, les natures sont de la liste ;
#   ③ CHAQUE vignette a son image sur le disque, et elle se charge ;
#   ④ les tags sont des mots : « repas » rend tout le repas, « fruits » rend les fruits ;
#   ⑤ les categories sont des tags portes par au moins une vignette, dans leur ordre ;
#   ⑥ la couleur de bordure suit la nature du mot ;
#   ⑦ oublier() fait relire les fichiers.
# Lancement :
#   XDG_DATA_HOME=$(mktemp -d) Godot_v4.7.2 --headless --path . --script res://outils/preuve_bibliotheque.gd
# Code de sortie 0 = tout vert, 1 = au moins un echec.
extends SceneTree

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")

var _echecs := 0


func _verifier(libelle: String, vrai: bool, detail: String = "") -> void:
	print("  %s %s%s" % ["ok   " if vrai else "ECHEC", libelle, (" — " + detail) if detail != "" else ""])
	if not vrai:
		_echecs += 1


func _initialize() -> void:
	var vignettes: Array = Bibliotheque.vignettes()
	_verifier("① la bibliotheque se charge (au moins 20 vignettes)", vignettes.size() >= 20, "%d vignettes" % vignettes.size())
	var completes := vignettes.all(func(v: Dictionary) -> bool:
		return String(v["id"]) != "" and String(v["mot"]) != "" and String(v["image"]) != "")
	_verifier("① chacune a un id, un mot et une image", completes)

	var ids := {}
	var natures_fausses := []
	for v in vignettes:
		ids[v["id"]] = true
		if not v["nature"] in Bibliotheque.NATURES:
			natures_fausses.append("%s : « %s »" % [v["id"], v["nature"]])
	_verifier("② les ids sont uniques", ids.size() == vignettes.size())
	_verifier("② les natures sont de la liste", natures_fausses.is_empty(), ", ".join(natures_fausses))

	var sans_image := []
	for v in vignettes:
		if Bibliotheque.texture(v["id"]) == null:
			sans_image.append(v["id"])
	_verifier("③ chaque vignette a son image, et elle se charge", sans_image.is_empty(), ", ".join(sans_image))

	var repas: Array = Bibliotheque.du_tag("repas").map(func(v: Dictionary) -> String: return v["id"])
	var fruits: Array = Bibliotheque.du_tag("Fruits").map(func(v: Dictionary) -> String: return v["id"])
	_verifier("④ le tag « repas » rend le repas (pomme, verre, cuillere…)",
		repas.has("pomme") and repas.has("verre") and repas.has("cuillere") and not repas.has("colere"), str(repas))
	_verifier("④ le tag « fruits » rend les fruits, majuscule ou non",
		fruits.has("pomme") and fruits.has("fraise") and not fruits.has("verre"), str(fruits))
	_verifier("④ un tag inconnu ne rend rien", Bibliotheque.du_tag("zzz").is_empty())

	var categories: Array = Bibliotheque.categories()
	var ordres: Array = categories.map(func(c: Dictionary) -> int: return c["ordre"])
	var triees := ordres.duplicate()
	triees.sort()
	_verifier("⑤ des categories, dans leur ordre", categories.size() >= 3 and ordres == triees, str(categories))
	var vides: Array = categories.filter(func(c: Dictionary) -> bool: return Bibliotheque.du_tag(c["tag"]).is_empty())
	_verifier("⑤ chaque categorie est un tag porte par au moins une vignette", vides.is_empty(), str(vides))

	_verifier("⑥ la bordure suit la nature (pomme = chose, colere = ressenti)",
		Bibliotheque.couleur("pomme") == Bibliotheque.COULEURS_NATURE["chose"]
		and Bibliotheque.couleur("colere") == Bibliotheque.COULEURS_NATURE["ressenti"])

	Bibliotheque.oublier()
	_verifier("⑦ oublier() fait relire les fichiers", Bibliotheque.vignettes().size() == vignettes.size())

	print("\n%s — %d echec(s)" % ["TOUT VERT" if _echecs == 0 else "ECHECS", _echecs])
	quit(1 if _echecs > 0 else 0)
