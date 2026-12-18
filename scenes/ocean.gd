extends Node2D

const SKY = preload("res://assets/coast.png")
const WHITE = Color("#fff9e2")
const FOAM = Color("#c2f4e3")
const SUIT = Color("#06283b")
const SKIN = Color("#ae563a")
const PALETTE = [Color("#ff492e"), Color("#ffca3f")]

var time := 0.0
var frame := {}
var jersey_index := 0
var attract := true
var spray: Array[Vector3] = []
var streaks: Array[Vector3] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 783
	for i in range(410):
		spray.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
	for i in range(300):
		streaks.append(Vector3(rng.randf(), rng.randf(), rng.randf()))

func display(sample: Dictionary, jersey: int, menu: bool) -> void:
	attract = menu
	frame = sample
	jersey_index = jersey
	if not menu:
		time = float(sample.get("tick", 0)) / 60.0
	queue_redraw()

func _process(delta: float) -> void:
	if attract:
		time += delta
		queue_redraw()

func _crest(x: float, lip: float) -> float:
	var d := x - lip
	return 208.0 + 0.00021 * d * d + 6.0 * sin(x * 0.012 + time * 1.7) + 2.8 * cos(x * 0.025 + time * 2.6)

func _face(lip: float) -> void:
	var sea := PackedVector2Array()
	var colors := PackedColorArray()
	for x in range(-16, 1313, 16):
		sea.append(Vector2(x, _crest(x, lip)))
		var edge := smoothstep(lip + 50, lip + 700, x)
		colors.append(Color("#79e5c7").lerp(Color("#25afa9"), edge))
	sea.append(Vector2(1312, 740))
	sea.append(Vector2(-16, 740))
	colors.append(Color("#032942"))
	colors.append(Color("#03354b"))
	draw_polygon(sea, colors)
	for k in range(12):
		var path := PackedVector2Array()
		var level := 0.11 + 0.065 * k
		for x in range(-16, 1313, 16):
			var y := lerpf(_crest(x, lip), 730, level)
			path.append(Vector2(x, y + sin(time * 2 + x / 43.0 + k) * 5))
		path.append(Vector2(1312, 740))
		path.append(Vector2(-16, 740))
		draw_colored_polygon(path, Color(0.0, 0.12, 0.235, 0.085))
	for stripe in streaks:
		var x := fposmod(stripe.x * 1490 - time * (61 + stripe.y * 85), 1490) - 125
		var y := lerpf(_crest(x, lip) + 8, 719, stripe.y)
		var d := 9 + 103 * stripe.z
		var end := Vector2(x + d, y + (_crest(x + d, lip) - _crest(x, lip)) * (1.0 - stripe.y))
		var ink := Color(0.67, 1, 0.85, 0.10 + 0.20 * stripe.z)
		draw_line(Vector2(x, y), end, ink, 0.65 + stripe.y * 2.3, true)
	for i in range(37):
		var start := lip + 125 + i * 27.0 + 7 * sin(i * 5.3 + time)
		var crest := _crest(start, lip)
		var t := fposmod(i * 0.61 + time * 0.21, 1.0)
		var line := PackedVector2Array()
		for j in range(9):
			var s := t * 0.8 + j / 50.0
			line.append(Vector2(start - 92 * sin(s * PI), crest + 330 * s * s))
		draw_polyline(line, Color(0.52, 1.0, 0.87, 0.24 * (1 - t)), 1.8, true)

