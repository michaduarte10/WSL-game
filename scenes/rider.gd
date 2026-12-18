extends Node2D
## Orthographic articulated rider. All positions are relative to the board centre.
## Poses depend only on the sampled frame, including when seeking in a replay.

const ATLAS := preload("res://assets/rider/athletes.svg")
const DENSITY := 6.0
const REAR := Vector2(-47, -11.5)
const LEAD := Vector2(26, -10.5)
const FAR := Color(0.82, 0.87, 0.93)
const CLEAR := Color.WHITE

var _angle := 0.0
var _tuck := 0.0
var _fall := false
var _kit := 0
var _clock := 0.0
var _turn := 0.0
var _body := Transform2D.IDENTITY

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func display(board: Vector2, angle: float, crouch: float, fallen: bool, jersey: int,
		scale_factor: float, time: float, turn: float) -> void:
	position = board
	rotation = angle
	scale = Vector2.ONE * scale_factor
	_angle = angle
	_tuck = clampf(crouch, 0, 1)
	_fall = fallen
	_kit = clampi(jersey, 0, 1)
	_clock = time
	_turn = turn
	queue_redraw()

# The SVG uses a sixfold pixel density. The pivot for each atlas region is the
# anatomical joint in local design units. Limb lengths include foreshortening.
func _part(rect: Rect2, pivot: Vector2, at: Vector2, tilt := 0.0,
		size := Vector2.ONE, color := CLEAR) -> void:
	draw_set_transform_matrix(_body * Transform2D(tilt, size, 0, at))
	draw_texture_rect_region(ATLAS, Rect2(-pivot, rect.size),
			Rect2(rect.position * DENSITY, rect.size * DENSITY), color)

func _board() -> void:
	_part(Rect2(191, 112, 128, 24), Vector2(64, 12), Vector2(-5, 6), -0.035,
			Vector2(1.35, 0.78), Color(1, 1, 1, 0.78))
	_part(Rect2(0, 88, 190, 48), Vector2(92, 22), Vector2.ZERO)

func _leash() -> void:
	var cuff := _body * REAR
	var anchor := Vector2(-77, -6)
	var path := PackedVector2Array()
	var slack := 0.32 if _fall else 1.0
	var tail_tangent := anchor + Vector2(-14, -10) * slack
	var ankle_tangent := cuff + Vector2(-21, -16 + 6 * sin(_clock * 2.7)) * slack
	for i in range(25):
		path.append(anchor.bezier_interpolate(tail_tangent, ankle_tangent, cuff, i / 24.0))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_polyline(path, Color("#101822de"), 0.9, true)

func _leg(hip: Vector2, knee: Vector2, ankle: Vector2, far: bool) -> void:
	var x := 64 if far else 0
	var tint := FAR if far else CLEAR
	var shin := ankle - knee
	var thigh := knee - hip
	_part(Rect2(240, 32, 38, 31), Vector2(12, 16), ankle + Vector2(0, 4), -0.03,
			Vector2(1.0 if far else 0.84, 1), tint)
	var tilt := Vector2.DOWN.angle_to(shin)
	_part(Rect2(148 + x, 0, 28, 64), Vector2(14, 10), knee, tilt,
			Vector2(1.0, shin.length() / 35.0), tint)
	if not far:
		draw_set_transform_matrix(_body * Transform2D(tilt, ankle))
		draw_rect(Rect2(-5.3, -5, 10.6, 5), Color("#050c19"))
		draw_line(Vector2(-4, -4), Vector2(4, -4), Color("#dfe4cd"), 0.65, true)
	_part(Rect2(112 + x, 0, 36, 64), Vector2(18, 14), hip,
			Vector2.DOWN.angle_to(thigh), Vector2(1, thigh.length() / 40.0), tint)

func _arms(joint: Vector2, leading: bool) -> void:
	var bob := sin(_clock * 3.1 + (0.0 if leading else 1.7)) * 0.061
	if leading:
		var reach := 0.07 + 0.49 * _tuck - 0.60 * _turn + bob - 0.13 * _kit
		if _fall:
			reach = -0.64
		var forearm := reach - 0.36 - 0.20 * _turn
		var elbow := joint + Vector2.from_angle(reach) * 32.0
		var hand := elbow + Vector2.from_angle(forearm) * 29.0
		_part(Rect2(224, 88, 32, 24), Vector2(9, 12), hand, forearm + 0.33)
		_part(Rect2(224, 64, 48, 24), Vector2(9, 12), elbow, forearm)
		_part(Rect2(112 + _kit * 56, 64, 56, 24), Vector2(11, 12), joint, reach)
	else:
		var reach := -0.57 - _tuck * 0.37 - _turn * 0.48 + bob + 0.12 * _kit
		if _fall:
			reach = 0.51
		var forearm := reach + 0.40 + 0.17 * _turn
		var elbow := joint - Vector2.from_angle(reach) * 32.0
		var hand := elbow - Vector2.from_angle(forearm) * 29.0
		_part(Rect2(192, 88, 32, 24), Vector2(23, 12), hand, forearm - 0.36)
		_part(Rect2(272, 64, 48, 24), Vector2(38, 12), elbow, forearm)
		_part(Rect2(_kit * 56, 64, 56, 24), Vector2(43, 12), joint, reach)

func _draw() -> void:
	_body = Transform2D.IDENTITY
	_board()
	if _fall:
		_body = Transform2D(-0.88 - _angle, Vector2(-90, -11).rotated(-_angle))
	_leash()
	var pressure := minf(1, absf(_turn))
	var flex := minf(1, _tuck + pressure * 0.32)
	var sway := sin(_clock * 3.45) * 1.4
	var hip := Vector2(-13 - 7 * flex - 4 * _turn, -67 + 24 * flex + sway)
	var lean := 0.43 + 0.58 * flex + _turn * 0.08 - _angle * 0.48 + 0.015 * sway
	var rear_knee := Vector2(-17 + 5 * flex - 5 * _turn, -34 + 11 * flex)
	var front_knee := Vector2(31 + 1.6 * _turn, -46 + 2 * flex)
	if _fall:
		hip = Vector2(-9, -53)
		rear_knee = Vector2(-38, -40)
		front_knee = Vector2(33, -45)
		lean = -0.10
	_leg(hip + Vector2(8, 0), front_knee, LEAD, true)
	_part(Rect2(240, 0, 48, 32), Vector2(24, 16), hip, lean * 0.23)
	_leg(hip - Vector2(6, 1), rear_knee, REAR, false)
	_arms(hip + Vector2(12, -38).rotated(lean), true)
	var collar := hip + Vector2(3, -46).rotated(lean)
	var head := collar + Vector2(5.5, -5.7)
	_part(Rect2(258, 88, 24, 24), Vector2(12, 16), collar, 0.47)
	_part(Rect2(_kit * 56, 0, 56, 64), Vector2(28, 52), hip, lean)
	_part(Rect2(288, 32 * _kit, 32, 32), Vector2(14, 23), head, 0.10 - _angle * 0.7 - _turn * 0.1)
	_arms(hip + Vector2(-11, -41).rotated(lean), false)
