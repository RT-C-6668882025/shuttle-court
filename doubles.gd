extends RefCounted
## One doubles game. Players 0,1 are the near pair (+Z); 2,3 are the far pair.
## The right-court assignments are for service only, never live player positions.
const Rules = preload("res://game_rules.gd")
const SIDE := 3.05
const BACK := 6.70
const SHORT_SERVICE := 1.98
const LONG_SERVICE := 5.94
const EPS := 0.0001

var points := Vector2i.ZERO
var winner := -1
var serving_side := 0
var _right := Vector2i(0, 2)
var _strokes := 0
var _target := 11
var _win_by_two := true

func start(first_server: int, first_receiver: int, target: int = 11, win_by_two: bool = true) -> bool:
	if first_server not in [0, 1, 2, 3] or first_receiver not in [0, 1, 2, 3]:
		return false
	if (first_server >> 1) == (first_receiver >> 1) or target not in [11, 21]:
		return false
	points = Vector2i.ZERO
	winner = -1
	serving_side = first_server >> 1
	_right[serving_side] = first_server
	_right[1 - serving_side] = first_receiver
	_strokes = 0
	_target = target
	_win_by_two = win_by_two
	return true

func right_service() -> bool:
	return points[serving_side] % 2 == 0

# Both players face the net: diagonally opposed courts are both right or both left.
# Each partner's ID differs only in its low bit.
func _service_player(side: int) -> int:
	if winner != -1:
		return -1
	return _right[side] if right_service() else _right[side] ^ 1

func server() -> int:
	return _service_player(serving_side)

func receiver() -> int:
	return _service_player(1 - serving_side)

func next_side() -> int:
	return -1 if winner != -1 else (serving_side + _strokes) % 2

func can_hit(player: int) -> bool:
	if winner != -1 or player < 0 or player > 3:
		return false
	match _strokes:
		0: return player == server()
		1: return player == receiver()
		_: return (player >> 1) == next_side()

func hit(player: int) -> bool:
	if not can_hit(player):
		return false
	_strokes += 1
	return true

# Coordinates match court.gd. On serve only the diagonal box counts; once
# returned, either partner may play the full width and depth of the other end.
func lands_in(landing: Vector3) -> bool:
	if _strokes == 0 or absf(landing.x) > SIDE + EPS:
		return false
	var end_sign := 1.0 if next_side() == 0 else -1.0
	var depth := landing.z * end_sign
	if _strokes != 1:
		return depth > 0.0 and depth <= BACK + EPS
	var across := landing.x * end_sign * (1.0 if right_service() else -1.0)
	return across >= -EPS and depth >= SHORT_SERVICE - EPS and depth <= LONG_SERVICE + EPS

func land(landing: Vector3) -> bool:
	return finish_point(1 - next_side() if lands_in(landing) else next_side())

# Also usable for a net fault. Score exactly once per rally.
func finish_point(side: int) -> bool:
	if _strokes == 0 or side not in [0, 1]:
		return false
	_strokes = 0
	points[side] += 1
	# BWF 11.1.5: only a serving pair that wins a point switches courts.
	if side == serving_side:
		_right[side] = _right[side] ^ 1
	serving_side = side
	if Rules.match_won(points[side], points[1 - side], _target, _win_by_two):
		winner = side
	return true
