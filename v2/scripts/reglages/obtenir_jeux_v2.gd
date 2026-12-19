## CoccOs V2 — « Obtenir des jeux » : Réglages › Logithèque, en mode parent (DOCS/CDC_logitheque_paquets.md).
##
## Posé dans la fenêtre de la logithèque (panneau_applis_v2.gd) quand l'adulte le demande. CoccOs lit le
## catalogue public de coccos.org (sans compte, rien n'est envoyé) et montre une carte par jeu : sa tuile,
## son nom, son descriptif, son poids lisible (« 119 Mo ») et son état — à installer, installé, mise à
## jour disponible, incompatible avec cette version de CoccOs (ou abîmé, signalé au démarrage).
##   Installer / Mettre à jour : barre de progression et « Annuler » ; taille et SHA-256 vérifiées ;
##     en cas d'échec rien n'est installé, et le message dit pourquoi en mots simples.
##   Désinstaller : confirmé dans la carte ; l'icône quitte le bureau tout de suite.
## Hors ligne : la liste dit qu'il faut le réseau ; les jeux déjà installés restent montrés (désinstaller).
## Un téléchargement compte comme un geste de l'adulte : le mode parent ne se referme pas pendant.
extends VBoxContainer

const Style := preload("res://v2/scripts/style_v2.gd")
const Langues := preload("res://v2/scripts/langues_v2.gd")
const Paquets := preload("res://v2/scripts/logitheque_paquets.gd")
const Distante := preload("res://v2/scripts/logitheque_distante.gd")
const ModeParent := preload("res://v2/scripts/mode_parent.gd")
const Apps := preload("res://v2/scripts/bureau/apps_v2.gd")

## Le bureau doit se reconstruire (un jeu arrive ou part).
signal bureau_change

const TEXTES := {
	"titre": {"fr": "Obtenir des jeux", "en": "Get games", "es": "Obtener juegos"},
	"aide": {"fr": "Depuis la logithèque de coccos.org : gratuite, sans compte. Rien n'est envoyé. Chaque jeu dit son poids avant d'être installé.",
		"en": "From the coccos.org software library: free, no account. Nothing is sent. Each game shows its size before it is installed.",
		"es": "Desde la logiteca de coccos.org: gratuita, sin cuenta. No se envía nada. Cada juego indica su tamaño antes de instalarse."},
	"lecture": {"fr": "Lecture du catalogue…", "en": "Reading the catalogue…", "es": "Leyendo el catálogo…"},
	"hors_ligne": {"fr": "La logithèque ne répond pas : il faut le réseau pour obtenir des jeux. Les jeux déjà installés marchent sans.",
		"en": "The library does not answer: the network is needed to get games. Games already installed work without it.",
		"es": "La logiteca no responde: hace falta la red para obtener juegos. Los juegos ya instalados funcionan sin ella."},
	"vide": {"fr": "Pas encore de jeu dans la logithèque.", "en": "No game in the library yet.", "es": "Todavía no hay juegos en la logiteca."},
	"etat_a_installer": {"fr": "À installer", "en": "Not installed", "es": "Por instalar"},
	"etat_installe": {"fr": "Installé", "en": "Installed", "es": "Instalado"},
	"etat_mise_a_jour": {"fr": "Mise à jour disponible", "en": "Update available", "es": "Actualización disponible"},
	"etat_incompatible": {"fr": "Incompatible avec cette version de CoccOs", "en": "Not compatible with this version of CoccOs",
		"es": "No compatible con esta versión de CoccOs"},
	"etat_abime": {"fr": "Installé, mais abîmé : réinstallez-le", "en": "Installed, but damaged: reinstall it",
		"es": "Instalado, pero dañado: vuelva a instalarlo"},
	"installer": {"fr": "Installer", "en": "Install", "es": "Instalar"},
	"reinstaller": {"fr": "Réinstaller", "en": "Reinstall", "es": "Reinstalar"},
	"mettre_a_jour": {"fr": "Mettre à jour", "en": "Update", "es": "Actualizar"},
	"desinstaller": {"fr": "Désinstaller", "en": "Uninstall", "es": "Desinstalar"},
	"desinstaller_question": {"fr": "Désinstaller ce jeu ? Il quitte le bureau de l'enfant.",
		"en": "Uninstall this game? It leaves the child's desktop.", "es": "¿Desinstalar este juego? Sale del escritorio del niño."},
	"confirmer": {"fr": "Confirmer", "en": "Confirm", "es": "Confirmar"},
	"annuler": {"fr": "Annuler", "en": "Cancel", "es": "Cancelar"},
	"progression": {"fr": "Téléchargement : %s / %s", "en": "Downloading: %s / %s", "es": "Descargando: %s / %s"},
	"verification": {"fr": "Vérification du fichier…", "en": "Checking the file…", "es": "Comprobando el archivo…"},
	"installe_fait": {"fr": "Installé : le jeu est sur le bureau.", "en": "Installed: the game is on the desktop.",
		"es": "Instalado: el juego está en el escritorio."},
	"desinstalle_fait": {"fr": "Désinstallé : le jeu a quitté le bureau.", "en": "Uninstalled: the game has left the desktop.",
		"es": "Desinstalado: el juego ha salido del escritorio."},
	"raison_reseau": {"fr": "Le réseau a manqué : rien n'est installé. Réessayez plus tard.",
		"en": "The network failed: nothing was installed. Try again later.", "es": "Falló la red: no se instaló nada. Vuelva a intentarlo más tarde."},
	"raison_place": {"fr": "Pas assez de place sur l'appareil : rien n'est installé.",
		"en": "Not enough space on the device: nothing was installed.", "es": "No hay espacio suficiente en el dispositivo: no se instaló nada."},
	"raison_abime": {"fr": "Le fichier reçu est abîmé : rien n'est installé. Réessayez.",
		"en": "The file received is damaged: nothing was installed. Try again.", "es": "El archivo recibido está dañado: no se instaló nada. Vuelva a intentarlo."},
	"raison_incompatible": {"fr": "Ce jeu n'est pas fait pour cette version de CoccOs.",
		"en": "This game is not made for this version of CoccOs.", "es": "Este juego no está hecho para esta versión de CoccOs."},
	"raison_annule": {"fr": "Téléchargement annulé : rien n'est installé.", "en": "Download cancelled: nothing was installed.",
		"es": "Descarga cancelada: no se instaló nada."},
}

