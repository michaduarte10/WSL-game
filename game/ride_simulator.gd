extends RefCounted

const Config = preload("res://game/ride_config.gd")

var config: Config = Config.new()
var wave: Dictionary
var surfer: int
var frame: Dictionary = {}
var frames: Array[Dictionary] = []
var events: Array[Dictionary] = []
var progress: float = 0.0
var height: float
var speed: float
var gap: float
var section_index: int = 0
var ticks: int = 0
var line_ticks: int = 0
var outside_for: float = 0.0
var outcome: String = ""
var reason: String = ""
var _cooldown: float = 0.0
var _last_trick: String = ""
var _barrel_time: float = 0.0
var _barrel_attempt: bool = false
var _barrel_quality: float = 0.0
var _trick_held: bool = false
var _trick_landed: bool = false
var _tucked: bool = false
var _trim: float = 0.0
var _compression: float = 0.0
var _travel: float = 0.0

func _init(profile: Dictionary, competitor: int) -> void:
	wave = profile
	surfer = competitor
	height = config.starting_height
	speed = config.starting_speed
	gap = config.starting_gap
	_capture()

func step(up: bool, down: bool, trick: bool, kick: bool) -> void:
	if not outcome.is_empty():
		return

	ticks += 1
	if kick:
		_finish("Kick-out", "Kicked out and banked the ride.")
		_capture()
		return

	var section: Dictionary = wave["sections"][section_index]
	var step_seconds: float = Config.STEP
	_cooldown = maxf(0.0, _cooldown - step_seconds)
	var low: float = section["low"]
	var high: float = section["high"]
	var type: String = section["type"]
	var movement: float = float(up) - float(down)
	_trim = lerpf(_trim, movement, 0.18)
	height = clampf(height + movement * step_seconds * (config.climb_rate if movement > 0 else config.drop_rate), 0.0, 1.0)
	if movement < 0:
		speed += config.drop_power * step_seconds
	elif movement > 0:
		speed -= config.climb_cost * step_seconds
	elif type == "face" and height >= lerpf(low, high, 0.27) and height <= lerpf(low, high, 0.73):
		speed += config.pocket_push * step_seconds
	speed = clampf(speed - config.drag * step_seconds, 0.0, 100.0)
	var in_line: bool = height >= low and height <= high

	if type == "barrel":
		_update_barrel(trick, in_line, low, high)
	elif trick and not _trick_held and _cooldown <= 0.0 and not _trick_landed:
		_attempt_turn(type, in_line, low, high)

	_trick_held = trick
	_update_gap_and_line(in_line, type)
	_travel += (135.0 + speed * 1.05) * Config.STEP
	if gap <= 0.0 or outside_for >= config.safe_line_grace:
		_finish("Wipeout", "The lip caught you." if gap <= 0.0 else "You left the safe line.")
		_capture()
		return

	progress = clampf(float(ticks) * step_seconds / float(wave["duration"]), 0.0, 1.0)
	var boundary: float = section["end"]
	if progress >= boundary:
		_exit_section(type)
		if progress >= 1.0:
			_finish("Completed", "Clean exit at the end of the wave.")
		else:
			section_index += 1
			_trick_landed = false
			_last_trick = ""

	_capture()

func _update_gap_and_line(in_line: bool, type: String) -> void:
	var lip_speed: float = wave["lip_speed"]
	if type == "barrel":
		lip_speed += 0.023
	gap = clampf(gap + (speed * config.speed_to_gap - lip_speed) * Config.STEP, 0.0, 1.0)
	if in_line:
		outside_for = maxf(outside_for - Config.STEP * 1.5, 0.0)
		if speed >= 29.0:
			line_ticks += 1
	else:
		outside_for += Config.STEP

func _attempt_turn(type: String, in_line: bool, low: float, high: float) -> void:
	var snap: bool = type == "steep"
	var threshold: float = config.snap_speed if snap else config.carve_speed
	var move: String = "snap" if snap else "carve"
	_cooldown = config.move_cooldown

	if not in_line or speed < threshold or (snap and height < low + (high - low) * 0.49):
		var failure: String = "More speed needed" if speed < threshold else "Missed the line"
		_add_event(move, failure, false, 0.0)
		return

	var target: float = lerpf(low, high, 0.66 if snap else 0.54)
	var line_quality: float = 1.0 - clampf(absf(height - target) * 2.3, 0.0, 0.45)
	var speed_quality: float = clampf((speed - threshold) / 40.0, 0.0, 1.0)
	var quality: float = clampf(line_quality * 0.72 + speed_quality * 0.28, 0.0, 1.0)
	_add_event(move, "Snap landed" if snap else "Carve landed", true, quality)
	speed -= config.snap_cost if snap else config.carve_cost
	_trick_landed = true
	_last_trick = move

