## CoccOs V2 — la fenêtre de réglage « Télé » (panneau de configuration, 07/12), portée de l'écran
## V1 scripts/reglages_tele.gd. L'adulte remplit ici le mur de « Ma télé » — la liste fermée :
##   - les vidéos du mur : vignette, nom (le titre ET l'ordre alphabétique, modifiable sur place),
##     supprimer en deux temps (un bouton « Confirmer » apparaît) ;
##   - ajouter : ffmpeg convertit en .ogv 720p et tire la vignette (Linux : ffmpeg du système,
##     installable graphiquement ; Windows : ffmpeg.exe de l'installeur ; Android : dépôt de .ogv
##     déjà convertis, avec la marche à suivre). Un .ogv est copié tel quel.
## Tout passe par la vidéothèque de la V1 (scripts/tele/videotheque.gd), sans la modifier : la V1 et
## la V2 montrent le même mur. La conversion ne bloque jamais la fenêtre : ffmpeg tourne à part et une
## minuterie le surveille (comme la V1) ; un changement de thème reprend la surveillance.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const Videotheque := preload("res://scripts/tele/videotheque.gd")

const TEXTES := {
	"tele_titre": {"fr": "Les vidéos de la télé", "en": "The TV videos", "es": "Los vídeos de la tele"},
	"tele_aide": {"fr": "Seules les vidéos ajoutées ici passent sur « Ma télé ». Le nom fait le titre et l'ordre : 01, 02… pour les ranger.",
		"en": "Only the videos added here play on “My TV”. The name is the title and sets the order: 01, 02… to sort them.",
		"es": "Solo los vídeos añadidos aquí salen en «Mi tele». El nombre es el título y marca el orden: 01, 02… para ordenarlos."},
	"tele_vide": {"fr": "Aucune vidéo pour l'instant.", "en": "No videos yet.", "es": "Todavía no hay vídeos."},
	"tele_renommer_aide": {"fr": "Toucher un nom pour le changer, puis Entrée.",
		"en": "Tap a name to change it, then press Enter.",
		"es": "Toca un nombre para cambiarlo y pulsa Intro."},
	"tele_nom_pris": {"fr": "Ce nom est déjà pris : l'ancien nom est gardé.",
		"en": "That name is already taken: the old name is kept.",
		"es": "Ese nombre ya existe: se mantiene el anterior."},
	"supprimer": {"fr": "Supprimer", "en": "Delete", "es": "Eliminar"},
	"confirmer": {"fr": "Confirmer", "en": "Confirm", "es": "Confirmar"},
	"annuler": {"fr": "Annuler", "en": "Cancel", "es": "Cancelar"},
	"tele_supprimer_question": {"fr": "Retirer « %s » de la télé ?", "en": "Remove “%s” from the TV?",
		"es": "¿Quitar «%s» de la tele?"},
	"tele_ajouter": {"fr": "Ajouter une vidéo", "en": "Add a video", "es": "Añadir un vídeo"},
	"tele_ajouter_aide": {"fr": "Elle est convertie toute seule pour la télé ; cela peut prendre quelques minutes.",
		"en": "It is converted for the TV automatically; this can take a few minutes.",
		"es": "Se convierte sola para la tele; puede tardar unos minutos."},
	"tele_btn_importer": {"fr": "Importer une vidéo", "en": "Import a video", "es": "Importar un vídeo"},
	"tele_note_android": {"fr": "Sur Android, les vidéos se convertissent d'abord sur l'ordinateur (Réglages → Télé), puis se transfèrent. En dépannage : un convertisseur en ligne vers le format OGV.",
		"en": "On Android, videos are first converted on a computer (Settings → TV), then copied over. As a fallback: an online converter to the OGV format.",
		"es": "En Android, los vídeos se convierten primero en el ordenador (Ajustes → Tele) y luego se copian. Como recurso: un conversor en línea al formato OGV."},
	"tele_btn_deposer_ogv": {"fr": "Ajouter une vidéo convertie (.ogv)", "en": "Add a converted video (.ogv)",
		"es": "Añadir un vídeo convertido (.ogv)"},
	"tele_ffmpeg_absent": {"fr": "Le convertisseur vidéo (ffmpeg) n'est pas installé : seules les vidéos déjà converties (.ogv) peuvent être ajoutées.",
		"en": "The video converter (ffmpeg) is not installed: only already converted videos (.ogv) can be added.",
		"es": "El conversor de vídeo (ffmpeg) no está instalado: solo se pueden añadir vídeos ya convertidos (.ogv)."},
	"tele_ffmpeg_windows": {"fr": "Le convertisseur (ffmpeg.exe) manque à côté de CoccOs : réinstaller CoccOs le remet en place.",
		"en": "The converter (ffmpeg.exe) is missing next to CoccOs: reinstalling CoccOs puts it back.",
		"es": "Falta el conversor (ffmpeg.exe) junto a CoccOs: reinstalar CoccOs lo repone."},
	"tele_btn_installer_ffmpeg": {"fr": "Installer le convertisseur", "en": "Install the converter",
		"es": "Instalar el conversor"},
	"tele_installation": {"fr": "Installation en cours…", "en": "Installing…", "es": "Instalando…"},
	"tele_conversion": {"fr": "Conversion en cours : %s…", "en": "Converting: %s…", "es": "Convirtiendo: %s…"},
	"tele_ajoutee": {"fr": "« %s » est sur la télé.", "en": "“%s” is on the TV.", "es": "«%s» ya está en la tele."},
	"tele_import_echec": {"fr": "Import non abouti : vérifier le fichier.", "en": "Import failed: check the file.",
		"es": "No se pudo importar: revisa el archivo."},
	"tele_filtre_videos": {"fr": "Vidéos", "en": "Videos", "es": "Vídeos"},
	"tele_filtre_ogv": {"fr": "Vidéos converties", "en": "Converted videos", "es": "Vídeos convertidos"},
}

