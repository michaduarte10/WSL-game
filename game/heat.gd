extends RefCounted

const Config = preload("res://game/ride_config.gd")
const Profiles = preload("res://game/wave_profile.gd")
const Simulator = preload("res://game/ride_simulator.gd")
const Computer = preload("res://game/computer_rider.gd")
const Scoring = preload("res://game/scoring.gd")

const WAVE_CALL_SECONDS: float = 0.75
const REFERENCE_BAND: int = 7

var role: String = ""
var phase: String = ""
var seed: int = 101
var paused: bool = false
var playback_speed: float = 1.0
var wave_index: int = 0
var wave_limit: int = 8
var ride_index: int = 0
var ride_limit: int = 8
var priority: String = "player"
var rider: int = 0
var surfers: Array[Dictionary] = [
	{"name": "Niko Cruz", "country": "POR", "style": "Power turns", "color": Color("#E74E38")},
	{"name": "Kai Reed", "country": "AUS", "style": "Clean lines", "color": Color("#FFC44A")},
]
var wave: Dictionary = {}
var frame: Dictionary = {}
var message: String = ""
var last_record: Dictionary = {}
var reference: Dictionary = {}
var scores: Array = [[], []]
var records: Array[Dictionary] = []
var in_band_count: int = 0

var _sim: Simulator
var _computer: Computer
var _profiles: Array[Dictionary] = []
var _fixture: Array[Dictionary] = []
var _wait_time: float = 0.0
var _accumulator: float = 0.0
var _playback_tick: float = 0.0
var _playback_return: String = "judge_score"
var _player_passed: bool = false

func start(new_role: String, new_seed: int = 101) -> void:
	role = new_role
	seed = new_seed
	paused = false
	playback_speed = 1.0
	wave_index = 0
	ride_index = 0
	rider = 0
	priority = "player"
	in_band_count = 0
	scores = [[], []]
	records.clear()
	reference.clear()
	_accumulator = 0.0
	_sim = null
	_computer = null
	if role == "judge":
		_make_fixture()
		_open_judge_ride()
	else:
		_profiles = Profiles.opportunities(seed)
		_open_opportunity()

func tick(delta: float, up: bool = false, down: bool = false, trick: bool = false, kick: bool = false) -> void:
	if paused or delta <= 0.0:
		return
	match phase:
		"wave_call":
			_wait_time -= delta
			if _wait_time <= 0.0:
				_decide_opponent()
		"riding":
			_tick_ride(delta, up, down, trick, kick)
		"judge_replay":
			_tick_replay(delta)

func choose(take: bool, expected_index: int = -1) -> bool:
	if paused or phase != "choose_wave" or (expected_index >= 0 and expected_index != wave_index):
		return false
	if take:
		_start_ride(0)
	elif priority == "player":
		_player_passed = true
		phase = "wave_call"
		_wait_time = WAVE_CALL_SECONDS
		message = "You passed. Kai can take this wave."
	else:
		_finish_pass()
	return true

func advance() -> bool:
	if paused:
		return false
	if phase == "ride_result":
		wave_index += 1
		if wave_index >= wave_limit:
			phase = "results"
			message = "All eight opportunities are complete."
		else:
			_open_opportunity()
		return true
	if phase == "judge_feedback":
		ride_index += 1
		if ride_index >= ride_limit:
			phase = "results"
			message = "All eight rides are scored."
		else:
			_open_judge_ride()
		return true
	return false

func lock_score(tenths: int) -> bool:
	if paused or phase != "judge_score" or tenths < 0 or tenths > 100:
		return false
	var completed: Dictionary = _fixture[ride_index].duplicate()
	var center: int = completed["score"]
	var low: int = maxi(0, center - REFERENCE_BAND)
	var high: int = mini(100, center + REFERENCE_BAND)
	var in_band: bool = tenths >= low and tenths <= high
	var competitor: int = completed["surfer"]
	reference = {
		"center": center,
		"low": low,
		"high": high,
		"difference": tenths - center,
		"in_band": in_band,
		"reason": completed["feedback_reason"],
		"breakdown": completed["breakdown"],
	}
	if in_band:
		in_band_count += 1
	scores[competitor].append(tenths)
	completed["assigned_score"] = tenths
	completed["in_band"] = in_band
	records.append(completed)
	last_record = completed
	phase = "judge_feedback"
	message = "Score locked."
	return true

func replay() -> bool:
	if not phase in ["judge_replay", "judge_score", "judge_feedback"]:
		return false
	if phase != "judge_replay":
		_playback_return = phase
	_start_playback()
	return true

func set_paused(value: bool) -> void:
	paused = value

func set_playback_speed(value: float) -> void:
	playback_speed = 0.5 if value < 0.75 else 1.0

