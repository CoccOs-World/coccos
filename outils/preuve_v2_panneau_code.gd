## Preuve de la fenêtre de réglage « Code adulte » (v2/scripts/reglages/panneau_code_v2.gd).
##
## - Les vérifications de la V1 (change_pin.gd) : « Valider » exige 4 chiffres ; nouveau code puis
##   confirmation ; deux codes différents → rien n'est enregistré, tout recommence ; deux codes
##   identiques → PinConfig.ecrire_pin() (le PIN partagé avec la V1, relu par PinConfig.lire_pin()).
## - Le pavé au doigt (⌫ efface, un 5e chiffre est ignoré) et « Recommencer ».
## - Le clavier physique : rangée du haut (AZERTY, sans Maj), pavé numérique, retour arrière, Entrée ;
##   rien n'est pris quand la fenêtre n'est pas la fenêtre active du bureau.
## - Au doigt ; les trois thèmes.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_code.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_code_v2.gd"

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _ouvrir(parent: Node = null) -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(560, 600)
	(parent if parent else root).add_child(p)
	await process_frame
	return p


func _taper(p: Control, touches: String) -> void:
	for x in touches:
		var nom: String = {"<": "effacer", "=": "valider"}.get(x, x)
		(p.find_child("touche_" + nom, true, false) as Button).pressed.emit()


func _points(p: Control) -> String:
	return (p.find_child("points", true, false) as Label).text


func _message(p: Control) -> Label:
	return p.find_child("message", true, false) as Label


## Une vraie touche du clavier, envoyée à la fenêtre du jeu (tout le chemin des entrées).
func _touche(keycode: Key, physique: Key, unicode := 0) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = keycode
	e.physical_keycode = physique
	e.unicode = unicode
	root.push_input(e)
	var r := e.duplicate() as InputEventKey
	r.pressed = false
	root.push_input(r)
	await process_frame


