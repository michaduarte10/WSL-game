extends Node2D

const Heat = preload("res://game/heat.gd")
const DISPLAY = preload("res://assets/fonts/BarlowCondensed-BlackItalic.ttf")
const BOLD = preload("res://assets/fonts/Barlow-Bold.ttf")
const REGULAR = preload("res://assets/fonts/Barlow-Medium.ttf")
const EMBLEM = preload("res://assets/icon.png")
const PAPER = Color("#fffbeb")
const GOLD = Color("#ffca4f")
const INK = Color("#052636")
const SEA = Color("#0a3b4c")
const LIGHT = Color("#b2d8d8")
const MINT = Color("#65eed2")
const CORAL = Color("#ff8968")
const STRIP = Color(0.018, 0.121, 0.178, 0.965)
const TRACK = Rect2(542, 604, 250, 48)
const VIEW = Rect2(0, 0, 1280, 720)

var heat := Heat.new()
var overlay := ""
var menu := true
var clean_view := false
var buttons := {}
var focus_action := ""
var hover_action := ""
var sound_on := true
var mark := 50
var _shade: GradientTexture2D

func _init() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#051c2afa"), Color("#062433ba"), Color("#06243300")])
	gradient.offsets = PackedFloat32Array([0.0, 0.31, 0.69])
	_shade = GradientTexture2D.new()
	_shade.gradient = gradient
	_shade.width = 512
	_shade.height = 8

func can_score() -> bool:
	return not menu and overlay.is_empty() and heat.phase == "judge_score"

func can_hide_hud() -> bool:
	return not menu and overlay.is_empty() and heat.phase in ["riding", "judge_replay"]

func primary_action() -> String:
	if not overlay.is_empty():
		return "resume"
	if menu:
		return "surfer"
	match heat.phase:
		"choose_wave":
			return "take"
		"ride_result", "judge_feedback":
			return "advance"
		"judge_score":
			return "lock"
		"judge_replay":
			return "freeze"
		"results":
			return "restart"
	return ""

func _text(value: String, x: float, y: float, size: int, color: Color = PAPER,
		font: Font = BOLD, width: float = -1.0, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if width > 0.0:
		while size > 13 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			size -= 1
	draw_string(font, Vector2(x, y), value, alignment, width, size, color)

func _center(value: String, x: float, y: float, size: int, color: Color = PAPER, font: Font = BOLD) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(value, x - width * 0.5, y, size, color, font)

func _score(value: int) -> String:
	return "%.1f" % (float(value) / 10.0)

func _slab(rect: Rect2, color: Color, slant: float = 10.0) -> void:
	var p := rect.position
	var end := rect.end
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(slant, 0), Vector2(end.x, p.y),
		end - Vector2(slant, 0), Vector2(p.x, end.y)
	]), color)

func _btn(id: String, label: String, rect: Rect2, primary: bool = false, size: int = 20) -> void:
	buttons[id] = rect
	var hot := hover_action == id or focus_action == id
	var color := GOLD if primary else SEA
	if hot:
		color = PAPER if primary else Color("#176076")
	if focus_action == id:
		_slab(rect.grow(3), MINT, 7)
	_slab(rect, color, 7)
	_center(label, rect.get_center().x, rect.get_center().y + size * 0.35, size, INK if primary else PAPER)

func _audio_button() -> void:
	var rect := Rect2(1148, 30, 95, 44)
	var hot := hover_action == "sound" or focus_action == "sound"
	buttons["sound"] = rect
	_slab(rect, MINT if hot else STRIP, 7)
	var color := INK if hot else PAPER
	var x := 1165.0
	for i in range(5):
		var length: float = [6.0, 13.0, 21.0, 11.0, 6.0][i] if sound_on else 3.0
		draw_line(Vector2(x, 52 - length / 2), Vector2(x, 52 + length / 2), color, 2.5, true)
		x += 4.0
	_text("ON" if sound_on else "OFF", 1193, 58, 16, color)

