extends Node2D
## Elementos dinámicos del mundo: faroles (puntos de control), meta, carteles, luciérnagas,
## brillo de hongos y partículas. Las luces se pintan en el hijo "Glow" con mezcla aditiva.

const LevelGrid := preload("res://scripts/level_grid.gd")
const P := preload("res://scripts/palette.gd")
const PixelFont := preload("res://scripts/pixel_font.gd")
const T := LevelGrid.TILE

@onready var glow: Node2D = $Glow

var lv: LevelGrid
var lit: Array[bool] = []
var t := 0.0
var particles: Array = []      # [pos, vel, life, max_life, color, gravity]
var fireflies: Array = []      # [base Vector2, phase]
var mushrooms: Array[Vector2] = []
var view_rect := Rect2()
var light_tex: GradientTexture2D


func _make_light() -> GradientTexture2D:
	# luz radial suave (caída cuadrática aproximada) para un brillo "HD"
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	var t2 := GradientTexture2D.new()
	t2.gradient = g
	t2.fill = GradientTexture2D.FILL_RADIAL
	t2.fill_from = Vector2(0.5, 0.5)
	t2.fill_to = Vector2(1.0, 0.5)
	t2.width = 128
	t2.height = 128
	return t2


func _light(p: Vector2, radius: float, c: Color) -> void:
	glow.draw_texture_rect(light_tex, Rect2(p - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, c)


func setup(level: LevelGrid) -> void:
	lv = level
	lit.clear()
	for c in lv.checkpoints:
		lit.append(false)
	mushrooms.clear()
	for y in lv.h:
		for x in lv.w:
			if lv.get_cell(x, y) == LevelGrid.MUSHROOM:
				mushrooms.append(Vector2(x * T + 4, y * T + 3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	fireflies.clear()
	while fireflies.size() < 70:
		var cx := rng.randi_range(1, lv.w - 2)
		var cy := rng.randi_range(2, lv.h - 3)
		if lv.get_cell(cx, cy) == LevelGrid.EMPTY:
			fireflies.append([Vector2(cx * T + rng.randf() * T, cy * T + rng.randf() * T), rng.randf() * TAU])
	light_tex = _make_light()
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.draw.connect(_draw_glow)


func reset_lit() -> void:
	for i in lit.size():
		lit[i] = false


func _process(dt: float) -> void:
	t += dt
	for p in particles:
		p[1].y += p[5] * dt
		p[0] += p[1] * dt
		p[2] -= dt
	particles = particles.filter(func(p): return p[2] > 0.0)
	queue_redraw()
	glow.queue_redraw()


# ---------- partículas ----------
func burst(at: Vector2, n: int, colors: Array, speed: float, up_bias: float, gravity: float, life: float) -> void:
	for i in n:
		var a := randf_range(PI, TAU) if up_bias > 0.0 else randf() * TAU
		var v := Vector2(cos(a), sin(a)) * randf_range(speed * 0.4, speed)
		v.y -= up_bias
		var l := randf_range(life * 0.6, life)
		particles.append([at, v, l, l, colors[randi() % colors.size()], gravity])


func dust(at: Vector2, big: bool) -> void:
	burst(at + Vector2(0, -1), 7 if big else 4, [P.MOSS, P.ROCK_L, P.MOSS_L], 45.0 if big else 28.0, 10.0, 160.0, 0.35)


func mushroom_pop(at: Vector2) -> void:
	burst(at, 14, [P.hdr(P.MUSH, 2.0), P.hdr(P.MUSH_L, 2.0), P.WHITE], 80.0, 20.0, 120.0, 0.6)


func death(at: Vector2) -> void:
	burst(at + Vector2(0, -8), 22, [P.BODY, P.RIM, P.WARM_D, P.WARM, P.THORN_TIP], 110.0, 40.0, 260.0, 0.8)


func lantern_lit(i: int) -> void:
	lit[i] = true
	burst(_lantern_pos(i), 18, [P.hdr(P.WARM, 2.5), P.hdr(P.WARM_D, 2.0), P.WHITE], 60.0, 30.0, -20.0, 1.0)


func _lantern_pos(i: int) -> Vector2:
	var c: Vector2i = lv.checkpoints[i]
	return Vector2(c.x * T + 4, (c.y + 1) * T - 11)


# ---------- dibujo normal ----------
func _draw() -> void:
	if lv == null:
		return
	for s in lv.signs:
		var c: Vector2i = s.cell
		if view_rect.has_point(Vector2(c.x * T, c.y * T)):
			PixelFont.draw_centered(self, c.x * T + 4, c.y * T + 1, s.text, Color(P.TEXT, 0.85), 1, Color(P.INK, 0.9))
	for i in lv.checkpoints.size():
		_draw_lantern(i)
	_draw_goal()
	for f in fireflies:
		var b := _firefly_pos(f)
		if view_rect.has_point(b) and _firefly_on(f) > 0.4:
			draw_rect(Rect2(b.round(), Vector2.ONE), P.hdr(P.WARM, 2.2))
	for p in particles:
		var a: float = clampf(p[2] / p[3] * 1.5, 0.0, 1.0)
		var pc: Color = p[4]
		pc.a *= a
		draw_rect(Rect2(p[0], Vector2.ONE), pc)


func _firefly_pos(f: Array) -> Vector2:
	var b: Vector2 = f[0]
	return b + Vector2(sin(t * 0.7 + f[1]) * 6.0, cos(t * 0.9 + f[1] * 1.3) * 4.0)


func _firefly_on(f: Array) -> float:
	return 0.5 + 0.5 * sin(t * 2.3 + f[1] * 3.0)


func _draw_lantern(i: int) -> void:
	var c: Vector2i = lv.checkpoints[i]
	var bx := c.x * T + 3
	var by := (c.y + 1) * T - 1
	for k in 8:
		draw_rect(Rect2(bx, by - k, 1, 1), P.WOOD_D if k % 3 else P.WOOD)
	draw_rect(Rect2(bx - 1, by - 8, 4, 1), P.WOOD)
	# farol colgando
	draw_rect(Rect2(bx + 1, by - 13, 3, 5), P.INK)
	var inner := P.ROCK_L
	if lit[i]:
		var flick := 0.5 + 0.5 * sin(t * 13.0 + i)
		inner = P.hdr(P.WARM.lerp(P.WARM_D, flick * 0.5), 2.4)
	draw_rect(Rect2(bx + 2, by - 12, 1, 3), inner)
	draw_rect(Rect2(bx + 1, by - 14, 3, 1), P.WOOD)


func _draw_goal() -> void:
	var g := lv.goal
	var base := Vector2(g.x * T + 4, (g.y + 1) * T)
	# altar de piedra
	draw_rect(Rect2(base.x - 7, base.y - 4, 15, 4), P.ROCK_L)
	draw_rect(Rect2(base.x - 5, base.y - 6, 11, 2), P.ROCK_HL)
	draw_rect(Rect2(base.x - 7, base.y - 1, 15, 1), P.ROCK_D)
	# cristal flotante
	var fy := roundf(base.y - 16 + sin(t * 2.0) * 2.0)
	var rows := [1, 3, 5, 5, 3, 1]
	for k in rows.size():
		var w: int = rows[k]
		draw_rect(Rect2(base.x - w / 2, fy + k, w, 1), P.hdr(P.MUSH_L if k < 2 else P.MUSH, 1.6))
	draw_rect(Rect2(base.x, fy + 1, 1, 2), P.hdr(P.WHITE, 2.5))
	if int(t * 3.0) % 4 == 0:
		burst(Vector2(base.x + randf_range(-6, 6), base.y - 8), 1, [P.MUSH_L, P.WHITE], 8.0, 25.0, -10.0, 1.2)


# ---------- luces (aditivo) ----------
func _draw_glow() -> void:
	if lv == null:
		return
	for i in lv.checkpoints.size():
		var p := _lantern_pos(i)
		if lit[i]:
			var fl := 1.0 + 0.08 * sin(t * 11.0 + i * 2.0)
			_light(p, 46 * fl, Color(P.WARM_D, 0.22))
			_light(p, 14 * fl, P.hdr(Color(P.WARM, 0.5), 1.6))
		else:
			_light(p, 10, Color(P.MIST, 0.12))
	for m in mushrooms:
		if view_rect.has_point(m):
			var pulse := 0.75 + 0.25 * sin(t * 2.5 + m.x * 0.1)
			_light(m, 26, Color(P.MUSH_D, 0.3 * pulse))
			_light(m, 9, P.hdr(Color(P.MUSH, 0.45 * pulse), 1.5))
	var g := Vector2(lv.goal.x * T + 4, (lv.goal.y + 1) * T - 14)
	_light(g, 60, Color(P.MUSH_D, 0.3))
	_light(g, 18, P.hdr(Color(P.MUSH_L, 0.5), 1.8))
	for f in fireflies:
		var b := _firefly_pos(f)
		var on := _firefly_on(f)
		if view_rect.has_point(b) and on > 0.4:
			_light(b, 5, P.hdr(Color(P.WARM, 0.35 * on), 1.5))
