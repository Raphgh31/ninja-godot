# KAGE : physique de plateforme + machine d'états. PORTAGE FIDÈLE de src/game/player.js du jeu JS
# (mêmes constantes P, mêmes états, même ordre de calcul ; les noms gardent ceux du JS en snake_case).
# Pas de nœud ici : la même logique sert au jeu (scripts/ninja.gd l'affiche) et au test chiffré
# (tests/mesure_godot.gd la fait tourner sans fenêtre).
# Pas encore portés : lianes, corde, shurikens, ennemis, plateformes mobiles, pentes, dégâts reçus
# (hurt() existe, rien ne l'appelle encore sauf les pics).
class_name Kage
extends RefCounted

const TILE := 16
const P := {
	"run": 96.0, "sprint": 140.0, "accel": 1400.0, "friction": 1800.0, "airFriction": 450.0,
	"flingDrag": 70.0, "fallLimit": 168.0, "gravity": 980.0,
	"maxFall": 420.0, "jump": 315.0, "jumpCut": 0.45, "coyote": 0.09, "buffer": 0.11,
	"dashSpeed": 290.0, "dashTime": 0.17, "dashBrake": 4000.0,
	"slideSpeed": 190.0, "slideTime": 0.36, "landTime": 0.12, "deathPause": 0.35, "lunge": 75.0,
	"wallSlide": 50.0, "wallJumpX": 150.0, "wallJumpY": 300.0, "wallJumpLock": 0.16, "wallCoyote": 0.1,
	"skidSpeed": 70.0, "skidTime": 0.2, "skidWindow": 0.12, "skidDecel": 650.0,
	"throwCooldown": 0.35, "kickCooldown": 0.35, "kickPush": 170.0, "walk": 34.0,
	"airAttackFall": 160.0, "airChopPlunge": 140.0,
}
# salto (P.flip) : gravité allégée, élan, durées des 11 images
const FLIP_GRAVITY := 0.42
const FLIP_KICK := 120.0
const FLIP_RISE := 8.0
const FLIP_BRAKE := 0.3
const FLIP_WALL_GAP := 40.0
const FLIP_TIMES := [0.13, 0.1, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.1, 0.14]
const STEP_FRAMES := [0, 3]
# combat.js
const HEALTH := {"max": 5, "invulnerable": 1.0, "knockback": 120.0, "knockup": 160.0, "hurtLock": 0.3}
const PARRY := {"window": 3, "cooldown": 0.42, "riposte": 0.7}
const SPIKE_DAMAGE := 1

var meta: Dictionary        # kage_donnees.json
var level: Niveau
var anim: Animateur
var energy := Energie.new()
var evenements: Array = []  # (sons, poussière : emit() du JS, lus par l'affichage)
var can_parry := false

var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var facing := 1
var on_ground := true
var state := ""
var timer := 0.0
var sprinting := false
var coyote := 0.0
var jump_buffer := 0.0
var air_dash := true
var air_y0 := 0.0
var air_facing := 1
var flip_used := false
var flip_k := 1.0
var flip_done := false
var flip_t := 0.0
var flip_end := INF
var flip_spun := false
var wall_lock := 0.0
var wall_coyote := 0.0
var last_wall := 0
var last_wall_jump = null   # {side, tx}
var throw_cd := 0.0
var kick_cd := 0.0
var parry_cd := 0.0
var riposte_t := 0.0
var riposte := false
var flash_t := 0.0
var fx_timer := 0.0
var fast_dir := 0
var fast_timer := 0.0
var fling := false
var fall_from := 0.0
var last_fall := 0.0
var hp := 5
var invuln := 0.0
var safe := Vector2.ZERO
var attack_id := 0
var breathed := false
var fx_done := ""
var hold_death := false

func _init(donnees: Dictionary, niveau: Niveau) -> void:
	meta = donnees
	level = niveau
	anim = Animateur.new(meta.animations)
	respawn(true)

func respawn(instant := false) -> void:
	x = level.spawn.x
	y = level.spawn.y
	vx = 0.0
	vy = 0.0
	facing = 1
	on_ground = true
	coyote = 0.0
	jump_buffer = 0.0
	timer = 0.0
	air_dash = true
	air_y0 = y; air_facing = facing; flip_used = false; flip_k = 1.0; flip_done = false
	wall_lock = 0.0
	wall_coyote = 0.0
	last_wall = 0
	last_wall_jump = null
	throw_cd = 0.0
	fx_timer = 0.0
	fast_dir = 0
	fast_timer = 0.0
	fling = false
	fall_from = y
	energy.reset()
	hp = HEALTH.max
	invuln = 0.0
	safe = Vector2(x, y)
	if not instant:
		emit("respawn")
	set_state("idle" if instant else "respawn")