func _curl(lip: float, hollow: bool) -> void:
	var top := _crest(lip, lip)
	var radius := 177.0 if hollow else 139.0
	var center := Vector2(lip + 18, top + radius)
	# Concentric curves darken the inside wall of the tube.
	for i in range(16):
		var r := radius - 5.0 - i * 4.0
		draw_arc(center, r, 1.68 + i * 0.02, 4.76 - i * 0.017, 52, Color(0.004, 0.17, 0.25, 0.48 - i * 0.03), 5, true)
	var wall := PackedVector2Array([Vector2(-20, top - 4)])
	for i in range(47):
		var a := lerpf(1.5 * PI, 0.5 * PI, i / 46.0)
		wall.append(center + Vector2.from_angle(a) * radius)
	wall.append(Vector2(-20, center.y + radius + 22))
	draw_colored_polygon(wall, Color("#0a7083"))
	for j in range(3):
		var edge := PackedVector2Array()
		for i in range(55):
			var a := lerpf(4.83, 1.55, i / 54.0)
			var r := radius - 7 + j * 13 + 3 * sin(i + time * 5)
			edge.append(center + Vector2.from_angle(a) * r)
		draw_polyline(edge, [Color("#9fe4d8"), Color("#e6f8e2"), Color("#67c8c0")][j], 11, true)
	for p in spray:
		var age := fposmod(p.x + time * 0.36, 1.0)
		var x := lip + 39.0 - age * (lip + 120.0)
		var floor_y := top + radius * 2 + 34 * sin(age * 5)
		var y := lerpf(top + 10, floor_y, p.y)
		# Clip the foam to the back of the curling lip.
		if x > center.x - sqrt(maxf(0, radius * radius - pow(y - center.y, 2))):
			continue
		var tint := Color("#218d9c").lerp(FOAM, 1.0 - p.y)
		var size := 6 + 26 * p.z
		draw_circle(Vector2(x, y), size, tint)
		draw_arc(Vector2(x, y), size, 3.2, 4.95, 10, Color(WHITE, 0.35), 2.5, true)
		draw_circle(Vector2(x + 0.8 * size, y - size), 1.2 + 2.2 * p.x, Color(FOAM, 0.82))
	for i in range(90):
		var x := lip - i * 11.0
		var y := top + 11 * sin(i * 0.31 + time * 3) + 6 * cos(i + time * 2)
		draw_circle(Vector2(x, y + 9), 13 + 6 * cos(i * 3.2), FOAM)
		draw_circle(Vector2(x, y - 2), 8 + 5 * sin(i + 0.3), WHITE)
	for i in range(50):
		var x := lip + i * 19.0
		var y := _crest(x, lip)
		var width := maxf(0.5, 6 - i * 0.17)
		draw_line(Vector2(x, y), Vector2(x + 20, _crest(x + 20, lip)), FOAM, width, true)
	for dot in spray:
		var age := fposmod(dot.z + time * 0.72, 1.0)
		var x := lip + 135 - dot.x * 590 - age * 95
		var y := _crest(x, lip) - 120 * dot.y * age * (1.1 - age) * 2.2
		draw_circle(Vector2(x, y), 0.6 + 3.8 * dot.y * (1 - age), Color(WHITE, 0.85 - 0.48 * age))

func _splash(origin: Vector2, height: float, direction: float) -> void:
	for i in range(116):
		var point := spray[i]
		var phase := fposmod(point.x + time * 1.75, 1.0)
		var pos := origin + Vector2(direction * phase * (45 + 176 * point.z), -height * point.y * phase * (1.0 - phase) * 4.0)
		var size := (1.0 - phase) * (1.0 + point.y * 4.0)
		draw_circle(pos, size, Color(WHITE, 0.92 - phase * 0.6))

func _limb(points: Array, color: Color, width: float) -> void:
	draw_polyline(PackedVector2Array(points), color, width, true)
	for point in points:
		draw_circle(point, width * 0.49, color, true, -1.0, true)

