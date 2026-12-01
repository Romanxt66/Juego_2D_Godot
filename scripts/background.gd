extends Node2D
## Fondo en espacio de pantalla con parallax por capas: cielo, estrellas, luna, montañas,
## bruma, pinos y troncos gigantes. `climb` = píxeles subidos (lo fija main.gd).

const P := preload("res://scripts/palette.gd")
const SW := 320
const SH := 180

var climb := 0.0
var t := 0.0
var stars: Array[Vector3] = []
var far_ridge := PackedFloat32Array()
var near_ridge := PackedFloat32Array()
var pines: Array[Vector2i] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 70:
		stars.append(Vector3(rng.randi_range(0, SW - 1), rng.randi_range(0, 140), rng.randf() * TAU))
	far_ridge.resize(SW)
	near_ridge.resize(SW)
	for x in SW:
		far_ridge[x] = 34.0 + 18.0 * sin(x * 0.021 + 1.0) + 9.0 * sin(x * 0.067) + 4.0 * sin(x * 0.19)
		near_ridge[x] = 16.0 + 8.0 * sin(x * 0.033 + 3.0) + 4.0 * sin(x * 0.11)
	for i in 34:
		pines.append(Vector2i(rng.randi_range(-4, SW + 4), rng.randi_range(9, 20)))


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _band(y0: int, y1: int, c0: Color, c1: Color) -> void:
	# degradado en bandas con dithering de tablero entre bandas (look pixel art)
	var steps := 6
	var hgt := float(y1 - y0) / steps
	for k in steps:
		var a := y0 + int(k * hgt)
		var b := y0 + int((k + 1) * hgt)
		var c := c0.lerp(c1, float(k) / (steps - 1))
		draw_rect(Rect2(0, a, SW, b - a), c)
		if k < steps - 1:
			var cn := c0.lerp(c1, float(k + 1) / (steps - 1))
			for x in range(0, SW, 2):
				draw_rect(Rect2(x + (b % 2), b - 1, 1, 1), cn)


func _draw() -> void:
	var sky_shift := clampf(climb * 0.05, 0.0, 60.0)
	_band(0, SH, P.SKY_TOP, P.SKY_LOW.lerp(P.SKY_MID, sky_shift / 60.0))

	# estrellas (titilan)
	for s in stars:
		var y := fposmod(s.y + climb * 0.02, 150.0)
		var a := 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 1.7 + s.z))
		draw_rect(Rect2(s.x, y, 1, 1), Color(P.MOON, a))

	# luna con halo
	var moon := Vector2(252, 30 + climb * 0.015)
	draw_circle(moon, 26, Color(P.MIST, 0.05), true, -1.0, false)
	draw_circle(moon, 18, Color(P.MIST, 0.08), true, -1.0, false)
	draw_circle(moon, 11, P.MOON, true, -1.0, false)
	draw_rect(Rect2(moon.x - 4, moon.y - 2, 2, 2), P.MOON.darkened(0.12))
	draw_rect(Rect2(moon.x + 3, moon.y + 3, 3, 2), P.MOON.darkened(0.12))

	# montañas lejanas (bajan al subir: sensación de altura)
	var base_far := 118 + climb * 0.06
	for x in SW:
		var top := base_far - roundf(far_ridge[x])
		if top < SH:
			draw_rect(Rect2(x, top, 1, SH - top), P.MOUNT_FAR)
			draw_rect(Rect2(x, top, 1, 1), Color(P.MIST, 0.45))
	draw_rect(Rect2(0, base_far - 6, SW, 18), Color(P.MIST, 0.07))

	# colinas cercanas con pinos
	var base_near := 150 + climb * 0.14
	if base_near - 40 < SH:
		for pz in pines:
			var top := base_near - roundf(near_ridge[clampi(pz.x, 0, SW - 1)]) - pz.y
			for k in pz.y:
				var w := 1 + k / 2
				draw_rect(Rect2(pz.x - w, top + k, w * 2 + 1, 1), P.PINE)
		for x in SW:
			var top := base_near - roundf(near_ridge[x])
			if top < SH:
				draw_rect(Rect2(x, top, 1, SH - top), P.MOUNT_NEAR)
		draw_rect(Rect2(0, base_near + 4, SW, 30), Color(P.MIST, 0.06))

	# troncos gigantes que suben sin fin (parallax medio, se repiten en vertical)
	var trunk_off := fposmod(climb * 0.4, 56.0)
	for tr: Vector2i in [Vector2i(18, 11), Vector2i(84, 7), Vector2i(236, 9), Vector2i(298, 13)]:
		draw_rect(Rect2(tr.x, 0, tr.y, SH), P.TRUNK)
		draw_rect(Rect2(tr.x + tr.y - 1, 0, 1, SH), Color(P.RIM, 0.35))
		var k := 0
		var y := -56.0 + trunk_off
		while y < SH:
			var dir := 1 if (k + tr.x) % 2 == 0 else -1
			var bx := tr.x + (tr.y if dir > 0 else 0)
			for s in 9:
				draw_rect(Rect2(bx + dir * s, y + 20 - s / 2, 1, 2), P.TRUNK)
			draw_rect(Rect2(bx + dir * 9 - 4, y + 12, 9, 5), Color("0f1d30"))
			y += 56.0
			k += 1

	# bruma baja
	draw_rect(Rect2(0, SH - 26, SW, 26), Color(P.MIST, 0.05))
	draw_rect(Rect2(0, SH - 12, SW, 12), Color(P.MIST, 0.05))
