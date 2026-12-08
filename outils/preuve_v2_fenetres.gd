## Preuve de la marche 1 (v2/PLAN_V2.md) : la couche de fenêtres V2.
## Deux fenêtres s'empilent, la dernière est active ; rouvrir une app ne crée rien et la ramène
## devant ; tout appui dans une fenêtre la met devant ; agrandir puis rendre retrouve la taille
## d'avant à l'identique ; la place retenue revient à la réouverture ; un écran plus petit la
## ramène dedans SANS rien enregistrer ; en largeur de téléphone, la fenêtre est plein écran ;
## un déplacement ne sort jamais de la zone de bureau ; la taille a un plancher et un plafond.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_fenetres.gd
extends SceneTree

const Couche := preload("res://v2/scripts/fenetres/couche_fenetres.gd")
const PinConfig := preload("res://scripts/pin_config.gd")

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _contenu() -> Control:
	var c := ColorRect.new()
	c.color = Color(0.9, 0.9, 0.8)
	return c


func _nouvelle_couche(taille: Vector2) -> Control:
	var hote := Control.new()
	hote.size = taille
	root.add_child(hote)
	var couche: Control = Couche.new()
	hote.add_child(couche)
	return couche


func _initialize() -> void:
	PinConfig.effacer_section(Couche.SECTION)
	var couche := _nouvelle_couche(Vector2(1280, 720))
	couche.reserve_bas = 60.0
	await process_frame
	var zone: Rect2 = couche.scene()
	_verifier(zone == Rect2(0, 0, 1280, 660), "la zone de bureau = l'écran moins la barre : %s" % zone)

	var a: Control = couche.ouvrir("a", "A", Color.RED, _contenu(), Vector2(600, 400))
	var b: Control = couche.ouvrir("b", "B", Color.BLUE, _contenu(), Vector2(600, 400))
	await process_frame
	_verifier(couche.ids().size() == 2, "deux fenêtres ouvertes")
	_verifier(couche.active() == b and b.active and not a.active, "la dernière ouverte est active, une seule")
	_verifier(couche.get_child(-1) == b, "la fenêtre active est au premier plan")
	_verifier(b.position != a.position, "la seconde s'ouvre en cascade, pas sur la première")
	_verifier(zone.encloses(Rect2(a.position, a.size)), "la fenêtre s'ouvre entière dans la zone")

	var encore: Control = couche.ouvrir("a", "A", Color.RED, _contenu(), Vector2(600, 400))
	await process_frame
	_verifier(encore == a and couche.ids().size() == 2, "rouvrir une app ne crée pas de seconde fenêtre")
	_verifier(couche.active() == a and couche.get_child(-1) == a, "rouvrir la ramène devant")

	# Un appui dans B (hors de sa barre) la met devant.
	var dans_b := b.get_global_rect().get_center() + Vector2(0, 80)
	if a.get_global_rect().has_point(dans_b):
		dans_b = b.get_global_rect().end - Vector2(20, 20)
	var appui := InputEventMouseButton.new()
	appui.button_index = MOUSE_BUTTON_LEFT
	appui.pressed = true
	appui.global_position = dans_b
	appui.position = dans_b
	couche._input(appui)
	_verifier(couche.active() == b, "un appui dans le corps d'une fenêtre la met devant")

	# Agrandir, puis rendre la taille : à l'identique.
	var avant := Rect2(b.position, b.size)
	couche.basculer_agrandie(b)
	_verifier(Rect2(b.position, b.size) == zone, "agrandie, elle couvre la zone (la barre reste visible)")
	couche.basculer_agrandie(b)
	_verifier(Rect2(b.position, b.size) == avant, "rendre la taille retrouve la géométrie d'avant à l'identique")

	# Un déplacement ne sort jamais de la zone.
	a.deplacable = true
	a._commencer("deplacer", Vector2(100, 100))
	a.suivre(Vector2(5000, 5000))
	a.terminer()
	_verifier(zone.encloses(Rect2(a.position, a.size)), "tirée très loin, la fenêtre reste entière dans la zone : %s" % Rect2(a.position, a.size))
	_verifier(is_equal_approx(a.position.x + a.size.x, zone.end.x) and is_equal_approx(a.position.y + a.size.y, zone.end.y),
		"elle s'arrête au bord bas-droit")
	# La taille a un plancher et un plafond.
	a._commencer("taille", Vector2(0, 0))
	a.suivre(Vector2(-5000, -5000))
	a.terminer()
	_verifier(a.size == a.minimum(), "la taille ne descend pas sous le plancher : %s" % a.size)
	a._commencer("taille", Vector2(0, 0))
	a.suivre(Vector2(5000, 5000))
	a.terminer()
	_verifier(zone.encloses(Rect2(a.position, a.size)), "ni ne dépasse la zone")

	# La place retenue revient à la réouverture.
	a._commencer("deplacer", Vector2.ZERO)
	a.suivre(Vector2.ZERO)
	a.size = Vector2(500, 350)
	a.position = Vector2(100, 120)
	a.terminer()
	var retenue := Rect2(a.position, a.size)
	couche.fermer("a")
	await process_frame
	_verifier(couche.fenetre("a") == null, "fermer retire la fenêtre")
	var a2: Control = couche.ouvrir("a", "A", Color.RED, _contenu(), Vector2(600, 400))
	await process_frame
	_verifier(Rect2(a2.position, a2.size) == retenue, "rouverte, elle retrouve sa place et sa taille : %s" % Rect2(a2.position, a2.size))
	_verifier(PinConfig.lire_option(Couche.SECTION, "b", null) is Dictionary, "chaque app a son entrée (b gardée)")

	# Agrandie, elle le reste à la réouverture, et son « avant » aussi.
	couche.basculer_agrandie(a2)
	couche.fermer("a")
	await process_frame
	var a3: Control = couche.ouvrir("a", "A", Color.RED, _contenu(), Vector2(600, 400))
	await process_frame
	_verifier(a3.agrandie and Rect2(a3.position, a3.size) == zone, "rouverte agrandie")
	couche.basculer_agrandie(a3)
	_verifier(Rect2(a3.position, a3.size) == retenue, "et rend toujours la bonne taille")
	couche.fermer("a")
	couche.fermer("b")
	await process_frame

	# Un écran plus petit : la fenêtre rentre, rien n'est enregistré.
	PinConfig.ecrire_option(Couche.SECTION, "grand", {"x": 600.0, "y": 300.0, "l": 1200.0, "h": 650.0,
		"agrandie": false, "avant": [0, 0, 0, 0]})
	var petite := _nouvelle_couche(Vector2(900, 600))
	await process_frame
	var g: Control = petite.ouvrir("grand", "Grand", Color.GREEN, _contenu(), Vector2(600, 400))
	await process_frame
	_verifier(petite.scene().encloses(Rect2(g.position, g.size)), "une place retenue sur grand écran rentre dans un petit : %s" % Rect2(g.position, g.size))
	var lue: Dictionary = PinConfig.lire_option(Couche.SECTION, "grand", {})
	_verifier(is_equal_approx(lue.get("l", 0.0), 1200.0), "et la préférence n'est pas écrasée")

	# Largeur de téléphone : la fenêtre est une carte plein écran.
	var tel := _nouvelle_couche(Vector2(420, 860))
	await process_frame
	var t: Control = tel.ouvrir("tel", "Tel", Color.GREEN, _contenu(), Vector2(600, 400))
	await process_frame
	_verifier(tel.petit_ecran() and Rect2(t.position, t.size) == tel.scene(), "en largeur de téléphone, plein écran")
	_verifier(not t.libre and not t._poignee.visible and not t._bouton_agrandir.visible, "sans poignée ni « agrandir »")

	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