func _draw() -> void:
	buttons.clear()
	if clean_view and can_hide_hud():
		return
	if menu:
		_menu_screen()
	elif heat.phase == "results":
		_results()
	else:
		_heat_screen()
	if not overlay.is_empty():
		_modal()

func _menu_screen() -> void:
	draw_texture_rect(_shade, VIEW, false)
	draw_texture_rect(EMBLEM, Rect2(65, 53, 44, 44), false)
	_text("REEF POINT CLASSIC", 123, 82, 20)
	_text("CALL IT", 57, 259, 171, Color("#041e29"), DISPLAY)
	_text("CALL IT", 55, 252, 171, PAPER, DISPLAY)
	_text("ON", 51, 409, 207, Color("#041e29"), DISPLAY)
	_text("ON", 49, 402, 207, GOLD, DISPLAY)
	for i in range(3):
		_slab(Rect2(286 + i * 27, 316, 27, 80), Color(GOLD, 1.0 - i * 0.25), 14)
	_text("CHOOSE YOUR ROLE", 66, 474, 17, MINT)
	_role_button("surfer", 58, "SURFER", "Ride the wave", "1")
	_role_button("judge", 331, "JUDGE", "Score the rides", "2")
	_btn("help", "How to play", Rect2(58, 627, 157, 43), false, 17)
	_btn("quit", "Quit", Rect2(225, 627, 84, 43), false, 17)
	_text("F11   Fullscreen", 336, 654, 17, PAPER)
	_audio_button()

func _role_button(id: String, x: float, heading: String, detail: String, shortcut: String) -> void:
	var region := Rect2(x, 495, 262, 102)
	buttons[id] = region
	var selected := hover_action == id or (hover_action.is_empty() and focus_action == id)
	var fill := GOLD if id == "surfer" else PAPER
	if selected:
		fill = MINT
	_slab(Rect2(x, 501, 262, 102), Color("#031921ba"), 14)
	_slab(region, fill, 14)
	_text(heading, x + 24, 545, 45, INK, DISPLAY)
	_text(detail, x + 26, 575, 19, INK, REGULAR)
	_slab(Rect2(x + 197, 526, 36, 36), INK, 5)
	_center(shortcut, x + 215, 551, 19)

func _top_bar() -> void:
	var tallies := heat.standings()
	_slab(Rect2(31, 26, 371, 94), STRIP, 12)
	for i in range(2):
		var y := 58 + i * 42
		var rider: Dictionary = heat.surfers[i]
		var color: Color = rider["color"]
		_slab(Rect2(54, y - 19, 9, 22), color, 3)
		var name_text: String = rider["name"]
		if i == 0 and heat.role == "surfer":
			name_text += "  (you)"
		_text(name_text, 74, y, 18)
		for j in range(2):
			var score: String = _score(tallies["counting"][i][j]) if heat.scores[i].size() > j else "·"
			_center(score, 235 + j * 48, y, 18, LIGHT)
		_text(_score(tallies["totals"][i]), 316, y + 3, 27, color, DISPLAY, 55, HORIZONTAL_ALIGNMENT_RIGHT)
	var is_judge := heat.role == "judge"
	var label := "JUDGE   /   RIDE" if is_judge else "SURFER   /   WAVE"
	var current := heat.ride_index if is_judge else heat.wave_index
	_slab(Rect2(502, 28, 276, 54), STRIP)
	_center("%s    %02d / 08" % [label, current + 1], 640, 61, 18)
	_btn("pause", "Pause", Rect2(1039, 30, 103, 44), false, 17)
	if can_hide_hud():
		_btn("view", "Hide UI   V", Rect2(910, 30, 123, 44), false, 17)
	_audio_button()

func _heat_screen() -> void:
	_top_bar()
	match heat.phase:
		"choose_wave", "wave_call":
			_wave_offer()
		"riding", "judge_replay":
			_riding()
		"ride_result":
			_ride_result()
		"judge_score":
			_judge_score()
		"judge_feedback":
			_judge_feedback()

