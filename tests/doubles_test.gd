extends SceneTree

const Doubles = preload("res://doubles.gd")
enum { A, B, C, D }
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func _initialize() -> void:
	test_rotation()
	test_hits()
	test_lines()
	test_scoring()
	if not failed:
		print("Doubles rotation, hits, lines and scoring passed")
	quit(1 if failed else 0)

func test_rotation() -> void:
	# BWF Simplified Rules, doubles example: server, receiver, winning side.
	var game := Doubles.new()
	var rallies := [
		[A, C, 0], [A, D, 1], [D, A, 0], [B, C, 1],
		[C, B, 1], [C, A, 0], [A, C, 0], [A, D, 1]
	]
	var expected := Vector2i.ZERO
	for rally in rallies:
		check(game.server() == rally[0] and game.receiver() == rally[1], "wrong pair at %s" % expected)
		check(game.hit(rally[0]) and game.finish_point(rally[2]), "rally at %s" % expected)
		expected[rally[2]] += 1
		check(not game.finish_point(rally[2]) and game.points == expected, "count each point once")
	check(game.server() == D and game.receiver() == A, "D serves to A at 4-4")

func test_hits() -> void:
	var game := Doubles.new()
	check(game.start(D, B), "far team serves first")
	check(not game.start(A, B) and not game.start(-1, C) and not game.start(A, D, 13), "reject bad setup")
	check(not game.hit(C) and not game.hit(-1) and game.hit(D), "only the designated server")
	check(not game.hit(A) and not game.hit(C) and game.hit(B), "only the diagonal receiver")
	check(not game.hit(B) and game.can_hit(D) and game.hit(C), "either far partner after return")
	check(not game.hit(D) and game.can_hit(B) and game.hit(A), "either near partner after return")
	check(not game.finish_point(2) and game.land(Vector3(3.05, 0, -6.70)), "full court after return")
	check(game.points == Vector2i(1, 0) and game.server() == A and game.receiver() == C, "side out")
	check(game.hit(A) and game.hit(C) and game.hit(A), "same player may play alternate strokes")
	check(not game.lands_in(Vector3(0, 0, 1)), "own half")
	check(not game.lands_in(Vector3(0, 0, -6.71)), "long rally")
	check(game.land(Vector3(-3.06, 0, -5)) and game.points == Vector2i.ONE, "wide rally")

func test_lines() -> void:
	for side in range(2):
		var game := Doubles.new()
		check(game.start(side * 2, (1 - side) * 2), "first serve")
		var z := -1.0 if side == 0 else 1.0
		for parity in range(2):
			var x := z if parity == 0 else -z
			check(game.hit(game.server()), "serve")
			check(game.lands_in(Vector3(0, 0, 1.98 * z)), "short line and centre")
			check(not game.lands_in(Vector3(x, 0, 1.97 * z)), "short")
			check(not game.lands_in(Vector3(x, 0, 5.95 * z)), "past doubles service line")
			check(not game.lands_in(Vector3(3.06 * x, 0, 4 * z)), "wide")
			check(not game.lands_in(Vector3(-x, 0, 4 * z)), "wrong diagonal")
			check(not game.lands_in(Vector3(x, 0, -4 * z)), "wrong end")
			check(game.land(Vector3(3.05 * x, 0, 5.94 * z)), "doubles service corner")
			check(game.points[side] == parity + 1 and game.server() == side * 2, "server retained")
		check(game.hit(game.server()) and game.land(Vector3(z, 0, 6 * z)), "long serve")
		check(game.points[1 - side] == 1 and game.serving_side == 1 - side, "service fault changes server")

func test_scoring() -> void:
	var game := Doubles.new()
	for target in [11, 21]:
		for win_by_two in [false, true]:
			check(game.start(B, D, target, win_by_two) and game.points == Vector2i.ZERO, "new game")
			var cap: int = (15 if target == 11 else 30) if win_by_two else target
			for i in range(cap - 1):
				for side in [0, 1]:
					check(game.hit(game.server()) and game.finish_point(side), "play to cap")
					check(game.winner == -1, "cannot win early by one in deuce")
			check(game.hit(game.server()) and game.finish_point(1) and game.winner == 1, "win at cap")
			check(game.server() == -1 and game.receiver() == -1 and game.next_side() == -1, "no next turn")
			check(not game.hit(D) and not game.land(Vector3.ZERO), "game over locks play")
			check(game.points == Vector2i(cap - 1, cap), "final score")
	check(game.start(A, D), "restart")
	for i in range(11):
		check(game.hit(A) and game.finish_point(0), "same server wins repeated points")
	check(game.winner == 0 and game.points == Vector2i(11, 0), "win at target before cap")
