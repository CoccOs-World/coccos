## CoccOs V2 — les fiches créées par la famille (DOCS/CDC_mode_parent_pictos.md).
##
## L'adulte, en mode parent, crée une fiche : une image de l'appareil, le mot (en français, et en
## anglais et en espagnol s'il les connaît), sa nature, ses dossiers. Elle vit dans
## user://famille/fiches/, de la même forme que res://classeur/bibliotheque/ : la Bibliotheque la lit
## comme sa troisième source. Elle n'appartient qu'à l'espace famille (elle voyage avec le code
## famille) et ne part pas vers la pictOthèque (pas avant le site participatif — Freddy, 09/12/2026).
##
## Toutes les fiches de la famille sont dans le dossier « Nos pictos » (tag « famille », à la racine),
## et dans les dossiers choisis en plus. Leur id commence par « famille- ».
extends RefCounted

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Distante := preload("res://v2/scripts/pictotheque_distante.gd")

const TAG := "famille"
const PREFIXE := "famille-"
const COTE := 512
const NOMS_DOSSIER := {"fr": "Nos pictos", "en": "Our pictures", "es": "Nuestros pictos"}


## Crée la fiche et rend son id ("" si l'image ou le mot manque).
## mots : {fr, en?, es?} ; dossiers : tags en plus de « famille ».
## `motscles` (09/12/2026, comme la pictOthèque) : des mots de plus qui font trouver la fiche.
static func creer(image: Image, mots: Dictionary, nature := "chose", dossiers: Array = [], motscles: Array = []) -> String:
	var mot_fr := String(mots.get("fr", "")).strip_edges()
	if image == null or image.is_empty() or mot_fr == "":
		return ""
	var racine := Bibliotheque.FAMILLE
	DirAccess.make_dir_recursive_absolute(racine + "/images")
	DirAccess.make_dir_recursive_absolute(racine + "/langues")
	var id := _nouvel_id(mot_fr)
	if _carree(image).save_webp("%s/images/%s.webp" % [racine, id], true, 0.85) != OK:
		return ""
	var tags := [TAG]
	for d in dossiers:
		if String(d) != "" and not tags.has(String(d)):
			tags.append(String(d))
	for m in motscles:
		var mot := String(m).strip_edges().to_lower().replace(";", " ").replace(",", " ")
		if mot != "" and not tags.has(mot):
			tags.append(mot)
	var lignes := Distante._lire_lignes(racine + "/vignettes.csv")
	lignes[id] = [id, id, mot_fr, ", ".join(PackedStringArray(tags)), nature if nature in Bibliotheque.NATURES else "chose",
		"famille", "La famille", "réservée à la famille"]
	Distante._ecrire_csv(racine + "/vignettes.csv", Distante.COLONNES, lignes.values())
	var traductions := Distante._lire_lignes(racine + "/langues/mots.csv")
	traductions[id] = [id, mot_fr, String(mots.get("en", "")).strip_edges(), String(mots.get("es", "")).strip_edges()]
	Distante._ecrire_csv(racine + "/langues/mots.csv", ["id", "fr", "en", "es"], traductions.values())
	_ecrire_dossier(racine)
	Bibliotheque.oublier()
	Langues.oublier()
	return id


## Supprime pour de bon une fiche de la famille (jamais une picto de la pictOthèque).
static func supprimer(id: String) -> bool:
	if not id.begins_with(PREFIXE):
		return false
	var racine := Bibliotheque.FAMILLE
	var lignes := Distante._lire_lignes(racine + "/vignettes.csv")
	if not lignes.has(id):
		return false
	lignes.erase(id)
	Distante._ecrire_csv(racine + "/vignettes.csv", Distante.COLONNES, lignes.values())
	var traductions := Distante._lire_lignes(racine + "/langues/mots.csv")
	traductions.erase(id)
	Distante._ecrire_csv(racine + "/langues/mots.csv", ["id", "fr", "en", "es"], traductions.values())
	DirAccess.remove_absolute("%s/images/%s.webp" % [racine, id])
	Bibliotheque.oublier()
	Langues.oublier()
	return true


## Une fiche de la famille ?
static func est_de_la_famille(id: String) -> bool:
	return id.begins_with(PREFIXE)


## Lit une image de l'appareil (png, jpg, webp…) ; null si illisible.
static func lire_image(chemin: String) -> Image:
	var image := Image.load_from_file(chemin)
	return image if image != null and not image.is_empty() else null


## L'image entière dans un carré de 512 px, bords transparents (une photo n'est pas détourée).
static func _carree(image: Image) -> Image:
	var copie := image.duplicate() as Image
	copie.convert(Image.FORMAT_RGBA8)
	var echelle := float(COTE) / maxf(copie.get_width(), copie.get_height())
	copie.resize(maxi(1, roundi(copie.get_width() * echelle)), maxi(1, roundi(copie.get_height() * echelle)), Image.INTERPOLATE_LANCZOS)
	var carre := Image.create_empty(COTE, COTE, false, Image.FORMAT_RGBA8)
	carre.fill(Color(0, 0, 0, 0))  # donnée : fond transparent
	carre.blit_rect(copie, Rect2i(Vector2i.ZERO, copie.get_size()),
		Vector2i((COTE - copie.get_width()) / 2, (COTE - copie.get_height()) / 2))
	return carre


static func _nouvel_id(mot: String) -> String:
	var base := PREFIXE + Langues.plat(mot).replace(" ", "-").replace("'", "-").validate_filename()
	var id := base
	var n := 2
	while not Bibliotheque.vignette(id).is_empty():
		id = "%s-%d" % [base, n]
		n += 1
	return id


## Le dossier « Nos pictos », à la racine, nommé dans les trois langues.
static func _ecrire_dossier(racine: String) -> void:
	Distante._ecrire_csv(racine + "/arbre.csv", ["tag", "parent", "ordre", "couverture", "fr", "en", "es", "tag_en", "tag_es"],
		[[TAG, "", "0", "", NOMS_DOSSIER["fr"], NOMS_DOSSIER["en"], NOMS_DOSSIER["es"], "family", "familia"]])
	Distante._ecrire_csv(racine + "/langues/categories.csv", ["tag", "fr", "en", "es", "tag_en", "tag_es"],
		[[TAG, NOMS_DOSSIER["fr"], NOMS_DOSSIER["en"], NOMS_DOSSIER["es"], "family", "familia"]])