## La vidéo dont la suppression attend sa confirmation ("" : aucune).
var _a_retirer := ""
## Le suivi d'un programme lancé à part : "" | "conversion" | "vignette" | "installation".
var _etape := ""
var _pid := -1
var _nom_import := ""
## La ligne d'état : [clé, nom glissé dans le texte, souci ?].
var _msg: Array = ["", "", false]
var _statut: Label
var _minuterie: Timer
var _dialogue_fichier: FileDialog


func _ready() -> void:
	# La minuterie surveille ffmpeg sans jamais bloquer la fenêtre ; elle disparaît avec elle.
	_minuterie = Timer.new()
	_minuterie.name = "minuterie"
	_minuterie.wait_time = 1.0
	_minuterie.timeout.connect(_suivre)
	add_child(_minuterie)
	super._ready()


func construire() -> void:
	section(t("tele_titre"), t("tele_aide"))
	var videos := Videotheque.lister()
	if videos.is_empty():
		aide(t("tele_vide")).name = "liste_vide"
	else:
		aide(t("tele_renommer_aide"))
		for i in videos.size():
			_ligne_video(i, videos[i])

	separateur()
	section(t("tele_ajouter"))
	var occupe := _etape != ""
	if OS.has_feature("android"):
		aide(t("tele_note_android")).name = "note_android"
		bouton("importer", t("tele_btn_deposer_ogv"), _ouvrir_dialogue, true).disabled = occupe
	elif Videotheque.chemin_ffmpeg() != "":
		aide(t("tele_ajouter_aide"))
		bouton("importer", t("tele_btn_importer"), _ouvrir_dialogue, true).disabled = occupe
	else:
		# Le convertisseur manque : installation graphique (Linux) ou marche à suivre (Windows).
		# Un .ogv déjà converti s'ajoute quand même (copie directe, sans ffmpeg).
		var absent := aide(t("tele_ffmpeg_windows" if OS.has_feature("windows") else "tele_ffmpeg_absent"))
		absent.name = "ffmpeg_absent"
		absent.add_theme_color_override("font_color", Style.ALERTE)
		if not OS.has_feature("windows"):
			bouton("installer_ffmpeg", t("tele_btn_installer_ffmpeg"), _installer_ffmpeg, true).disabled = occupe
		bouton("importer", t("tele_btn_deposer_ogv"), _ouvrir_dialogue).disabled = occupe
	_statut = message("statut")
	_montrer_statut()


