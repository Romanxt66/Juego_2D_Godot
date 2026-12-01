extends Node2D
## Dibuja al personaje en pixel art. La física vive en pogo_body.gd; main.gd fija el estado visual.
## Rotación "pixel a pixel": cada píxel del sprite se rota y se redondea a la rejilla.

const P := preload("res://scripts/palette.gd")

var angle := 0.0
var squash := 0.0          # 1 al aterrizar, decae
var stretch := 0.0         # según velocidad vertical
var charge := 0.0
var facing := 1
var visible_body := true
var t := 0.0
var scarf_wave := 0.0

# sprite en vertical: (x, y, color). y negativo = arriba; (0,0) = punta del pogo.
var _sprite: Array = []


func _process(dt: float) -> void:
	t += dt
	squash = maxf(0.0, squash - dt * 7.0)
	queue_redraw()


func _build_sprite() -> Array:
	var s: Array = []
	var metal := Color("8a93b8")
	var f := facing
	s.append([0, 0, P.STEM])
	# muelle: se comprime al aterrizar o al cargar
	var spring_col := P.WARM_D.lerp(P.WARM, charge)
	if charge >= 1.0:
		spring_col = P.hdr(P.WARM, 2.2) if int(t * 16.0) % 2 == 0 else P.hdr(P.WHITE, 1.6)
	var comp := maxf(squash, charge * 0.6)
	var spring_top := 4 if comp < 0.5 else 3
	for y in range(1, spring_top + 1):
		s.append([(1 if y % 2 == 0 else -1), -y, spring_col])
	for y in range(spring_top + 1, 11):
		s.append([0, -y, metal])
	for x in [-2, -1, 1, 2]:
		s.append([x, -spring_top - 1, Color("565f85")])          # reposapiés
	var foot := -spring_top - 2
	# piernas
	s.append([-1, foot, P.BODY]); s.append([1, foot, P.BODY])
	s.append([-1, foot - 1, P.BODY]); s.append([1, foot - 1, P.BODY])
	# torso
	for y in range(foot - 5, foot - 1):
		for x in [-1, 0, 1]:
			s.append([x, y, P.RIM if x == f else P.BODY])
	# manillar y manos
	var hy := foot - 4
	for x in range(-3, 4):
		s.append([x, hy, metal])
	s.append([-2, hy - 1, P.BODY]); s.append([2, hy - 1, P.BODY])
	# bufanda (acento cálido) con cola que ondea
	var ny := foot - 6
	for x in [-1, 0, 1]:
		s.append([x, ny, P.WARM_D])
	var wave := 1 if sin(t * 14.0) > 0.0 else 0
	s.append([-2 * f, ny, P.WARM_D])
	s.append([-3 * f, ny + wave, P.WARM_D])
	s.append([-4 * f, ny + 1 - wave, P.WARM])
	# cabeza redonda (silueta oscura) con ojos brillantes
	var hy0 := ny - 1
	var head := [[-1, 0, 1], [-2, -1, 0, 1, 2], [-2, -1, 0, 1, 2], [-2, -1, 0, 1, 2], [-1, 0, 1]]
	for row in head.size():
		for x in head[row]:
			var c := P.BODY
			if x == 2 * f or (row == 0 and x == f) or (row == 4 and x == f):
				c = P.RIM
			s.append([x, hy0 - row, c])
	s.append([0, hy0 - 2, P.hdr(P.WHITE, 1.4)])
	s.append([2 * f, hy0 - 2, P.hdr(P.WHITE, 1.4)])
	# brote en la cabeza (naturaleza)
	s.append([0, hy0 - 5, P.MOSS]); s.append([f, hy0 - 6, P.MOSS_L]); s.append([-f, hy0 - 6, P.MOSS_L])
	return s


func _draw() -> void:
	if not visible_body:
		return
	var sx := 1.0 + 0.25 * squash - 0.08 * stretch
	var sy := 1.0 - 0.3 * squash + 0.12 * stretch
	var used := {}
	for p in _build_sprite():
		var v := Vector2(p[0] * sx, p[1] * sy).rotated(angle)
		var k := Vector2i(roundi(v.x), roundi(v.y))
		used[k] = p[2]          # los últimos (cabeza, ojos) quedan por encima
	var rim := Color(P.MIST, 0.45)
	for k in used:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nk: Vector2i = k + d
			if not used.has(nk):
				draw_rect(Rect2(nk.x, nk.y, 1, 1), rim)
	for k in used:
		draw_rect(Rect2(k.x, k.y, 1, 1), used[k])
	# barra de carga sobre la cabeza
	if charge > 0.05:
		var top := Vector2(0, -24).rotated(angle).round()
		draw_rect(Rect2(top.x - 4, top.y, 9, 3), P.INK)
		var col := P.WARM if charge >= 1.0 else P.WARM_D
		draw_rect(Rect2(top.x - 3, top.y + 1, roundf(7.0 * charge), 1), col)
