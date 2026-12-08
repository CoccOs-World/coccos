## CoccOs V2 — la fenêtre de réglage « Espace famille » (panneau de configuration, 07/12), portée de
## l'écran V1 scripts/reglages_espace.gd. « Le même CoccOs partout » :
##   - pas encore d'espace : le créer (le CODE famille s'affiche en grand, à noter) ou le rejoindre
##     en tapant le code reçu ;
##   - espace rejoint : le code, la synchro par le wifi du foyer (sans internet), l'espace en ligne
##     (envoyer / récupérer), chacun en deux temps (un bouton « Confirmer » apparaît : envoyer
##     remplace l'autre côté, récupérer remplace cet appareil — une sauvegarde locale est faite avant) ;
##     oublier le code sur cet appareil, en deux temps aussi ;
##   - l'adresse de l'espace en ligne (tout serveur WebDAV convient).
## Le protocole est celui de la V1, à l'identique : scripts/espace_famille.gd (code, archive, adresse
## par empreinte), scripts/sync_wifi.gd (wifi du foyer), et les mêmes requêtes HTTP que l'écran V1
## (PUT de l'archive, GET, 404 = espace vide). Mêmes clés : [famille] code, [famille] url.
extends "res://v2/scripts/reglages/panneau_base_v2.gd"

const Espace := preload("res://scripts/espace_famille.gd")
const SyncWifi := preload("res://scripts/sync_wifi.gd")