func is_flipping() -> bool:
	return state == "flip" or state == "backflip"

## Salto groupé au deuxième appui en l'air (« envolée bridée », voir player.js).
func start_flip(kind: String) -> void:
	var g: float = P.gravity
	var g_f := g * FLIP_GRAVITY
	var nominal := 0.0
	for i in 9:
		nominal += FLIP_TIMES[i]
	var lvl := maxf(air_y0, y)
	var t_normal := air_time(y, vy, lvl, g, g, 0.0)
	var apex: float = air_y0 - (P.jump * P.jump) / (2.0 * g) - FLIP_RISE
	var room := maxf(0.0, y - apex)
	if vy < 60.0:
		vy = -minf(maxf(-vy, FLIP_KICK), sqrt(2.0 * g_f * room))
	else:
		vy *= FLIP_BRAKE
	var t_flip := air_time(y, vy, lvl, g_f, g, nominal)
	flip_k = maxf(0.15, minf(1.0, t_normal / maxf(1e-3, t_flip)))
	vx *= flip_k
	set_state(kind)
	facing = air_facing
	flip_t = 0.0
	flip_end = INF
	flip_spun = false
	flip_used = true
	flip_done = true
	jump_buffer = 0.0

## Temps pour redescendre au niveau `lvl` (gravité g1 pendant t1 secondes, puis g2).
func air_time(yy: float, v: float, lvl: float, g1: float, g2: float, t1: float) -> float:
	var t := 0.0
	var dt := 1.0 / 120.0
	while t < 3.0:
		v = minf(P.maxFall, v + (g1 if t < t1 else g2) * dt)
		yy += v * dt
		t += dt
		if v > 0.0 and yy >= lvl:
			return t
	return t

func update_flip(dt: float) -> void:
	var total := 0.0
	for d in FLIP_TIMES:
		total += d
	var rate := 1.0
	if flip_t < total:
		var g: float = P.gravity * (FLIP_GRAVITY if anim.frame <= 8 else 1.0)
		var left := air_time(y, vy, maxf(air_y0, y + 1.0), g, g, 0.0)
		rate = minf(3.0, maxf(1.0, (total - flip_t) / maxf(0.05, left - 0.03)))
	flip_t += dt * rate
	var f := 0
	var acc := 0.0
	while f < 10 and flip_t >= acc + FLIP_TIMES[f]:
		acc += FLIP_TIMES[f]
		f += 1
	if f >= 10 and flip_end == INF:
		flip_end = timer
	if f >= 2 and not flip_spun:
		flip_spun = true
		emit("flip", {"kind": state})
	anim.frame = f
	anim.time = 0.0
	anim.finished = false

func can_flip() -> bool:
	if on_ground or coyote > 0.0 or flip_used or is_flipping():
		return false
	if timer == 0.0:
		return false
	if wall_near(FLIP_WALL_GAP):
		return false
	if state != "jump" and state != "fall" and state != "wall_jump":
		return false
	if vy <= 0.0:
		return true
	var tx := floori(x / TILE)
	var ty := floori(y / TILE)
	for r in range(ty, ty + 2):
		if level.solid(tx, r) or level.ledge(tx, r):
			return false
	return true

func set_state(s: String) -> void:
	if not s in ["flip", "backflip", "fall", "land", "air_attack", "flip_attack", "air_kick"]:
		flip_k = 1.0
	state = s
	timer = 0.0
	anim.play(s, true)

func emit(nom: String, data := {}) -> void:
	var d := data.duplicate()
	d.merge({"x": x, "y": y, "facing": facing})
	evenements.append([nom, d])

func wall_side() -> int:
	var b := box()
	var y0 := floori((b.position.y + 2) / TILE)
	var y1 := floori((b.position.y + b.size.y - 3) / TILE)
	var lx := floori((b.position.x - 2) / TILE)
	var rx := floori((b.position.x + b.size.x + 1) / TILE)
	for ty in range(y0, y1 + 1):
		if level.solid(rx, ty):
			return 1
		if level.solid(lx, ty):
			return -1
	return 0

