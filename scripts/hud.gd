extends Node2D
## HUD en espacio de pantalla (320x180), todo con la fuente pixel.

const P := preload("res://scripts/palette.gd")
const PixelFont := preload("res://scripts/pixel_font.gd")
const SW := 320
const SH := 180

enum Mode { TITLE, PLAY, WIN }

var mode := Mode.TITLE
var height_m := 0
var best_height_m := 0
var time_s := 0.0
var deaths := 0
var falls := 0
var best_time := -1.0
var fade := 0.0
var t := 0.0
var msg := ""
var msg_time := 0.0
var msg_color := P.TEXT
var progress := 0.0          # 0..1 hacia la cima
var new_record := false


func flash(text: String, color: Color = P.TEXT, dur: float = 1.6) -> void:
	msg = text
	msg_color = color
	msg_time = dur


func _process(dt: float) -> void:
	t += dt
	msg_time = maxf(0.0, msg_time - dt)
	queue_redraw()


static func fmt_time(s: float) -> String:
	var total := int(s)
	return "%02d:%02d.%d" % [total / 60, total % 60, int(fmod(s, 1.0) * 10.0)]


func _draw() -> void:
	var sh := Color(P.INK, 0.95)
	match mode:
		Mode.TITLE:
			_title()
		Mode.PLAY:
			PixelFont.draw(self, Vector2(6, 6), "ALTURA %dM" % height_m, P.TEXT, 1, sh)
			PixelFont.draw(self, Vector2(6, 13), "MAX %dM" % best_height_m, Color(P.TEXT, 0.6), 1, sh)
			var tt := fmt_time(time_s)
			PixelFont.draw(self, Vector2(SW - 6 - PixelFont.width(tt), 6), tt, P.TEXT, 1, sh)
			var dt_txt := "X%d" % deaths
			PixelFont.draw(self, Vector2(SW - 6 - PixelFont.width(dt_txt), 13), dt_txt, Color(P.DANGER, 0.85), 1, sh)
			_skull(Vector2(SW - 13 - PixelFont.width(dt_txt), 13))
			# barra de progreso vertical (derecha)
			var bar_h := 60
			var bx := SW - 4
			var by := 26
			draw_rect(Rect2(bx, by, 1, bar_h), Color(P.TEXT, 0.25))
			var py := by + bar_h - roundi(progress * bar_h)
			draw_rect(Rect2(bx - 1, py - 1, 3, 3), P.WARM)
			draw_rect(Rect2(bx - 1, by - 2, 3, 2), P.MUSH)
		Mode.WIN:
			_win()
	if msg_time > 0.0 and mode == Mode.PLAY:
		var a := clampf(msg_time * 2.0, 0.0, 1.0)
		PixelFont.draw_centered(self, SW / 2.0, 30, msg, Color(msg_color, a), 2, Color(P.INK, a))
	if fade > 0.0:
		draw_rect(Rect2(0, 0, SW, SH), Color(P.INK, fade))


func _skull(p: Vector2) -> void:
	var rows := [".###.", "#####", "#.#.#", "#####", ".#.#."]
	for y in 5:
		for x in 5:
			if rows[y][x] == "#":
				draw_rect(Rect2(p.x + x, p.y + y, 1, 1), Color(P.DANGER, 0.85))


func _title() -> void:
	draw_rect(Rect2(0, 0, SW, SH), Color(P.INK, 0.6))
	var y := 38 + roundf(sin(t * 1.5) * 2.0)
	PixelFont.draw_centered(self, SW / 2.0 + 2, y + 2, "POGO", P.INK, 6)
	PixelFont.draw_centered(self, SW / 2.0, y, "POGO", P.WARM, 6)
	PixelFont.draw_centered(self, SW / 2.0, y + 38, "EL ASCENSO", P.MUSH_L, 2, P.INK)
	PixelFont.draw_centered(self, SW / 2.0, y + 56, "SUBE HASTA LA CIMA DEL BOSQUE", P.TEXT, 1, P.INK)
	if int(t * 2.0) % 2 == 0:
		PixelFont.draw_centered(self, SW / 2.0, 132, "PULSA ESPACIO", P.WHITE, 1, P.INK)
	PixelFont.draw_centered(self, SW / 2.0, 150, "< > INCLINAR   ESPACIO CARGAR   R FAROL", Color(P.TEXT, 0.7), 1, P.INK)
	if best_time > 0.0:
		PixelFont.draw_centered(self, SW / 2.0, 162, "MEJOR TIEMPO " + fmt_time(best_time), Color(P.WARM, 0.8), 1, P.INK)


func _win() -> void:
	draw_rect(Rect2(0, 0, SW, SH), Color(P.INK, 0.55))
	PixelFont.draw_centered(self, SW / 2.0, 30, "CIMA ALCANZADA", P.MUSH_L, 3, P.INK)
	PixelFont.draw_centered(self, SW / 2.0, 62, "TIEMPO  " + fmt_time(time_s), P.WHITE, 2, P.INK)
	PixelFont.draw_centered(self, SW / 2.0, 80, "MUERTES %d    CAIDAS %d" % [deaths, falls], P.TEXT, 1, P.INK)
	if new_record:
		if int(t * 3.0) % 2 == 0:
			PixelFont.draw_centered(self, SW / 2.0, 96, "NUEVO RECORD!", P.WARM, 2, P.INK)
	elif best_time > 0.0:
		PixelFont.draw_centered(self, SW / 2.0, 98, "MEJOR " + fmt_time(best_time), P.WARM, 1, P.INK)
	PixelFont.draw_centered(self, SW / 2.0, 140, "ESPACIO PARA JUGAR OTRA VEZ", P.WHITE, 1, P.INK)