const TEXTES := {
	"espace_titre": {"fr": "Espace famille", "en": "Family space", "es": "Espacio familiar"},
	"espace_aide": {"fr": "Le même CoccOs partout : réglages, classeur et voix voyagent entre vos appareils grâce au code famille. Aucune donnée personnelle ; les vidéos de la télé ne voyagent pas.",
		"en": "The same CoccOs everywhere: settings, binder and voices travel between your devices with the family code. No personal data; TV videos do not travel.",
		"es": "El mismo CoccOs en todas partes: ajustes, carpeta y voces viajan entre tus dispositivos con el código familiar. Ningún dato personal; los vídeos de la tele no viajan."},
	"creer_titre": {"fr": "Nouvel espace", "en": "New space", "es": "Nuevo espacio"},
	"creer_aide": {"fr": "Sur le premier appareil : un code famille est tiré au hasard.",
		"en": "On the first device: a family code is drawn at random.",
		"es": "En el primer dispositivo: se genera un código familiar al azar."},
	"espace_btn_creer": {"fr": "Créer un espace famille", "en": "Create a family space", "es": "Crear un espacio familiar"},
	"rejoindre_titre": {"fr": "Rejoindre un espace", "en": "Join a space", "es": "Unirse a un espacio"},
	"rejoindre_aide": {"fr": "Sur les autres appareils : taper le code noté sur le premier.",
		"en": "On the other devices: type the code written down on the first one.",
		"es": "En los demás dispositivos: escribe el código anotado en el primero."},
	"espace_champ_code": {"fr": "code famille (mots-tirets-nombre)", "en": "family code (words-dashes-number)",
		"es": "código familiar (palabras-guiones-número)"},
	"espace_btn_rejoindre": {"fr": "Rejoindre", "en": "Join", "es": "Unirse"},
	"code_vide": {"fr": "Taper d'abord le code famille.", "en": "Type the family code first.",
		"es": "Escribe primero el código familiar."},
	"code_titre": {"fr": "Votre code famille", "en": "Your family code", "es": "Tu código familiar"},
	"espace_note_code": {"fr": "Notez-le : c'est la seule clé de votre espace.", "en": "Write it down: it is the only key to your space.",
		"es": "Anótalo: es la única llave de tu espacio."},
	"wifi_titre": {"fr": "Par le wifi de la maison", "en": "Over the home Wi-Fi", "es": "Por el wifi de casa"},
	"wifi_aide": {"fr": "Sans internet : les deux appareils sur le même wifi, l'un envoie, l'autre récupère.",
		"en": "No internet needed: both devices on the same Wi-Fi, one sends, the other receives.",
		"es": "Sin internet: los dos dispositivos en el mismo wifi, uno envía y el otro recibe."},
	"wifi_btn_envoyer": {"fr": "Envoyer en wifi", "en": "Send over Wi-Fi", "es": "Enviar por wifi"},
	"wifi_btn_recuperer": {"fr": "Récupérer en wifi", "en": "Receive over Wi-Fi", "es": "Recibir por wifi"},
	"wifi_annuler": {"fr": "Annuler la synchro wifi", "en": "Cancel the Wi-Fi sync", "es": "Cancelar la sincronización wifi"},
	"wifi_en_cours": {"fr": "Recherche de l'autre appareil sur le wifi… Faire le geste opposé sur l'autre appareil.",
		"en": "Looking for the other device on the Wi-Fi… Do the opposite action on the other device.",
		"es": "Buscando el otro dispositivo en el wifi… Haz la acción contraria en el otro dispositivo."},
	"en_ligne_titre": {"fr": "En ligne", "en": "Online", "es": "En línea"},
	"en_ligne_aide": {"fr": "Par internet, à tout moment : l'espace garde le dernier envoi.",
		"en": "Over the internet, at any time: the space keeps the last upload.",
		"es": "Por internet, en cualquier momento: el espacio guarda el último envío."},
	"espace_btn_envoyer": {"fr": "Envoyer sur l'espace", "en": "Send to the space", "es": "Enviar al espacio"},
	"espace_btn_recuperer": {"fr": "Récupérer de l'espace", "en": "Get from the space", "es": "Traer del espacio"},
	"q_wifi_envoyer": {"fr": "Les données de cet appareil vont remplacer celles de l'autre appareil.",
		"en": "This device's data will replace the data on the other device.",
		"es": "Los datos de este dispositivo sustituirán a los del otro."},
	"q_wifi_recuperer": {"fr": "Les données de l'autre appareil vont remplacer celles-ci (une sauvegarde est faite avant).",
		"en": "The other device's data will replace this one's (a backup is made first).",
		"es": "Los datos del otro dispositivo sustituirán a estos (antes se hace una copia)."},
	"q_envoyer": {"fr": "Les données de cet appareil vont remplacer l'espace en ligne.",
		"en": "This device's data will replace the online space.",
		"es": "Los datos de este dispositivo sustituirán al espacio en línea."},
	"q_recuperer": {"fr": "L'espace en ligne va remplacer les données de cet appareil (une sauvegarde est faite avant).",
		"en": "The online space will replace this device's data (a backup is made first).",
		"es": "El espacio en línea sustituirá los datos de este dispositivo (antes se hace una copia)."},
	"oublier_titre": {"fr": "Oublier le code", "en": "Forget the code", "es": "Olvidar el código"},
	"oublier_aide": {"fr": "Délier cet appareil de l'espace famille.", "en": "Unlink this device from the family space.",
		"es": "Desvincular este dispositivo del espacio familiar."},
	"espace_btn_oublier": {"fr": "Oublier le code sur cet appareil", "en": "Forget the code on this device",
		"es": "Olvidar el código en este dispositivo"},
	"q_oublier": {"fr": "Cet appareil ne sera plus relié à l'espace ; le code reste valable sur les autres. Le noter avant !",
		"en": "This device will no longer be linked to the space; the code still works on the others. Write it down first!",
		"es": "Este dispositivo dejará de estar vinculado al espacio; el código sigue valiendo en los demás. ¡Anótalo antes!"},
	"url_titre": {"fr": "Adresse de l'espace en ligne", "en": "Online space address", "es": "Dirección del espacio en línea"},
	"url_aide": {"fr": "Tout serveur WebDAV convient (Nextcloud, NAS, serveur d'école…). Vide : l'adresse par défaut.",
		"en": "Any WebDAV server works (Nextcloud, NAS, school server…). Empty: the default address.",
		"es": "Sirve cualquier servidor WebDAV (Nextcloud, NAS, servidor escolar…). Vacío: la dirección por defecto."},
	"enregistrer": {"fr": "Enregistrer", "en": "Save", "es": "Guardar"},
	"url_gardee": {"fr": "Adresse enregistrée.", "en": "Address saved.", "es": "Dirección guardada."},
	"confirmer": {"fr": "Confirmer", "en": "Confirm", "es": "Confirmar"},
	"annuler": {"fr": "Annuler", "en": "Cancel", "es": "Cancelar"},
	# Les messages de la V1 (mêmes clés que lang/fr/textes.xml).
	"espace_envoi_en_cours": {"fr": "Envoi en cours…", "en": "Sending…", "es": "Enviando…"},
	"espace_recuperation_en_cours": {"fr": "Récupération en cours…", "en": "Receiving…", "es": "Recibiendo…"},
	"espace_envoye": {"fr": "Envoyé : l'espace en ligne est à jour.", "en": "Sent: the online space is up to date.",
		"es": "Enviado: el espacio en línea está al día."},
	"espace_recupere": {"fr": "Récupéré : cet appareil est à jour (l'état précédent est gardé dans une sauvegarde).",
		"en": "Received: this device is up to date (the previous state is kept in a backup).",
		"es": "Recibido: este dispositivo está al día (el estado anterior se guarda en una copia)."},
	"espace_vide": {"fr": "L'espace est encore vide : faire « Envoyer » depuis l'appareil qui a les données.",
		"en": "The space is still empty: use “Send” on the device that has the data.",
		"es": "El espacio aún está vacío: usa «Enviar» desde el dispositivo que tiene los datos."},
	"espace_echec_reseau": {"fr": "Impossible de joindre l'espace : vérifier la connexion et réessayer.",
		"en": "Cannot reach the space: check the connection and try again.",
		"es": "No se puede acceder al espacio: revisa la conexión y vuelve a intentarlo."},
	"espace_echec_archive": {"fr": "Archive illisible : refaire un envoi depuis l'appareil source.",
		"en": "Unreadable archive: send again from the source device.",
		"es": "Archivo ilegible: vuelve a enviar desde el dispositivo de origen."},
	"espace_trop_gros": {"fr": "L'espace dépasse 50 Mo : alléger (voix ou images) avant d'envoyer.",
		"en": "The space is over 50 MB: remove some voices or pictures before sending.",
		"es": "El espacio supera los 50 MB: quita voces o imágenes antes de enviar."},
	"wifi_envoye": {"fr": "Envoyé en wifi : l'autre appareil est à jour.", "en": "Sent over Wi-Fi: the other device is up to date.",
		"es": "Enviado por wifi: el otro dispositivo está al día."},
	"wifi_personne": {"fr": "Aucun appareil de la famille trouvé : vérifier que l'autre appareil est sur le même wifi et fait le geste opposé.",
		"en": "No family device found: check that the other device is on the same Wi-Fi and doing the opposite action.",
		"es": "No se encontró ningún dispositivo de la familia: comprueba que el otro está en el mismo wifi y hace la acción contraria."},
	"wifi_interrompu": {"fr": "Transfert interrompu : réessayer.", "en": "Transfer interrupted: try again.",
		"es": "Transferencia interrumpida: vuelve a intentarlo."},
	"wifi_port_occupe": {"fr": "La synchro wifi est déjà utilisée par une autre application : réessayer dans un instant.",
		"en": "The Wi-Fi sync is already used by another app: try again in a moment.",
		"es": "Otra aplicación ya usa la sincronización wifi: vuelve a intentarlo en un momento."},
}