func standings() -> Dictionary:
	return Scoring.tally(scores)

func _open_opportunity() -> void:
	wave = _profiles[wave_index]
	priority = "player" if wave_index % 2 == 0 else "opponent"
	rider = 0 if priority == "player" else 1
	frame = Simulator.new(wave, rider).frame
	last_record = {}
	_player_passed = false
	if priority == "player":
		phase = "choose_wave"
		message = "You have first choice."
	else:
		phase = "wave_call"
		_wait_time = WAVE_CALL_SECONDS
		message = "Kai has first choice."

func _decide_opponent() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + wave_index * 1057
	var threshold: int = 60 + rng.randi_range(-5, 6)
	var can_take: bool = int(wave["potential"]) >= threshold or wave_index == 1
	if can_take:
		_start_ride(1)
	elif _player_passed:
		_finish_pass()
	else:
		phase = "choose_wave"
		rider = 0
		message = "Kai passed. The wave is yours to take."

func _finish_pass() -> void:
	last_record = {}
	phase = "ride_result"
	message = "Both surfers passed."

func _start_ride(competitor: int) -> void:
	rider = competitor
	_sim = Simulator.new(wave, rider)
	frame = _sim.frame
	_accumulator = 0.0
	phase = "riding"
	message = "Drop down to build speed." if rider == 0 else "Kai Reed is surfing this wave."
	if rider == 1:
		var style: String = "barrel" if wave["kind"] in ["barrel", "steep"] else "steady"
		_computer = Computer.new(seed + wave_index * 151, style)

func _tick_ride(delta: float, up: bool, down: bool, trick: bool, kick: bool) -> void:
	_accumulator += minf(delta, 0.25)
	while _accumulator + 0.0000001 >= Config.STEP and phase == "riding":
		_accumulator = maxf(0.0, _accumulator - Config.STEP)
		if rider == 0:
			_sim.step(up, down, trick, kick)
		else:
			var action: Dictionary = _computer.action(_sim)
			_sim.step(action["up"], action["down"], action["trick"], action["kick"])
		frame = _sim.frame
		if not _sim.outcome.is_empty():
			_finish_live_ride()

func _finish_live_ride() -> void:
	last_record = _scored_record(_sim, wave_index)
	var score: int = last_record["score"]
	scores[rider].append(score)
	last_record["assigned_score"] = score
	records.append(last_record)
	message = last_record["reason"]
	phase = "ride_result"

func _scored_record(sim: Simulator, id: int) -> Dictionary:
	var result: Dictionary = sim.record()
	result["ride_id"] = id
	result.merge(Scoring.score_ride(result))
	return result

func _make_fixture() -> void:
	var profiles: Array[Dictionary] = [
		Profiles.make(0, "face", 3.5, 72),
		Profiles.make(1, "steep", 6.5, 94),
		Profiles.make(2, "barrel", 5.5, 87),
		Profiles.make(3, "inside", 3.0, 58),
		Profiles.make(4, "steep", 6.0, 90),
		Profiles.make(5, "barrel", 5.5, 86),
		Profiles.make(6, "face", 4.0, 74),
		Profiles.make(7, "barrel", 6.0, 90),
	]
	var styles: Array[String] = ["careful", "miss", "barrel", "steady", "wipe", "barrel", "steady", "wipe"]
	_fixture.clear()
	for index in range(ride_limit):
		var sim := Simulator.new(profiles[index], index % 2)
		var computer := Computer.new(seed + index * 941, styles[index])
		while sim.outcome.is_empty():
			var action: Dictionary = computer.action(sim)
			sim.step(action["up"], action["down"], action["trick"], action["kick"])
		_fixture.append(_scored_record(sim, index))

func _open_judge_ride() -> void:
	var current: Dictionary = _fixture[ride_index]
	wave = current["wave"]
	rider = current["surfer"]
	reference = {}
	last_record = {
		"ride_id": current["ride_id"],
		"surfer": rider,
		"wave": wave,
		"frames": current["frames"],
		"events": current["events"],
		"outcome": current["outcome"],
		"reason": current["reason"],
	}
	_playback_return = "judge_score"
	_start_playback()

func _start_playback() -> void:
	phase = "judge_replay"
	paused = false
	_playback_tick = 0.0
	frame = last_record["frames"][0]
	message = "Watch the ride before scoring."

func _tick_replay(delta: float) -> void:
	var samples: Array = last_record["frames"]
	_playback_tick += delta * Config.TICKS_PER_SECOND * playback_speed
	var index: int = mini(floori(_playback_tick + 0.000001), samples.size() - 1)
	frame = samples[index]
	if index == samples.size() - 1:
		phase = _playback_return
		message = "Score the ride." if phase == "judge_score" else "Score locked."