func wall_near(gap: float) -> bool:
	var b := box()
	var y0 := floori((b.position.y + 2) / TILE)
	var y1 := floori((b.position.y + b.size.y - 3) / TILE)
	var l0 := floori((b.position.x - gap) / TILE)
	var r1 := floori((b.position.x + b.size.x + gap) / TILE)
	for ty in range(y0, y1 + 1):
		for tx in range(l0, r1 + 1):
			if level.solid(tx, ty):
				return true
	return false

func wall_tile(side: int) -> int:
	var b := box()
	return floori((b.position.x + b.size.x + 1) / TILE) if side > 0 else floori((b.position.x - 2) / TILE)

func can_wall_jump(side: int) -> bool:
	var j = last_wall_jump
	return not (j != null and j.side == side and j.tx == wall_tile(side))

func wall_jump(side: int) -> void:
	last_wall_jump = {"side": side, "tx": wall_tile(side)}
	vx = -side * P.wallJumpX
	vy = -P.wallJumpY
	facing = -side
	energy.spend(Energie.E.jump)
	jump_buffer = 0.0
	wall_lock = P.wallJumpLock
	wall_coyote = 0.0
	air_dash = true
	emit("wall_jump", {"side": side})
	set_state("wall_jump")
	flip_used = true

## Boîte de collision selon l'état (kage.json, relative à la cellule).
func box() -> Rect2:
	var hb: Dictionary = meta.hitbox
	var hh: Dictionary = hb.slide if state == "slide" else hb.dash if state == "dash" else hb.default
	var pv: Dictionary = meta.pivot
	var ox: float = hh.x - pv.x if facing > 0 else pv.x - (hh.x + hh.w)
	return Rect2(x + ox, y - pv.y + hh.y, hh.w, hh.h)