func _bar(y: int = 556) -> void:
	_slab(Rect2(29, y, 1222, 694 - y), STRIP, 16)
	_slab(Rect2(45, y, 85, 5), MINT, 3)

func _wave_offer() -> void:
	_bar(532)
	var wave := heat.wave
	_text(heat.message, 72, 573, 20, MINT)
	_text(str(wave["name"]).to_upper(), 69, 623, 49, PAPER, DISPLAY)
	_text("%.1f ft    /    Estimated potential  %s" % [wave["height"], _score(wave["potential"])], 72, 661, 20, LIGHT, REGULAR)
	_text("WAVE SECTIONS", 483, 587, 16, MINT)
	var path: Array[String] = []
	for section: Dictionary in wave["sections"]:
		path.append(str(section["name"]).replace(" section", ""))
	_text("  /  ".join(path), 483, 624, 23, PAPER, BOLD, 336)
	if heat.phase == "choose_wave":
		_btn("take", "Take wave", Rect2(1002, 570, 202, 64), true, 23)
		_btn("pass", "Pass", Rect2(850, 570, 139, 64))
		_center("T  or  Enter", 1103, 663, 16, LIGHT)
		_center("P", 919, 663, 16, LIGHT)
	else:
		_center("Kai is reading the set…", 1021, 620, 23, GOLD)

func _riding() -> void:
	_bar()
	var f := heat.frame
	var judging := heat.role == "judge"
	var spectator := judging or heat.rider == 1
	var current: int = f["section_index"]
	var sections: Array = heat.wave["sections"]
	var player: Dictionary = heat.surfers[heat.rider]
	var section_name: String = sections[current]["name"]
	var title := str(player["name"]) if spectator else str(f["action"])
	var cue: String = f["cue"]
	if spectator:
		cue = _observed_move()
	_text(section_name.to_upper(), 72, 591, 17, MINT)
	_text(title.to_upper(), 71, 636, 43, PAPER, DISPLAY)
	_text(cue, 73, 668, 19, LIGHT, REGULAR, 525)
	if not spectator:
		_text("SPEED", 648, 590, 16, MINT)
		_text(str(roundi(f["speed"])), 647, 638, 45, PAPER, DISPLAY)
		draw_rect(Rect2(716, 611, 156, 13), SEA)
		draw_rect(Rect2(716, 611, 156 * f["speed"] / 100.0, 13), GOLD)
		_text("Up  Climb     Down  Drop", 648, 667, 18, LIGHT)
		_text("K   Kick out", 970, 637, 19)
		_text("Space   Move", 970, 605, 19)
		var next := "Last section"
		if current + 1 < sections.size():
			next = "Next   " + str(sections[current + 1]["name"])
		_text(next, 970, 668, 17, LIGHT, REGULAR)
	elif judging:
		_btn("replay", "Replay  R", Rect2(662, 596, 154, 57))
		_btn("speed", "½ speed" if heat.playback_speed == 1.0 else "1× speed", Rect2(826, 596, 155, 57))
		_btn("freeze", "Resume" if heat.paused else "Pause ride", Rect2(991, 596, 209, 57), true)
	else:
		_text("OPPONENT ON THE WAVE", 795, 618, 21, GOLD)
		_text("Watch Kai’s line through the sections.", 795, 651, 18, LIGHT, REGULAR)
	var progress: float = f["progress"]
	if judging:
		progress = float(f["tick"]) / maxi(1, heat.last_record["frames"].size() - 1)
	draw_rect(Rect2(57, 684, 1150, 3), SEA)
	draw_rect(Rect2(57, 684, 1150 * progress, 3), MINT)

func _observed_move() -> String:
	var f := heat.frame
	if heat.role == "judge":
		var events: Array = heat.last_record["events"]
		for i in range(events.size() - 1, -1, -1):
			var age: int = f["tick"] - events[i]["tick"]
			if age >= 0 and age < 68:
				return events[i]["label"]
	if f.get("tucked", false):
		return "Holding the line inside the barrel"
	if not str(f.get("trick", "")).is_empty():
		return str(f["trick"]).capitalize() + " landed"
	return "Riding the " + str(heat.wave["sections"][f["section_index"]]["name"]).to_lower()

