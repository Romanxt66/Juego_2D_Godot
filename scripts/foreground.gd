extends Node2D
## Follaje oscuro en primer plano en los bordes (parallax > 1) para dar profundidad.

const P := preload("res://scripts/palette.gd")
var climb := 0.0


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var off := fposmod(climb * 1.3, 140.0)
	var y := -140.0 + off
	while y < 180.0:
		_clump(Vector2(-6, y + 20), 1)
		_clump(Vector2(326, y + 90), -1)
		y += 140.0


func _clump(o: Vector2, dir: int) -> void:
	for k in 14:
		var w := 14 - absi(k - 7)
		draw_rect(Rect2(o.x if dir > 0 else o.x - w, o.y + k * 2, w, 2), P.INK)
	for k in 5:
		draw_rect(Rect2(o.x + dir * (8 + k * 2) - (0 if dir > 0 else 2), o.y + 6 + k * 3, 2, 2), P.INK)