## Un pas de physique (1/120 s). `inp` : is_held(a), was_pressed(a) (scripts/entrees.gd, ou un script de test).
func update(dt: float, inp) -> void:
	timer += dt
	invuln = maxf(0.0, invuln - dt)
	wall_lock = maxf(0.0, wall_lock - dt)
	wall_coyote = maxf(0.0, wall_coyote - dt)
	throw_cd = maxf(0.0, throw_cd - dt)
	kick_cd = maxf(0.0, kick_cd - dt)
	parry_cd = maxf(0.0, parry_cd - dt)
	riposte_t = maxf(0.0, riposte_t - dt)
	flash_t = maxf(0.0, flash_t - dt)
	fast_timer = maxf(0.0, fast_timer - dt)
	fx_timer += dt
	var dir := (1 if inp.is_held("right") else 0) - (1 if inp.is_held("left") else 0)
	if inp.was_pressed("jump"):
		jump_buffer = P.buffer
	else:
		jump_buffer = maxf(0.0, jump_buffer - dt)

	match state:
		"death":
			if anim.finished and timer > P.deathPause + 0.43 and not hold_death:
				respawn()
			anim.update(dt)
			return
		"respawn":
			anim.update(dt)
			if anim.finished:
				set_state("idle")
			return
		"dash":
			_dash(dt, dir)
		"parry":
			if on_ground:
				vx -= signf(vx) * minf(absf(vx), P.friction * dt)
			if anim.finished:
				end_special()
		"parry_hit":
			vx -= signf(vx) * minf(absf(vx), P.friction * 0.6 * dt)
			if anim.frame >= 1 and inp.was_pressed("attack") and energy.try_spend(Energie.E.attack):
				start_sword()
			elif anim.finished:
				end_special()
		"stagger":
			vx -= signf(vx) * minf(absf(vx), P.friction * 0.5 * dt)
			if anim.finished:
				end_special()
		"victory", "defeat":
			vx -= signf(vx) * minf(absf(vx), P.friction * dt)
		"hurt":
			if on_ground:
				vx -= signf(vx) * minf(absf(vx), 760.0 * dt)
			if timer >= HEALTH.hurtLock and on_ground:
				end_special()
			elif timer >= HEALTH.hurtLock * 2:
				set_state("fall")
		"attack", "air_attack", "flip_attack":
			_sword(dt)
		"kick", "air_kick":
			if on_ground:
				vx -= signf(vx) * minf(absf(vx), P.friction * dt)
			if state == "kick" and anim.frame >= 3 and not breathed:
				breathed = true
				emit("kick_breath")
			if anim.finished:
				kick_cd = P.kickCooldown
				end_special()
		"wall_slide":
			_wall_slide(dir)
		"skid":
			vx -= signf(vx) * minf(absf(vx), P.skidDecel * dt)
			if fx_timer > 0.05:
				fx_timer = 0.0
				emit("skid_dust")
			if timer >= P.skidTime or absf(vx) < 10.0:
				if dir != 0:
					facing = dir
				set_state("run" if dir != 0 else "idle")
		"slide":
			if fx_timer > 0.06:
				fx_timer = 0.0
				emit("slide_dust")
			vx = facing * P.slideSpeed * maxf(0.55, 1.0 - 0.45 * (timer / P.slideTime))
			if timer >= P.slideTime and not ceiling_above():
				end_special()
			elif not on_ground:
				set_state("fall")
		_:
			_defaut(dt, inp, dir)

	# gravité (sauf pendant le dash)
	if state != "dash":
		var light := is_flipping() and anim.frame <= 8
		vy = minf(P.maxFall, vy + P.gravity * (FLIP_GRAVITY if light else 1.0) * dt)
		if state == "wall_slide":
			vy = minf(vy, P.wallSlide)
		if state == "air_attack" or state == "flip_attack" or state == "air_kick":
			vy = minf(vy, P.airAttackFall)
	var was_ground := on_ground
	var fall_speed := vy
	move(dt)
	# dégâts de chute : la hauteur se compte depuis le dernier appui
	if on_ground:
		if not was_ground:
			last_fall = y - fall_from
		if not was_ground and y - fall_from > P.fallLimit:
			emit("fall_death", {"height": y - fall_from})
			fall_from = y
			die()
			return
		fall_from = y
	elif state == "wall_slide":
		fall_from = y

	if on_ground:
		coyote = P.coyote
		air_y0 = y
		air_facing = facing
		flip_used = false
		flip_done = false
		flip_k = 1.0
		air_dash = true
		last_wall_jump = null
	else:
		coyote = maxf(0.0, coyote - dt)

	# transitions d'animation
	var s := state
	var moving := "walk" if energy.exhausted else "sprint" if sprinting else "run"
	if s in ["idle", "run", "sprint", "walk", "land", "jump", "fall", "wall_jump", "flip", "backflip"]:
		var side := wall_side()
		if (not on_ground and vy > 0.0 and side != 0 and dir == side and s != "wall_jump") or (s == "wall_jump" and vy > 0.0 and side != 0 and dir == side):
			last_wall = side
			facing = -side
			emit("wall_grab", {"side": side})
			set_state("wall_slide")
		elif not on_ground and (s == "flip" or s == "backflip"):
			if timer - flip_end > 0.2 and vy > 0.0:
				set_state("fall")
		elif not on_ground:
			if vy > 30.0 and s != "fall":
				set_state("fall")
			elif s != "jump" and s != "fall" and s != "wall_jump":
				set_state("fall")
		elif not was_ground:
			emit("land", {"speed": fall_speed})
			set_state("land")
		elif s == "land":
			if timer >= P.landTime and (dir != 0 or anim.finished):
				set_state(moving if dir != 0 else "idle")
		elif absf(vx) > 10.0 and dir != 0:
			if s != moving:
				set_state(moving)
		elif s != "idle":
			set_state("idle")

	if y > level.height + 64 or level.hits_void(box()):
		die()
	elif level.hits_water(box()):
		emit("drown")
		die()
	elif level.hits_spike(box()) and y - fall_from > P.fallLimit:
		emit("fall_death", {"height": y - fall_from})
		die()
	elif level.hits_spike(box()):
		if hurt(SPIKE_DAMAGE, x - facing) and state != "death":
			x = safe.x
			y = safe.y
			vx = 0.0
			vy = 0.0
	elif on_ground and state != "hurt":
		safe = Vector2(x, y)
	energy.update(dt,
		on_ground and (state == "sprint" or state == "run") and absf(vx) > 10.0,
		on_ground and state == "sprint",
		on_ground and (state == "idle" or state == "land"),
		on_ground and state == "walk")
	var before := anim.frame
	var state_before := state
	anim.update(dt)
	if is_flipping():
		update_flip(dt)
	var f := anim.frame
	if f != before and state == state_before and on_ground and absf(vx) > 20.0:
		if (state == "run" or state == "sprint") and f in STEP_FRAMES:
			emit("step", {"sprint": state == "sprint"})
		elif state == "walk" and (f == 0 or f == 2):
			emit("step", {"walk": true})

func _dash(dt: float, dir: int) -> void:
	vy = 0.0
	if timer < P.dashTime:
		vx = facing * P.dashSpeed
	else:
		var target: float = dir * P.run
		vx += signf(target - vx) * minf(absf(target - vx), P.dashBrake * dt)
		if anim.finished:
			if on_ground and ceiling_above():
				set_state("slide")
			else:
				end_special()

