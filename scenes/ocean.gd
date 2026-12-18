extends Node2D
## A deterministic 2.5D break. The shader handles the continuous surface.
## The rider and individual airborne droplets sit on separate canvas layers.

const SKY = preload("res://assets/coast.png")
const NORMALS = preload("res://assets/surface.png")
const WHITEWATER = preload("res://assets/whitewater.png")
const BREAKER = preload("res://scenes/break.gdshader")
const REFLECTION = preload("res://scenes/rail.gdshader")
const Rider = preload("res://scenes/rider.gd")
const LIGHT := Color("#fff9e8")
const SIZE := Vector2(1280, 720)

var rider := Rider.new()
var water := ShaderMaterial.new()
var foreground := Node2D.new()
var mirror := ShaderMaterial.new()
var rail := ColorRect.new()
var snapshot := BackBufferCopy.new()
var droplet := GradientTexture2D.new()
var time := 0.0
var frame := {}
var jersey_index := 0
var attract := true
var guides := false
var spray: Array[Vector4] = []
var board := Vector2.ZERO
var peak := Vector2.ZERO
var angle := 0.0
var power := 0.0
var magnify := 1.0
var fallen := false

func _ready() -> void:
	var sea := Sprite2D.new()
	sea.texture = SKY
	sea.centered = false
	sea.scale = SIZE / SKY.get_size()
	water.shader = BREAKER
	water.set_shader_parameter("surface", NORMALS)
	water.set_shader_parameter("foam", WHITEWATER)
	sea.material = water
	sea.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sea.show_behind_parent = true
	add_child(sea)
	add_child(rider)
	snapshot.copy_mode = BackBufferCopy.COPY_MODE_RECT
	add_child(snapshot)
	rail.size = Vector2(288, 126)
	rail.pivot_offset = Vector2(144, 6)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mirror.shader = REFLECTION
	mirror.set_shader_parameter("ripples", NORMALS)
	rail.material = mirror
	add_child(rail)
	add_child(foreground)
	droplet.gradient = Gradient.new()
	droplet.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1,1,1,0)])
	droplet.gradient.offsets = PackedFloat32Array([0.0, .34, 1.0])
	droplet.fill = GradientTexture2D.FILL_RADIAL
	droplet.fill_from = Vector2(.5,.5)
	droplet.fill_to = Vector2(1,.5)
	droplet.width = 16
	droplet.height = 16
	foreground.draw.connect(_spray_over_rail)
	var rng := RandomNumberGenerator.new()
	rng.seed = 783
	for i in range(1200):
		spray.append(Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf()))

func display(sample: Dictionary, jersey: int, menu: bool, show_guides: bool = true) -> void:
	var next_guides: bool = show_guides and not menu and sample.get("outcome", "").is_empty()
	if not menu and not attract and is_same(sample, frame) and jersey_index == jersey and next_guides == guides:
		return
	attract = menu
	frame = sample
	jersey_index = jersey
	guides = next_guides
	if not menu:
		time = float(sample.get("tick", 0)) / 60.0
	_refresh()

func _process(delta: float) -> void:
	if attract:
		time += delta
		_refresh()

func _height_y(level: float) -> float:
	return 533.0 - level * 255.0

