extends Node2D
## Orquesta la partida: paso de física fijo (60 Hz) con interpolación al dibujar,
## estados (título / juego / muerte / victoria), faroles, caídas, cámara y récords.

const LevelData := preload("res://scripts/level_data.gd")
const LevelGrid := preload("res://scripts/level_grid.gd")
const PogoBody := preload("res://scripts/pogo_body.gd")
const P := preload("res://scripts/palette.gd")
const DT := 1.0 / 60.0
const SAVE_PATH := "user://pogo.cfg"

enum State { TITLE, PLAY, DYING, WIN }

@onready var level_view: Node2D = $LevelView
@onready var fx: Node2D = $FX
@onready var player: Node2D = $Player
@onready var camera: Camera2D = $Camera
@onready var bg: Node2D = $BG/Background
@onready var fg: Node2D = $FG/Foreground
@onready var hud: Node2D = $UI/HUD

var state := State.TITLE
var lv: LevelGrid
var body := PogoBody.new()
var prev_pos := Vector2.ZERO
var acc := 0.0
var active_cp := -1
var respawn_cell := Vector2i.ZERO
var start_y := 0.0
var goal_y := 0.0
var high_water := 0.0
var cam_y := 0.0
var cam_start := 0.0
var trauma := 0.0
var hitstop := 0.0
var dying_t := 0.0
var counted_death := true
var win_t := 0.0
var best_height := 0.0
var best_time := -1.0


func _ready() -> void:
	lv = LevelData.build()
	level_view.bake(lv)
	fx.setup(lv)
	start_y = lv.spawn_point(lv.start).y
	goal_y = lv.spawn_point(lv.goal).y
	camera.limit_left = 0
	camera.limit_right = lv.w * LevelGrid.TILE
	camera.limit_top = 0
	camera.limit_bottom = lv.h * LevelGrid.TILE
	_load()
	hud.best_time = best_time
	reset_run()
	cam_y = _cam_target()
	cam_start = cam_y
	state = State.TITLE
	hud.mode = hud.Mode.TITLE


func reset_run() -> void:
	active_cp = -1
	respawn_cell = lv.start
	fx.reset_lit()
	hud.deaths = 0
	hud.falls = 0
	hud.time_s = 0.0
	hud.new_record = false
	best_height = 0.0
	_respawn()


func _respawn() -> void:
	body.reset_at(lv.spawn_point(respawn_cell))
	prev_pos = body.pos
	acc = 0.0
	high_water = body.pos.y
	player.visible_body = true


func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	var alt_enter: bool = k != null and k.pressed and k.keycode == KEY_ENTER and k.alt_pressed
	if e.is_action_pressed("toggle_fullscreen") or alt_enter:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	match state:
		State.TITLE:
			if Input.is_action_just_pressed("confirm"):
				state = State.PLAY
				hud.mode = hud.Mode.PLAY
				hud.flash("ARRIBA!", P.WARM, 1.2)
		State.PLAY:
			hud.time_s += delta
			if Input.is_action_just_pressed("respawn"):
				_begin_dying(false)
		State.DYING:
			dying_t += delta
			hud.fade = clampf((dying_t - 0.45) / 0.2, 0.0, 1.0)
			if dying_t >= 0.7:
				_respawn()
				state = State.PLAY
		State.WIN:
			win_t += delta
			if win_t > 1.0 and Input.is_action_just_pressed("confirm"):
				reset_run()
				state = State.PLAY
				hud.mode = hud.Mode.PLAY
	if state != State.DYING:
		hud.fade = maxf(0.0, hud.fade - delta * 3.0)

	if hitstop > 0.0:
		hitstop -= delta
	elif state != State.DYING:
		acc += delta
		while acc >= DT:
			acc -= DT
			_tick()
	_render(delta)