func _sword(dt: float) -> void:
	var f := anim.frame
	var lunge := state == "attack" and on_ground
	var want := 0.0
	if lunge:
		want = facing * P.lunge if f >= 1 and f <= 3 else 0.0
	else:
		want = 0.0 if on_ground else vx
	if state == "air_attack" and not on_ground and f >= 2 and f <= 4:
		vy = maxf(vy, P.airChopPlunge)
	if state == "flip_attack":
		if not on_ground and f >= 4 and f <= 6:
			vy = maxf(vy, P.airChopPlunge * 1.15)
		for key in ["glint", "impact"]:
			var m = meta.animations.flip_attack.get(key)
			if m != null and f == int(m.frame) and fx_done != key + str(attack_id):
				fx_done = key + str(attack_id)
				var pv: Dictionary = meta.pivot
				emit("blade_glint" if key == "glint" else "blade_flash", {"bx": x + facing * (m.x - pv.x), "by": y + m.y - pv.y})
	vx += signf(want - vx) * minf(absf(want - vx), P.friction * dt)
	if anim.finished:
		end_special()

func _wall_slide(dir: int) -> void:
	var side := wall_side()
	if on_ground:
		set_state("idle")
		return
	if side == 0 or dir != side:
		last_wall = side if side != 0 else last_wall
		wall_coyote = P.wallCoyote
		facing = -last_wall
		set_state("fall")
		return
	last_wall = side
	facing = -side
	vx = 0.0
	if jump_buffer > 0.0 and can_wall_jump(side):
		wall_jump(side)
		return
	if fx_timer > 0.08:
		fx_timer = 0.0
		emit("wall_slide", {"side": side})

func _defaut(dt: float, inp, dir: int) -> void:
	var flipping := is_flipping()
	sprinting = inp.is_held("sprint") and dir != 0 and not energy.exhausted and energy.value > 0.0
	var tired := energy.exhausted
	if on_ground and absf(vx) > P.skidSpeed and int(signf(vx)) == dir:
		fast_dir = dir
		fast_timer = P.skidWindow
	if on_ground and dir != 0 and dir == -fast_dir and fast_timer > 0.0 \
			and not tired and (state == "run" or state == "sprint" or state == "idle"):
		vx = fast_dir * maxf(absf(vx), P.skidSpeed + 10.0)
		facing = fast_dir
		fast_timer = 0.0
		emit("skid")
		set_state("skid")
		return
	var speed: float = P.walk if tired else P.sprint if sprinting else P.run
	var target := dir * speed * (1.0 if on_ground else flip_k)
	if on_ground:
		fling = false
	if fling and dir != -int(signf(vx)) and absf(vx) > absf(target):
		vx -= signf(vx) * P.flingDrag * dt
		if dir != 0 and not flipping:
			facing = dir
	elif wall_lock <= 0.0:
		fling = false
		var a: float = P.accel if dir != 0 else P.friction if on_ground else P.airFriction
		if vx < target:
			vx = minf(target, vx + a * dt)
		elif vx > target:
			vx = maxf(target, vx - a * dt)
		if dir != 0 and not flipping:
			facing = dir

	if jump_buffer > 0.0 and (on_ground or coyote > 0.0):
		vy = -P.jump
		energy.spend(Energie.E.jump)
		on_ground = false
		coyote = 0.0
		jump_buffer = 0.0
		emit("jump")
		set_state("jump")
	elif jump_buffer > 0.0 and not on_ground:
		var side := wall_side()
		if side == 0:
			side = last_wall if wall_coyote > 0.0 else 0
		if side != 0 and can_wall_jump(side):
			wall_jump(side)
			return
	if inp.was_pressed("jump") and state != "wall_slide" and can_flip():
		start_flip("backflip" if dir != 0 and dir == -air_facing else "flip")
	if not inp.is_held("jump") and vy < 0.0 and state == "jump" and not fling:
		vy *= 1.0 - P.jumpCut * dt * 10.0
	var dash_dir := 1 if inp.was_pressed("dash_right") else -1 if inp.was_pressed("dash_left") else 0
	if dash_dir != 0 and (on_ground or air_dash) and energy.try_spend(Energie.E.dash):
		if not on_ground:
			air_dash = false
		facing = dash_dir
		emit("dash", {"dir": dash_dir})
		set_state("dash")
		return
	if inp.was_pressed("attack") and energy.try_spend(Energie.E.attack):
		start_sword()
		return
	if inp.was_pressed("parry") and can_parry and parry_cd <= 0.0 and energy.try_spend(Energie.E.parry):
		parry_cd = PARRY.cooldown
		emit("parry", {"air": not on_ground})
		set_state("parry")
		return
	if inp.was_pressed("kick") and kick_cd <= 0.0 and energy.try_spend(Energie.E.kick):
		attack_id += 1
		breathed = false
		emit("kick", {"air": not on_ground})
		set_state("kick" if on_ground else "air_kick")
		return
	# (shuriken : pas encore porté)
	if (inp.was_pressed("slide") or inp.was_pressed("down")) and on_ground and (absf(vx) > 20.0 or dir != 0):
		if dir != 0:
			facing = dir
		emit("slide")
		set_state("slide")
		return