## Le message à redire après la reconstruction du bureau (un jeu vient d'arriver) : {id, cle}.
static var annonce := {}

var distante: Node
var _catalogue := {}
var _etat: Label
var _liste: VBoxContainer
var _en_cours := ""


func t(cle: String) -> String:
	var e: Dictionary = TEXTES.get(cle, {})
	return String(e.get(Langues.langue, e.get("fr", cle)))


func _ready() -> void:
	name = "obtenir_jeux"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)
	var titre := Style.libelle(t("titre"), 26)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(titre)
	var aide := Style.libelle(t("aide"), 18, Style.ENCRE_2, false)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(aide)
	_etat = Style.libelle("", 20, Style.ENCRE_2, false)
	_etat.name = "etat"
	_etat.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_etat)
	_liste = VBoxContainer.new()
	_liste.name = "jeux"
	_liste.add_theme_constant_override("separation", 12)
	add_child(_liste)
	distante = Distante.new()
	distante.name = "distante"
	add_child(distante)
	distante.progression.connect(_sur_progression)
	_catalogue = Distante.dernier_catalogue
	if _catalogue.is_empty():
		_etat.text = t("lecture")
		_lire.call_deferred()
	else:
		montrer()


## Relit le catalogue (les preuves l'appellent après avoir changé de serveur).
func _lire() -> void:
	_catalogue = await distante.lire_catalogue()
	if is_inside_tree():
		montrer()


## Les cartes : chaque jeu du catalogue, puis les jeux installés qu'il ne connaît pas (ou tous, hors ligne).
func montrer() -> void:
	for enfant in _liste.get_children():
		_liste.remove_child(enfant)
		enfant.queue_free()
	var installes := Paquets.installes()
	var jeux: Array = _catalogue.get("jeux", [])
	if _catalogue.is_empty():
		_dire(_etat, t("hors_ligne"), true)
	else:
		_dire(_etat, t("vide") if jeux.is_empty() and installes.is_empty() else "")
	var vus := {}
	for f: Dictionary in jeux:
		if not vus.has(f["id"]):
			vus[f["id"]] = true
			_liste.add_child(_carte(f, installes.get(f["id"], {}), true))
	for id in installes:
		if not vus.has(id):
			_liste.add_child(_carte(installes[id], installes[id], false))
	if not annonce.is_empty():
		var m := _liste.find_child("message_" + String(annonce.get("id", "")), true, false) as Label
		if m:
			_dire(m, t(String(annonce.get("cle", ""))))
		annonce = {}


