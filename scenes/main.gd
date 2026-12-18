extends "res://scenes/hud.gd"

const Ocean = preload("res://scenes/ocean.gd")
const Sound = preload("res://scenes/sound.gd")
const SURF_KEYS = {
	"climb": [KEY_UP, KEY_W],
	"drop": [KEY_DOWN, KEY_S],
	"maneuver": [KEY_SPACE],
	"kick_out": [KEY_K],
}

var ocean := Ocean.new()
var sound := Sound.new()
var dragging_score := false
var heat_seed := 101
var block_until_release := false
var playback_was_paused := false
var quitting := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_request_quit)
	for action in SURF_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for code in SURF_KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)
	add_child(ocean)
	ocean.show_behind_parent = true
	add_child(sound)
	sound_on = sound.enabled
	ocean.display({}, 0, true)
	queue_redraw()

func _request_quit() -> void:
	if quitting:
		return
	quitting = true
	set_process_input(false)
	set_physics_process(false)
	sound.stop_all()
	# Allow the audio server to retire the active buffers before teardown.
	await get_tree().create_timer(.12, true, false, true).timeout
	get_tree().quit()

func _physics_process(delta: float) -> void:
	if not menu and overlay.is_empty():
		var previous := heat.phase
		if not Input.is_action_pressed("maneuver"):
			block_until_release = false
		heat.tick(delta, Input.is_action_pressed("climb"), Input.is_action_pressed("drop"),
				Input.is_action_pressed("maneuver") and not block_until_release,
				Input.is_action_just_pressed("kick_out"))
		if heat.phase != previous:
			clean_view = false
			if heat.phase == "ride_result" or heat.phase == "judge_score":
				sound.play(true)
			_reset_focus()
	if not menu:
		_sync_ocean()
	queue_redraw()

func _sync_ocean() -> void:
	var player := heat.role == "surfer" and heat.rider == 0
	ocean.display(heat.frame, heat.rider, false, player and not clean_view)

func _reset_focus() -> void:
	buttons.clear()
	focus_action = ""
	hover_action = ""
	dragging_score = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	queue_redraw()

func _new_heat(role: String) -> void:
	menu = false
	clean_view = false
	overlay = ""
	mark = 50
	if role == "surfer":
		heat_seed += 1
	heat.start(role, heat_seed if role == "surfer" else 101)
	_sync_ocean()

func _show_overlay(which: String) -> void:
	clean_view = false
	if not which.is_empty():
		playback_was_paused = heat.paused
	overlay = which
	heat.set_paused(not which.is_empty() or playback_was_paused)
	_reset_focus()

func activate(action: String) -> void:
	if action.is_empty():
		return
	if action == "sound":
		sound.toggle()
		sound_on = sound.enabled
		queue_redraw()
		return
	if not overlay.is_empty() and not action in ["resume", "roles", "quit", "restart"]:
		return
	match action:
		"view":
			if not can_hide_hud():
				return
			clean_view = not clean_view
			_reset_focus()
			_sync_ocean()
			return
		"surfer", "judge":
			if not menu:
				return
			_new_heat(action)
		"roles":
			menu = true
			overlay = ""
			heat.set_paused(true)
			ocean.display({}, 0, true)
		"pause", "help":
			_show_overlay(action)
		"resume":
			_show_overlay("")
		"restart":
			_new_heat(heat.role)
		"take", "pass":
			if not heat.choose(action == "take", heat.wave_index):
				return
			block_until_release = Input.is_action_pressed("maneuver")
		"advance":
			if not heat.advance():
				return
			mark = 50
		"lock":
			if not heat.lock_score(mark):
				return
		"replay":
			if not heat.replay():
				return
		"speed":
			heat.set_playback_speed(0.5 if heat.playback_speed == 1.0 else 1.0)
		"freeze":
			heat.set_paused(not heat.paused)
		"less", "more":
			mark = clampi(mark + (1 if action == "more" else -1), 0, 100)
			queue_redraw()
			return
		"quit":
			_request_quit()
			return
		_:
			return
	if not can_hide_hud():
		clean_view = false
	sound.play(action == "lock" or heat.phase == "results")
	_reset_focus()

func _pointer_at(pos: Vector2) -> String:
	for action in buttons:
		var region: Rect2 = buttons[action]
		if region.has_point(pos):
			return action
	return ""

func _pick_score(x: float) -> void:
	mark = clampi(roundi((x - TRACK.position.x) * 100.0 / TRACK.size.x), 0, 100)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if dragging_score:
			_pick_score(motion.position.x)
		else:
			hover_action = _pointer_at(motion.position)
			var on_slider := can_score() and TRACK.has_point(motion.position)
			var pointer := on_slider or not hover_action.is_empty()
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if pointer else Input.CURSOR_ARROW)
		queue_redraw()
	elif event is InputEventMouseButton:
		var press := event as InputEventMouseButton
		if press.button_index != MOUSE_BUTTON_LEFT:
			return
		if not press.pressed:
			dragging_score = false
		elif clean_view:
			activate("view")
		elif can_score() and TRACK.has_point(press.position):
			dragging_score = true
			_pick_score(press.position.x)
		elif not press.double_click:
			activate(_pointer_at(press.position))
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed:
			_keyboard(key)

func _keyboard(event: InputEventKey) -> void:
	var code := event.keycode
	if can_score() and code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_HOME, KEY_END]:
		var steps := {KEY_LEFT: -1, KEY_RIGHT: 1, KEY_DOWN: -10, KEY_UP: 10, KEY_HOME: -100, KEY_END: 100}
		mark = clampi(mark + int(steps[code]), 0, 100)
		queue_redraw()
		return
	if event.echo:
		return
	if code == KEY_F11:
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if code == KEY_V:
		activate("view")
		return
	if code == KEY_M:
		activate("sound")
		return
	if code == KEY_ESCAPE:
		if not overlay.is_empty():
			activate("resume")
		elif menu:
			activate("help")
		elif heat.phase == "results":
			activate("roles")
		else:
			activate("pause")
		return
	if code == KEY_TAB or (menu and code in [KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_DOWN]):
		var choices := buttons.keys()
		if choices.is_empty():
			return
		var index := choices.find(focus_action)
		var backward := event.shift_pressed or code in [KEY_UP, KEY_LEFT]
		if index < 0:
			index = choices.size() - 1 if backward else 0
		else:
			index = posmod(index + (-1 if backward else 1), choices.size())
		focus_action = choices[index]
		hover_action = ""
		queue_redraw()
		return
	if code in [KEY_ENTER, KEY_KP_ENTER]:
		var action := focus_action if buttons.has(focus_action) else primary_action()
		activate(action)
		return
	if not overlay.is_empty():
		return
	if menu:
		if code == KEY_1:
			activate("surfer")
		elif code == KEY_2:
			activate("judge")
		elif code == KEY_H:
			activate("help")
	elif heat.phase == "choose_wave":
		if code in [KEY_T, KEY_SPACE]:
			activate("take")
		elif code == KEY_P:
			activate("pass")
	elif heat.role == "judge" and heat.phase != "results":
		if code == KEY_R:
			activate("replay")
		elif code == KEY_SPACE and heat.phase == "judge_replay":
			activate("freeze")
		elif code == KEY_F and heat.phase == "judge_replay":
			activate("speed")