func start_sword() -> void:
	attack_id += 1
	var power := not on_ground and flip_done
	flip_done = false
	riposte = riposte_t > 0.0
	riposte_t = 0.0
	emit("swing" if on_ground else "swing_power" if power else "swing_heavy", {"riposte": riposte})
	set_state("attack" if on_ground else "flip_attack" if power else "air_attack")

func end_special() -> void:
	set_state(("run" if absf(vx) > 10.0 else "idle") if on_ground else "fall")

func hurt(dmg: int, from_x: float) -> bool:
	if invuln > 0.0 or state in ["death", "respawn", "victory", "defeat"]:
		return false
	hp = maxi(0, hp - dmg)
	flash_t = 0.09
	emit("hurt", {"dmg": dmg})
	if hp <= 0:
		die()
		return true
	invuln = HEALTH.invulnerable
	var away := signf(x - from_x)
	if away == 0.0:
		away = -facing
	vx = away * HEALTH.knockback
	vy = -HEALTH.knockup
	on_ground = false
	set_state("hurt")
	return true

func die() -> void:
	if state == "death" or state == "respawn":
		return
	vx = 0.0
	vy = 0.0
	emit("death")
	set_state("death")

## Zone de frappe (sabre, coup de pied, garde) active sur l'image en cours, ou Rect2() vide.
func frappe() -> Rect2:
	var hb: Dictionary = meta.hitbox
	if not hb.has(state) or state in ["default", "slide", "dash"]:
		return Rect2()
	var a: Dictionary = hb[state]
	if not a.has("frames") or not float(anim.frame) in a.frames:
		return Rect2()
	var pv: Dictionary = meta.pivot
	var ox: float = a.x - pv.x if facing > 0 else pv.x - (a.x + a.w)
	return Rect2(x + ox, y - pv.y + a.y, a.w, a.h)

func ceiling_above() -> bool:
	var b := box()
	var full: Dictionary = meta.hitbox.default
	var top: float = y - meta.pivot.y + full.y
	var xx := b.position.x
	while xx < b.position.x + b.size.x:
		if level.solid(floori(xx / TILE), floori(top / TILE)):
			return true
		xx += 4.0
	return false

func move(dt: float) -> void:
	var lv := level
	# horizontal
	x += vx * dt
	var b := box()
	var y0 := floori(b.position.y / TILE)
	var y1 := floori((b.position.y + b.size.y - 1) / TILE)
	if vx > 0.0:
		var tx := floori((b.position.x + b.size.x) / TILE)
		for ty in range(y0, y1 + 1):
			if lv.solid(tx, ty):
				x -= b.position.x + b.size.x - tx * TILE
				vx = 0.0
				break
	elif vx < 0.0:
		var tx := floori(b.position.x / TILE)
		for ty in range(y0, y1 + 1):
			if lv.solid(tx, ty):
				x += (tx + 1) * TILE - b.position.x
				vx = 0.0
				break
	# vertical
	y += vy * dt
	b = box()
	var x0 := floori(b.position.x / TILE)
	var x1 := floori((b.position.x + b.size.x - 1) / TILE)
	on_ground = false
	if vy >= 0.0:
		var ty := floori((b.position.y + b.size.y) / TILE)
		for tx in range(x0, x1 + 1):
			if (lv.solid(tx, ty) or lv.ledge(tx, ty)) and b.position.y + b.size.y - vy * dt <= ty * TILE + 1:
				y -= b.position.y + b.size.y - ty * TILE
				vy = 0.0
				on_ground = true
				break
	else:
		var ty := floori(b.position.y / TILE)
		for tx in range(x0, x1 + 1):
			if lv.solid(tx, ty):
				y += (ty + 1) * TILE - b.position.y
				vy = 0.0
				break