## Les messages qui disent un souci (en ALERTE).
const SOUCIS := ["code_vide", "espace_echec_reseau", "espace_echec_archive", "espace_trop_gros",
	"wifi_personne", "wifi_interrompu", "wifi_port_occupe"]

var _http: HTTPRequest
var _sync: Node
## La requête en ligne en cours : "" | "envoi" | "recuperation".
var _requete := ""
var _wifi_en_cours := false
## L'action dont la confirmation est attendue ("" : aucune).
var _a_confirmer := ""
## La clé du message de la ligne d'état ("" : rien).
var _msg := ""
var _statut: Label


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.name = "http"
	_http.timeout = 60.0
	_http.request_completed.connect(_sur_reponse)
	add_child(_http)
	_sync = SyncWifi.new()
	_sync.name = "sync_wifi"
	_sync.termine.connect(_sur_wifi_fini)
	add_child(_sync)
	# Au repos tant qu'on n'offre ni ne cherche : sinon son chrono court dès l'ouverture et dit
	# « aucun appareil trouvé » au bout de 90 s (offrir/chercher le relancent, arreter le coupe).
	_sync.set_process(false)
	super._ready()


func _en_cours() -> bool:
	return _requete != "" or _wifi_en_cours


func construire() -> void:
	section(t("espace_titre"), t("espace_aide"))
	var code := Espace.code_local()
	if code == "":
		# --- Pas encore d'espace : créer ou rejoindre ---
		section(t("creer_titre"), t("creer_aide"))
		bouton("creer", t("espace_btn_creer"), _creer, true)
		section(t("rejoindre_titre"), t("rejoindre_aide"))
		var r := rangee()
		var c := champ("code_saisi", t("espace_champ_code"), r)
		c.text_submitted.connect(func(x: String) -> void: _rejoindre(x))
		bouton("rejoindre", t("espace_btn_rejoindre"), func() -> void: _rejoindre(c.text), true, r)
		_statut = message("statut")
	else:
		# --- Le code de la famille, en grand (à noter quelque part) ---
		section(t("code_titre"), t("espace_note_code"))
		_cadre_code(code)
		if _wifi_en_cours:
			# Une synchro wifi cherche l'autre appareil : juste Annuler.
			section(t("wifi_titre"))
			aide(t("wifi_en_cours")).name = "wifi_en_cours"
			bouton("annuler_wifi", t("wifi_annuler"), _annuler_wifi, true)
		else:
			section(t("wifi_titre"), t("wifi_aide"))
			_action("wifi_envoyer", t("wifi_btn_envoyer"), t("q_wifi_envoyer"), _demarrer_wifi.bind("offre"))
			_action("wifi_recuperer", t("wifi_btn_recuperer"), t("q_wifi_recuperer"), _demarrer_wifi.bind("cherche"))
			section(t("en_ligne_titre"), t("en_ligne_aide"))
			_action("envoyer", t("espace_btn_envoyer"), t("q_envoyer"), _envoyer)
			_action("recuperer", t("espace_btn_recuperer"), t("q_recuperer"), _recuperer)
		_statut = message("statut")
	_montrer()

	# --- L'adresse de l'espace en ligne : configurable (aucun serveur obligatoire) ---
	separateur()
	section(t("url_titre"), t("url_aide"))
	var ru := rangee()
	var u := champ("url", Espace.URL_BASE, ru)
	u.text = Espace.url_base()
	var m_url := message("message_url")
	var garder := func() -> void: Espace.enregistrer_url(u.text)
	var garder_et_dire := func() -> void:
		garder.call()
		dire(m_url, t("url_gardee"))
	u.text_submitted.connect(func(_x: String) -> void: garder_et_dire.call())
	u.focus_exited.connect(garder)
	bouton("garder_url", t("enregistrer"), garder_et_dire, false, ru)

	if code != "":
		separateur()
		section(t("oublier_titre"), t("oublier_aide"))
		_action("oublier", t("espace_btn_oublier"), t("q_oublier"), _oublier)


