extends SceneTree
## Tests de física del pogo. godot --headless --path . --script res://tests/run_tests.gd

const LevelGrid := preload("res://scripts/level_grid.gd")
const PogoBody := preload("res://scripts/pogo_body.gd")
const LevelData := preload("res://scripts/level_data.gd")
const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, msg: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + msg)
	if not cond:
		failures += 1


func flat(extra: Callable = func(_l): pass) -> LevelGrid:
	var lv := LevelGrid.new()
	lv.setup(40, 40)
	for x in 40:
		lv.set_cell(x, 39, LevelGrid.ROCK)
	extra.call(lv)
	return lv


## Simula hasta el siguiente rebote; devuelve [apex_px, eventos acumulados]
func hop(lv: LevelGrid, b: PogoBody, dir: float, hold: bool, max_steps := 400) -> Array:
	var y0 := b.pos.y
	var top := y0
	var evs := 0
	for i in max_steps:
		var ev := b.step(lv, DT, dir, hold)
		evs |= ev
		top = minf(top, b.pos.y)
		if ev & (PogoBody.EV_BOUNCE | PogoBody.EV_DIED):
			break
	return [y0 - top, evs]


func _initialize() -> void:
	var lv := flat()
	var b := PogoBody.new()
	b.reset_at(Vector2(160, 312))
	var small: Array = hop(lv, b, 0, false)
	check(small[0] > 16 and small[0] < 22, "rebote corto ~2.3 tiles (%.1f px)" % small[0])
	hop(lv, b, 0, true)
	var big: Array = hop(lv, b, 0, true)
	check(big[0] > 54 and big[0] < 62, "rebote cargado ~7.3 tiles (%.1f px)" % big[0])
	check(big[1] & PogoBody.EV_BOUNCE, "aterriza y vuelve a rebotar solo")

	# inclinar desplaza en esa dirección
	b.reset_at(Vector2(160, 312))
	for i in 3:
		hop(lv, b, 1, false)
	check(b.pos.x > 175, "inclinar a la derecha avanza a la derecha (x=%.0f)" % b.pos.x)

	# rama de un sentido: se atraviesa desde abajo y se aterriza encima
	lv = flat(func(l): for x in range(15, 25): l.set_cell(x, 35, LevelGrid.BRANCH))
	b.reset_at(Vector2(160, 312))
	hop(lv, b, 0, true)
	hop(lv, b, 0, true)
	check(is_equal_approx(b.pos.y, 35 * 8.0), "rama: atraviesa desde abajo y aterriza encima (y=%.0f)" % b.pos.y)

	# espinas matan
	lv = flat(func(l): for x in range(18, 22): l.set_cell(x, 38, LevelGrid.THORN_UP))
	b.reset_at(Vector2(160, 312))
	var r: Array = hop(lv, b, 0, false)
	check(r[1] & PogoBody.EV_DIED, "espinas en el suelo matan")

	# hongo lanza muy alto
	lv = flat(func(l): for x in range(19, 21): l.set_cell(x, 38, LevelGrid.MUSHROOM))
	b.reset_at(Vector2(160, 304))
	var landing: Array = hop(lv, b, 0, false)     # cae sobre el hongo
	r = hop(lv, b, 0, false)                      # vuelo lanzado por el hongo
	check((landing[1] & PogoBody.EV_MUSHROOM) != 0 and r[0] > 80, "hongo: impulso de ~12 tiles (%.1f px)" % r[0])

	# pared: rebota hacia atrás, no la atraviesa
	lv = flat(func(l): for y in range(30, 39): l.set_cell(25, y, LevelGrid.ROCK))
	b.reset_at(Vector2(180, 312))
	for i in 6:
		hop(lv, b, 1, true)
	check(b.pos.x < 200, "pared sólida: no se atraviesa (x=%.0f)" % b.pos.x)

	# el nivel tiene inicio, faroles y meta coherentes
	var level := LevelData.build()
	check(level.checkpoints.size() >= 4, "nivel con %d faroles" % level.checkpoints.size())
	check(level.get_cell(level.start.x, level.start.y + 1) == LevelGrid.ROCK, "el inicio está sobre suelo")
	for c in level.checkpoints:
		check(level.is_solid(level.get_cell(c.x, c.y + 1)), "farol %s apoyado en suelo" % c)

	print("RESULT: ", "OK" if failures == 0 else "%d FALLOS" % failures)
	quit(1 if failures else 0)
