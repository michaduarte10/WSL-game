extends RefCounted

const NAMES: Dictionary = {
	"face": "Open face",
	"steep": "Steep section",
	"barrel": "Barrel",
}

const LINES: Dictionary = {
	"face": Vector2(0.13, 0.87),
	"steep": Vector2(0.24, 0.81),
	"barrel": Vector2(0.29, 0.68),
}

static func make(id: int, kind: String, height: float, potential: int) -> Dictionary:
	var types: Array[String] = ["face", "steep", "face"]
	var boundaries: Array[float] = [0.0, 0.41, 0.70, 1.0]
	var duration: float = 6.9
	var lip_speed: float = 0.119
	match kind:
		"barrel":
			types = ["face", "barrel", "face"]
			boundaries = [0.0, 0.42, 0.78, 1.0]
			duration = 7.6
			lip_speed = 0.135
		"steep":
			types = ["face", "steep", "barrel"]
			boundaries = [0.0, 0.34, 0.68, 1.0]
			duration = 7.7
			lip_speed = 0.141
		"inside":
			types = ["face", "steep", "face"]
			duration = 5.9
			lip_speed = 0.135

	var sections: Array[Dictionary] = []
	for index in range(types.size()):
		var type: String = types[index]
		var line: Vector2 = LINES[type]
		sections.append({
			"type": type,
			"name": NAMES[type],
			"start": boundaries[index],
			"end": boundaries[index + 1],
			"low": line.x,
			"high": line.y,
		})

	var names: Dictionary = {
		"face": "Clean open face",
		"barrel": "Hollow peak",
		"steep": "Steep set wave",
		"inside": "Inside runner",
	}
	return {
		"id": id,
		"kind": kind,
		"name": names[kind],
		"height": height,
		"potential": potential,
		"sections": sections,
		"lip_speed": lip_speed,
		"duration": duration,
	}

static func opportunities(seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var profiles: Array[Dictionary] = [
		make(0, "face", 3.5, 72),
		make(1, "face", 4.0, 75),
	]
	var choices: Array[String] = ["inside", "barrel", "steep", "face"]
	var figures: Dictionary = {
		"inside": Vector2(3.0, 58),
		"barrel": Vector2(5.5, 87),
		"steep": Vector2(6.5, 94),
		"face": Vector2(4.0, 76),
	}
	for index in range(2, 8):
		var kind: String = choices[(index - 2 + rng.randi_range(0, 2)) % choices.size()]
		if index == 6:
			kind = "steep"
		var shape: Vector2 = figures[kind]
		profiles.append(make(index, kind, shape.x, int(shape.y) + rng.randi_range(-3, 3)))
	return profiles
