extends RefCounted

const DIFFICULTY: Dictionary = {"carve": 1.0, "snap": 1.5, "barrel": 2.3}
const VARIETY: Array[float] = [0.0, 0.7, 1.4, 2.0]

static func score_ride(record: Dictionary) -> Dictionary:
	var families: Dictionary = {}
	var attempts: int = 0
	var quality_sum: float = 0.0
	var difficulty: float = 0.0
	for event: Dictionary in record["events"]:
		var move: String = event["move"]
		if not DIFFICULTY.has(move):
			continue
		attempts += 1
		if event["success"]:
			quality_sum += float(event["quality"])
			if not families.has(move):
				families[move] = true
				difficulty += float(DIFFICULTY[move])

	var execution: float = 0.0
	var flow: float = 0.0
	var variety: float = VARIETY[families.size()]
	if not families.is_empty():
		execution = quality_sum / float(attempts) * 3.0
		flow = float(record["safe_ticks"]) / maxf(float(record["tick_count"]), 1.0) * 2.0
		if record["outcome"] == "Wipeout":
			execution = maxf(0.0, execution - 1.0)
			flow = minf(0.5, flow)

	difficulty = minf(3.0, difficulty)
	var score: int = clampi(roundi((difficulty + execution + variety + flow) * 10.0), 0, 100)
	var explanation: String = "No scoring move landed."
	if families.has("barrel"):
		explanation = "A clean barrel exit added difficulty."
	elif families.size() > 1:
		explanation = "Different landed turns added variety."
	elif families.has("snap"):
		explanation = "A well-placed snap added difficulty."
	elif families.has("carve"):
		explanation = "A landed carve made the ride count."
	if record["outcome"] == "Wipeout" and not families.is_empty():
		explanation += " The wipeout reduced execution and flow."
	elif record["outcome"] == "Wipeout":
		explanation += " " + str(record["reason"])

	return {
		"score": score,
		"breakdown": {
			"difficulty": difficulty,
			"execution": execution,
			"variety": variety,
			"flow": flow,
		},
		"feedback_reason": explanation,
	}

static func tally(scores: Array) -> Dictionary:
	var totals: Array[int] = [0, 0]
	var counting: Array = [[0, 0], [0, 0]]
	var counting_indices: Array = [[], []]
	var rankings: Array = [[], []]
	for surfer in range(2):
		var indexed: Array[Vector2i] = []
		for index in range(scores[surfer].size()):
			indexed.append(Vector2i(int(scores[surfer][index]), index))
		indexed.sort_custom(func(first: Vector2i, second: Vector2i) -> bool:
			return first.x > second.x or (first.x == second.x and first.y < second.y)
		)
		for index in range(indexed.size()):
			var value: int = indexed[index].x
			rankings[surfer].append(value)
			if index < 2:
				totals[surfer] += value
				counting[surfer][index] = value
				counting_indices[surfer].append(indexed[index].y)

	var winner: int = -1
	if totals[0] != totals[1]:
		winner = 0 if totals[0] > totals[1] else 1
	else:
		for index in range(maxi(rankings[0].size(), rankings[1].size())):
			var first_score: int = rankings[0][index] if index < rankings[0].size() else 0
			var second_score: int = rankings[1][index] if index < rankings[1].size() else 0
			if first_score != second_score:
				winner = 0 if first_score > second_score else 1
				break

	return {"totals": totals, "counting": counting, "counting_indices": counting_indices, "winner": winner}