# --- Une ligne par vidéo : vignette, nom, supprimer ------------------------------------------------

func _ligne_video(i: int, video: Dictionary) -> void:
	var nom: String = video["nom"]
	var ligne := rangee()
	ligne.name = "video_%d" % i
	ligne.add_theme_constant_override("separation", 14)
	ligne.add_child(_apercu(video["vignette"]))
	# Le nom, modifiable sur place : Entrée ou perte du focus = renommage (comme la V1).
	var c := champ("nom_%d" % i, "", ligne)
	c.text = nom
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var renommer := func() -> void:
		if Videotheque.nom_propre(c.text) == nom:
			c.text = nom
			return
		if Videotheque.renommer(nom, c.text):
			_poser_message("", "")
			dessiner.call_deferred()
		else:
			c.text = nom  # vide ou déjà pris : on revient, et on le dit
			_poser_message("tele_nom_pris", "", true)
	c.text_submitted.connect(func(_x: String) -> void: renommer.call())
	c.focus_exited.connect(renommer)
	var b := bouton("supprimer_%d" % i, t("supprimer"), func() -> void:
		_a_retirer = "" if _a_retirer == nom else nom
		dessiner.call_deferred(), false, ligne)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _a_retirer != nom:
		return
	# Deux temps : la question, et le bouton « Confirmer » qui apparaît.
	var r := rangee()
	r.name = "confirmation_%d" % i
	var q := Style.libelle(t("tele_supprimer_question").replace("%s", nom), 20, Style.ALERTE, false)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(q)
	bouton("confirmer_%d" % i, t("confirmer"), func() -> void:
		Videotheque.retirer(nom)
		_a_retirer = ""
		_poser_message("", "")
		dessiner.call_deferred(), true, r)
	bouton("annuler_%d" % i, t("annuler"), func() -> void:
		_a_retirer = ""
		dessiner.call_deferred(), false, r)


## La vignette du mur, ou une case neutre tant qu'elle manque (un .ogv déposé à la main).
func _apercu(vignette: Variant) -> Control:
	var taille := Vector2(112, 63)
	if vignette is Texture2D:
		var image := TextureRect.new()
		image.texture = vignette
		image.custom_minimum_size = taille
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return image
	var case_ := PanelContainer.new()
	case_.custom_minimum_size = taille
	case_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	case_.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE_2, Style.TRAIT, 2, Style.RAYON_PETIT, 0))
	case_.add_child(Style.libelle("▶", 26, Style.ENCRE_3, false))
	return case_


# --- Ajouter : le sélecteur de fichiers natif de la V1, puis ffmpeg surveillé ----------------------

func _ouvrir_dialogue() -> void:
	if _etape != "":
		return
	_dialogue().popup_centered(Vector2i(900, 600))


func _dialogue() -> FileDialog:
	if _dialogue_fichier == null:
		_dialogue_fichier = FileDialog.new()
		_dialogue_fichier.name = "dialogue_fichier"
		_dialogue_fichier.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialogue_fichier.access = FileDialog.ACCESS_FILESYSTEM
		_dialogue_fichier.use_native_dialog = true
		_dialogue_fichier.file_selected.connect(_video_choisie)
		add_child(_dialogue_fichier)
	if OS.has_feature("android") or Videotheque.chemin_ffmpeg() == "":
		_dialogue_fichier.filters = PackedStringArray(["*.ogv ; " + t("tele_filtre_ogv")])
	else:
		_dialogue_fichier.filters = PackedStringArray(["*.mp4, *.mkv, *.webm, *.avi, *.mov, *.ogv ; " + t("tele_filtre_videos")])
	return _dialogue_fichier


