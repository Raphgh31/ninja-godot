# La caméra « posée, stable avant tout » : portage de CAM, updateCamera, retargetY, snapCamera (src/main.js).
# En largeur : zone morte de 30 % à 56 %, puis ressort critique amorti. En hauteur : des paliers (3,5 cases),
# recadrage d'un seul mouvement lent-rapide-lent (~0,6 s). Position arrondie au pixel une seule fois.
class_name CameraCam
extends Camera2D

const CAM := {
	"left": 0.3, "right": 0.56, "smooth": 0.22, "ground": 0.86, "step": 56.0,
	"move": 0.6, "top": 0.1, "bottom": 0.97,
}

var arrondi := true      # false : position exacte (rendu lisse)
var view_w := 448.0
var view_h := 252.0
var level: Niveau
var player: Kage
var cam := Vector2.ZERO       # position exacte (camera du JS)
var cam_vx := 0.0
var ground_y = null           # camGround.y
var ground_k: float = CAM.ground
var v_from := 0.0
var v_to := 0.0
var v_t := 1.0
var v_dur: float = CAM.move

func brancher(niveau: Niveau, k: Kage) -> void:
	level = niveau
	player = k
	anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	position_smoothing_enabled = false
	snap()

func clamp_x(x: float) -> float:
	return minf(maxf(x, 0.0), level.width - view_w)

func clamp_y(y: float) -> float:
	return minf(maxf(y, 0.0), level.height - view_h)

static func lent_rapide_lent(t: float) -> float:
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0

func target_x() -> float:
	var x := cam.x
	var sx := player.x - cam.x
	if sx > view_w * CAM.right:
		x = player.x - view_w * CAM.right
	elif sx < view_w * CAM.left:
		x = player.x - view_w * CAM.left
	return clamp_x(x)

func ground_at(_x: float) -> float:
	return CAM.ground   # (les zones qui imposent leur cadrage viendront avec les chapitres)

func retarget_y(gy: float) -> void:
	ground_y = gy
	var to := clamp_y(gy - view_h * ground_at(player.x))
	if absf(to - v_to) < 1.0 and v_t < 1.0:
		return
	v_from = cam.y
	v_to = to
	v_t = 0.0
	v_dur = CAM.move * minf(1.3, maxf(0.75, absf(to - cam.y) / 70.0))

## Un pas (dt = 1/120 s), après celui du ninja.
func pas(dt: float) -> void:
	var tx := target_x()
	var w: float = 2.0 / CAM.smooth
	var k := w * dt
	var e := 1.0 / (1.0 + k + 0.48 * k * k + 0.235 * k * k * k)
	var diff := cam.x - tx
	var tmp := (cam_vx + w * diff) * dt
	cam_vx = (cam_vx - w * tmp) * e
	cam.x = clamp_x(tx + (diff + tmp) * e)
	if absf(cam.x - tx) < 0.05 and absf(cam_vx) < 0.5:
		cam.x = tx
		cam_vx = 0.0
	if ground_y == null:
		retarget_y(player.y)
	var alive := player.state != "death" and player.state != "respawn"
	if alive and player.on_ground and absf(player.y - ground_y) > CAM.step:
		retarget_y(player.y)
	var g_at := ground_at(player.x)
	if alive and g_at != ground_k:
		ground_k = g_at
		if player.on_ground:
			retarget_y(player.y)
	var y := v_to if v_t < 1.0 else cam.y
	if alive and player.y - 31.0 < y + view_h * CAM.top:
		retarget_y(player.y - 31.0 + view_h * (CAM.ground - 0.3))
	elif alive and player.y > y + view_h * CAM.bottom and level.ground_below(player.x, player.y) >= 0:
		retarget_y(player.y + 32.0)
	if v_t < 1.0:
		v_t = minf(1.0, v_t + dt / v_dur)
		cam.y = v_from + (v_to - v_from) * lent_rapide_lent(v_t)

## Coupe franche sur KAGE (début, réapparition).
func snap() -> void:
	ground_y = player.y
	cam.x = clamp_x(player.x - view_w * 0.42)
	cam.y = clamp_y(player.y - view_h * ground_at(player.x))
	v_to = cam.y
	v_t = 1.0
	cam_vx = 0.0

## Arrondie une seule fois, pour tout ce qui est dessiné.
func afficher() -> void:
	position = Vector2(Ninja.rnd(cam.x), Ninja.rnd(cam.y)) if arrondi else cam