func _initialize() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	print("Preuve — fenêtre de réglage Code adulte (V2)")
	var origine := PinConfig.lire_pin()
	var theme_origine: String = Style.theme

	var p: Control = await _ouvrir()
	var titre := p.find_child("titre", true, false) as Label
	_verifier(titre.text.contains("nouveau code") and p.phase == 1, "phase 1 : « %s »" % titre.text)
	_verifier(_points(p) == "○ ○ ○ ○", "rien de tapé : « ○ ○ ○ ○ »")

	# --- 4 chiffres exigés ---
	_taper(p, "=")
	_verifier(_message(p).text.contains("4 chiffres") and p.phase == 1, "Valider sans rien : « %s »" % _message(p).text)
	_verifier(_message(p).get_theme_color("font_color") == Style.ALERTE, "le souci est écrit en ALERTE")
	_taper(p, "123=")
	_verifier(_message(p).text.contains("4 chiffres") and p.phase == 1, "Valider avec 3 chiffres : refusé")
	_verifier(_points(p) == "● ● ● ○", "les 3 chiffres restent : « %s »" % _points(p))
	_taper(p, "<")
	_verifier(_points(p) == "● ● ○ ○" and _message(p).text == "", "⌫ efface le dernier chiffre (et le message)")
	_taper(p, "3456")
	_verifier(_points(p) == "● ● ● ●", "un 5e chiffre est ignoré")

	# --- Nouveau code, puis confirmation différente : rien n'est enregistré ---
	_taper(p, "=")
	_verifier(p.phase == 2 and titre.text.contains("Confirmez"), "1234 validé → phase 2 : « %s »" % titre.text)
	_verifier(PinConfig.lire_pin() == origine, "rien n'est encore enregistré")
	_taper(p, "9999=")
	_verifier(p.phase == 1 and _message(p).text.contains("ne correspondent pas"), "confirmation différente : « %s »" % _message(p).text)
	_verifier(PinConfig.lire_pin() == origine, "le code n'a pas changé")

	# --- « Recommencer » en phase 2 ---
	_taper(p, "1111=")
	_verifier(p.phase == 2, "1111 → phase 2")
	(p.find_child("recommencer", true, false) as Button).pressed.emit()
	_verifier(p.phase == 1 and _points(p) == "○ ○ ○ ○", "« Recommencer » revient au nouveau code")
	_verifier(PinConfig.lire_pin() == origine, "le code n'a pas changé")

	# --- Deux codes identiques : enregistré ---
	_taper(p, "5678=5678=")
	_verifier(PinConfig.lire_pin() == "5678", "5678 confirmé → PinConfig.lire_pin() = 5678 (le PIN de la V1)")
	_verifier(_message(p).text == "Code modifié !" and _message(p).get_theme_color("font_color") == Style.OK,
		"« Code modifié ! » en OK")
	_verifier(p.phase == 1 and _points(p) == "○ ○ ○ ○", "la fenêtre est prête pour un autre changement")

	# --- Le clavier physique ---
	await _touche(KEY_AMPERSAND, KEY_1, 38)  # AZERTY : la touche « & 1 » sans Maj
	await _touche(KEY_KP_2, KEY_KP_2)
	await _touche(KEY_3, KEY_3, 51)
	await _touche(KEY_X, KEY_X, 120)  # une lettre : ignorée
	_verifier(_points(p) == "● ● ● ○", "clavier : rangée du haut (AZERTY), pavé, chiffre ; une lettre ignorée")
	await _touche(KEY_BACKSPACE, KEY_BACKSPACE)
	_verifier(_points(p) == "● ● ○ ○", "clavier : retour arrière efface")
	await _touche(KEY_3, KEY_3, 51)
	await _touche(KEY_4, KEY_4, 52)
	await _touche(KEY_ENTER, KEY_ENTER)
	_verifier(p.phase == 2, "clavier : Entrée valide (phase 2)")
	for k in [KEY_1, KEY_2, KEY_3, KEY_4]:
		await _touche(k, k, 48 + k - KEY_0)
	await _touche(KEY_KP_ENTER, KEY_KP_ENTER)
	_verifier(PinConfig.lire_pin() == "1234", "clavier : 1234 confirmé → enregistré")

	# --- Au doigt ---
	var tous_au_doigt := true
	var n := 0
	for b in p.find_children("*", "Button", true, false):
		n += 1
		if not (b as Button).is_in_group(&"au_doigt") or (b as Button).custom_minimum_size.y < 56:
			tous_au_doigt = false
	_verifier(tous_au_doigt and n == 14, "pavé de 12 touches + « Recommencer » + « Passer en mode parent » (09/12), tous au doigt (%d)" % n)
	p.queue_free()
	await process_frame

	# --- Une fenêtre qui n'est pas devant ne prend pas les chiffres ---
	var porte := GDScript.new()
	porte.source_code = "extends Control\nvar active := false\n"
	porte.reload()
	var fenetre: Control = porte.new()
	fenetre.size = Vector2(560, 600)
	root.add_child(fenetre)
	var p2: Control = await _ouvrir(fenetre)
	await _touche(KEY_7, KEY_7, 55)
	_verifier(_points(p2) == "○ ○ ○ ○", "fenêtre derrière : un chiffre tapé n'y entre pas")
	fenetre.set("active", true)
	await _touche(KEY_7, KEY_7, 55)
	_verifier(_points(p2) == "● ○ ○ ○", "fenêtre devant : le chiffre entre")
	fenetre.queue_free()
	await process_frame

	# --- Les trois thèmes ---
	for th in Style.THEMES:
		Style.appliquer(th)
		var q: Control = await _ouvrir()
		var v := q.find_child("touche_valider", true, false) as Button
		var s: StyleBoxFlat = v.get_theme_stylebox("normal") as StyleBoxFlat if v else null
		_verifier(s != null and s.bg_color == Style.ACCENT, "thème « %s » : la fenêtre se construit, ✓ porte l'accent du thème" % th)
		q.queue_free()
		await process_frame
	Style.appliquer(theme_origine)

	# --- On remet tout comme avant ---
	PinConfig.ecrire_pin(origine)
	_verifier(PinConfig.lire_pin() == origine, "le code d'origine est remis")
	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
