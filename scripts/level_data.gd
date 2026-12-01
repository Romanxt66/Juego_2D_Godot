extends RefCounted
## Diseño del nivel "El Ascenso". Coordenadas en tiles; b = fila contando desde ABAJO.
## Métricas medidas (tests/measure.gd): rebote corto ~2.3 tiles de apex,
## rebote cargado ~7.3 tiles recto / ~5.6 inclinado con ~13 tiles de avance,
## hongo ~12 tiles. Secciones en dientes de sierra: enseñar barato -> presionar -> descanso (farol).

const LevelGrid := preload("res://scripts/level_grid.gd")
const W := 40
const H := 136

var lv: LevelGrid


static func build() -> LevelGrid:
	var d := new()
	d.lv = LevelGrid.new()
	d.lv.setup(W, H)
	d._design()
	return d.lv


func r(x0: int, x1: int, b0: int, b1: int, v: int = LevelGrid.ROCK) -> void:
	for b in range(b0, b1 + 1):
		for x in range(x0, x1 + 1):
			lv.set_cell(x, H - 1 - b, v)


func cell(x: int, b: int) -> Vector2i:
	return Vector2i(x, H - 1 - b)


func sign_at(x: int, b: int, text: String) -> void:
	lv.signs.append({"cell": cell(x, b), "text": text})


func _design() -> void:
	const RO := LevelGrid.ROCK
	const BR := LevelGrid.BRANCH
	const TU := LevelGrid.THORN_UP
	const TD := LevelGrid.THORN_DOWN
	const MU := LevelGrid.MUSHROOM

	# marco: paredes laterales y suelo
	r(0, 0, 0, H - 1)
	r(W - 1, W - 1, 0, H - 1)
	r(0, W - 1, 0, 1)

	# --- 1. RAICES (tutorial: fallar no cuesta nada) ---
	lv.start = cell(5, 2)
	sign_at(6, 6, "< >  INCLINA")
	r(11, 15, 2, 2)                 # escalón +1 (rebote corto)
	r(16, 20, 2, 3)                 # escalón +1
	sign_at(19, 8, "MANTEN ESPACIO")
	sign_at(19, 7, "= SALTO ALTO")
	r(25, 38, 2, 7)                 # repisa +4 (hay que cargar)
	r(15, 21, 11, 11, BR)           # rama +4
	r(1, 8, 14, 15)                 # repisa +4
	lv.checkpoints.append(cell(4, 16))
	sign_at(10, 20, "R = VOLVER AL FAROL")

	# --- 2. ZARZAS (precisión: el suelo pincha) ---
	r(14, 38, 19, 19)               # repisa con espinas
	r(14, 38, 20, 20, TU)
	r(9, 12, 19, 19)                # escalón de entrada
	r(17, 19, 22, 22)               # islotes
	r(24, 26, 22, 22)
	r(22, 28, 29, 29)               # techo con espinas: aquí salto CORTO
	r(23, 27, 28, 28, TD)
	r(30, 32, 23, 23)
	r(34, 38, 27, 28)
	r(22, 28, 32, 32, BR)
	r(12, 16, 35, 35, BR)
	r(1, 7, 38, 39)
	r(6, 7, 40, 40, TU)
	lv.checkpoints.append(cell(3, 40))

	# --- 3. COPAS (ramas estrechas, techos de espinas: dosificar la carga) ---
	sign_at(6, 45, "CARGA LO JUSTO")
	r(9, 11, 43, 43, BR)
	r(8, 12, 52, 52)
	r(8, 12, 51, 51, TD)
	r(16, 18, 47, 47, BR)
	r(23, 25, 51, 51, BR)
	r(30, 32, 55, 55, BR)
	r(29, 38, 63, 63)
	r(29, 33, 62, 62, TD)
	r(22, 24, 58, 58, BR)
	r(12, 17, 60, 61)
	lv.checkpoints.append(cell(14, 62))

	# --- 4. HONGOS (impulso enorme: dirigirlo con la inclinación) ---
	sign_at(14, 66, "HONGOS = IMPULSO")
	r(20, 21, 58, 60)
	r(20, 21, 61, 61, MU)
	r(22, 29, 70, 70, BR)           # rama: el hongo te lanza a través y aterrizas encima
	r(35, 36, 66, 69)
	r(35, 36, 70, 70, MU)
	r(33, 38, 86, 86)
	r(33, 38, 85, 85, TD)           # techo: no salir recto del hongo
	r(27, 33, 80, 80, BR)
	r(15, 20, 83, 83, BR)
	r(2, 9, 85, 86)
	lv.checkpoints.append(cell(4, 87))

	# --- 5. LA CHIMENEA (pozo con repisas alternas; caer = volver abajo) ---
	sign_at(6, 91, "LA CHIMENEA")
	r(10, 11, 96, 112)              # pared izquierda
	r(20, 21, 90, 112)              # pared derecha
	r(12, 13, 89, 89)
	r(18, 19, 94, 94)
	r(12, 13, 99, 99)
	r(18, 19, 104, 104)
	r(12, 13, 109, 109)

	# --- CIMA ---
	r(22, 38, 113, 114)
	r(12, 18, 118, 118, BR)
	r(4, 9, 122, 122, BR)
	r(12, 27, 126, 127)
	lv.goal = cell(20, 128)
