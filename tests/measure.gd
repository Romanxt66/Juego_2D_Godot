extends SceneTree
## Mide las métricas reales del salto (apex y alcance) en terreno plano.

const LevelGrid := preload("res://scripts/level_grid.gd")
const PogoBody := preload("res://scripts/pogo_body.gd")


func _initialize() -> void:
	var lv := LevelGrid.new()
	lv.setup(200, 40)
	for x in 200:
		lv.set_cell(x, 39, LevelGrid.ROCK)
	for cfg in [["pequeño, recto", 0, false], ["alto, recto", 0, true], ["pequeño, inclinado", 1, false], ["alto, inclinado", 1, true]]:
		var b := PogoBody.new()
		b.reset_at(Vector2(400, 39 * 8))
		# primer rebote para llegar al estado deseado
		var n := 0
		while n < 2:
			var ev: int = b.step(lv, 1.0 / 60.0, cfg[1], cfg[2])
			if ev & PogoBody.EV_BOUNCE:
				n += 1
		var x0 := b.pos.x
		var top := b.pos.y
		var t := 0.0
		while true:
			var ev: int = b.step(lv, 1.0 / 60.0, cfg[1], cfg[2])
			t += 1.0 / 60.0
			top = minf(top, b.pos.y)
			if ev & PogoBody.EV_BOUNCE:
				break
		print("%-20s apex=%5.1f px (%.1f tiles)  avance=%5.1f px (%.1f tiles)  aire=%.2fs" % [cfg[0], 312 - top, (312 - top) / 8.0, b.pos.x - x0, (b.pos.x - x0) / 8.0, t])
	quit()