func _surfer(board: Vector2, turn: float, crouch: float, fallen: bool) -> void:
	var jersey: Color = PALETTE[jersey_index]
	var scale_factor := 1.36 if attract else 1.03
	var rotation := turn * 0.37 + 0.016 * sin(time * 7)
	draw_set_transform(board, rotation if not fallen else -0.91, Vector2.ONE * scale_factor)
	var board_shape := PackedVector2Array([Vector2(-70, -2), Vector2(-40, 0), Vector2(33, -2),
			Vector2(68, -9), Vector2(81, -15), Vector2(69, -5), Vector2(38, 4),
			Vector2(-43, 7), Vector2(-66, 4)])
	draw_colored_polygon(board_shape, WHITE)
	draw_line(Vector2(-35, 5), Vector2(38, 2), jersey, 3.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-43, 4), Vector2(-55, 17), Vector2(-30, 5)]), SUIT)
	if fallen:
		draw_set_transform(board + Vector2(-88, -16), -1.12, Vector2.ONE)
	var hip := Vector2(-12 - 6 * turn, -46 + 18 * crouch)
	var chest := hip + Vector2(12 + crouch * 20 + turn * 11, -34 + 13 * crouch)
	var head := chest + Vector2(10, -16)
	var front_knee := Vector2(30 + crouch * 9, -31 + crouch * 12)
	var rear_knee := Vector2(-5 - 8 * turn, -21 + crouch * 6)
	var rear_foot := Vector2(-36, -4)
	var front_foot := Vector2(27, -5)
	_limb([rear_foot, rear_knee, hip], SUIT, 11)
	_limb([hip, front_knee, front_foot], SUIT, 12)
	_limb([hip + Vector2(0, -2), front_knee], Color("#144857"), 9)
	_limb([rear_foot, rear_foot + Vector2(10, 0)], SKIN, 6)
	_limb([front_foot, front_foot + Vector2(10, 0)], SKIN, 6)
	var reach := chest + Vector2(36, 1 + 16 * crouch - 18 * turn)
	_limb([chest, reach, reach + Vector2(21, -6)], SKIN, 7)
	_limb([chest, chest.lerp(reach, 0.46)], jersey.darkened(0.2), 10)
	_limb([hip, chest], jersey, 24)
	_limb([hip + Vector2(-5, 0), chest + Vector2(-6, 0)], jersey.darkened(0.22), 6)
	_limb([hip + Vector2(-7, 2), hip + Vector2(7, 5)], SUIT, 10)
	_limb([chest + Vector2(4, -2), head], SKIN, 10)
	draw_circle(head, 11.0, SKIN, true, -1.0, true)
	draw_circle(head + Vector2(-3, -5), 10.8, SUIT, true, -1.0, true)
	draw_circle(head + Vector2(-10, -2), 6.3, SUIT)
	draw_arc(head, 11, 4.9, 6.15, 12, Color("#ffb674"), 2, true)
	var elbow := chest + Vector2(-26, 13 + 15 * crouch + 12 * turn)
	var hand := elbow + Vector2(-24 + 14 * crouch, -5 + 13 * crouch)
	_limb([chest, elbow, hand], SKIN, 8)
	_limb([chest, chest.lerp(elbow, 0.62)], jersey.lightened(0.12), 11)
	draw_line(chest + Vector2(-8, -5), chest + Vector2(-17, 0), WHITE, 3, true)
	draw_set_transform(Vector2.ZERO)

func _height_y(level: float) -> float:
	return 541.0 - level * 263.0

func _draw() -> void:
	draw_texture(SKY, Vector2.ZERO)
	var height := float(frame.get("height", 0.42))
	var gap := float(frame.get("gap", 0.44))
	var hollow: bool = frame.get("section", "") == "barrel"
	var x := 600 + 230 * gap + float(frame.get("progress", 0)) * 100
	var lip := x - 12 - gap * 442
	if attract:
		x = 904 + sin(time * 0.94) * 53
		height = 0.44 + 0.21 * sin(time * 1.24)
		lip = 777 + sin(time * 0.84) * 22
	elif hollow:
		lip += 108
	_face(lip)
	_curl(lip, hollow)
	var board := Vector2(x, _height_y(height) + 2 * cos(time * 6.2))
	var turning: String = frame.get("trick", "")
	var turn := -0.44 * cos(time * 1.24) if attract else 0.0
	var sweep := sin(float(frame.get("turn_phase", 0.0)) * PI)
	if turning == "carve":
		turn = 0.91 * sweep
	elif turning == "snap":
		turn = -1.4 * sweep
	if frame.get("outcome") == "Kick-out":
		turn = -1.0
	var fallen: bool = frame.get("outcome") == "Wipeout"
	if not attract and not fallen and frame.get("outcome", "").is_empty():
		for edge in [float(frame["high"]), float(frame["low"])]:
			var y := _height_y(edge)
			var color := WHITE if height <= float(frame["high"]) and height >= float(frame["low"]) else Color("#ff8355")
			draw_dashed_line(Vector2(x - 134, y), Vector2(x + 178, y), Color(SUIT, 0.65), 4, 14)
			draw_dashed_line(Vector2(x - 134, y), Vector2(x + 178, y), color, 2.1, 14)
	var tail := board + Vector2(-53, 0)
	for i in range(7):
		var end := tail + Vector2(-240 - 75 * sin(i * 3 + time), 7 * i - 16 + 28 * cos(time * 1.24))
		draw_line(end, tail, Color(FOAM, 0.16 + 0.04 * i), 1.5 + i * 0.7, true)
	_splash(tail, 40 + 125 * absf(turn), -1)
	_surfer(board, turn, 1.0 if frame.get("tucked", false) else 0.14 + 0.12 * sin(time * 4), fallen)
	if fallen:
		_splash(board + Vector2(-73, 1), 108, 1)
	for i in range(5):
		var water := PackedVector2Array()
		for xx in range(-8, 1306, 12):
			water.append(Vector2(xx, 564 + 34 * i + 12 * sin(xx * 0.012 + i * 5 + time * 1.4) + 5 * sin(xx * 0.04 - time * 2)))
		draw_polyline(water, Color("#5bd5c25b"), 2.0 + i * 0.4, true)