func _update_barrel(trick: bool, in_line: bool, low: float, high: float) -> void:
	var enough_speed: bool = speed >= config.barrel_speed if not _tucked else speed >= config.barrel_speed - 7.0
	if trick and in_line and enough_speed:
		_tucked = true
		_barrel_attempt = true
		_barrel_time += Config.STEP
		var center: float = (low + high) * 0.5
		_barrel_quality += clampf(1.0 - absf(height - center) * 2.6, 0.0, 1.0) * Config.STEP
	else:
		if trick:
			_barrel_attempt = true
		_tucked = false
		_barrel_time = 0.0
		_barrel_quality = 0.0

func _exit_section(type: String) -> void:
	if type != "barrel":
		return
	if _barrel_time >= config.barrel_hold:
		var quality: float = clampf(_barrel_quality / _barrel_time, 0.0, 1.0)
		_add_event("barrel", "Clean barrel exit", true, quality)
	elif _barrel_attempt:
		_add_event("barrel", "No clean barrel exit", false, 0.0)
	_barrel_attempt = false
	_tucked = false
	_barrel_time = 0.0
	_barrel_quality = 0.0

func _finish(result: String, explanation: String) -> void:
	if _barrel_attempt:
		_add_event("barrel", "No clean barrel exit", false, 0.0)
	outcome = result
	reason = explanation
	_tucked = false
	_add_event("exit", result, result != "Wipeout", 0.0)

func _add_event(move: String, label: String, success: bool, quality: float) -> void:
	events.append({"tick": ticks, "move": move, "label": label, "success": success, "quality": quality})

func _capture() -> void:
	# Record visual state on simulation ticks so replays don't depend on the
	# rate at which the renderer happened to see input or section changes.
	_compression = lerpf(_compression, float(_tucked), 0.26)
	var hollow := 0.0
	for part: Dictionary in wave["sections"]:
		if part["type"] == "barrel":
			var start: float = part["start"]
			var end: float = part["end"]
			hollow = smoothstep(start - 0.068, start + 0.047, progress)
			if end < 1.0:
				hollow *= 1.0 - smoothstep(end - 0.04, end + 0.065, progress)
			break
	var section: Dictionary = wave["sections"][section_index]
	var type: String = section["type"]
	var action: String = "Carve"
	var cue: String = "Tap Space at 30+ speed."
	if type == "steep":
		action = "Snap"
		cue = "Climb above the line's center. Tap Space at 45+ speed."
	elif type == "barrel":
		action = "Tuck"
		cue = "Enter the marked line at 55+ speed. Hold Space to exit."

	if _tucked:
		cue = "Hold Space through the barrel exit."
	elif _trick_landed:
		cue = "Move landed. Get set for the next section."
	elif not events.is_empty() and not events.back()["success"] and ticks - int(events.back()["tick"]) < 40:
		cue = str(events.back()["label"]) + ". Try again."
	if outside_for > config.safe_line_grace * 0.38:
		cue = "Return to the safe line."
	elif gap < 0.14:
		cue = "The lip is gaining. Drop to build speed."
	if not outcome.is_empty():
		cue = reason

	frame = {
		"tick": ticks,
		"progress": progress,
		"height": height,
		"speed": speed,
		"gap": gap,
		"section_index": section_index,
		"section": type,
		"low": section["low"],
		"high": section["high"],
		"action": action,
		"cue": cue,
		"outcome": outcome,
		"trick": _last_trick if _cooldown > config.move_cooldown - 0.3 else "",
		"turn_phase": clampf((config.move_cooldown - _cooldown) / 0.3, 0.0, 1.0),
		"tucked": _tucked,
		"trim": _trim,
		"compression": _compression,
		"travel": _travel,
		"hollow": hollow,
		"feet": wave["height"],
	}
	frames.append(frame)

func record() -> Dictionary:
	return {
		"surfer": surfer,
		"wave": wave,
		"outcome": outcome,
		"reason": reason,
		"events": events,
		"frames": frames,
		"safe_ticks": line_ticks,
		"tick_count": ticks,
	}
