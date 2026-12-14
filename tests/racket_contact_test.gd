extends SceneTree

const Contact = preload("res://racket_contact.gd")
const Flight = preload("res://flight.gd")
const TARGET := Vector3(-0.45,0.06,-5.35)
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func run() -> void:
	var rim_x := Vector3.RIGHT*Contact.RADII.x
	var rim_y := Vector3.UP*Contact.RADII.y
	var rim_transfer := Contact.horizontal_transfer(Contact.CENTER+rim_x)
	check(Contact.horizontal_transfer(Contact.CENTER) == 1.0,"full transfer at centre")
	check(Contact.horizontal_transfer(Contact.CENTER+rim_x*0.5) > rim_transfer,"more loss toward rim")
	check(is_equal_approx(Contact.horizontal_transfer(Contact.CENTER-rim_y),rim_transfer),"elliptic radius is symmetric")
	check(is_equal_approx(Contact.horizontal_transfer(Contact.CENTER+rim_x+Vector3.BACK),rim_transfer),"normal gap covered by assist")
	check(Contact.horizontal_transfer(Contact.CENTER+rim_x*20) >= Contact.MIN_TRANSFER,"assisted loss is bounded")

	var path := Vector3(0.09,0,0.3)
	for direction in [-1,1]:
		var delta: Vector3 = direction*path
		check(is_equal_approx(Contact.swept_fraction(Contact.CENTER-delta,Contact.CENTER+2*delta),1.0/3.0),"both crossing directions locate contact inside the frame")
	check(Contact.swept_fraction(Contact.CENTER+rim_x*1.1-path,Contact.CENTER+rim_x*1.1+path)<0,"outside ellipse retains assistance")
	check(Contact.swept_fraction(Contact.CENTER+path,Contact.CENTER+2*path)<0,"same-side segment has no contact")
	check(is_equal_approx(Contact.swept_fraction(Contact.CENTER-2*rim_x,Contact.CENTER+2*rim_x),0.25),"coplanar sweep finds first rim contact")
	check(Contact.swept_fraction(Contact.CENTER,Contact.CENTER) == 0,"stationary cork on strings")
	check(Contact.swept_fraction(Contact.CENTER+2*rim_x,Contact.CENTER+3*rim_x)<0,"coplanar path moving away misses")
	check(Contact.swept_fraction(Contact.CENTER-rim_x+path,Contact.CENTER+rim_x+path)<0,"parallel path offset from strings misses")

	var tiny_gap := Vector3.BACK*0.0000002
	check(is_equal_approx(Contact.swept_fraction(Contact.CENTER-tiny_gap,Contact.CENTER+2*tiny_gap),1.0/3.0),"shallow crossing preserves contact time")
	check(Contact.swept_fraction(Contact.CENTER+tiny_gap,Contact.CENTER+2*tiny_gap)<0,"shallow same-side motion misses")
	check(Contact.swept_fraction(Contact.CENTER+tiny_gap,Contact.CENTER+rim_x+tiny_gap)<0,"nearby parallel motion misses")

	var game = load("res://Court.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.profile.difficulty = 0
	game.swing = 1.0
	game.pose_player_swing()
	# Sample the contact pose, not the resting racket used before the touch.
	var centre: Vector3 = game.racket.to_global(Contact.CENTER)-game.player.position
	var edge: Vector3 = game.racket.to_global(Contact.CENTER+rim_x)-game.player.position
	game.start_mode(2)
	game.state = "rally"
	game.swing = 1.0
	game.pose_player_swing()
	var impact: Vector3 = game.racket.to_global(Contact.CENTER)
	var start: Vector3 = game.racket.to_global(Contact.CENTER-path)
	var end: Vector3 = game.racket.to_global(Contact.CENTER+path*0.3)
	game.swing = 0.0
	game.previous_shuttle = start
	game.shuttle.position = end
	game.choose_hit(0)
	check(game.owner_side == 0 and game.from.distance_to(impact)<0.0001,"return launches from swept sweet spot instead of overshot endpoint")
	check(game.velocity.is_equal_approx(Flight.launch_velocity(impact,game.dest,game.duration,game.profile.shuttle_kind)),"swept sweet spot yields full transfer")
	for kind in [0,1]:
		game.profile.shuttle_kind = kind
		check_return(game,centre,true)
		check_return(game,edge,false)
		check_return(game,Vector3(-1.65,1.55,-0.4),false)
		game.start_mode(0)
		game.choose_hit(0)
		check(game.predicted_landing.distance_to(game.dest)<0.001,"return penalty must not leak into serve")
	var previous_ratio := 1.0
	for tension in range(20,31,2):
		game.profile.tension = tension
		game.start_mode(2)
		game.state = "rally"
		game.shuttle.position = game.player.position+edge
		game.previous_shuttle = game.shuttle.position
		game.selected_target = TARGET
		game.target_selected = true
		game.choose_hit(0)
		var planned := Flight.launch_velocity(game.from,TARGET,game.duration,game.profile.shuttle_kind)
		var ratio := Vector2(game.velocity.x,game.velocity.z).length()/Vector2(planned.x,planned.z).length()
		check(ratio < previous_ratio and ratio > Contact.MIN_TRANSFER,"rim transfer falls with each tension setting")
		check(is_equal_approx(ratio,Contact.horizontal_transfer(Contact.CENTER+rim_x,tension)),"actual velocity uses configured string tension")
		check(Contact.horizontal_transfer(Contact.CENTER,tension) == 1.0,"sweet spot keeps full transfer at every tension")
		previous_ratio = ratio
	for side in [-1,1]:
		game.start_mode(2)
		game.shot_bank = 1
		game.state = "rally"
		game.shuttle.position = game.player.position+Vector3(0.5*side,1.6,-0.4)
		game.previous_shuttle = game.shuttle.position
		game.choose_hit(1)
		var initial_rate: float = game.brush_rate
		check(signf(initial_rate) == side,"forehand and backhand net brush impart opposite spin")
		var initial_basis: Basis = game.shuttle.basis
		game.step_rally(0.025)
		var neutral := Flight.advance_attitude(initial_basis,game.velocity,0.025)
		var angle := neutral.x.signed_angle_to(game.shuttle.basis.x,neutral.y)
		check(signf(angle) == side and absf(angle)>0.5,"brush affects actual shuttle rotation")
		check(absf(game.brush_rate)<absf(initial_rate),"brush rate decays in flight")
		game.hit_ai(true)
		check(game.brush_rate == 0,"new contact clears residual brush")
	game.queue_free()
	if not failed:
		print("Racket contact tests passed")
	quit(1 if failed else 0)

func check_return(game, offset: Vector3, centred: bool) -> void:
	game.start_mode(2)
	game.state = "rally"
	game.shuttle.position = game.player.position+offset
	game.previous_shuttle = game.shuttle.position
	game.selected_target = TARGET
	game.target_selected = true
	check(game.action_ready(),"assisted return remains available")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = game.hit_center(0)
	game._input(tap)
	check(game.owner_side == 0 and game.dest == TARGET,"touch return preserves intended target")
	var kind: int = game.profile.shuttle_kind
	var ideal := Flight.launch_velocity(game.from,TARGET,game.duration,kind)
	var actual: Vector3 = game.velocity
	check(is_equal_approx(actual.y,ideal.y),"vertical arc timing unchanged")
	check(is_equal_approx(game.hit_speed,actual.length()*3.6),"speed readout reflects actual rebound")
	if centred:
		check(actual.is_equal_approx(ideal),"centred launch unchanged")
	else:
		check(actual.length() < ideal.length(),"off-centre contact slows the shot")
		check(game.predicted_landing.z > TARGET.z+0.01,"prediction is short of requested target")
	var intercept := Flight.ai_intercept(game.from,actual,game.duration,kind)
	check(is_equal_approx(game.ai_receive_position.z,intercept.z-0.28),"AI follows adjusted launch")
	for frame in range(180):
		if game.state != "rally":
			break
		game.step_rally(1.0/60.0)
	check(game.training_good == 1,"assisted shot clears net and lands in bounds")
	check(game.shuttle.position.distance_to(game.predicted_landing) < 0.001,"actual landing matches forecast")
