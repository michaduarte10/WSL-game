extends SceneTree

const Heat = preload("res://game/heat.gd")
const Scoring = preload("res://game/scoring.gd")
const Profiles = preload("res://game/wave_profile.gd")
const Simulator = preload("res://game/ride_simulator.gd")
const STEP: float = 1.0 / 60.0

var failures: int = 0

func _initialize() -> void:
	_test_scoring()
	_test_clock()
	_test_controls()
	_test_live_heat()
	_test_judging()
	if failures == 0:
		print("Passed model checks: scoring, live heat, judge replay, and controls.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func _test_scoring() -> void:
	_check(Scoring.tally([[], []])["counting"] == [[0, 0], [0, 0]], "missing rides count as zero")
	_check(Scoring.tally([[57], []])["totals"] == [57, 0], "one-ride score is preserved")
	_check(Scoring.tally([[81, 59], [72, 68]])["winner"] == 0, "highest ride wins a tied heat total")
	_check(Scoring.tally([[74, 57, 44], [57, 74, 39]])["winner"] == 0, "countback considers all remaining rides")
	_check(Scoring.tally([[70, 50], [50, 70, 0]])["winner"] == -1, "identical sorted scores are a draw")
	_check(Scoring.tally([[48, 65, 65], []])["counting_indices"] == [[1, 2], []], "counting entries identify the original scores")
	var record: Dictionary = {
		"events": [{"move": "carve", "quality": 1.0, "success": true}],
		"outcome": "Completed",
		"safe_ticks": 90,
		"tick_count": 90,
		"reason": "",
	}
	_check(Scoring.score_ride(record)["score"] == 67, "clean carve uses the common rubric")
	record["outcome"] = "Wipeout"
	_check(Scoring.score_ride(record)["score"] == 42, "a wipeout reduces execution and flow")
	record["events"] = []
	_check(Scoring.score_ride(record)["score"] == 0, "a ride without a landed move scores zero")

func _test_clock() -> void:
	var sixty := Heat.new()
	var thirty := Heat.new()
	sixty.start("surfer", 123)
	thirty.start("surfer", 123)
	sixty.choose(true)
	thirty.choose(true)
	for count in range(120):
		sixty.tick(STEP, false, count < 30, count == 50)
	for count in range(60):
		thirty.tick(STEP * 2.0, false, count < 15, count == 25)
	_check(sixty.frame == thirty.frame, "fixed-step ride state is equivalent at 30Hz and 60Hz")
	var frozen: Dictionary = sixty.frame
	sixty.set_paused(true)
	sixty.tick(1.0, true)
	_check(sixty.frame == frozen, "pause freezes active simulation")

func _test_controls() -> void:
	var sim := Simulator.new(Profiles.make(0, "barrel", 5.5, 87), 0)
	while sim.outcome.is_empty():
		var up: bool = false
		var down: bool = sim.ticks >= 94 and sim.ticks < 121
		var trick: bool = sim.ticks == 93 or sim.frame["section"] == "barrel"
		sim.step(up, down, trick, false)
	var moves: Array[String] = _landed_moves(sim.events)
	_check(moves.has("carve") and moves.has("barrel"), "the player can carve and carry speed into a barrel")
	_check(sim.outcome == "Completed", "carve-to-barrel route exits the wave")
	var seen_tuck := false
	for index in range(1, sim.frames.size()):
		var current := sim.frames[index]
		var previous := sim.frames[index-1]
		if current["compression"] > 0.9 and current["hollow"] > 0.9:
			seen_tuck = true
		if current["travel"] < previous["travel"] or absf(current["hollow"]-previous["hollow"]) > 0.06:
			_check(false, "the current moves forward and the lip does not jump")
			break
	_check(seen_tuck, "the recording includes the rider crouching inside the barrel")
	var steep := Simulator.new(Profiles.make(0, "face", 3.5, 72), 0)
	while steep.outcome.is_empty():
		var trick: bool = steep.frame["section"] == "steep" and steep.speed >= 55.0
		steep.step(false, false, trick, false)
	_check(_landed_moves(steep.events).has("snap"), "a player entering the upper steep line can land a snap")
	var wiped := Simulator.new(Profiles.make(0, "face", 3.5, 72), 0)
	while wiped.outcome.is_empty():
		wiped.step(true, false, false, false)
	_check(wiped.outcome == "Wipeout" and not wiped.reason.is_empty(), "a missed line produces an explained wipeout")

func _landed_moves(events: Array) -> Array[String]:
	var moves: Array[String] = []
	for event: Dictionary in events:
		if event["success"] and event["move"] in ["carve", "snap", "barrel"]:
			moves.append(event["move"])
	return moves

func _test_live_heat() -> void:
	var heat := Heat.new()
	heat.start("surfer", 101)
	_check(heat.phase == "choose_wave" and heat.priority == "player", "intro starts with player choice")
	_check(heat.choose(true, 0), "take is accepted for the current opportunity")
	_check(not heat.choose(true, 0) and not heat.choose(false, 0), "take and pass cannot duplicate a ride")
	heat.tick(STEP, false, false, false, true)
	_check(heat.phase == "ride_result" and heat.scores[0].size() == 1, "kick-out banks one player score")
	_check(heat.advance() and not heat.advance(), "advancing a committed ride consumes it once")

	var visits: int = 0
	while heat.phase != "results" and visits < 5000:
		visits += 1
		match heat.phase:
			"choose_wave":
				_check(heat.choose(false, heat.wave_index), "pass is accepted on current offer")
				_check(not heat.choose(false, heat.wave_index), "double pass cannot consume another offer")
			"wave_call", "riding":
				heat.tick(STEP)
			"ride_result":
				heat.advance()
	_check(heat.phase == "results" and heat.wave_index == 8, "eight opportunities reach a result")
	_check(heat.scores[0].size() == 1 and not heat.scores[1].is_empty(), "passing leaves the player's one banked ride and scores opponent rides")
	_check(heat.records.size() == heat.scores[0].size() + heat.scores[1].size(), "rides are committed once")

func _finish_replay(heat: Heat, delta: float = 0.1) -> void:
	var ticks: int = 0
	while heat.phase == "judge_replay" and ticks < 300:
		heat.tick(delta)
		ticks += 1

func _test_judging() -> void:
	var first := Heat.new()
	var second := Heat.new()
	first.start("judge", 101)
	second.start("judge", 101)
	var low: int = 100
	var high: int = 0
	var outcomes: Dictionary = {}
	for index in range(8):
		_check(first.rider == index % 2, "judge rides alternate consistently")
		_check(not first.lock_score(50) and not first.last_record.has("score"), "score is unavailable during the first viewing")
		_check(first.last_record == second.last_record, "identical seeds produce identical replay evidence")
		var paused_frame: Dictionary = first.frame
		first.set_paused(true)
		first.tick(1.0)
		_check(first.frame == paused_frame, "judge pause freezes playback")
		first.set_paused(false)
		_finish_replay(first)
		_finish_replay(second)
		_check(first.phase == "judge_score" and second.phase == "judge_score", "first viewing unlocks scoring")
		_check(not first.lock_score(101), "out-of-range scores are rejected")
		_check(first.lock_score(80 if index % 2 == 0 else 31), "first official judge score is accepted")
		_check(second.lock_score(31 if index % 2 == 0 else 80), "second official judge score is accepted")
		_check(not first.lock_score(50), "score cannot be submitted twice")
		var record: Dictionary = first.last_record
		var center: int = first.reference["center"]
		low = mini(low, center)
		high = maxi(high, center)
		outcomes[record["outcome"]] = true
		_check(first.reference == {
			"center": center,
			"low": maxi(0, center - 7),
			"high": mini(100, center + 7),
			"difference": int(record["assigned_score"]) - center,
			"in_band": absi(int(record["assigned_score"]) - center) <= 7,
			"reason": record["feedback_reason"],
			"breakdown": record["breakdown"],
		}, "reference feedback has bounded scale and consistent distance")
		first.set_playback_speed(0.5)
		first.replay()
		_finish_replay(first)
		_check(first.phase == "judge_feedback" and first.last_record == record, "half-speed replay cannot change the committed record")
		_check(first.records.size() == index + 1 and second.records.size() == index + 1, "replay never adds an official score")
		first.advance()
		second.advance()

	_check(first.phase == "results" and second.phase == "results", "judge mode finishes after eight scores")
	_check(first.standings()["winner"] == 0 and second.standings()["winner"] == 1, "official judge scores choose the heat winner")
	_check(low <= 20 and high >= 75, "judge fixture gets varied reference scores (%d to %d)" % [low, high])
	_check(outcomes.has("Kick-out") and outcomes.has("Wipeout") and outcomes.has("Completed"), "judge fixture has a variety of ride outcomes")
