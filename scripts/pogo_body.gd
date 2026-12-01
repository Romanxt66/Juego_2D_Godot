extends RefCounted
## Física pura del pogo (sin nodos), compartida por el jugador y por el solver.
## pos = punta del pogo (abajo-centro), en píxeles. y crece hacia abajo.

const LevelGrid := preload("res://scripts/level_grid.gd")
const T := LevelGrid.TILE

const GRAVITY := 700.0
const MAX_FALL := 380.0
const SMALL_BOUNCE := 168.0     # ~20 px de apex (2.5 tiles)
const BIG_BOUNCE := 292.0       # ~61 px de apex (7.5 tiles)
const MUSHROOM_BOUNCE := 370.0  # ~98 px de apex (12 tiles)
const CHARGE_TIME := 0.42       # s manteniendo para carga completa
const TILT_SPEED := 2.2         # rad/s
const TILT_RETURN := 1.6        # rad/s de vuelta a vertical sin input
const MAX_TILT := 0.5           # rad (~29°)
const AIR_ACCEL := 70.0         # control aéreo (pequeño, a propósito)
const MAX_VX := 150.0
const WALL_RESTITUTION := 0.45
const HALF_W := 3.0             # caja de colisión 6x16
const BODY_H := 16.0

enum { EV_BOUNCE = 1, EV_BIG = 2, EV_MUSHROOM = 4, EV_BONK = 8, EV_DIED = 16, EV_CEILING = 32 }

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var angle := 0.0
var charge := 0.0
var last_bounce_charge := 0.0


func reset_at(p: Vector2) -> void:
	pos = p
	vel = Vector2(0, -SMALL_BOUNCE)
	angle = 0.0
	charge = 0.0


func copy_from(o) -> void:
	pos = o.pos
	vel = o.vel
	angle = o.angle
	charge = o.charge


func bounce_speed(c: float) -> float:
	return lerpf(SMALL_BOUNCE, BIG_BOUNCE, c)


func step(lv, dt: float, dir: float, hold: bool) -> int:
	var ev := 0
	# inclinación
	if dir != 0.0:
		angle = clampf(angle + dir * TILT_SPEED * dt, -MAX_TILT, MAX_TILT)
	else:
		angle = move_toward(angle, 0.0, TILT_RETURN * dt)
	charge = minf(1.0, charge + dt / CHARGE_TIME) if hold else 0.0

	vel.x = clampf(vel.x + dir * AIR_ACCEL * dt, -MAX_VX, MAX_VX)
	vel.y = minf(vel.y + GRAVITY * dt, MAX_FALL)

	# eje X
	pos.x += vel.x * dt
	var x0 := int(floor((pos.x - HALF_W) / T))
	var x1 := int(floor((pos.x + HALF_W - 0.001) / T))
	var y0 := int(floor((pos.y - BODY_H) / T))
	var y1 := int(floor((pos.y - 0.001) / T))
	for ty in range(y0, y1 + 1):
		if vel.x > 0.0 and lv.is_solid(lv.get_cell(x1, ty)):
			pos.x = x1 * T - HALF_W - 0.01
			vel.x = -vel.x * WALL_RESTITUTION
			ev |= EV_BONK
			break
		elif vel.x < 0.0 and lv.is_solid(lv.get_cell(x0, ty)):
			pos.x = (x0 + 1) * T + HALF_W + 0.01
			vel.x = -vel.x * WALL_RESTITUTION
			ev |= EV_BONK
			break

	# eje Y
	var prev_bottom := pos.y
	pos.y += vel.y * dt
	x0 = int(floor((pos.x - HALF_W) / T))
	x1 = int(floor((pos.x + HALF_W - 0.001) / T))
	if vel.y > 0.0:
		var ty := int(floor((pos.y - 0.001) / T))
		var top := ty * T
		var landed := false
		var mushroom := false
		for tx in range(x0, x1 + 1):
			var c: int = lv.get_cell(tx, ty)
			if lv.is_solid(c) or (c == LevelGrid.BRANCH and prev_bottom <= top + 0.01):
				landed = true
				if c == LevelGrid.MUSHROOM:
					mushroom = true
		if landed:
			pos.y = top
			var spd := MUSHROOM_BOUNCE if mushroom else bounce_speed(charge)
			vel = Vector2(sin(angle), -cos(angle)) * spd
			last_bounce_charge = charge
			ev |= EV_BOUNCE
			if mushroom:
				ev |= EV_MUSHROOM
			elif charge > 0.6:
				ev |= EV_BIG
			charge = 0.0
	elif vel.y < 0.0:
		var ty := int(floor((pos.y - BODY_H) / T))
		for tx in range(x0, x1 + 1):
			if lv.is_solid(lv.get_cell(tx, ty)):
				pos.y = (ty + 1) * T + BODY_H
				vel.y = 0.0
				ev |= EV_CEILING
				break

	if touches_hazard(lv):
		ev |= EV_DIED
	return ev


## Caja de daño más pequeña que la de colisión (el jugador perdona, las espinas no).
func touches_hazard(lv) -> bool:
	var hurt := Rect2(pos.x - 2.0, pos.y - BODY_H + 2.0, 4.0, BODY_H - 3.0)
	var x0 := int(floor(hurt.position.x / T))
	var x1 := int(floor(hurt.end.x / T))
	var y0 := int(floor(hurt.position.y / T))
	var y1 := int(floor(hurt.end.y / T))
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			var c: int = lv.get_cell(tx, ty)
			if c == LevelGrid.THORN_UP:
				if hurt.intersects(Rect2(tx * T + 1, ty * T + 3, T - 2, T - 3)):
					return true
			elif c == LevelGrid.THORN_DOWN:
				if hurt.intersects(Rect2(tx * T + 1, ty * T, T - 2, T - 3)):
					return true
	return false
