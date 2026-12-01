extends RefCounted
## Rejilla del nivel. Celdas de 8x8 px. y crece hacia abajo (fila 0 = arriba).

const TILE := 8
enum { EMPTY, ROCK, BRANCH, THORN_UP, THORN_DOWN, MUSHROOM }

var w := 0
var h := 0
var cells := PackedByteArray()
var start := Vector2i.ZERO          # celda donde nace el jugador
var checkpoints: Array[Vector2i] = []
var goal := Vector2i.ZERO
var signs: Array = []               # [{cell: Vector2i, text: String}]


func setup(width: int, height: int) -> void:
	w = width
	h = height
	cells.resize(w * h)
	cells.fill(EMPTY)


func get_cell(x: int, y: int) -> int:
	if x < 0 or x >= w or y >= h:
		return ROCK          # fuera del mapa por los lados/abajo = pared
	if y < 0:
		return EMPTY
	return cells[y * w + x]


func set_cell(x: int, y: int, v: int) -> void:
	if x >= 0 and x < w and y >= 0 and y < h:
		cells[y * w + x] = v


func is_solid(v: int) -> bool:
	return v == ROCK or v == MUSHROOM


## Punta del pogo (abajo-centro) en píxeles para nacer sobre la celda c.
func spawn_point(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, (c.y + 1) * TILE)
