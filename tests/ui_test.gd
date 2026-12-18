extends SceneTree

const Main = preload("res://scenes/main.tscn")
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: ", message)

func _key(game, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func _click(game, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)

func _run() -> void:
	var game = Main.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	_expect(game.menu, "title opens before a heat")
	_key(game, KEY_H)
	_expect(game.overlay == "help", "menu help opens")
	_key(game, KEY_ESCAPE)
	_key(game, KEY_1)
	_expect(game.heat.phase == "choose_wave" and not game.menu, "first surfer decision")
	_key(game, KEY_T)
	_key(game, KEY_V)
	_expect(game.clean_view and not game.ocean.guides, "hide the HUD and surfing guides together")
	_click(game, Vector2(640, 365))
	_expect(not game.clean_view and game.ocean.guides, "click to restore the guides")
	_key(game, KEY_ESCAPE)
	_expect(game.heat.paused and game.overlay == "pause", "pause suspends ride")
	_key(game, KEY_ESCAPE)
	_expect(not game.heat.paused, "resume unpauses ride")
	Input.action_press("maneuver")
	game._physics_process(1.0 / 60.0)
	Input.action_release("maneuver")
	Input.action_press("kick_out")
	game._physics_process(1.0 / 60.0)
	Input.action_release("kick_out")
	_expect(game.heat.phase == "ride_result" and game.heat.scores[0].size() == 1, "kick banks one ride")
	var safety := 0
	while game.heat.phase != "results" and safety < 2000:
		match game.heat.phase:
			"ride_result": _key(game, KEY_ENTER)
			"choose_wave": _key(game, KEY_P)
			_: game._physics_process(0.2)
		safety += 1
	_expect(game.heat.phase == "results", "a complete surfer heat reaches the scorecard")
	_key(game, KEY_ENTER)
	_expect(game.heat.phase == "choose_wave" and game.heat.records.is_empty(), "surfer rematch resets scores")
	_key(game, KEY_ESCAPE)
	game.activate("roles")
	await process_frame
	await process_frame
	_expect(game.buttons.has("judge"), "judge button drawn on role selection")
	if game.buttons.has("judge"):
		_click(game, game.buttons["judge"].get_center())
	else:
		_key(game, KEY_2)
	_expect(game.heat.role == "judge", "open judge mode")
	_expect(not game.ocean.guides, "judging has an unobstructed view")
	_key(game, KEY_V)
	_expect(game.clean_view, "judge can hide all controls during playback")
	_key(game, KEY_SPACE)
	_expect(game.heat.paused, "replay pause")
	_key(game, KEY_SPACE)
	_key(game, KEY_F)
	_expect(game.heat.playback_speed == 0.5, "replay slow motion")
	_key(game, KEY_F)
	for i in range(8):
		game._physics_process(12.0)
		_expect(game.can_score(), "judge can score after replay")
		_expect(not game.clean_view, "score entry restores the HUD")
		_click(game, game.TRACK.get_center())
		_key(game, KEY_RIGHT)
		_expect(game.mark == 51, "track and keyboard change the score by tenths")
		if i % 2 == 0:
			_key(game, KEY_UP)
		_key(game, KEY_ENTER)
		_expect(game.heat.phase == "judge_feedback", "locked score displays feedback")
		if i == 0:
			_key(game, KEY_R)
			game._physics_process(12.0)
			_expect(game.heat.records.size() == 1 and game.heat.phase == "judge_feedback", "review preserves one locked score")
		_key(game, KEY_ENTER)
	_expect(game.heat.phase == "results" and game.heat.standings()["winner"] == 0, "judge decides the winner")
	_key(game, KEY_ESCAPE)
	_expect(game.menu and game.overlay.is_empty(), "return to role selection")
	game.queue_free()
	await process_frame
	if failed == 0:
		print("Passed UI checks: both roles, input, pauses, score entry, replay, rematch and return.")
	quit(failed)
