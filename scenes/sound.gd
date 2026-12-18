extends Node

const BREAK = preload("res://assets/shore.wav")
const CLICK = preload("res://assets/click.wav")
const SCORE = preload("res://assets/score.wav")
const FILE = "user://settings.cfg"

var enabled: bool = true
var shore := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()

func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(FILE) == OK:
		enabled = bool(settings.get_value("sound", "enabled", true))
	add_child(shore)
	add_child(effect)
	shore.stream = BREAK
	shore.volume_db = -15
	effect.volume_db = -9
	shore.finished.connect(start_surf)
	start_surf()

func start_surf() -> void:
	if enabled and DisplayServer.get_name() != "headless":
		shore.play()

func stop_all() -> void:
	enabled = false
	shore.stop()
	effect.stop()

func toggle() -> void:
	enabled = not enabled
	if enabled:
		start_surf()
	else:
		stop_all()
	var settings := ConfigFile.new()
	settings.set_value("sound", "enabled", enabled)
	settings.save(FILE)

func play(scored: bool = false) -> void:
	if enabled and DisplayServer.get_name() != "headless":
		effect.stream = SCORE if scored else CLICK
		effect.play()
