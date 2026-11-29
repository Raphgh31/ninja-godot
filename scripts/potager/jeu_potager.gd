# Une zone du Potager : la scène de jeu (jeu.gd) plus son décor exporté du jeu JS (tools/export_potager)
# et sa lumière (scripts/lumiere/ : cycle du jour, nuit, étalonnage, calque de lumière, vignette).
# Options (après `--`) : --heure matin|jour|soir|nuit (départ à cette heure), --test (panneau de test visible).
extends "res://scripts/jeu.gd"

@export var dossier := "res://assets/potager/01/"

const GAIN_RELIEF := 1.5      # énergie des lanternes et des ryō avec le relief du décor (même clarté qu'en D sans relief)

var lumiere: Lumiere
var panneau: Node2D
var particules: Particules

func effet_godot(n: String, d: Dictionary) -> void:
	if particules:
		particules.evenement(n, d)

func _brancher_decor() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dossier + "potager.json"))
	$Fond.brancher(d, camera, self, dossier)
	$Ombre.kage = kage
	$PremierPlan/Fore.camera = camera
	var a := OS.get_cmdline_user_args()
	if not "--paysage-jeu" in a:
		_paysage_ecran.call_deferred()
	lumiere = Lumiere.new()
	lumiere.name = "Lumiere"
	add_child(lumiere)
	if "--sans-lumiere" in a:      # (mesures : le Potager de l'étape 2, sans la lumière)
		lumiere.set_process(false)
		$Interface.layer = 6
		return
	lumiere.installer(self, d.lumiere, dossier)
	if "--heure" in a:
		lumiere.cycle.regler(a[a.find("--heure") + 1])
		lumiere.cycle.update(1.0 / 120.0)      # (comme le pas fait par la capture du jeu JS)
	lumiere.lanternes_allumees = "--lanterne" in a
	# étape 3b : la lumière dynamique de Godot. Variante D retenue par Raph (par défaut) ; « --variante A » : la
	# lumière du jeu JS seule (référence), B ou C : les autres variantes de la planche
	var variante: String = a[a.find("--variante") + 1] if "--variante" in a else "D"
	var lg: LumiereGodot = null
	if variante != "A":
		lg = LumiereGodot.new()
		lg.name = "LumiereGodot"
		add_child(lg)
		lg.installer(self, lumiere, variante)
	# étape 3c : le volume (normal maps) du ninja et du décor. Retenu par Raph : « mélange » pour le ninja et relief
	# du décor (par défaut avec la lumière de Godot) ; « --relief aucun|silhouette|zones » et « --sans-relief-decor »
	# pour comparer
	if variante != "A":
		var methode: String = a[a.find("--relief") + 1] if "--relief" in a else "melange"
		if methode != "aucun":
			Relief.ninja(ninja.sprite, methode)
		if not "--sans-relief-decor" in a:
			lg.gain = GAIN_RELIEF
			Relief.decor([$Arriere, $Avant])
	# étape 3d : les particules de Godot. C vivant retenu par Raph (par défaut) ; « --particules A » : les effets du JS
	# seuls (référence), B sobre ou D généreux : les autres variantes de la planche ; sur la carte graphique
	# (GPUParticles2D, retenue : la plus fluide sur ce PC, docs/etape3d/mesures.txt) ou le processeur
	# (--particules-cpu : CPUParticles2D)
	var vp: String = a[a.find("--particules") + 1] if "--particules" in a else "C"
	if vp != "A" and lg != null:
		particules = Particules.new()
		particules.installer(self, lumiere, vp, not "--particules-cpu" in a)
	# étape 3e : la matière. Végétation au vent (« --vegetation A » : immobile comme le JS ; B, C, D : planche 3e)
	var vv: String = a[a.find("--vegetation") + 1] if "--vegetation" in a else "C"      # (C : choix de Claude, 3e)
	if vv != "A" and lg != null:
		Vegetation.new().installer(self, vv)
	# brume en nappes entre les plans (« --brume A » : celle du JS seule ; B, C, D : planche 3e)
	var vb: String = a[a.find("--brume") + 1] if "--brume" in a else "C"      # (C : choix de Claude, 3e)
	if vb != "A" and lg != null:
		Brume.new().installer(self, lumiere, vb)
	# rais de lumière qui suivent le soleil (« --rais A » : les rais peints du JS ; B, C, D : planche 3e ; posés avec
	# l'image du jeu à part, _paysage_ecran)
	var vr: String = a[a.find("--rais") + 1] if "--rais" in a else "A"
	if vr != "A" and lg != null and not "--paysage-jeu" in a:
		_rais_variante = vr
	# essais : une lumière de test autour du ninja (dx,dy en px), l'état et l'image du ninja
	if "--lumiere-test" in a:
		var p := a[a.find("--lumiere-test") + 1].split(",")
		var lt := PointLight2D.new()
		lt.name = "LumiereTest"
		lt.texture = Lumiere.grad([[0.0, Color(1, 1, 1, 1)], [0.3, Color(1, 1, 1, 0.7)], [1.0, Color(1, 1, 1, 0)]])
		lt.texture_scale = 1.4
		lt.color = Color("#ffb468")
		lt.energy = 2.0
		lt.height = 8.0
		lt.range_item_cull_mask = 1 | 2
		lt.position = Vector2(float(p[0]), float(p[1]))
		ninja.add_child(lt)      # (elle suit le ninja, même posé ailleurs par --pose)
	if "--etat" in a:
		var e := a[a.find("--etat") + 1].split(",")
		kage.set_state(e[0])
		kage.anim.frame = int(e[1]) if e.size() > 1 else 0
	# lumière calculée à la résolution de l'écran (et non du jeu) : mode d'étirement « canvas_items »
	if "--lumiere-ecran" in a:
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	# panneau de test (comme « Réglages » de la version test du JS) : caché dans la version joueur
	var couche := CanvasLayer.new()
	couche.layer = 7
	add_child(couche)
	panneau = Node2D.new()
	panneau.set_script(load("res://scripts/lumiere/panneau_test.gd"))
	panneau.lumiere = lumiere
	panneau.hud = hud
	panneau.visible = "--test" in a
	couche.add_child(panneau)