func _tick() -> void:
	var dir := 0.0
	var hold := false
	if state == State.PLAY:
		dir = Input.get_axis("tilt_left", "tilt_right")
		hold = Input.is_action_pressed("charge")
	prev_pos = body.pos
	var ev := body.step(lv, DT, dir, hold)
	if ev & PogoBody.EV_BOUNCE:
		_on_bounce(ev)
	if ev & PogoBody.EV_BONK:
		trauma = maxf(trauma, 0.15)
		fx.dust(body.pos + Vector2(signf(-body.vel.x) * 3.0, -8.0), false)
	if state != State.PLAY:
		return
	if ev & PogoBody.EV_DIED:
		_begin_dying(true)
		return
	var box := Rect2(body.pos.x - 3, body.pos.y - 16, 6, 16)
	for i in lv.checkpoints.size():
		var c: Vector2i = lv.checkpoints[i]
		if i > active_cp and box.intersects(Rect2(c.x * 8 - 4, c.y * 8 - 8, 16, 16)):
			active_cp = i
			respawn_cell = c
			fx.lantern_lit(i)
			hud.flash("FAROL %d/%d" % [i + 1, lv.checkpoints.size()], P.WARM)
	var g := lv.goal
	if box.intersects(Rect2(g.x * 8 - 8, g.y * 8 - 8, 24, 16)):
		_win()
	best_height = maxf(best_height, start_y - body.pos.y)


func _on_bounce(ev: int) -> void:
	player.squash = 1.0
	var big := (ev & PogoBody.EV_BIG) != 0
	fx.dust(body.pos, big)
	if ev & PogoBody.EV_MUSHROOM:
		fx.mushroom_pop(body.pos)
		trauma = maxf(trauma, 0.3)
	elif big:
		trauma = maxf(trauma, 0.1)
	if state != State.PLAY:
		return
	# caídas: si aterrizas 6+ tiles por debajo de tu mejor apoyo reciente, duele
	var y := body.pos.y
	if y > high_water + 48.0:
		var m := int((y - high_water) / 8.0 * 0.5)
		hud.flash("CAIDA -%dM" % m, P.DANGER, 1.4)
		hud.falls += 1
		trauma = maxf(trauma, 0.35)
		high_water = y
	else:
		high_water = minf(high_water, y)


func _begin_dying(real: bool) -> void:
	state = State.DYING
	counted_death = real
	if real:
		hud.deaths += 1
		fx.death(body.pos)
		player.visible_body = false
		trauma = 0.7
		hitstop = 0.08
		dying_t = 0.0
	else:
		dying_t = 0.4      # R: fundido rápido sin penalización


func _win() -> void:
	state = State.WIN
	win_t = 0.0
	hud.mode = hud.Mode.WIN
	fx.burst(body.pos + Vector2(0, -10), 40, [P.MUSH, P.MUSH_L, P.WARM, P.WHITE], 140.0, 60.0, 120.0, 1.6)
	if best_time < 0.0 or hud.time_s < best_time:
		best_time = hud.time_s
		hud.new_record = true
		_save()
	hud.best_time = best_time


func _cam_target() -> float:
	var look := clampf(body.vel.y * 0.1, 0.0, 28.0)   # mira hacia abajo al caer
	return body.pos.y - 22.0 + look


func _render(delta: float) -> void:
	var a := acc / DT
	var rp := prev_pos.lerp(body.pos, a)
	player.position = rp
	player.angle = body.angle
	player.charge = body.charge
	player.stretch = clampf(absf(body.vel.y) / 360.0, 0.0, 1.0)
	if absf(body.vel.x) > 12.0:
		player.facing = 1 if body.vel.x > 0.0 else -1

	cam_y = lerpf(cam_y, _cam_target(), 1.0 - exp(-5.0 * delta))
	cam_y = clampf(cam_y, 90.0, lv.h * 8.0 - 90.0)
	trauma = maxf(0.0, trauma - delta * 1.8)
	var amp := 5.0 * trauma * trauma
	camera.position = Vector2(160.0, cam_y)
	camera.offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))

	bg.climb = cam_start - cam_y
	fg.climb = cam_start - cam_y
	fx.view_rect = Rect2(0, cam_y - 100.0, 320, 200)

	hud.height_m = maxi(0, int((start_y - body.pos.y) / 8.0 * 0.5))
	hud.best_height_m = int(best_height / 8.0 * 0.5)
	hud.progress = clampf((start_y - body.pos.y) / (start_y - goal_y), 0.0, 1.0)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_time = cfg.get_value("records", "best_time", -1.0)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time", best_time)
	cfg.save(SAVE_PATH)
