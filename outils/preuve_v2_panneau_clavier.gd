## Preuve de la fenêtre de réglage « Clavier » (v2/scripts/reglages/panneau_clavier_v2.gd).
##
## - La liste des mots : la MÊME clé que la V1 ([clavier] mots, PackedStringArray), mots par défaut
##   de la V1 tant que rien n'est enregistré.
## - Ajouter (bouton ou Entrée) : en majuscules, sans espaces autour, sans doublon.
## - Retirer : « Retirer » puis « Confirmer » dans la fenêtre ; « Annuler » ne retire rien.
## - Restauration : le mot désigné et la saisie reviennent après une reconstruction.
## - Au doigt, et les trois thèmes.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_v2_panneau_clavier.gd
extends SceneTree

const Style := preload("res://v2/scripts/style_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const CHEMIN := "res://v2/scripts/reglages/panneau_clavier_v2.gd"

var _echecs := 0


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _ouvrir() -> Control:
	var p: Control = load(CHEMIN).new()
	p.size = Vector2(800, 600)
	root.add_child(p)
	await process_frame
	return p


func _bouton(p: Control, nom: String) -> Button:
	return p.find_child(nom, true, false) as Button


func _saisie(p: Control) -> LineEdit:
	return p.find_child("saisie", true, false) as LineEdit


func _mots() -> PackedStringArray:
	var lus: Variant = PinConfig.lire_option("clavier", "mots", PackedStringArray())
	var m := PackedStringArray()
	for x in lus:
		m.append(String(x))
	return m


func _initialize() -> void:
	_lancer.call_deferred()


func _lancer() -> void:
	print("Preuve — fenêtre de réglage Clavier (V2)")
	var origine: Variant = PinConfig.lire_option("clavier", "mots", null)
	var theme_origine: String = Style.theme
	PinConfig.effacer_option("clavier", "mots")

	var p: Control = await _ouvrir()
	# --- Les mots par défaut de la V1 ---
	for m in ["ISABELLA", "PAPA", "MAMAN"]:
		_verifier(p.find_child("mot_" + m, true, false) != null, "sans réglage : « %s » (défaut de la V1) est montré" % m)

	# --- Ajouter ---
	_saisie(p).text = "  chat "
	_bouton(p, "ajouter").pressed.emit()
	_verifier(_mots() == PackedStringArray(["ISABELLA", "PAPA", "MAMAN", "CHAT"]),
		"Ajouter « chat » → [clavier] mots = %s" % [_mots()])
	_verifier(PinConfig.lire_option("clavier", "mots", null) is PackedStringArray, "la liste est enregistrée en PackedStringArray (comme la V1)")
	_verifier(p.find_child("mot_CHAT", true, false) != null, "« CHAT » paraît dans la liste")
	_verifier(_saisie(p).text == "", "le champ est vidé")
	_saisie(p).text = "papa"
	_bouton(p, "ajouter").pressed.emit()
	_verifier(_mots().count("PAPA") == 1, "un doublon (« papa ») n'est pas ajouté")
	var msg := p.find_child("message", true, false) as Label
	_verifier(msg != null and msg.text.contains("PAPA"), "le doublon est signalé : « %s »" % (msg.text if msg else "?"))
	_saisie(p).text = "lune"
	_saisie(p).text_submitted.emit("lune")
	_verifier(_mots().has("LUNE"), "Entrée dans le champ ajoute aussi (« LUNE »)")
	_saisie(p).text = "   "
	_bouton(p, "ajouter").pressed.emit()
	_verifier(_mots().size() == 5, "un mot vide n'est pas ajouté")

	# --- Retirer, avec confirmation dans la fenêtre ---
	_bouton(p, "retirer_PAPA").pressed.emit()
	_verifier(_mots().has("PAPA"), "« Retirer » seul ne retire rien")
	_verifier(_bouton(p, "confirmer_PAPA") != null and _bouton(p, "retirer_PAPA") == null, "« Confirmer » paraît sur la ligne de PAPA")
	_bouton(p, "annuler_PAPA").pressed.emit()
	_verifier(_mots().has("PAPA") and _bouton(p, "retirer_PAPA") != null, "« Annuler » : PAPA reste, « Retirer » revient")
	_bouton(p, "retirer_PAPA").pressed.emit()
	_bouton(p, "confirmer_PAPA").pressed.emit()
	_verifier(not _mots().has("PAPA") and _mots().size() == 4, "« Confirmer » retire PAPA : %s" % [_mots()])
	_verifier(p.find_child("mot_PAPA", true, false) == null, "PAPA a quitté la liste")

	# --- Au doigt ---
	var tous_au_doigt := true
	for b in p.find_children("*", "Button", true, false):
		if not (b as Button).is_in_group(&"au_doigt") or (b as Button).custom_minimum_size.y < 56:
			tous_au_doigt = false
	_verifier(tous_au_doigt, "tous les boutons sont au doigt (groupe au_doigt, 56 px et plus)")

	# --- Restauration (changement de thème) ---
	_bouton(p, "retirer_MAMAN").pressed.emit()
	_saisie(p).text = "SOLEIL"
	var etat: Dictionary = p.ce_que_je_montre()
	p.queue_free()
	await process_frame
	var p2: Control = await _ouvrir()
	p2.recevoir_cible(etat)
	_verifier(_bouton(p2, "confirmer_MAMAN") != null, "rouverte : MAMAN attend toujours sa confirmation")
	_verifier(_saisie(p2).text == "SOLEIL", "rouverte : la saisie en cours est rendue")
	_verifier(_mots() == PackedStringArray(["ISABELLA", "MAMAN", "CHAT", "LUNE"]), "rouverte : la liste enregistrée est relue")
	p2.queue_free()
	await process_frame

	# --- Liste vide ---
	PinConfig.ecrire_option("clavier", "mots", PackedStringArray())
	var p3: Control = await _ouvrir()
	_verifier(p3.find_child("liste", true, false).get_child_count() == 0, "liste enregistrée vide : rien n'est inventé")
	p3.queue_free()
	await process_frame

	# --- Les trois thèmes ---
	for th in Style.THEMES:
		Style.appliquer(th)
		var q: Control = await _ouvrir()
		var aj := _bouton(q, "ajouter")
		var s: StyleBoxFlat = aj.get_theme_stylebox("normal") as StyleBoxFlat if aj else null
		_verifier(s != null and s.bg_color == Style.ACCENT, "thème « %s » : la fenêtre se construit, « Ajouter » porte l'accent du thème" % th)
		q.queue_free()
		await process_frame
	Style.appliquer(theme_origine)

	# --- On remet tout comme avant ---
	if origine == null:
		PinConfig.effacer_option("clavier", "mots")
	else:
		PinConfig.ecrire_option("clavier", "mots", origine)
	print("TOUT VERT" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(0 if _echecs == 0 else 1)