## Le paysage à la résolution de la fenêtre (comme le calque .bg-layer du JS, à bgK pixels d'écran par pixel de jeu) :
## les plans en parallaxe glissent au pixel d'écran près au lieu de sauter d'un pixel de jeu (3 ou 4 pixels d'écran).
##   - la fenêtre passe en mode « canvas_items » (même taille de base 448 × 252, échelle entière) ;
##   - le JEU (monde, lumières 2D, particules, premier plan) est dessiné à part dans une sous-vue de 448 × 252, au
##     pixel de jeu comme avant, puis posé ×k (pixels nets) par-dessus le paysage ;
##   - le paysage (Fond) et ce qui couvre toute l'image (étalonnage, lumière « écran », vignette, interface,
##     panneau de test) restent dans la fenêtre, à sa résolution.
var habillage: Node            # (tout ce qui est posé dans la fenêtre autour du jeu ; libéré avec la scène)
var _deplacement := false
var _rais_variante := ""

func _paysage_ecran() -> void:
	var root := get_tree().root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	habillage = Node.new()
	habillage.name = "Habillage"
	root.add_child(habillage)
	var couche := CanvasLayer.new()
	couche.name = "ImageDuJeu"
	couche.layer = 0
	habillage.add_child(couche)
	var cadre := SubViewportContainer.new()
	cadre.name = "Cadre"
	cadre.stretch = true
	cadre.size = Vector2(448, 252)
	cadre.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	couche.add_child(cadre)
	var vue := SubViewport.new()
	vue.name = "Jeu"
	vue.transparent_bg = true
	vue.size = Vector2i(448, 252)
	vue.snap_2d_transforms_to_pixel = true
	vue.snap_2d_vertices_to_pixel = true
	vue.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vue.handle_input_locally = false
	cadre.add_child(vue)
	# le paysage et les couches plein écran sortent du jeu ; le premier plan et les lueurs (calque 1) y restent
	for c in get_children():
		if c is CanvasLayer and (c.name == "Fond" or c.layer >= 2):
			c.reparent(habillage, false)
	_deplacement = true
	reparent(vue, false)
	_deplacement = false
	# les rais de lumière ont besoin de l'image du jeu à part (son masque) : posés ici
	if _rais_variante != "":
		Rais.new().installer(self, lumiere, _rais_variante, habillage, vue.get_texture())

## Avant de changer de scène : la scène revient dans la fenêtre (change_scene_to_file l'y cherche) et l'habillage part.
func changer_scene(chemin: String) -> void:
	if habillage:
		_deplacement = true
		reparent(get_tree().root, false)
		get_tree().current_scene = self
		_deplacement = false
		_rendre_fenetre()
	super(chemin)

func _exit_tree() -> void:
	if habillage and not _deplacement:
		_rendre_fenetre()

func _rendre_fenetre() -> void:
	habillage.queue_free()
	habillage = null
	PlanParallaxe.k = 1.0
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT

func _process(d: float) -> void:
	if habillage:
		PlanParallaxe.k = get_tree().root.get_final_transform().get_scale().x
	super(d)

func _physics_process(dt: float) -> void:
	super(dt)
	if lumiere.jeu:
		lumiere.pas(dt)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F1 and OS.is_debug_build() and panneau:
		panneau.visible = not panneau.visible     # (F1 : le panneau de test, seulement hors version joueur)
		return
	super(e)
