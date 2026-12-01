extends SceneTree
## Solver de alcanzabilidad: desde cada farol (y el inicio) busca por BFS sobre
## rebotes si se llega al siguiente farol / la meta, con entradas constantes por fase
## (antes y después del apex). Si un humano tiene más control que esto, sigue siendo posible.
## Sale con código 1 si algún tramo es imposible.

const LevelGrid := preload("res://scripts/level_grid.gd")
const LevelData := preload("res://scripts/level_data.gd")
const PogoBody := preload("res://scripts/pogo_body.gd")
const DT := 1.0 / 60.0
const MAX_STATES := 20000

var lv: LevelGrid


func _initialize() -> void:
	lv = LevelData.build()
	var points: Array[Vector2i] = [lv.start]
	points.append_array(lv.checkpoints)
	points.append(lv.goal)
	var fails := 0
	var first := 0
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		first = int(args[0])      # -- N : empieza en el tramo N (0 = inicio)
	for i in range(first, points.size() - 1):
		var t0 := Time.get_ticks_msec()
		var res := solve(points[i], points[i + 1])
		var name_to := "META" if i + 1 == points.size() - 1 else "farol %d" % (i + 1)
		print("%s -> %-8s : %s  (%d estados, %d rebotes min, %d ms)" % [
			"inicio" if i == 0 else "farol %d" % i, name_to,
			"OK" if res.ok else "IMPOSIBLE", res.states, res.depth, Time.get_ticks_msec() - t0])
		if not res.ok:
			fails += 1
			print("   altura máx alcanzada: fila %d (desde abajo)" % (LevelData.H - 1 - int(res.best_y / 8)))
	print("RESULT: ", "OK" if fails == 0 else "%d tramos imposibles" % fails)
	quit(1 if fails else 0)


func touches(b: PogoBody, c: Vector2i) -> bool:
	var box := Rect2(b.pos.x - 3, b.pos.y - 16, 6, 16)
	return box.intersects(Rect2(c.x * 8, c.y * 8, 8, 8))


func solve(from: Vector2i, target: Vector2i) -> Dictionary:
	# Búsqueda "mejor primero": cubetas por distancia (en tiles) al objetivo.
	var start := PogoBody.new()
	start.reset_at(lv.spawn_point(from))
	var tpos := Vector2(target.x * 8 + 4, target.y * 8 + 8)
	var buckets := {}
	var push := func(b: PogoBody, depth: int) -> void:
		# prioridad: tiles por debajo del objetivo (lo lateral pesa poco)
		var k := int(maxf(0.0, b.pos.y - tpos.y) / 8.0) / 3
		if not buckets.has(k):
			buckets[k] = []
		buckets[k].append([b, depth])
	push.call(start, 0)
	var seen := {}
	var best_y := start.pos.y
	var expanded := 0
	while expanded < MAX_STATES and not buckets.is_empty():
		# FIFO dentro de la cubeta más baja; las cubetas agrupan por altura (completo pero guiado)
		var kmin: int = buckets.keys().min()
		var node: Array = buckets[kmin].pop_front()
		if buckets[kmin].is_empty():
			buckets.erase(kmin)
		expanded += 1
		var base: PogoBody = node[0]
		for d1 in [-1.0, 0.0, 1.0]:
			for h1 in [false, true]:
				for d2 in [-1.0, 0.0, 1.0]:
					for h2 in [false, true]:
						var b := PogoBody.new()
						b.copy_from(base)
						var ok_landing := false
						for s in 300:
							var rising := b.vel.y < 0.0
							var ev: int = b.step(lv, DT, d1 if rising else d2, h1 if rising else h2)
							best_y = minf(best_y, b.pos.y)
							if touches(b, target):
								return {"ok": true, "states": expanded, "depth": node[1] + 1, "best_y": best_y}
							if ev & PogoBody.EV_DIED:
								break
							if ev & PogoBody.EV_BOUNCE:
								ok_landing = true
								break
						if not ok_landing:
							continue
						var key := "%d,%d,%d,%d,%d" % [int(b.pos.x / 3.0), int(b.pos.y), roundi(b.vel.x / 12.0), roundi(b.vel.y / 12.0), roundi(b.angle * 6.0)]
						if not seen.has(key):
							seen[key] = true
							push.call(b, node[1] + 1)
	return {"ok": false, "states": expanded, "depth": 0, "best_y": best_y}