func _video_choisie(chemin: String) -> void:
	var nom: String = Videotheque.nom_propre(chemin.get_file().get_basename())
	if nom == "" or _etape != "":
		return
	var pid: int = Videotheque.importer(chemin, nom)
	if pid == -1:
		# Copie directe (.ogv) ou échec : le fichier dit lequel.
		if Videotheque.fichier_pret(nom):
			_poser_message("tele_ajoutee", nom)
		else:
			_poser_message("tele_import_echec", "", true)
		dessiner.call_deferred()
		return
	_surveiller("conversion", pid, nom)


## Installation graphique de ffmpeg (Linux) — le patron des applications externes de la V1.
func _installer_ffmpeg() -> void:
	if _etape != "":
		return
	var sortie := []
	if OS.execute("which", ["pkexec"], sortie) != 0:
		OS.shell_open("apt://ffmpeg")
		return
	var pid := OS.create_process("pkexec", ["apt-get", "install", "-y", "ffmpeg"])
	if pid == -1:
		OS.shell_open("apt://ffmpeg")
		return
	_surveiller("installation", pid, "")


func _surveiller(etape: String, pid: int, nom: String) -> void:
	_etape = etape
	_pid = pid
	_nom_import = nom
	if etape == "installation":
		_poser_message("tele_installation", "")
	else:
		_poser_message("tele_conversion", nom)
	_minuterie.start()
	dessiner.call_deferred()  # les boutons d'ajout se grisent


## Chaque seconde : le programme a-t-il fini ? Conversion → vignette → la vidéo est sur le mur.
func _suivre() -> void:
	if _pid != -1 and OS.is_process_running(_pid):
		return
	match _etape:
		"conversion":
			if not Videotheque.fichier_pret(_nom_import):
				_finir("tele_import_echec", "", true)
				return
			# La vignette du mur, sans bloquer sur son extraction.
			_etape = "vignette"
			_pid = Videotheque.generer_vignette(_nom_import)
			if _pid == -1:
				_finir("tele_ajoutee", _nom_import)
		"vignette":
			_finir("tele_ajoutee", _nom_import)
		"installation":
			_finir("", "")
		_:
			_minuterie.stop()


func _finir(cle: String, nom: String, souci := false) -> void:
	_minuterie.stop()
	_etape = ""
	_pid = -1
	_nom_import = ""
	_poser_message(cle, nom, souci)
	dessiner()


# --- La ligne d'état -------------------------------------------------------------------------------

func _poser_message(cle: String, nom: String, souci := false) -> void:
	_msg = [cle, nom, souci]
	_montrer_statut()


func _montrer_statut() -> void:
	if not is_instance_valid(_statut):
		return
	var cle: String = _msg[0]
	dire(_statut, "" if cle == "" else t(cle).replace("%s", String(_msg[1])), bool(_msg[2]))


# --- Le bureau se reconstruit (changement de thème) : la fenêtre revient telle quelle ----------

func ce_que_je_montre() -> Dictionary:
	var c := super.ce_que_je_montre()
	c["retirer"] = _a_retirer
	c["message"] = _msg.duplicate()
	c["etape"] = _etape
	c["pid"] = _pid
	c["nom"] = _nom_import
	return c


func recevoir_cible(cible: Variant) -> void:
	super.recevoir_cible(cible)
	if not cible is Dictionary:
		return
	_a_retirer = String(cible.get("retirer", ""))
	var m: Variant = cible.get("message")
	if m is Array and m.size() == 3:
		_msg = m.duplicate()
	var etape := String(cible.get("etape", ""))
	if etape != "":
		# Une conversion (ou une installation) tournait : on reprend sa surveillance.
		_etape = etape
		_pid = int(cible.get("pid", -1))
		_nom_import = String(cible.get("nom", ""))
		_minuterie.start()
	dessiner()
