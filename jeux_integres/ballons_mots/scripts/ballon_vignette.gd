## Ballon qui porte une VIGNETTE — une image ou un mot écrit — sur une plaque
## claire posée sur son corps. Même ballon que celui des Ballons (dessiné par
## code, balancement doux), en plus gros pour que la vignette se lise.
## Il monte lentement et, sorti par le haut, REVIENT par le bas tant que la
## manche dure (`boucle`) : le bon ballon manqué n'est jamais perdu.
## `s_envoler()` : il file vers le haut et ne revient pas — sans bruit.
extends Node2D

var couleur := Color(0.95, 0.35, 0.35)
var rayon := 86.0        # demi-hauteur du corps
var vitesse := 60.0      # montée (px/s) — constante : jamais de chrono
var amplitude := 14.0    # balancement horizontal (px)
var frequence := 1.0
var image: Texture2D = null   # la vignette en image…
var mot := ""                 # … ou le mot écrit (si `image` est nulle)
var fiche := {}               # la vignette de la pictOthèque portée ({id, mot, texture})
var boucle := true
var hauteur_ecran := 720.0
var cliquable := true

var _x_base := 0.0
var _temps := 0.0


func _ready() -> void:
	_x_base = position.x
	_temps = randf() * TAU
	scale = Vector2.ONE * 0.3
	var animation := create_tween()
	animation.tween_property(self, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_temps += delta
	position.y -= vitesse * delta
	position.x = _x_base + sin(_temps * frequence) * amplitude
	if position.y < -rayon * 2.2 - 40.0:
		if boucle:
			position.y = hauteur_ecran + rayon * 2.2 + 20.0
		else:
			queue_free()


## Le point touche-t-il le ballon ? (marge généreuse, comme aux Ballons)
func contient(point: Vector2) -> bool:
	if not cliquable:
		return false
	var local := point - position
	var dx := local.x / (rayon * 0.85)
	var dy := local.y / rayon
	return dx * dx + dy * dy <= 1.2


## Ce n'était pas lui : il s'en va par le haut, sans son ni couleur d'erreur.
func s_envoler() -> void:
	cliquable = false
	boucle = false
	vitesse *= 5.0
	create_tween().tween_property(self, "modulate:a", 0.35, 0.3)


func _draw() -> void:
	# Ficelle, nœud, corps et reflet : le ballon des Ballons
	var points := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		points.append(Vector2(sin(t * TAU * 1.5) * rayon * 0.12, rayon * 1.05 + t * rayon * 0.9))
	draw_polyline(points, Color(1.0, 1.0, 1.0, 0.8), 3.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, rayon * 0.92),
		Vector2(-rayon * 0.14, rayon * 1.12),
		Vector2(rayon * 0.14, rayon * 1.12),
	]), couleur.darkened(0.15))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.85, 1.0))
	draw_circle(Vector2.ZERO, rayon, couleur)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# La plaque claire de la vignette, au cœur du ballon
	var cote := rayon * 1.16
	var plaque := Rect2(Vector2(-cote / 2.0, -cote / 2.0 - rayon * 0.04), Vector2(cote, cote))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.98, 0.97, 0.92)
	style.set_corner_radius_all(int(cote * 0.16))
	draw_style_box(style, plaque)
	if image != null:
		var marge := cote * 0.07
		var cadre := plaque.grow(-marge)
		var taille_image := image.get_size()
		var echelle := minf(cadre.size.x / taille_image.x, cadre.size.y / taille_image.y)
		var rendu := taille_image * echelle
		draw_texture_rect(image, Rect2(cadre.get_center() - rendu / 2.0, rendu), false)
	else:
		_ecrire_mot(plaque)

	# Reflet lumineux en haut à gauche, par-dessus tout
	draw_set_transform(Vector2(-rayon * 0.42, -rayon * 0.62), deg_to_rad(-20.0), Vector2(0.45, 0.75))
	draw_circle(Vector2.ZERO, rayon * 0.22, Color(1.0, 1.0, 1.0, 0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Le mot écrit, centré sur la plaque : sur une ligne si elle suffit, sinon sur
## deux (les mots composés), à la plus grande taille qui tient.
func _ecrire_mot(plaque: Rect2) -> void:
	var police := ThemeDB.fallback_font
	var encre := Color(0.13, 0.17, 0.28)
	var largeur := plaque.size.x - 10.0
	var lignes := [mot]
	var taille := _taille_qui_tient(police, lignes, largeur, 34)
	if taille < 22 and mot.contains(" "):
		var mots := mot.split(" ", false)
		@warning_ignore("integer_division")
		var coupe := (mots.size() + 1) / 2
		lignes = [" ".join(mots.slice(0, coupe)), " ".join(mots.slice(coupe))]
		taille = _taille_qui_tient(police, lignes, largeur, 30)
	var hauteur_ligne := police.get_height(taille)
	var haut := plaque.get_center().y - hauteur_ligne * lignes.size() / 2.0
	for i in lignes.size():
		var base := Vector2(plaque.position.x + 5.0, haut + hauteur_ligne * i + police.get_ascent(taille))
		draw_string(police, base, lignes[i], HORIZONTAL_ALIGNMENT_CENTER, largeur, taille, encre)


static func _taille_qui_tient(police: Font, lignes: Array, largeur: float, depart: int) -> int:
	var taille := depart
	while taille > 12:
		var tient := true
		for ligne in lignes:
			if police.get_string_size(ligne, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > largeur:
				tient = false
				break
		if tient:
			return taille
		taille -= 2
	return taille