func _moves() -> String:
	var names: Array[String] = []
	for event: Dictionary in heat.last_record.get("events", []):
		if event["success"] and event["move"] != "exit":
			names.append(str(event["move"]).capitalize())
	return "   /   ".join(names) if not names.is_empty() else "No scoring moves"

func _ride_result() -> void:
	_bar(537)
	if heat.last_record.is_empty():
		_text("BOTH SURFERS PASSED", 73, 626, 43, PAPER, DISPLAY)
	else:
		var record := heat.last_record
		_text(heat.surfers[heat.rider]["name"].to_upper(), 71, 578, 18, MINT)
		_text(_score(record["score"]), 68, 655, 80, GOLD, DISPLAY)
		_text(str(record["outcome"]).to_upper(), 242, 604, 39, PAPER, DISPLAY)
		_text(_moves(), 242, 635, 20, MINT)
		_text(record["reason"], 242, 664, 19, LIGHT, REGULAR)
	_btn("advance", "Final scores" if heat.wave_index == 7 else "Next wave", Rect2(961, 585, 241, 65), true, 23)

func _judge_score() -> void:
	_bar(492)
	var record := heat.last_record
	_text("SCORE  /  " + heat.surfers[heat.rider]["name"].to_upper(), 73, 533, 18, MINT)
	_text(str(record["outcome"]).to_upper(), 72, 579, 44, PAPER, DISPLAY)
	_text(_moves(), 74, 609, 20, PAPER, BOLD, 416)
	_text("Rough  0–4.9     Solid  5–7.9     Excellent  8–10", 74, 644, 17, LIGHT, REGULAR)
	_text("Difficulty, execution, variety and flow", 74, 671, 17, LIGHT, REGULAR)
	_center("YOUR SCORE", 668, 534, 16, MINT)
	_center(_score(mark), 668, 593, 60, GOLD, DISPLAY)
	_btn("less", "−", Rect2(534, 549, 58, 47), false, 27)
	_btn("more", "+", Rect2(742, 549, 58, 47), false, 27)
	var track_y := TRACK.get_center().y
	var amount := TRACK.size.x * mark / 100.0
	draw_rect(Rect2(TRACK.position.x, track_y - 3, TRACK.size.x, 6), SEA)
	draw_rect(Rect2(TRACK.position.x, track_y - 3, amount, 6), MINT)
	draw_circle(Vector2(TRACK.position.x + amount, track_y), 10, PAPER)
	_center("Arrow keys adjust the score", 668, 670, 16, LIGHT, REGULAR)
	_btn("lock", "Lock score", Rect2(926, 526, 269, 61), true, 23)
	_btn("replay", "Replay ride   R", Rect2(926, 600, 269, 53))

func _judge_feedback() -> void:
	_bar(490)
	var ref := heat.reference
	_text("IN RANGE" if ref["in_band"] else "OUTSIDE RANGE", 73, 528, 18, MINT if ref["in_band"] else CORAL)
	_text("YOU  %s" % _score(heat.last_record["assigned_score"]), 71, 585, 54, GOLD, DISPLAY)
	_text("Reference   %s – %s" % [_score(ref["low"]), _score(ref["high"])], 73, 623, 23)
	_text(ref["reason"], 73, 664, 18, LIGHT, REGULAR, 804)
	_breakdown(ref["breakdown"])
	_btn("advance", "Final scores" if heat.ride_index == 7 else "Next ride", Rect2(952, 522, 245, 62), true, 23)
	_btn("replay", "Replay ride   R", Rect2(952, 596, 245, 53))