func _refresh() -> void:
	var height: float = frame.get("height", 0.5)
	var gap: float = frame.get("gap", 0.4)
	var hollow: float = frame.get("hollow", 0.0)
	var swell := clampf((float(frame.get("feet", 4.0))-3.0) / 3.5, 0, 1)
	var speed: float = frame.get("speed", 48.0)
	var direction: float = frame.get("trim", 0.0)
	var distance: float = frame.get("travel", time * 186.0)
	var x := 618.0 + 181.0 * gap + float(frame.get("progress", 0)) * 94.0
	var lip := x - gap * 462.0 - 20.0 + hollow * 269.0
	var turning: String = frame.get("trick", "")
	var turn := 0.0
	var sweep := sin(float(frame.get("turn_phase", 0.0)) * PI)
	if turning == "carve":
		turn = 0.91 * sweep
	elif turning == "snap":
		turn = -1.32 * sweep
	if frame.get("outcome") == "Kick-out":
		turn = -1.0
	fallen = frame.get("outcome") == "Wipeout"
	magnify = 1.02 + .13 * hollow
	if attract:
		x = 902 + sin(time * 0.78) * 55
		height = .344 + .199 * sin(time * 1.2)
		lip = 786 + sin(time * 0.78) * 42
		turn = -.54 * cos(time * 1.2)
		hollow = .68 + .26 * sin(time * .62)
		swell = .82
		magnify = 1.56
	power = minf(1.0, absf(turn))
	peak = Vector2(lip, 212 - 35 * swell - 16 * hollow + 5.2 * sin(time * 1.8))
	board = Vector2(x, _height_y(height) + 2.2 * cos(time * 5.1) + .82 * sin(time * 11.6))
	angle = -.025 + turn * .35 - direction * .206 + .015 * sin(time * 6.4)
	if fallen:
		angle = -.9
	var compression: float = frame.get("compression", 0.0)
	var crouch := lerpf(.17 + .10 * sin(time * 3.4) + .09 * absf(direction), 1.0, compression)
	rider.display(board, angle, crouch, fallen, jersey_index, magnify, time, turn)
	rail.visible = not fallen
	snapshot.visible = rail.visible
	snapshot.rect = Rect2(board - Vector2(300,300) * magnify, Vector2(600,510) * magnify)
	rail.position = board - rail.pivot_offset
	rail.rotation = angle
	rail.scale = Vector2.ONE * magnify
	mirror.set_shader_parameter("run", distance)
	mirror.set_shader_parameter("proximity", .65 + .35 * (1.0-height))
	water.set_shader_parameter("seconds", time)
	water.set_shader_parameter("peak", peak)
	water.set_shader_parameter("tube", hollow)
	water.set_shader_parameter("swell", swell)
	water.set_shader_parameter("board", board)
	water.set_shader_parameter("pitch", angle if not fallen else 0.0)
	water.set_shader_parameter("power", power)
	water.set_shader_parameter("speed", speed)
	water.set_shader_parameter("magnify", magnify)
	water.set_shader_parameter("heading", turn * .69 - direction * .32)
	water.set_shader_parameter("travel", distance)
	water.set_shader_parameter("fallen", fallen)
	queue_redraw()
	foreground.queue_redraw()

func _draw() -> void:
	# Fine spray lifted by the wind. Its arc begins at the same peak as the
	# shader's whitewater, and playback sets its age from the recorded tick.
	for dot in spray:
		var age := fposmod(dot.z + time * (.49 + .32 * dot.w), 1.0)
		var x := 154.0 - dot.x * 880.0 - age * 118.0
		var strength := 1.0 - smoothstep(-30, 190, x)
		var height := (18 + 85 * strength) * dot.y * dot.y
		var y := 4 + 8.0 * sin(x * .027 + time) - height * age * (1.0 - age) * 4.0
		var start := peak + Vector2(x, y)
		_drop(self, start, Vector2(-1, (age-.5)*2), dot.w, (1.0-age)*.84)
	if guides:
		var in_line: bool = frame["height"] <= frame["high"] and frame["height"] >= frame["low"]
		for edge in [float(frame["high"]), float(frame["low"])]:
			var y := _height_y(edge)
			var color := LIGHT if in_line else Color("#ff6939")
			# Leave the rider clear, especially when climbing through the high guide.
			for side in [-1, 1]:
				var start := Vector2(board.x + 132 * side, y)
				var end := start + Vector2(56 * side, 0)
				draw_line(start, end, Color("#041e34ab"), 4, true)
				draw_line(start, end, color, 1.6, true)
				draw_circle(start, 2.5, color, true, -1.0, true)

func _drop(layer: Node2D, pos: Vector2, axis: Vector2, size: float, opacity: float) -> void:
	var radius := .78 + size * size * .82
	var extent := Vector2.ONE * radius + axis.abs() * radius * .34
	layer.draw_texture_rect(droplet, Rect2(pos-extent, extent*2.0), false, Color(LIGHT, opacity))

func _spray_over_rail() -> void:
	# Each droplet has a different launch velocity and a parabolic trajectory.
	# Near the tail the spray crosses the board, partially obscuring the fins.
	var tail := board + Vector2(-58, 2).rotated(angle) * magnify
	for i in range(660):
		var dot := spray[i]
		var age := fposmod(dot.w + time * (1.23 + dot.z), 1.0)
		var x := -age * (73 + 185 * dot.y)
		var rise := (46 + power * 125) * dot.x * dot.x
		var y := -rise * 4.0 * age * (1.0-age) + age * 16.0
		var pos := tail + Vector2(x, y).rotated(angle) * magnify
		if fallen:
			pos = board + Vector2(-71 + age * (dot.y-.5) * 338, y * 2.5)
		_drop(foreground, pos, Vector2(-1, (age-.5)*2), dot.z * magnify, .89-age*.75)
	if not fallen:
		for i in range(225):
			var dot := spray[i]
			var off := Vector2(-72.0 + 123.0 * dot.x, 3.0 + dot.y * 8 + sin(dot.z*21+time*15)*3)
			var pos := board + off.rotated(angle) * magnify
			_drop(foreground, pos, Vector2(-2, .4), dot.z*magnify, .72 * (1.0-dot.x))