## Le code, en grand, dans un cadre à l'accent.
func _cadre_code(code: String) -> void:
	var cadre := PanelContainer.new()
	cadre.name = "cadre_code"
	cadre.add_theme_stylebox_override("panel", Style.boite(Style.SURFACE_2, Style.ACCENT, 3, Style.RAYON, 22))
	var l := Style.libelle(code, 32, Style.ENCRE)
	l.name = "code_famille"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cadre.add_child(l)
	contenu.add_child(cadre)


## Une action en deux temps : le bouton pose la question, et « Confirmer » apparaît dessous.
func _action(nom: String, texte: String, question: String, faire: Callable) -> void:
	var b := bouton(nom, texte, func() -> void:
		if _en_cours():
			return
		_a_confirmer = "" if _a_confirmer == nom else nom
		dessiner.call_deferred())
	b.disabled = _en_cours()
	if _a_confirmer != nom:
		return
	var q := aide(question)
	q.name = "question_" + nom
	q.add_theme_color_override("font_color", Style.ALERTE)
	var r := rangee()
	r.name = "confirmation_" + nom
	bouton("confirmer_" + nom, t("confirmer"), func() -> void:
		_a_confirmer = ""
		if not _en_cours():
			faire.call()
		dessiner.call_deferred(), true, r)
	bouton("annuler_" + nom, t("annuler"), func() -> void:
		_a_confirmer = ""
		dessiner.call_deferred(), false, r)


# --- Les gestes ------------------------------------------------------------------------------------