## L'état d'une carte : celui du catalogue, ou, pour un jeu installé hors catalogue, ce que le
## démarrage a signalé.
func _etat_de(f: Dictionary, installe: Dictionary, du_catalogue: bool) -> String:
	if du_catalogue:
		return Paquets.etat(f)
	if Paquets.signales.has(f["id"]):
		return Paquets.signales[f["id"]]
	return "installe" if not installe.is_empty() else "a_installer"


func _carte(f: Dictionary, installe: Dictionary, du_catalogue: bool) -> Control:
	var id := String(f["id"])
	var etat := _etat_de(f, installe, du_catalogue)
	var carte := PanelContainer.new()
	carte.name = "jeu_" + id
	carte.set_meta("etat", etat)
	carte.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE_2, Style.TRAIT, 2, Style.RAYON_PETIT, 14))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	carte.add_child(ligne)
	ligne.add_child(_tuile(f, installe))

	var textes := VBoxContainer.new()
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.add_theme_constant_override("separation", 4)
	ligne.add_child(textes)
	var noms: Dictionary = f.get("nom", {})
	var nom := Style.libelle(String(noms.get(Langues.langue, noms.get("fr", id))), 24, Style.ENCRE)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textes.add_child(nom)
	var descs: Variant = f.get("description", {})
	if descs is Dictionary and String(descs.get("fr", "")) != "":
		var desc := Style.libelle(String(descs.get(Langues.langue, descs["fr"])), 18, Style.ENCRE_2, false)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		textes.add_child(desc)
	var ligne_etat := Style.libelle("%s · %s" % [Paquets.poids(int(f["taille"])), t("etat_" + etat)], 16,
		Style.ALERTE if etat in ["incompatible", "abime"] else Style.ENCRE_3, false)
	ligne_etat.name = "etat_" + id
	ligne_etat.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ligne_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textes.add_child(ligne_etat)

	# Le téléchargement : la barre, ce qui est reçu, « Annuler » (caché hors téléchargement).
	var suivi := HBoxContainer.new()
	suivi.name = "suivi_" + id
	suivi.add_theme_constant_override("separation", 12)
	suivi.visible = false
	textes.add_child(suivi)
	var barre := ProgressBar.new()
	barre.name = "progression_" + id
	barre.show_percentage = false
	barre.custom_minimum_size = Vector2(200, 24)
	barre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barre.add_theme_stylebox_override("background", Style.boite(Style.BOUTON, Style.TRAIT, 2, Style.RAYON_PETIT, 0))
	barre.add_theme_stylebox_override("fill", Style.boite(Style.ACCENT, Color.TRANSPARENT, 0, Style.RAYON_PETIT, 0))
	suivi.add_child(barre)
	var annuler := _bouton("annuler_" + id, t("annuler"), false, suivi)
	annuler.pressed.connect(func() -> void: distante.annuler())
	var recu := Style.libelle("", 16, Style.ENCRE_2, false)
	recu.name = "recu_" + id
	recu.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	textes.add_child(recu)
	recu.visible = false

	# La désinstallation : confirmée dans la carte.
	var question := HFlowContainer.new()
	question.name = "question_" + id
	question.add_theme_constant_override("h_separation", 12)
	question.add_theme_constant_override("v_separation", 8)
	question.visible = false
	textes.add_child(question)
	var q := Style.libelle(t("desinstaller_question"), 18, Style.ENCRE, false)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.custom_minimum_size.x = 260
	question.add_child(q)
	var oui := _bouton("confirmer_" + id, t("confirmer"), true, question)
	oui.pressed.connect(desinstaller.bind(id))
	var non := _bouton("garder_" + id, t("annuler"), false, question)
	non.pressed.connect(func() -> void: question.visible = false)

	var message := Style.libelle("", 18, Style.ENCRE_2, false)
	message.name = "message_" + id
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textes.add_child(message)

	# À droite, les actions selon l'état.
	var droite := VBoxContainer.new()
	droite.alignment = BoxContainer.ALIGNMENT_CENTER
	droite.add_theme_constant_override("separation", 8)
	ligne.add_child(droite)
	if du_catalogue and etat in ["a_installer", "mise_a_jour", "abime"]:
		var libelle: String = {"a_installer": "installer", "mise_a_jour": "mettre_a_jour", "abime": "reinstaller"}[etat]
		var b := _bouton("installer_" + id, t(libelle), true, droite)
		b.add_to_group(&"installer_jeu")
		b.disabled = _en_cours != ""
		b.pressed.connect(installer.bind(f))
	if not installe.is_empty():
		var d := _bouton("desinstaller_" + id, t("desinstaller"), false, droite)
		d.add_to_group(&"installer_jeu")
		d.pressed.connect(func() -> void:
			question.visible = true
			message.text = "")
	return carte


