extends SceneTree
## Offline four-corner drill. Coordinates on each half are viewed from the net.
const Rules = preload("res://game_rules.gd")
const CORNERS := [Vector2(-2.15,2.15),Vector2(2.15,2.15),Vector2(-2.15,5.9),Vector2(2.15,5.9)]
const BASE := Vector2(0,3.8)
const TRAINING_RALLIES := 12000
const TEST_RALLIES := 1000
const MAX_SHOTS := 40

var q: Array[PackedFloat64Array] = []
var rng := RandomNumberGenerator.new()

func observation(position: Vector2) -> int:
	return int(position.x > 0) + 2 * int(position.y > BASE.y)

func greedy(state: int) -> int:
	var values := q[state]
	var best := 0
	for action in range(1,4):
		if values[action] > values[best]:
			best = action
	return best

# policy indices: 0 = learned, 1 = uniform random, 2 = rules-based balanced AI
func rally(training: bool, policies: Vector2i, opener: int, counts: PackedInt32Array) -> Vector2i:
	var positions := [CORNERS[rng.randi_range(0,3)], CORNERS[rng.randi_range(0,3)]]
	var hitter := opener
	for turn in range(MAX_SHOTS):
		var receiver := 1-hitter
		var state := observation(positions[receiver])+4*observation(positions[hitter])
		var action := greedy(state)
		if policies[hitter] == 1 or (training and rng.randf() < 0.20):
			action = rng.randi_range(0,3)
		elif policies[hitter] == 2:
			var p: Vector2 = positions[receiver]
			action = observation(Rules.ai_target(Vector3(p.x,0,p.y),0,1,turn))
		if hitter == 0:
			counts[action] += 1
		var target: Vector2 = CORNERS[action]
		var kind := 1 if action < 2 else 0
		var duration := Rules.shot_plan(kind,1.8,1.0,target.x,24,0).z
		var speed := rng.randf_range(2.0,3.5)
		var missed: bool = positions[receiver].distance_to(target) > speed*duration+0.4
		positions[receiver] = target
		positions[hitter] = positions[hitter].move_toward(BASE,duration*1.2)
		if training:
			var next := observation(positions[hitter])+4*observation(target)
			# Next state belongs to the opponent. A capped rally is a draw.
			var reward := 1.0 if missed else (0.0 if turn+1 == MAX_SHOTS else -0.95*q[next][greedy(next)])
			q[state][action] += 0.08*(reward-q[state][action])
		if missed:
			return Vector2i(hitter,turn+1)
		hitter = receiver
	return Vector2i(-1,MAX_SHOTS)

func evaluate(candidate: int, opponent: int) -> Dictionary:
	var counts := PackedInt32Array([0,0,0,0])
	var wins := 0
	var draws := 0
	var shots := 0
	for trial in range(TEST_RALLIES):
		rng.seed = 31000 + trial
		var outcome := rally(false,Vector2i(candidate,opponent),trial%2,counts)
		wins += int(outcome.x == 0)
		draws += int(outcome.x == -1)
		shots += outcome.y
	return {"wins":wins,"draws":draws,"mean_shots":float(shots)/TEST_RALLIES,"placements":Array(counts)}

func _initialize() -> void:
	for state in range(16):
		q.append(PackedFloat64Array([0,0,0,0]))
	rng.seed = 12013
	var counts := PackedInt32Array([0,0,0,0])
	for trial in range(TRAINING_RALLIES):
		rally(true,Vector2i.ZERO,trial%2,counts)
	for state in range(16):
		var receiver: Vector2 = CORNERS[state%4]
		var hitter: Vector2 = CORNERS[state>>2]
		var deployed := Rules.ai_target(Vector3(receiver.x,0,receiver.y),Rules.SELF_PLAY_STYLE,1,0,Vector3(hitter.x,0,-hitter.y))
		if deployed != CORNERS[greedy(state)]:
			push_error("Deployed policy differs from trained action in state %d" % state)
			quit(1)
			return
	var learned := evaluate(0,1)
	var random := evaluate(1,1)
	var balanced := evaluate(0,2)
	print("Four-corner self-play: learned vs random ",learned,"; random vs random ",random,"; learned vs balanced ",balanced)
	if learned.wins <= random.wins or learned != evaluate(0,1):
		push_error("Frozen policy must outperform random placement and reproduce its evaluation")
		quit(1)
	else:
		quit()
