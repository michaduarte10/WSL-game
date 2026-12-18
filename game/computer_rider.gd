extends RefCounted

const Simulator = preload("res://game/ride_simulator.gd")

var strategy: String
var _timing: float

func _init(seed: int, style: String = "steady") -> void:
	strategy = style
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_timing = rng.randf_range(-0.035, 0.065)

func action(sim: Simulator) -> Dictionary:
	var frame: Dictionary = sim.frame
	var current_type: String = frame["section"]
	var current_index: int = frame["section_index"]
	var sections: Array = sim.wave["sections"]
	var part: Dictionary = sections[current_index]
	var next_type: String = ""
	if current_index + 1 < sections.size():
		next_type = sections[current_index + 1]["type"]
	var local: float = inverse_lerp(float(part["start"]), float(part["end"]), sim.progress)
	var speed: float = sim.speed
	var height: float = sim.height
	var up: bool = false
	var down: bool = false
	var trick: bool = false
	var kick: bool = false

	if strategy == "wipe" and sim.progress > 0.35:
		return {"up": true, "down": false, "trick": false, "kick": false}
	if strategy == "miss" and sim.progress > 0.04:
		return {"up": false, "down": true, "trick": false, "kick": false}

	match current_type:
		"barrel":
			trick = true
			down = height > 0.53 or (speed < 57.0 and height > 0.36)
			up = height < 0.42 and speed > 68.0
		"steep":
			down = (speed < 49.0 and height > 0.38) or height > 0.70
			up = not down and height < 0.57 and speed > 50.0
			trick = local > 0.27 + _timing and height > 0.53 and speed >= 48.0
			if next_type == "barrel" and strategy == "barrel":
				trick = false
		_:
			var desired_speed: float = 63.0 if next_type == "barrel" else 53.0
			down = (speed < desired_speed and height > 0.34) or height > 0.71
			up = not down and height < 0.44 and speed > 55.0
			trick = local > 0.18 + _timing and speed >= 50.0
			if next_type == "barrel":
				trick = false

	if strategy == "careful" and sim.progress > 0.49:
		kick = true
	return {"up": up, "down": down, "trick": trick, "kick": kick}
