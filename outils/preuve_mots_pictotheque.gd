## Preuve du JEU DES MOTS nourri par la pictOthèque seule (décision Freddy, 09/12/2026).
##
## - En fr, en, es (PinConfig [v2] langue), chaque mot du jeu est le mot d'une vignette de la
##   pictOthèque dans CETTE langue (Langues.mot(id, code) en majuscules) : « AIDE » / « HELP » / « AYUDA ».
## - La liste de l'adulte ([clavier] mots) n'entre pas : un mot bidon posé dans la config reste dehors.
##   (L'ancien classeur, retiré le 09/12/2026, n'existe plus.)
## - Un mot espagnol avec Ñ ou accent (« BAÑO », « JABÓN ») entre, tactile compris : la lettre
##   sans accent remplace l'accentuée (Freddy 09/12) ; BAÑO montre le bain, pas les toilettes.
## - Le mot fini montre la texture de SA vignette (par son id, plus par son texte).
## - Frappe complète de « BAÑO » en es par de vrais événements clavier, avec ñ puis avec n ;
##   une lettre fausse ne fait pas avancer.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://outils/preuve_mots_pictotheque.gd
extends SceneTree

const Bibliotheque := preload("res://scripts/commun/bibliotheque.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const PinConfig := preload("res://scripts/pin_config.gd")
const JeuMots := preload("res://scripts/clavier/jeu_mots.gd")
const SCENE := "res://scenes/mots.tscn"
const MOT_BIDON := "ZORGLUBETTE"

var _echecs := 0
var _jeu: Control


func _verifier(condition: bool, quoi: String) -> void:
	print(("  ok   " if condition else "  ÉCHEC ") + quoi)
	if not condition:
		_echecs += 1


func _initialize() -> void:
	_derouler.call_deferred()


func _attendre(n := 3) -> void:
	for i in n:
		await process_frame


func _monter(langue: String, tactile: bool) -> void:
	PinConfig.ecrire_option("v2", "langue", langue)
	PinConfig.ecrire_option("interface", "mode_tactile", tactile)
	Langues.langue = "fr"  # le jeu doit relire la langue lui-même (lancé seul)
	_jeu = load(SCENE).instantiate()
	root.add_child(_jeu)
	current_scene = _jeu
	await _attendre(6)


func _demonter() -> void:
	if is_instance_valid(_jeu):
		_jeu.queue_free()
	await _attendre(4)


## Une touche physique : unicode tel qu'un clavier le donne (minuscule), keycode si connu.
func _touche(caractere: String) -> void:
	for appui in [true, false]:
		var t := InputEventKey.new()
		t.pressed = appui
		t.keycode = OS.find_keycode_from_string(caractere.to_upper())
		t.physical_keycode = t.keycode
		t.unicode = caractere.unicode_at(0)
		Input.parse_input_event(t)
		Input.flush_buffered_events()
		await _attendre(2)


## Les mots attendus : ceux de la pictOthèque dans cette langue, tapables.
func _attendus(langue: String, tactile: bool) -> Array:
	var mots: Array = []
	for v: Dictionary in Bibliotheque.vignettes():
		var mot: String = Langues.mot(v["id"], langue).strip_edges().to_upper()
		if JeuMots._mot_tapable(mot, langue, tactile) and not mots.has(mot):
			mots.append(mot)
	return mots


func _langue(langue: String, temoin: String) -> void:
	print("--- %s (hors tactile) ---" % langue)
	await _monter(langue, false)
	var mots: Array = _jeu.get("_mots")
	var ids: Dictionary = _jeu.get("_id_du_mot")
	_verifier(String(_jeu.get("_langue")) == langue and Langues.langue == langue,
		"le jeu relit la langue du bureau V2 : %s" % langue)
	_verifier(mots.size() > 10, "%d mots chargés depuis la pictOthèque" % mots.size())
	var tous_de_la_pictotheque := true
	for mot: String in mots:
		var id: String = String(ids.get(mot, ""))
		if id == "" or Bibliotheque.vignette(id).is_empty() or Langues.mot(id, langue).strip_edges().to_upper() != mot:
			tous_de_la_pictotheque = false
			print("    hors pictOthèque : %s" % mot)
	_verifier(tous_de_la_pictotheque, "chaque mot = Langues.mot(id, %s) d'une vignette réelle" % langue)
	_verifier(mots == _attendus(langue, false), "la liste est exactement celle de la pictOthèque en %s" % langue)
	_verifier(mots.has(temoin) and String(ids[temoin]) == "aide", "« %s » est là (vignette aide)" % temoin)
	_verifier(not mots.has(MOT_BIDON), "le mot bidon de [clavier] mots n'entre pas")
	_verifier(not mots.has("ISABELLA"), "pas de repli MOTS_DEFAUT quand la pictOthèque fournit")
	var cible: String = _jeu.get("_mot_cible")
	_verifier(mots.has(cible) and String(_jeu.get("_id_cible")) == String(ids[cible]),
		"le mot tiré « %s » garde l'id de sa vignette" % cible)
	await _demonter()


func _espagnol_tactile_et_frappe() -> void:
	print("--- es : lettres espagnoles, la lettre sans accent remplace l'accentuée (09/12) ---")
	_verifier(JeuMots._mot_tapable("BAÑO", "es", false) and JeuMots._mot_tapable("JABÓN", "es", false),
		"BAÑO et JABÓN tapables en es hors tactile")
	_verifier(JeuMots._mot_tapable("BAÑO", "es", true) and JeuMots._mot_tapable("JABÓN", "es", true),
		"BAÑO et JABÓN gardés en tactile (le N et le O du clavier dessiné suffisent)")
	_verifier(not JeuMots._mot_tapable("BAÑO", "fr", false), "Ñ refusé en fr")
	_verifier(JeuMots._mot_tapable("CLÉMENTINE", "fr", false) and JeuMots._mot_tapable("CLÉMENTINE", "fr", true),
		"accents français admis, tactile compris")
	_verifier(not JeuMots._mot_tapable("PAPEL HIGIÉNICO", "es", false) and not JeuMots._mot_tapable("A", "es", false)
		and not JeuMots._mot_tapable("ABCDEFGHIJKLM", "es", false), "un seul mot, 2 à 12 lettres")
	_verifier(JeuMots.lettre_convient("N", "Ñ") and JeuMots.lettre_convient("Ñ", "Ñ") and JeuMots.lettre_convient("E", "É")
		and JeuMots.lettre_convient("C", "Ç") and not JeuMots.lettre_convient("A", "É") and not JeuMots.lettre_convient("É", "E"),
		"N vaut Ñ, E vaut É, C vaut Ç ; A ne vaut pas É, et É ne vaut pas E")

	await _monter("es", true)
	var mots_t: Array = _jeu.get("_mots")
	_verifier(mots_t.has("BAÑO") and mots_t.has("JABÓN") and mots_t.has("AYUDA"),
		"es tactile : %d mots, BAÑO, JABÓN et AYUDA dedans" % mots_t.size())
	await _attendre(40)
	var clavier: Control = _jeu.get("_clavier")
	var tuiles_t: Array = _jeu.get("_tuiles")
	var bas_tuiles: float = (tuiles_t[0][0] as Control).get_global_rect().end.y
	var carte_t: Control = _jeu.get("_picto_mot")
	_verifier(clavier != null and bas_tuiles <= clavier.get_global_rect().position.y
		and (carte_t == null or carte_t.get_global_rect().end.y <= (tuiles_t[0][0] as Control).get_global_rect().position.y),
		"tactile : vignette puis lettres, au-dessus du clavier dessiné")
	await _demonter()

	for frappe: String in ["baño", "bano"]:
		print("--- es : frappe complète de BAÑO au clavier physique : « %s » ---" % frappe)
		await _monter("es", false)
		var mots: Array = _jeu.get("_mots")
		_verifier(mots.has("BAÑO") and mots.has("JABÓN"), "es hors tactile : BAÑO et JABÓN dans le jeu")
		var id_bano: String = String((_jeu.get("_id_du_mot") as Dictionary).get("BAÑO", ""))
		_verifier(id_bano == "bain", "BAÑO montre le bain, pas les toilettes (vignette « %s »)" % id_bano)
		_jeu.set("_mots", ["BAÑO"])
		_jeu.set("_mot_cible", "")
		_jeu.call("_nouveau_mot")
		await _attendre(2)
		_verifier(String(_jeu.get("_mot_cible")) == "BAÑO" and String(_jeu.get("_id_cible")) == id_bano, "mot cible BAÑO, id gardé")
		_verifier(_jeu.get("_picto_mot") != null, "la vignette est là DÈS LE DÉBUT du mot, avant toute lettre")
		await _touche("x")
		_verifier(int(_jeu.get("_position")) == 0, "lettre fausse : rien n'avance")
		await _touche("b")
		await _touche("a")
		_verifier(int(_jeu.get("_position")) == 2, "b, a (minuscules) → 2 tuiles faites")
		await _touche(frappe[2])
		_verifier(int(_jeu.get("_position")) == 3, "« %s » minuscule au clavier → Ñ accepté" % frappe[2])
		await _touche("o")
		_verifier(int(_jeu.get("_position")) == 4 and bool(_jeu.get("_en_transition")), "o → BAÑO fini, la fête commence")
		var carte: Control = _jeu.get("_picto_mot")
		var attendue: Texture2D = Bibliotheque.texture(id_bano)
		var image: TextureRect = carte.get("_image") if carte != null else null
		_verifier(carte != null and carte.get_script() == load("res://v2/scripts/carte_v2.gd"),
			"la VIGNETTE de Pictos (carte_v2) est là")
		_verifier(image != null and attendue != null and image.texture == attendue,
			"sa image est celle de la vignette « %s »" % id_bano)
		await _attendre(40)
		var vue := Rect2(Vector2.ZERO, _jeu.get_viewport_rect().size)
		var r_carte: Rect2 = carte.get_global_rect()
		var tuiles: Array = _jeu.get("_tuiles")
		var r_tuile: Rect2 = (tuiles[0][0] as Control).get_global_rect()
		_verifier(vue.encloses(r_carte), "la vignette tient entière à l'écran : %s" % r_carte)
		_verifier(r_carte.size.y >= vue.size.y * 0.45, "elle est GRANDE : %d px de haut sur %d" % [r_carte.size.y, vue.size.y])
		var effets: Node = _jeu.get("_calque_effets")
		_verifier(effets.get_index() > (_jeu.get("_ligne_tuiles") as Node).get_parent().get_index(),
			"la fête (fleurs, étoiles) se dessine DEVANT la vignette et les lettres")
		_verifier(r_carte.end.y <= r_tuile.position.y, "elle est au-dessus des lettres (bas %d ≤ haut des tuiles %d)" % [r_carte.end.y, r_tuile.position.y])
		await _demonter()


## (Freddy, 09/12) Le drapeau du jeu : chaque appui passe à la langue suivante, le réglage suit,
## et le mot tiré est dans la nouvelle langue.
func _drapeau() -> void:
	await _monter("fr", false)
	var b: Button = _jeu.get_node_or_null("langue")
	_verifier(b != null and b.icon != null, "le jeu montre un drapeau rond (la langue)")
	if b == null:
		await _demonter()
		return
	var r_b := b.get_global_rect()
	_verifier(Rect2(Vector2.ZERO, _jeu.get_viewport_rect().size).encloses(r_b), "le drapeau tient à l'écran : %s" % r_b)
	for attendue in ["en", "es", "fr"]:
		b.pressed.emit()
		await _attendre(3)
		_verifier(String(_jeu.get("_langue")) == attendue and PinConfig.lire_option("v2", "langue", "") == attendue,
			"un appui → %s (le jeu et le réglage du bureau)" % attendue)
		var mots: Array = _jeu.get("_mots")
		_verifier(mots.has(String(_jeu.get("_mot_cible"))), "le mot tiré est un mot de cette langue : %s" % _jeu.get("_mot_cible"))
	_verifier((_jeu.get("_mots") as Array).has("AIDE"), "revenu au français : AIDE est dans la liste")
	await _demonter()


func _derouler() -> void:
	print("=== PREUVE MOTS ↔ PICTOTHÈQUE ===")
	print("  user:// = %s" % OS.get_user_data_dir())
	PinConfig.ecrire_option("clavier", "mots", PackedStringArray([MOT_BIDON, "ISABELLA"]))
	await _langue("fr", "AIDE")
	await _langue("en", "HELP")
	await _langue("es", "AYUDA")
	await _espagnol_tactile_et_frappe()
	await _drapeau()
	print("=== %s (%d échec(s)) ===" % ["TOUT VERT" if _echecs == 0 else "ROUGE", _echecs])
	quit(1 if _echecs > 0 else 0)