## La tuile : l'icône installée, sinon celle du catalogue (lue en fond), sinon une plaque à sa couleur.
func _tuile(f: Dictionary, installe: Dictionary) -> Control:
	var cadre := PanelContainer.new()
	cadre.name = "tuile"
	cadre.custom_minimum_size = Vector2(72, 72)
	cadre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var couleur := Color.html(String(f.get("couleur", ""))) if Color.html_is_valid(String(f.get("couleur", ""))) else Style.TRAIT
	cadre.add_theme_stylebox_override("panel", Style.boite(couleur, couleur.darkened(0.25), 2, 18, 0))
	var image := TextureRect.new()
	image.name = "image"
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(image)
	if not installe.is_empty():
		image.texture = Apps.texture("%s/%s" % [Paquets.dossier(String(f["id"])), Paquets.ICONE])
	if image.texture == null and not _catalogue.is_empty():
		_icone_du_catalogue.call_deferred(f, image)
	if image.texture != null:
		cadre.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	return cadre


static var _icones := {}  # id → texture lue du catalogue (gardée pour la session)


func _icone_du_catalogue(f: Dictionary, image: TextureRect) -> void:
	var id := String(f["id"])
	if not _icones.has(id):
		var octets: PackedByteArray = await distante.lire_icone(f)
		var img := Image.new()
		_icones[id] = ImageTexture.create_from_image(img) if not octets.is_empty() and img.load_png_from_buffer(octets) == OK else null
	if is_instance_valid(image) and _icones[id] != null:
		image.texture = _icones[id]
		(image.get_parent() as PanelContainer).add_theme_stylebox_override("panel", StyleBoxEmpty.new())


## Installe (ou met à jour, ou réinstalle) : la barre avance, « Annuler » arrête tout.
func installer(f: Dictionary) -> void:
	if _en_cours != "":
		return
	var id := String(f["id"])
	_en_cours = id
	for b in get_tree().get_nodes_in_group(&"installer_jeu"):
		if is_ancestor_of(b):
			(b as Button).disabled = true
	var carte := _liste.find_child("jeu_" + id, false, false)
	if carte:
		carte.find_child("suivi_" + id, true, false).visible = true
		carte.find_child("recu_" + id, true, false).visible = true
		_dire(carte.find_child("message_" + id, true, false), "")
	var raison: String = await distante.installer(f)
	if not is_inside_tree():
		return
	_en_cours = ""
	if raison == "":
		annonce = {"id": id, "cle": "installe_fait"}
		montrer()
		bureau_change.emit()
	else:
		montrer()
		var m := _liste.find_child("message_" + id, true, false) as Label
		if m:
			_dire(m, t("raison_" + raison), raison != "annule")


func desinstaller(id: String) -> void:
	Paquets.desinstaller(id)
	annonce = {"id": id, "cle": "desinstalle_fait"}
	montrer()
	bureau_change.emit()


func _sur_progression(recus: int, total: int) -> void:
	ModeParent.geste()  # l'adulte attend le téléchargement : le mode parent reste ouvert
	if _en_cours == "":
		return
	var carte := _liste.find_child("jeu_" + _en_cours, false, false)
	if carte == null:
		return
	var barre := carte.find_child("progression_" + _en_cours, true, false) as ProgressBar
	barre.max_value = maxi(total, 1)
	barre.value = recus
	(carte.find_child("recu_" + _en_cours, true, false) as Label).text = \
		t("verification") if recus >= total else t("progression") % [Paquets.poids(recus), Paquets.poids(total)]


func _bouton(nom: String, texte: String, plein: bool, parent: Control) -> Button:
	var b := Style.bouton(texte, 20, plein)
	b.name = nom
	b.custom_minimum_size = Vector2(150, 56)
	b.add_to_group(&"au_doigt")
	parent.add_child(b)
	return b


func _dire(m: Label, texte: String, souci := false) -> void:
	m.text = texte
	m.add_theme_color_override("font_color", Style.ALERTE if souci else Style.ENCRE_2)


## Pendant un téléchargement, la fenêtre ne doit pas être redessinée (le panneau le demande).
func en_cours() -> bool:
	return _en_cours != ""