func _creer() -> void:
	Espace.enregistrer_code(Espace.generer_code())
	_msg = ""
	dessiner.call_deferred()


func _rejoindre(texte: String) -> void:
	if Espace.nettoyer_code(texte) == "":
		_poser("code_vide")
		return
	Espace.enregistrer_code(texte)
	_msg = ""
	dessiner.call_deferred()


func _oublier() -> void:
	Espace.enregistrer_code("")
	_msg = ""


## Synchro wifi locale : l'un offre, l'autre cherche — ils se reconnaissent par l'empreinte du code
## famille sur le réseau du foyer (sync_wifi.gd de la V1).
func _demarrer_wifi(mode: String) -> void:
	_wifi_en_cours = true
	_msg = ""
	if mode == "offre":
		_sync.offrir(Espace.code_local())
	else:
		_sync.chercher(Espace.code_local())


func _annuler_wifi() -> void:
	_sync.arreter()
	_wifi_en_cours = false
	_msg = ""
	dessiner.call_deferred()


func _sur_wifi_fini(cle: String) -> void:
	_wifi_en_cours = false
	_terminer(cle)


## Envoyer : l'archive de la V1, déposée (PUT) à l'adresse de l'empreinte du code.
func _envoyer() -> void:
	var octets := Espace.construire_archive()
	if octets.is_empty():
		_terminer("espace_trop_gros")
		return
	_requete = "envoi"
	_msg = "espace_envoi_en_cours"
	var erreur := _http.request_raw(Espace.url_espace(Espace.code_local()),
		["Content-Type: application/zip"], HTTPClient.METHOD_PUT, octets)
	if erreur != OK:
		_requete = ""
		_terminer("espace_echec_reseau")


## Récupérer : GET de la même adresse ; 404 = l'espace est encore vide.
func _recuperer() -> void:
	_requete = "recuperation"
	_msg = "espace_recuperation_en_cours"
	var erreur := _http.request(Espace.url_espace(Espace.code_local()))
	if erreur != OK:
		_requete = ""
		_terminer("espace_echec_reseau")


func _sur_reponse(_resultat: int, code_http: int, _entetes: PackedStringArray, corps: PackedByteArray) -> void:
	var quoi := _requete
	_requete = ""
	if quoi == "envoi":
		_terminer("espace_envoye" if code_http >= 200 and code_http < 300 else "espace_echec_reseau")
	elif quoi == "recuperation":
		if code_http == 404:
			_terminer("espace_vide")
		elif code_http < 200 or code_http >= 300 or corps.is_empty():
			_terminer("espace_echec_reseau")
		else:
			var ecrits := Espace.appliquer_archive(corps)
			_terminer("espace_recupere" if ecrits > 0 else "espace_echec_archive")


func _terminer(cle: String) -> void:
	_msg = cle
	_a_confirmer = ""
	_montrer()
	dessiner.call_deferred()
	if cle == "espace_recupere":
		# Les réglages arrivés (config.cfg) prennent effet : le thème et le relief de la V2 sont relus,
		# le bureau se reconstruit (cette fenêtre rouverte telle quelle, message compris).
		Style.appliquer(Style.theme_enregistre())
		Style.appliquer_relief(Style.relief_enregistre())
		bureau_change.emit()


# --- La ligne d'état -------------------------------------------------------------------------------

func _poser(cle: String) -> void:
	_msg = cle
	_montrer()


func _montrer() -> void:
	if is_instance_valid(_statut):
		dire(_statut, t(_msg) if _msg != "" else "", SOUCIS.has(_msg))


# --- Le bureau se reconstruit (changement de thème) : la fenêtre revient telle quelle ----------

func ce_que_je_montre() -> Dictionary:
	var c := super.ce_que_je_montre()
	c["confirmer"] = _a_confirmer
	c["message"] = _msg
	return c


func recevoir_cible(cible: Variant) -> void:
	super.recevoir_cible(cible)
	if not cible is Dictionary:
		return
	_a_confirmer = String(cible.get("confirmer", ""))
	var m := String(cible.get("message", ""))
	# Un envoi ou une synchro en cours ne survit pas à la reconstruction : son message non plus.
	_msg = "" if m.ends_with("_en_cours") else m
	dessiner()
