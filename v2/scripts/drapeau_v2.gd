## CoccOs V2 — les drapeaux des langues, dessinés par le logiciel (aucune image à fournir).
## Freddy, 07/12 : « pour les langues je préfère des drapeaux plutôt que FR EN ES ».
##
## Un drapeau est une petite texture 3:2, coins arrondis, liseré brun discret (pour que le
## blanc se détache du papier crème). On la dessine quatre fois plus grande puis on la
## réduit : les diagonales de l'Union Jack restent nettes. Gardée en cache.
##   fr : France · en : Royaume-Uni · es : Espagne (le drapeau civil, sans les armoiries)
extends RefCounted

const Style := preload("res://v2/scripts/style_v2.gd")

const NOMS := {"fr": "Français", "en": "English", "es": "Español"}
const _SURECHANTILLON := 4

static var _cache := {}


static func texture(code: String, hauteur := 28) -> Texture2D:
	var cle := "%s_%d" % [code, hauteur]
	if _cache.has(cle):
		return _cache[cle]
	var h := hauteur * _SURECHANTILLON
	var l := int(h * 1.5)
	var image := Image.create(l, h, false, Image.FORMAT_RGBA8)
	var rayon := h * 0.16
	var lisere := _SURECHANTILLON * 1.2
	for y in h:
		for x in l:
			var c := _couleur(code, (x + 0.5) / l, (y + 0.5) / h)
			var d := _distance_au_bord(x + 0.5, y + 0.5, l, h, rayon)
			if d > 0.0:
				c.a = 0.0
			elif d > -lisere:
				c = c.lerp(Style.ENCRE_CARTE, 0.35)
			image.set_pixel(x, y, c)
	image.resize(l / _SURECHANTILLON, hauteur, Image.INTERPOLATE_LANCZOS)
	var t := ImageTexture.create_from_image(image)
	_cache[cle] = t
	return t


## u, v : la position dans le drapeau, de 0 à 1.
static func _couleur(code: String, u: float, v: float) -> Color:
	match code:
		"fr":
			if u < 1.0 / 3.0:
				return Color("#0055A4")  # donnée
			return Color.WHITE if u < 2.0 / 3.0 else Color("#EF4135")  # donnée
		"es":
			return Color("#F1BF00") if v > 0.25 and v < 0.75 else Color("#AA151B")  # donnée
		"en":
			return _union_jack(u * 60.0, v * 30.0)
	return Color("#E6DCC4")  # donnée


## L'Union Jack sur sa grille officielle 60 × 30 : sautoir blanc, sautoir rouge décalé
## (le blanc large en haut côté hampe), croix blanche, croix rouge.
static func _union_jack(x: float, y: float) -> Color:
	var bleu := Color("#012169")  # donnée
	var rouge := Color("#C8102E")  # donnée
	var c := bleu
	var s1 := (60.0 * y - 30.0 * x) / 67.082    # diagonale haut-gauche → bas-droite, > 0 dessous
	var s2 := (x / 2.0 + y - 30.0) / 1.118      # diagonale bas-gauche → haut-droite, > 0 dessous
	if absf(s1) < 3.0 or absf(s2) < 3.0:
		c = Color.WHITE  # donnée
	var cote_hampe := x < 30.0
	if (cote_hampe and s1 > 0.0 and s1 < 2.0) or (not cote_hampe and s1 < 0.0 and s1 > -2.0):
		c = rouge
	if (cote_hampe and s2 > 0.0 and s2 < 2.0) or (not cote_hampe and s2 < 0.0 and s2 > -2.0):
		c = rouge
	if absf(x - 30.0) < 5.0 or absf(y - 15.0) < 5.0:
		c = Color.WHITE  # donnée
	if absf(x - 30.0) < 3.0 or absf(y - 15.0) < 3.0:
		c = rouge
	return c


## Distance signée au bord d'un rectangle à coins ronds (négative dedans).
static func _distance_au_bord(x: float, y: float, l: float, h: float, rayon: float) -> float:
	var qx := absf(x - l / 2.0) - (l / 2.0 - rayon)
	var qy := absf(y - h / 2.0) - (h / 2.0 - rayon)
	return Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - rayon
