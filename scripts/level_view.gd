extends Node2D
## Hornea el nivel entero en UNA textura de pixel art (autotiling, musgo, hierba, lianas,
## espinas, hongos). Se dibuja una sola vez: barato y nítido.

const LevelGrid := preload("res://scripts/level_grid.gd")
const P := preload("res://scripts/palette.gd")
const T := LevelGrid.TILE

var lv: LevelGrid
var tex: ImageTexture
var img: Image


static func hsh(x: int, y: int, s: int = 0) -> float:
	var n: int = x * 374761393 + y * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0


func bake(level: LevelGrid) -> void:
	lv = level
	img = Image.create_empty(lv.w * T, lv.h * T, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for cy in lv.h:
		for cx in lv.w:
			match lv.get_cell(cx, cy):
				LevelGrid.ROCK: _rock(cx, cy)
				LevelGrid.BRANCH: _branch(cx, cy)
				LevelGrid.THORN_UP: _thorns(cx, cy, true)
				LevelGrid.THORN_DOWN: _thorns(cx, cy, false)
				LevelGrid.MUSHROOM: _mushroom(cx, cy)
	# decoración que invade celdas vacías (hierba, flores, lianas) en una segunda pasada
	for cy in lv.h:
		for cx in lv.w:
			var c := lv.get_cell(cx, cy)
			if c == LevelGrid.ROCK:
				if lv.get_cell(cx, cy - 1) == LevelGrid.EMPTY:
					_grass(cx, cy)
				if lv.get_cell(cx, cy + 1) == LevelGrid.EMPTY and cy + 1 < lv.h:
					_vines(cx, cy)
			elif c == LevelGrid.BRANCH:
				_branch_leaves(cx, cy)
	tex = ImageTexture.create_from_image(img)
	queue_redraw()


func _draw() -> void:
	if tex:
		draw_texture(tex, Vector2.ZERO)


func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func _empty_px(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return false
	return img.get_pixel(x, y).a == 0.0


func _rock_like(cx: int, cy: int) -> bool:
	var c := lv.get_cell(cx, cy)
	return c == LevelGrid.ROCK


func _rock(cx: int, cy: int) -> void:
	var up := not _rock_like(cx, cy - 1)
	var down := not _rock_like(cx, cy + 1)
	var left := not _rock_like(cx - 1, cy)
	var right := not _rock_like(cx + 1, cy)
	for j in T:
		for i in T:
			var x := cx * T + i
			var y := cy * T + j
			var n := hsh(x, y)
			# piedras irregulares: celdas de 5x4 desplazadas por fila, con juntas oscuras
			var row := y / 4
			var sx := (x + (row % 2) * 2 + int(hsh(row, 0, 21) * 3.0)) / 5
			var stone := hsh(sx, row, 7)
			var c := P.ROCK
			if stone > 0.66:
				c = P.ROCK_L
			elif stone < 0.22:
				c = P.ROCK_D.lerp(P.ROCK, 0.5)
			var lx := (x + (row % 2) * 2 + int(hsh(row, 0, 21) * 3.0)) % 5
			if y % 4 == 3 or lx == 4:
				c = P.ROCK_D
			elif y % 4 == 0 and lx < 3 and stone > 0.4:
				c = c.lightened(0.08)
			if n > 0.985:
				c = P.ROCK_HL
			if left and i == 0:
				c = P.ROCK_D
			if right and i == T - 1:
				c = P.ROCK_HL if n > 0.5 else P.ROCK_L   # luz de luna desde la derecha
			if down and j >= T - 1:
				c = P.ROCK_D
			if up:
				var drip := hsh(x, cy, 4)
				if j == 0:
					c = P.MOSS_L if n > 0.45 else P.MOSS
				elif j == 1:
					c = P.MOSS
				elif j == 2 and drip > 0.35:
					c = P.MOSS_D
				elif j == 3 and drip > 0.8:
					c = P.MOSS_D
			_px(x, y, c)


func _grass(cx: int, cy: int) -> void:
	for i in T:
		var x := cx * T + i
		var n := hsh(x, cy, 3)
		if n < 0.45:
			continue
		var tall := 1 + int(hsh(x, cy, 11) * 3.0)
		for k in range(1, tall + 1):
			var y := cy * T - k
			if _empty_px(x, y):
				_px(x, y, P.MOSS_L if k == tall else P.MOSS)
		if hsh(x, cy, 9) > 0.93 and _empty_px(x, cy * T - tall - 1):
			_px(x, cy * T - tall - 1, P.WARM if hsh(x, cy, 12) > 0.5 else P.FLOWER)


func _vines(cx: int, cy: int) -> void:
	for i in T:
		var x := cx * T + i
		if hsh(x, cy, 5) < 0.84:
			continue
		var length := 2 + int(hsh(x, cy, 6) * 9.0)
		for k in length:
			var y := (cy + 1) * T + k
			if not _empty_px(x, y):
				break
			_px(x, y, P.MOSS_D)
			if k % 3 == 2 and _empty_px(x + 1, y):
				_px(x + 1, y, P.MOSS)


func _branch(cx: int, cy: int) -> void:
	var left_end := lv.get_cell(cx - 1, cy) != LevelGrid.BRANCH
	var right_end := lv.get_cell(cx + 1, cy) != LevelGrid.BRANCH
	for i in T:
		var x := cx * T + i
		var n := hsh(x, cy, 2)
		for j in 3:
			if (left_end and i == 0 and j != 1) or (right_end and i == T - 1 and j != 1):
				continue
			var c := P.WOOD
			if j == 0:
				c = P.WOOD_L if n > 0.3 else P.WOOD
			elif j == 2:
				c = P.WOOD_D
			if n > 0.9 and j == 1:
				c = P.WOOD_D   # nudos
			_px(x, cy * T + j, c)


func _branch_leaves(cx: int, cy: int) -> void:
	if hsh(cx, cy, 8) < 0.45:
		return
	var x0 := cx * T + int(hsh(cx, cy, 13) * 5.0)
	for i in 4:
		for j in 2:
			var y := cy * T - 1 - j
			if _empty_px(x0 + i, y) and not (j == 1 and (i == 0 or i == 3)):
				_px(x0 + i, y, P.MOSS_L if (i + j) % 3 == 0 else P.MOSS)
	# hojitas colgando
	for i in T:
		var x := cx * T + i
		if hsh(x, cy, 14) > 0.75 and _empty_px(x, cy * T + 3):
			_px(x, cy * T + 3, P.MOSS_D)


func _thorns(cx: int, cy: int, up: bool) -> void:
	const HEIGHTS := [2, 4, 1, 5, 3, 1, 4, 2]
	for i in T:
		var x := cx * T + i
		var hgt: int = HEIGHTS[(i + cx * 3) % 8]
		for k in 2 + hgt:
			var j := T - 1 - k if up else k
			var c := P.THORN
			if k == 1 + hgt:
				c = P.THORN_TIP
			elif k == hgt and hgt >= 3:
				c = Color(P.THORN_TIP.darkened(0.45))
			_px(x, cy * T + j, c)


func _mushroom(cx: int, cy: int) -> void:
	const CAP := ["..####..", ".######.", "########", "########", "########"]
	for j in 5:
		var line: String = CAP[j]
		for i in T:
			if line[i] != "#":
				continue
			var c := P.MUSH
			if j == 4:
				c = P.MUSH_D
			elif (j == 1 and i == 2) or (j == 0 and i == 3) or (j == 2 and i == 5) or (j == 2 and i == 1):
				c = P.MUSH_L
			_px(cx * T + i, cy * T + j, c)
	for j in range(5, T):
		_px(cx * T + 3, cy * T + j, P.STEM)
		_px(cx * T + 4, cy * T + j, P.STEM.darkened(0.25))