func _breakdown(parts: Dictionary) -> void:
	var keys := ["difficulty", "execution", "variety", "flow"]
	for i in range(4):
		var y := 529 + i * 31
		var maximum := 3 if i < 2 else 2
		var value: float = parts[keys[i]]
		_text(keys[i].capitalize(), 436, y, 17, LIGHT)
		draw_rect(Rect2(543, y - 12, 144, 9), SEA)
		draw_rect(Rect2(543, y - 12, 144 * value / maximum, 9), MINT)
		_text("%.1f / %d" % [value, maximum], 709, y, 17)

func _results() -> void:
	draw_rect(VIEW, Color("#031d2c8a"))
	_slab(Rect2(117, 70, 1046, 580), STRIP, 40)
	var results := heat.standings()
	var winner: int = results["winner"]
	var verdict := "HEAT DRAW"
	if winner >= 0:
		verdict = heat.surfers[winner]["name"].to_upper() + " WINS"
	_center("REEF POINT CLASSIC   /   FINAL SCORECARD", 640, 133, 18, MINT)
	_center(verdict, 640, 211, 75, PAPER, DISPLAY)
	_text("SURFER", 215, 272, 16, LIGHT)
	_text("RIDES   /   BEST TWO IN GOLD", 439, 272, 16, LIGHT)
	_center("TOTAL", 1010, 272, 16, LIGHT)
	for i in range(2):
		var y := 321 + i * 77
		var rider: Dictionary = heat.surfers[i]
		_slab(Rect2(211, y - 20, 10, 25), rider["color"], 3)
		_text(rider["name"], 233, y + 1, 23)
		for j in range(heat.scores[i].size()):
			var counting: bool = results["counting_indices"][i].has(j)
			_center(_score(heat.scores[i][j]), 455 + j * 64, y, 20, GOLD if counting else LIGHT)
		if heat.scores[i].is_empty():
			_text("No rides", 439, y, 19, LIGHT)
		_center(_score(results["totals"][i]), 1010, y + 5, 37, PAPER, DISPLAY)
		draw_line(Vector2(209, y + 27), Vector2(1060, y + 27), SEA, 2)
	var detail := "Your best two rides count. Try another swell and change your line."
	if heat.role == "judge":
		detail = "%d of 8 scores in range. Your marks decided the heat." % heat.in_band_count
	if results["totals"][0] == results["totals"][1] and winner >= 0:
		detail = "Tied on points. The higher individual ride won the countback."
		if heat.role == "judge":
			detail += "   %d of 8 scores in range." % heat.in_band_count
	_center(detail, 640, 482, 20, LIGHT, REGULAR)
	_btn("restart", "Play again", Rect2(366, 531, 263, 65), true, 23)
	_btn("roles", "Change role", Rect2(643, 531, 263, 65), false, 23)
	_audio_button()

func _modal() -> void:
	buttons.clear()
	draw_rect(VIEW, Color("#011622a6"))
	_slab(Rect2(202, 81, 876, 556), STRIP, 35)
	_text("HOW TO PLAY" if menu else "PAUSED", 289, 178, 66, GOLD, DISPLAY)
	_text("SURFER", 291, 245, 22, MINT)
	_text("T takes a wave. P passes it. Your best two rides count.", 291, 281, 21)
	_text("Drop with Down to gain speed. Climb with Up to stay in the line.", 291, 312, 20, PAPER, REGULAR)
	_text("Space carves or snaps. Hold it in a barrel. K banks the ride.", 291, 342, 20, PAPER, REGULAR)
	_text("JUDGE", 291, 402, 22, MINT)
	_text("Watch each ride, then set a score from 0 to 10 and lock it.", 291, 437, 21)
	_text("R replays. Space pauses playback. F toggles half speed.", 291, 469, 20, PAPER, REGULAR)
	_text("V hides or shows the ride controls. F11 toggles fullscreen. M toggles sound.", 291, 502, 18, LIGHT, REGULAR)
	_btn("resume", "Back" if menu else "Resume", Rect2(287, 540, 197, 56), true)
	if not menu:
		_btn("restart", "Restart heat", Rect2(493, 540, 210, 56))
		_btn("roles", "Change role", Rect2(712, 540, 219, 56))
