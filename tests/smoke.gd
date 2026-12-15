extends SceneTree

func _initialize() -> void:
	call_deferred("run")

var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func run() -> void:
	var flight = load("res://flight.gd")
	var origin := Vector3(0,2,3)
	var target := Vector3(1,0.06,-5)
	var vel: Vector3 = flight.launch_velocity(origin,target,1.5)
	var pos := origin
	for i in range(90):
		var sample: Array[Vector3] = flight.advance(pos,vel,1.0/60.0)
		pos = sample[0]
		vel = sample[1]
	check(pos.distance_to(target)<0.02,"drag solver reaches target")
	check(flight.swept_distance(Vector3(-2,0,0),Vector3(2,0,0),Vector3.ZERO)<0.001,"swept contact")
	var short_step := Vector3.RIGHT*0.0004
	check(flight.swept_distance(Vector3.ZERO,short_step,short_step*0.75)<1e-8,"submillimetre sweep reaches interior contact")
	check(absf(flight.swept_distance(Vector3.ZERO,short_step,short_step*2)-short_step.length())<1e-8,"short sweep clamps beyond endpoint")
	check(flight.swept_distance(origin,origin,target)==origin.distance_to(target),"stationary sweep uses point distance")
	var spin_velocity := Vector3.DOWN*12
	var spun: Basis = flight.advance_attitude(Basis.IDENTITY,spin_velocity,0.05)
	check(spun.y.is_equal_approx(Vector3.UP) and spun.x.distance_to(Vector3.RIGHT)>0.1,"axial spin with stable tail")
	var reversed: Basis = flight.advance_attitude(Basis.IDENTITY,-spin_velocity,1.0/60)
	check(reversed.y.y < 1 and reversed.y.y > 0,"reverse hit begins a gradual flip")
	for i in range(60):
		reversed = flight.advance_attitude(reversed,-spin_velocity,1.0/60)
	check(reversed.y.dot(Vector3.DOWN)>0.9999 and absf(reversed.determinant()-1)<0.0001,"flip converges without scale drift")
	check(flight.advance_attitude(spun,Vector3.ZERO,0.1) == spun,"stationary shuttle retains attitude")
	var half_step: Basis = flight.advance_attitude(Basis.IDENTITY,spin_velocity,0.025)
	check(flight.advance_attitude(half_step,spin_velocity,0.025).is_equal_approx(spun),"aligned spin is independent of step subdivision")
	for kind in [0,1]:
		for direction in [Vector3(-4,12,8),Vector3(2,-7,-9)]:
			var forecast: Vector3 = flight.predict_landing(origin,direction,kind)
			var sampled := origin
			var sampled_vel: Vector3 = direction
			while sampled.y > 0.06:
				var prev := sampled
				var step: Array[Vector3] = flight.advance(sampled,sampled_vel,1.0/120.0,kind)
				sampled = step[0]
				sampled_vel = step[1]
				if sampled.y <= 0.06:
					var fraction := (prev.y-0.06)/(prev.y-sampled.y)
					check(forecast.distance_to(prev.lerp(sampled,fraction))<0.001,"forecast matches sampled descent within 1 mm")
	var game = load("res://Court.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	check(game.state == "serve", "scene initializes in serve state")
	check(game.camera.current, "third-person camera must be active")
	check(game.camera.position.y > 5.0 and game.camera.position.z > game.player.position.z,"wide third-person camera")
	var rules = load("res://game_rules.gd")
	for kind in range(8):
		var plan: Vector3 = rules.shot_plan(kind,2.5,1.0,1.0,24,0)
		check(plan.y < 0 and plan.z > 0,"all eight shots have legal plans")
	check(not rules.match_won(21,20,21) and rules.match_won(30,29,21),"21 point deuce and cap")
	var start: Vector3 = game.player.position
	game.profile.difficulty = 1
	game.profile.match_target = 11
	game.profile.shuttle_kind = 0
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = Vector2(120,550)
	down.pressed = true
	game._input(down)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = down.position+Vector2(3,4)
	game._input(drag)
	game.move_ctl(0.1)
	check(game.stick.is_zero_approx() and game.player.position.is_equal_approx(start),"five-pixel thumb jitter does not move the player")
	drag.position = Vector2(165,550)
	game._input(drag)
	game.move_ctl(0.1)
	check(game.player.position.x > start.x + 0.2, "touch drag moves player")
	down.pressed = false
	game._input(down)
	check(game.stick == Vector2.ZERO, "touch release recenters stick")
	down.pressed = true
	for interruption in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
		game._input(down)
		game._input(drag)
		var second := InputEventScreenTouch.new()
		second.index = 1
		second.canceled = true
		game._input(second)
		check(game.move_id == 0 and game.stick.x > 0,"other finger cancellation preserves joystick")
		game.notification(interruption)
		game._input(drag)
		check(game.move_id == -1 and game.stick.is_zero_approx(),"interruption releases joystick and ignores stale drag")
	game._input(down)
	game._input(drag)
	var canceled := down.duplicate() as InputEventScreenTouch
	canceled.canceled = true
	game._input(canceled)
	check(game.move_id == -1 and game.stick.is_zero_approx(),"primary touch cancellation releases joystick")
	game.player.position = start
	for server_score in [0,1]:
		game.points = [server_score,0]
		game.owner_side = 0
		game.reset_point()
		game.refresh_hud()
		check(game.hit_labels[1].visible and game.hit_labels[1].text == "反手短发","short serve selectable")
		var tap := InputEventScreenTouch.new()
		tap.pressed = true
		tap.position = game.hit_center(1)+Vector2(55,0)
		check(game.hit_button_at(tap.position+Vector2(2,0)) == 0,"touch margin on long-serve side chooses nearest button")
		game._input(tap)
		check(game.backhand and game.player_arm.rotation.z < 0,"short serve shows backhand at contact")
		check(game.state == "rally" and game.dest.z < -1.98 and game.dest.z > -2.5 and game.dest.x * game.serve_x < 0,"short serve targets diagonal forecourt")
		while game.shuttle.position.z > 0 and game.state == "rally":
			game.step_rally(1.0/60.0)
		check(game.state == "rally","short serve clears net")
	game.points = [0,0]
	game.reset_point()
	game.hit()
	check(not game.backhand and game.player_arm.rotation.z > 0,"deep serve shows forehand at contact")
	check(game.dest.z < -5.5,"long serve targets backcourt")
	check(game.state == "rally" and game.owner_side == 0, "player serve starts a rally")
	game.dest = Vector3(8,0.06,-10)
	for i in range(125):
		game.step_rally(1.0/60.0)
		if game.owner_side == 1 or game.state != "rally":
			break
	check(game.state == "rally" and game.owner_side == 1, "CPU returns actual serve even when planned target is stale")
	game.swing = 0
	game.shuttle.position = Vector3(0,2,-3)
	game.previous_shuttle = game.shuttle.position
	check(not game.action_ready(),"out of range action disabled")
	game.choose_hit(2)
	check(game.owner_side == 1,"disabled button cannot swing")
	game.shuttle.position = game.player.position + Vector3(0,1.5,-0.75)
	game.previous_shuttle = game.shuttle.position
	check(game.action_ready(),"in range action enabled")
	game.swing = 0
	game.hit()
	check(game.owner_side == 0 and game.state == "rally", "reachable return reverses flight")
	game.shuttle.position = Vector3(0,0.3,1)
	game.launch(0,Vector3(0,0.06,-1),0.5,0.1)
	for i in range(35):
		if game.state == "rally":
			game.step_rally(1.0/60.0)
	check(game.state == "point" and game.points[1] == 1 and game.last_call.begins_with("触网"), "net fault awards CPU a point")
	game.shuttle.position = Vector3(0,2.5,-3)
	game.launch(1,Vector3(3.2,0.06,5),1.2,2.0)
	for i in range(80):
		if game.state == "rally":
			game.step_rally(1.0/60.0)
	check(game.state == "point" and game.points[0] == 1 and game.last_call.begins_with("出界"), "out awards player a point")
	check(is_equal_approx(game.shuttle.position.y,0.06),"terminal pose on floor")
	game.shuttle.position = Vector3(0,2,-3)
	game.launch(1,Vector3(game.SIDE,0.06,game.BACK),1.8,0)
	var original_kind: int = game.profile.shuttle_kind
	game.menu_action(8)
	check(game.profile.shuttle_kind != original_kind,"menu changes next rally shuttle selection")
	game.dest = Vector3(4,0.06,8)
	game.step_rally(2.0)
	check(game.last_call.begins_with("界内") and game.shuttle.position.distance_to(Vector3(game.SIDE,0.06,game.BACK))<0.001,"actual corner landing scores despite stale aim and large timestep")
	check(game.surface_audio.stream == game.floor_sound and game.surface_audio.position == game.shuttle.position,"first ground impact plays floor sound at the actual line")
	var first_impact_db: float = game.surface_audio.volume_db
	var impact_score: Array = game.points.duplicate()
	var impact: Vector3 = game.shuttle.position
	game._physics_process(0.03)
	check(game.shuttle.position.y > impact.y and game.shuttle.position.z > impact.z,"corner shot rebounds upward and beyond the line")
	game._physics_process(0.7)
	var settled: Vector3 = game.shuttle.position
	check(game.surface_audio.position == settled and game.surface_audio.volume_db < first_impact_db,"weaker second bounce is quieter at the new floor contact")
	check(is_equal_approx(settled.y,0.06) and game.rebound_velocity.is_zero_approx(),"second contact dissipates rebound and stops at floor")
	game._physics_process(0.05)
	check(game.shuttle.position == settled and game.points == impact_score and game.last_call.begins_with("界内"),"post-point bounce does not change score or line call")
	game.shuttle.position = Vector3(0,0.8,0.15)
	game.launch(0,Vector3(0,0.06,-2),0.35,0)
	check(game.rally_shuttle_kind == game.profile.shuttle_kind,"next rally uses newly selected shuttle")
	game.menu_action(8)
	game.step_rally(0.6)
	check(game.last_call.begins_with("触网") and absf(game.shuttle.position.z)<0.001,"net contact precedes ground in same step")
	check(game.surface_audio.stream == game.net_sound and game.surface_audio.position == game.shuttle.position,"net impact selects a distinct sound at the mesh")
	var net_score: Array = game.points.duplicate()
	var net_impact: Vector3 = game.shuttle.position
	check(game.net_cords.get_shader_parameter("impulse") < 0 and game.net_contact_time == 0,"net receives directed impact")
	game._physics_process(0.05)
	check(game.shuttle.position.z > 0 and game.shuttle.position.y < net_impact.y and game.net_contact_time > 0,"net sheds shuttle onto striker side")
	game._physics_process(1.0)
	check(game.net_contact_time == 1.0 and is_equal_approx(game.shuttle.position.y,0.06) and game.points == net_score,"net settles and grounded shuttle does not score twice")
	game.points = [10,0]
	game.finish_point(0,"IN")
	check(game.state == "match", "game ends at 11 with a two-point lead")
	game.hit()
	check(game.state == "serve" and game.points == [0,0], "restart clears score")
	game.start_mode(2)
	check(game.owner_side == 1 and game.mode == 2,"training starts with AI feed")
	game.finish_point(0,"IN")
	check(game.drill_count == 1 and game.owner_side == 1,"training repeats feed")
	var sample_profile = load("res://player_profile.gd").new()
	var sample_path := "user://smoke-shot-profile-%d.cfg" % OS.get_process_id()
	var legacy := ConfigFile.new()
	legacy.set_value("career","hits",9)
	legacy.save(sample_path)
	sample_profile.load_data(sample_path)
	check(sample_profile.hits == 9 and sample_profile.shot_counts[2] == 0,"legacy totals preserved")
	check(sample_profile.scored_rallies == 0 and sample_profile.rally_strokes == 0,"legacy profile has no fabricated rally history")
	sample_profile.record_hit(85.5,2)
	sample_profile.record_hit(72,2)
	var previous_bytes := FileAccess.get_file_as_bytes(sample_path)
	check(DirAccess.make_dir_absolute(sample_path+".tmp") == OK,"simulate unavailable staging file")
	check(sample_profile.save_data(sample_path) != OK,"profile reports staging failure")
	check(FileAccess.get_file_as_bytes(sample_path) == previous_bytes,"failed save preserves previous profile")
	DirAccess.remove_absolute(sample_path+".tmp")
	check(sample_profile.save_data(sample_path) == OK,"successful retry replaces profile")
	var restored = load("res://player_profile.gd").new()
	restored.load_data(sample_path)
	check(restored.shot_counts[2] == 2 and restored.shot_counts[1] == 0 and restored.shot_peaks[2] == 85.5,"per-shot count and peak survive reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sample_path))
	game.menu_open = true
	game.profile = restored
	game.menu_action(15)
	check(game.stats_panel.text.contains("100.0%"),"usage share uses classified returns despite legacy totals")
	check(game.stats_panel.visible and game.stats_panel.text.contains("杀球    2 次    85.5"),"menu renders stroke statistics")
	game.pointer_menu(Vector2.ZERO)
	check(not game.stats_open and game.menu_open,"statistics returns to menu")
	var menu_key := InputEventKey.new()
	menu_key.pressed = true
	var previous_bank: int = game.shot_bank
	for key in [KEY_UP,KEY_LEFT,KEY_TAB,KEY_RIGHT,KEY_RIGHT,KEY_RIGHT,KEY_DOWN]:
		menu_key.keycode = key
		game._input(menu_key)
	check(game.menu_selection == 5 and game.shot_bank == previous_bank,"menu arrows respect grid edges and isolate play shortcuts")
	var previous_view: bool = game.profile.first_person
	menu_key.keycode = KEY_ENTER
	game._input(menu_key)
	check(game.profile.first_person != previous_view and game.menu_open,"keyboard activates the selected camera setting")
	game._input(menu_key)
	game.menu_action(27)
	var doubles = game.doubles_court
	check(doubles != null and doubles.players.size() == 4,"settings launches a four-player doubles court")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	for frame in range(45):
		doubles._physics_process(1.0/60)
	tap.position = doubles.screen(Vector2(1.5,-4))
	game._input(tap)
	for frame in range(90):
		doubles._physics_process(1.0/60)
	check(doubles.game.points == Vector2i(0,1) and doubles.game.server() == 3,"wrong diagonal serve lands untouched and rotates service")
	for frame in range(48):
		doubles._physics_process(1.0/60)
	check(doubles.flying and doubles.game.next_side() == 0,"opponents serve automatically after winning the point")
	var returned := false
	tap.position = doubles.screen(Vector2(-1.0,-4.0))
	for frame in range(90):
		doubles._physics_process(1.0/60)
		game._input(tap)
		if doubles.flying and doubles.game.next_side() == 1:
			returned = true
			break
	check(returned,"near pair can return the CPU serve by tapping the far court")
	tap.position = Vector2(30,20)
	game._input(tap)
	check(game.doubles_court == null and game.menu_open,"touch back returns to settings")
	var previous_doubles_kind: int = game.profile.shuttle_kind
	game.profile.shuttle_kind = 1
	game.menu_action(28)
	doubles = game.doubles_court
	for frame in range(45):
		doubles._physics_process(1.0/60)
	tap.position = doubles.screen(Vector2(1.5,-4))
	game._input(tap)
	check(not doubles.flying,"far half cannot serve for the near players")
	tap.position = doubles.screen(Vector2(-1.5,4))
	game._input(tap)
	check(doubles.shuttle_kind == 1 and doubles.velocity.is_equal_approx(flight.launch_velocity(doubles.ball,Vector3(-1.5,0.06,-4),1.35,1)),"local doubles uses selected nylon launch speed")
	check(doubles.flying and doubles.landing.is_equal_approx(Vector2(-1.5,-4.0)),"near team's touch mirrors across the net")
	tap.position = doubles.screen(Vector2(1.0,-4.0))
	var far_return := false
	for frame in range(90):
		doubles._physics_process(1.0/60)
		game._input(tap)
		if doubles.flying and doubles.game.next_side() == 0:
			far_return = true
			break
	check(far_return,"far team returns from its half on the same screen")
	for frame in range(180):
		doubles._physics_process(1.0/60)
	check(doubles.game.points == Vector2i(0,1) and not doubles.flying,"far team wins untouched return and waits for human service")
	tap.position = doubles.screen(Vector2(-1.8,-4))
	game._input(tap)
	check(doubles.flying and doubles.game.next_side() == 0,"winning far team serves the next rally from its half")
	tap.position = Vector2(30,20)
	game._input(tap)
	game.profile.shuttle_kind = previous_doubles_kind
	game.play_hit(true,true)
	check(game.hit_audio.stream == game.smash_sound and game.smash_sound.data.size() > game.tap_sound.data.size(),"smash uses its own sound")
	game.play_hit(false)
	check(game.hit_audio.stream == game.tap_sound,"ordinary CPU contact after smash uses tap")
	game.shoe_audio.track(game.player.position,Vector3.RIGHT*4,0.016)
	game.shoe_audio.track(game.player.position,Vector3.LEFT*4,0.016)
	check(game.shoe_audio.cooldown > 0 and game.shoe_audio.position == game.player.position,"direction reversal triggers positional squeak")
	game.reset_point()
	game.shoe_audio.track(game.player.position,Vector3.ZERO,0.016)
	check(game.shoe_audio.cooldown == 0,"point reset produces no braking sound")
	game.menu_open = false
	game.start_mode(0)
	game.hit()
	var aim_target := Vector3(-1.3,0,-5.3)
	var target_pixel: Vector2 = game.camera.unproject_position(aim_target)
	var aim_press := InputEventScreenTouch.new()
	aim_press.pressed = true
	aim_press.position = target_pixel
	game._input(aim_press)
	check(game.target_selected and game.selected_target.distance_to(aim_target+Vector3.UP*0.06) < 0.01,"tap selects actual far-court position")
	game.stick = Vector2.RIGHT
	game.move_ctl(0.1)
	game.owner_side = 1
	game.swing = 0
	game.shuttle.position = game.player.position+Vector3(0,1.75,-0.5)
	game.choose_hit(0)
	check(game.dest.distance_to(aim_target+Vector3.UP*0.06) < 0.01 and not game.target_selected,"movement preserves placement until return")
	check(not game.pointer_menu(game.camera.unproject_position(Vector3(3.3,0,-4))),"out-of-court tap rejected")
	game.pointer_menu(target_pixel)
	game.reset_point()
	check(not game.target_selected,"point reset clears placement")
	for i in range(game.REPLAY_LIMIT+2):
		game.player.position.x = i*0.01
		game.player_arm.rotation.x = 0.001*i
		game.capture_frame()
	game.shuttle.rotation.z = 0.75
	game.finish_point(0,"IN")
	game.reset_point()
	game.player_arm.rotation.x = -0.25
	game.start_replay()
	check(is_equal_approx(game.player_arm.rotation.x,0.003),"replay starts with oldest retained pose")
	var speed_touch := InputEventScreenTouch.new()
	speed_touch.pressed = true
	speed_touch.position = game.shot_label.get_global_rect().get_center()
	for rate in [0.2,1.0,0.4]:
		var before: float = game.replay_index
		game._input(speed_touch)
		game.tick_replay(1.0/Engine.physics_ticks_per_second)
		check(is_equal_approx(game.replay_index-before,rate) and game.shot_label.text.contains("%.1f 倍" % rate),"touch speed changes playback rate without seeking")
	game.stop_replay()
	game.start_replay()
	var replay_rate: float = Engine.physics_ticks_per_second*0.4
	game.tick_replay(0.5/replay_rate)
	check(is_equal_approx(game.player.position.x,0.035) and is_equal_approx(game.player_arm.rotation.x,0.0035),"slow motion interpolates position and rotation between captures")
	var pause_touch := InputEventScreenTouch.new()
	pause_touch.pressed = true
	pause_touch.position = game.prompt.get_global_rect().get_center()
	game._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	game.tick_replay(3.0)
	check(game.replay_paused and is_equal_approx(game.replay_index,0.5),"backgrounded replay retains fractional sample")
	game._input(pause_touch)
	check(not game.replay_paused,"touch resumes after background pause")
	game._input(pause_touch)
	var paused_camera: Transform3D = game.camera.transform
	game._physics_process(1.0)
	check(game.replay_on and game.prompt.text.contains("已暂停") and is_equal_approx(game.replay_index,0.5) and game.camera.transform == paused_camera,"touch pauses replay at the interpolated frame")
	var frame_tap := InputEventScreenTouch.new()
	frame_tap.pressed = true
	frame_tap.position = game.replay_step_button(-1).get_center()
	game._input(frame_tap)
	game._input(frame_tap)
	check(game.replay_index == 0 and is_equal_approx(game.player.position.x,0.03),"back step snaps to oldest saved sample and stays there")
	frame_tap.position = game.replay_step_button(1).get_center()
	game._input(frame_tap)
	check(game.replay_paused and game.replay_index == 1 and is_equal_approx(game.player.position.x,0.04),"touch advances exactly one recorded sample")
	var seek_back := InputEventKey.new()
	seek_back.keycode = KEY_LEFT
	seek_back.pressed = true
	game._input(seek_back)
	check(game.replay_index == 0 and game.replay_paused,"keyboard frame step moves backward and holds")
	var resume_key := InputEventKey.new()
	resume_key.keycode = KEY_SPACE
	resume_key.pressed = true
	game._input(resume_key)
	check(not game.replay_paused and game.prompt.text.contains("点此暂停"),"space resumes paused replay")
	game.tick_replay((game.REPLAY_LIMIT-3.5)/replay_rate)
	check(is_equal_approx(game.player.position.x,0.01*(game.REPLAY_LIMIT-0.5)),"interpolation stays chronological across ring boundary")
	game.tick_replay(3.0/replay_rate)
	check(is_equal_approx(game.shuttle.rotation.z,0.75),"terminal frame includes shuttle attitude")
	game.tick_replay(1.0)
	check(not game.replay_on and is_equal_approx(game.player_arm.rotation.x,-0.25) and game.shuttle.rotation.is_zero_approx(),"playback restores live pose")
	game.menu_action(19)
	check(game.menu_labels[19].text == "已保存上回合","menu confirms rally save")
	for first_person_view in [true,false]:
		game.menu_action(5)
		check(game.profile.first_person == first_person_view,"settings switch camera mode immediately")
		var reopened = load("res://Court.tscn").instantiate()
		root.add_child(reopened)
		check(reopened.profile.first_person == first_person_view,"camera preference survives scene restart")
		check(is_equal_approx(reopened.camera.fov,95.0 if first_person_view else 79.0),"restored view uses selected field of view on its first frame")
		reopened.start_replay()
		check(reopened.replay_on and is_equal_approx(reopened.player_arm.rotation.x,0.003),"saved replay starts on oldest retained frame after restart")
		var track: Rect2 = reopened.replay_track()
		var seek := InputEventScreenTouch.new()
		seek.pressed = true
		seek.position = Vector2(track.end.x+5,track.get_center().y)
		reopened._input(seek)
		reopened._physics_process(0.5)
		check(reopened.replay_on and reopened.replay_paused and reopened.replay_index == game.REPLAY_LIMIT-1,"tap seeks to saved final frame and holds it")
		var duration_text := "%.2f" % ((game.REPLAY_LIMIT-1.0)/Engine.physics_ticks_per_second)
		check(reopened.speed_label.text == "录像 %s / %s 秒" % [duration_text,duration_text],"saved replay shows source time at final sample")
		seek.position.x = track.position.x-5
		reopened._input(seek)
		check(reopened.speed_label.text == "录像 0.00 / %s 秒" % duration_text,"rewind shows zero source time")
		check(is_equal_approx(reopened.player_arm.rotation.x,0.003),"seek backwards reaches oldest frame of wrapped recording")
		seek.position.x = track.get_center().x
		reopened._input(seek)
		check(is_equal_approx(reopened.player.position.x,(3.0+(game.REPLAY_LIMIT-1)*0.5)*0.01),"midpoint selects interpolated chronological pose")
		reopened._input(resume_key)
		reopened.tick_replay((game.REPLAY_LIMIT-1.0)*0.5/replay_rate)
		check(is_equal_approx(reopened.shuttle.rotation.z,0.75),"saved replay preserves terminal attitude")
		reopened.free()
		game.player.position.x = -2.0
		game.update_camera(0.1)
		var live_view: Transform3D = game.camera.transform
		game.start_replay()
		check(not game.camera.transform.is_equal_approx(live_view),"first replay sample updates camera before the next physics tick")
		game._physics_process(0.05)
		game.pointer_menu(Vector2.ZERO)
		check(game.camera.transform.is_equal_approx(live_view),"touch exit restores exact live camera")
		game.start_replay()
		game._physics_process(60.0)
		check(not game.replay_on and game.camera.transform.is_equal_approx(live_view),"automatic replay end restores exact live camera")
	game.start_replay()
	game.pointer_menu(Vector2.ZERO)
	check(not game.replay_on and not game.menu_open and is_equal_approx(game.player_arm.rotation.x,-0.25),"touch exits replay without advancing play")
	game.start_mode(0)
	game.profile.difficulty = 1
	game.profile.ai_style = 1
	game.shuttle.position = Vector3(0,1.9,-3.2)
	game.player.position = Vector3(1,0,5)
	game.hit_ai(false)
	check(game.hit_audio.stream == game.smash_sound and game.duration < 1.0 and game.dest.x < 0,"attacker smashes high contact away from receiver")
	check(game.smash_in_flight and game.trail.size() == 1,"AI smash starts new visual trail at contact")
	var base: Vector3 = rules.recovery_base(game.predicted_landing,1)
	var before: Vector3 = game.ai.position
	game.step_rally(0.1)
	check(game.ai.position.distance_to(base) < before.distance_to(base),"AI recovers toward expected reply")
	game.shuttle.position.y = 0.8
	game.hit_ai(false)
	check(game.hit_audio.stream == game.tap_sound and game.dest.z >= 5.9 and game.duration > 1.8,"low contact produces a deep lift")
	check(rules.recovery_base(Vector3(2,0,2),1).z > rules.recovery_base(Vector3(-2,0,6),2).z,"attacking short placement recovers farther forward")
	game.profile.ai_style = 0
	for level in [1,2]:
		game.profile.difficulty = level
		for receiver in [Vector3(1.8,0,2.1),Vector3(-1.8,0,5.8)]:
			game.shuttle.position = Vector3(0,2.0,-3.2)
			game.player.position = receiver
			game.hit_ai(false)
			var landing: Vector3 = game.predicted_landing
			check(landing.x*receiver.x < 0,"balanced opponent targets the opposite sideline")
			check(landing.z > 5.5 if receiver.z < 3.8 else landing.z < 2.6,"balanced opponent sends front receiver deep and back receiver short")
			check(absf(landing.x) <= 2.59 and landing.z >= 0 and landing.z <= 6.70,"tactical return lands inside singles court")
	game.profile.difficulty = 1
	for side in [-1,1]:
		game.state = "rally"
		game.owner_side = 1
		game.swing = 0.0
		game.shuttle.position = game.player.position+Vector3(side*0.6,1.5,-0.2)
		game.choose_hit(0)
		check(game.owner_side == 0 and game.backhand == (side < 0),"reachable side selects stroke hand")
		check(game.racket.rotation.y*side < 0,"racket face turns with stroke hand")
	game.reset_point()
	check(not game.backhand and is_equal_approx(game.player_arm.rotation.z,-0.25),"reset restores neutral shoulder")
	game.start_mode(3)
	for i in range(20):
		game.shuttle.position = Vector3(0,2.8,2.0)
		game.shot = 0 if i == 2 else 2
		var zone: Rect2 = game.stroke_training_zone()
		var landing := zone.get_center()
		check((landing.x < 0) == (i%2 == 0),"smash target alternates")
		if i == 1:
			landing.x *= -1
		game.ai.position = Vector3(landing.x,0,landing.y)
		game.launch(0,Vector3(landing.x,0.06,landing.y),1.2,0)
		for tick in range(90):
			if game.state != "rally":
				break
			game.step_rally(1.0/60)
		check(game.drill_count == i+1,"one feed records one attempt")
		if i < 19:
			game.reset_point()
	check(game.state == "match" and game.training_good == 18,"wrong lane and wrong stroke excluded from twenty feeds")
	game.hit()
	check(game.drill_count == 0 and game.training_good == 0 and game.owner_side == 1,"restart clears training results")
	game.profile.difficulty = 2
	game.profile.ai_style = 1
	game.profile.match_target = 11
	var starting_titles: int = game.profile.titles
	game.start_mode(4)
	for round_index in range(3):
		check(game.match_difficulty == round_index and game.opponent_style == [0,2,1][round_index],"tournament opponent follows round")
		game.points = [10,round_index]
		game.finish_point(0,"IN")
		game.refresh_hud()
		var results := PackedStringArray(["八强赛 11–0","半决赛 11–1","决赛 11–2"])
		check(game.hint_label.text == " / ".join(results.slice(0,round_index+1)),"tournament retains each completed round score in order")
		check(game.touch_label.text == ("下一轮" if round_index < 2 else "重新参赛"),"round result has the correct action")
		game.hit()
	check(game.tournament_round == 0 and game.match_difficulty == 0,"new tournament starts at opening difficulty")
	var career = load("res://player_profile.gd").new()
	career.load_data()
	check(career.titles == starting_titles+1,"winning the final persists one championship")
	game.points = [0,10]
	game.finish_point(1,"IN")
	game.refresh_hud()
	check(game.hint_label.text == "八强赛 0–11","new tournament shows only current run on elimination")
	game.hit()
	check(game.tournament_round == 0 and game.profile.titles == starting_titles+1,"elimination restarts without awarding a title")
	game.start_mode(0)
	check(game.match_difficulty == 2 and game.opponent_style == 1,"singles keeps preferred settings")
	game.start_mode(0)
	game.player.position = Vector3(0,0,3)
	game.shuttle.position = Vector3(2.1,1.0,3)
	game.launch(1,Vector3(2.4,0.06,4),0.5,0)
	game.velocity.y = -1
	game.stick = Vector2.LEFT
	game.move_ctl(0.01)
	check(game.lunge_time == 0,"moving away from low ball cannot lunge")
	game.stick = Vector2.RIGHT
	game.stamina = 7
	game.move_ctl(0.01)
	check(game.lunge_time == 0,"exhausted player cannot lunge")
	game.stamina = 100
	var start_x: float = game.player.position.x
	game._physics_process(0.04)
	check(game.player.position.x-start_x > 0.3 and game.stamina < 93 and game.lunge_time > 0,"low-ball approach extends step and spends stamina")
	check(game.player_legs[1].rotation.z > 0,"leading leg extends toward low ball")
	game.move_ctl(0.04)
	check(game.stamina > 90,"lunge charges once during recovery")
	game.owner_side = 0
	game.recovering = true
	game.stick = Vector2.ZERO
	game.predicted_landing = Vector3(-2,0,-5)
	var lunge_start := Vector2(game.player.position.x,game.player.position.z)
	var remaining_step: Vector2 = game.lunge_direction*game.lunge_time*3.0
	game.move_ctl(game.lunge_time)
	var planted := Vector2(game.player.position.x,game.player.position.z)
	check(planted.is_equal_approx(lunge_start+remaining_step),"assisted recovery waits for the lunging foot to plant")
	game.move_ctl(0.05)
	check(game.player.position.x < planted.x,"assisted recovery starts after the lunge finishes")
	game.reset_point()
	check(game.lunge_time == 0 and game.lunge_cooldown == 0 and game.player_legs[1].rotation.is_zero_approx(),"new point clears lunge pose")
	game.state = "rally"
	game.owner_side = 1
	game.lunge_time = 0
	for direction in [-1,1]:
		var velocity_side := Vector3.RIGHT*float(direction)*4
		game.player_gait = PI*0.5*direction
		game.predicted_landing = game.player.position+Vector3.RIGHT*float(direction)*0.8
		game.pose_player_steps(velocity_side,0.0)
		var left_shoe = game.player_legs[0].get_child(1)
		var right_shoe = game.player_legs[1].get_child(1)
		check(left_shoe.global_position.x < right_shoe.global_position.x,"short shuffle preserves foot order")
		game.predicted_landing = game.player.position+Vector3.RIGHT*float(direction)*2.5
		game.pose_player_steps(velocity_side,0.0)
		check(left_shoe.global_position.x > right_shoe.global_position.x and absf(left_shoe.global_position.z-right_shoe.global_position.z)>0.2,"long lateral chase crosses feet with depth clearance")
	game.pose_player_steps(Vector3.ZERO,0.1)
	check(game.player_legs[0].rotation.is_zero_approx() and game.player_legs[1].rotation.is_zero_approx(),"stopped feet return to neutral")
	game.start_mode(0)
	game.state = "rally"
	game.owner_side = 1
	game.shuttle.position = game.player.position+Vector3(0.4,2.6,-0.5)
	game.choose_hit(2)
	check(game.smash_in_flight and game.trail[0] == game.from,"player smash starts trail at contact")
	var launch_intensity: float = game.smash_trail_intensity()
	game.step_rally(0.1)
	check(game.smash_trail_intensity() < launch_intensity and game.trail.size() == 2,"smash trail responds to deceleration")
	game.hit_ai(true)
	check(not game.smash_in_flight and game.smash_trail_intensity() == 0 and game.trail.size() == 1,"ordinary stroke clears smash feedback")
	for batch_name in ["CrowdBodies","CrowdHeads"]:
		var audience = game.get_node(batch_name)
		check(audience.multimesh.instance_count == 72,"both stands populated in one batch per mesh")
	game.start_mode(0)
	game.finish_point(1,"IN")
	check(game.crowd_audio.playing,"audience cheers opponent point")
	game.start_mode(1)
	game.finish_point(0,"IN")
	check(not game.crowd_audio.playing,"training clears previous cheer and stays quiet")
	game.start_mode(0)
	game.points[0] = game.profile.match_target-1
	game.finish_point(0,"IN")
	check(game.state == "match" and game.crowd_audio.playing,"audience cheers winning point")
	game.start_mode(0)
	game.profile.xp = 99
	check(game.profile.athlete_level == 1,"sub-threshold XP preserves starting attributes")
	game.profile.record_match(false)
	var progressed = load("res://player_profile.gd").new()
	progressed.load_data()
	check(progressed.xp == 124 and progressed.athlete_level == 2,"match XP updates athlete level across reload")
	game.profile = progressed
	game.profile.racket_kind = 0
	game.stick = Vector2.RIGHT
	game.stamina = 100.0
	var start_pos: float = game.player.position.x
	game.move_ctl(0.1)
	check(is_equal_approx(game.player.position.x-start_pos,0.546),"athlete speed applies in normal movement")
	game.stick = Vector2.ZERO
	game.stamina = 50.0
	game.move_ctl(1.0)
	check(is_equal_approx(game.stamina,58.25),"athlete recovery applies while resting")
	game.stick = Vector2.RIGHT*0.05
	start_pos = game.player.position.x
	game.move_ctl(1.0)
	check(game.player.position.x > start_pos and is_equal_approx(game.stamina,58.05),"slow footwork costs stamina in proportion to input")
	game.stick = Vector2.ZERO
	game.menu_open = true
	game.stats_open = true
	game.update_menu()
	check(game.stats_panel.text.contains("运动员等级 2") and game.stats_panel.text.contains("8.25/秒"),"profile displays current attributes")
	game.profile.xp = 100000
	check(game.profile.athlete_level == 10 and is_equal_approx(game.profile.movement_bonus,0.54),"career attribute growth capped")
	game.start_mode(2)
	game.drill_count = 4
	game.menu_open = true
	game.stats_open = false
	game.update_menu()
	game.pointer_menu(game.menu_rect(16).get_center())
	check(not game.profile.win_by_two and game.menu_labels[16].text.contains("先到目标分"),"touch switches scoring format")
	check(game.drill_count == 4 and game.owner_side == 1,"scoring settings preserve an ongoing drill")
	var saved_rules = load("res://player_profile.gd").new()
	saved_rules.load_data()
	check(not saved_rules.win_by_two,"custom win condition survives reload")
	for target_score in [11,21]:
		game.start_mode(0)
		game.profile.match_target = target_score
		game.points = [target_score-1,target_score-1]
		game.finish_point(1,"IN")
		check(game.state == "match","first-to format ends a tied game on target point")
		check(not rules.match_won(target_score,target_score-1,target_score),"default win-by-two continues at one-point lead")
		check(rules.match_won(target_score+1,target_score-1,target_score),"win-by-two ends at two-point lead")
	game.start_mode(0)
	game.state = "rally"
	game.power = 1.0
	game.refresh_hud()
	var power_touch := InputEventScreenTouch.new()
	power_touch.index = 2
	power_touch.pressed = true
	power_touch.position = game.power_label.get_rect().get_center()
	game._input(power_touch)
	check(game.power_label.text.contains("120%") and not game.target_selected,"rally power tap changes setting without aiming")
	var flights: Array[float] = []
	for level in [120,80]:
		game.owner_side = 1
		game.swing = 0.0
		game.shuttle.position = game.player.position+Vector3(0.2,2.5,-0.4)
		game.shot_bank = 0
		game.choose_hit(2)
		flights.append(game.duration)
		var power_key := InputEventKey.new()
		power_key.pressed = true
		power_key.keycode = KEY_Q
		game._input(power_key)
	check(flights[0] < flights[1] and is_equal_approx(game.power,1.0),"power alters actual smash flight time and cycles back to normal")
	for shuttle_kind in [0,1]:
		game.start_mode(0)
		game.profile.shuttle_kind = shuttle_kind
		game.shuttle.position = Vector3(1,2.5,3)
		game.launch(0,Vector3(-2,0.06,-6.2),1.8,0)
		var contact: Vector3 = flight.ai_intercept(game.from,game.velocity,game.duration,shuttle_kind)
		check(absf(contact.y-1.65)<0.001 and contact.z > game.predicted_landing.z+0.5,"AI targets descending shoulder-height contact before landing")
		var receive_spot: Vector3 = game.ai_receive_position
		var distance_before: float = game.ai.position.distance_to(receive_spot)
		game.step_rally(0.05)
		check(game.ai.position.distance_to(receive_spot)<distance_before,"AI moves toward predicted contact before shuttle crosses net")
	var low_contact: Vector3 = flight.ai_intercept(Vector3(0,1.58,0.3),Vector3(0,0,-5),0.5,0)
	check(absf(low_contact.z+0.60)<0.001 and low_contact.y<1.65,"low shot intercept waits for receiver side")
	game.menu_open = true
	game.stats_open = false
	game.pointer_menu(game.menu_rect(17).get_center())
	game.pointer_menu(game.menu_rect(2).get_center())
	check(game.mode == 2 and game.four_corner_feeds,"menu starts four-corner multi-feed drill")
	game.profile.difficulty = 2
	for feed_index in range(20):
		game.refresh_hud()
		check(game.prompt.text.contains(game.FEED_NAMES[feed_index%4]),"upcoming corner shown before feed")
		game.hit_ai(true)
		var corner: Vector2 = game.FEED_CORNERS[feed_index%4]
		for tick in range(180):
			if game.state != "rally":
				break
			game.step_rally(1.0/60)
		check(game.shuttle.position.distance_to(Vector3(corner.x,0.06,corner.y))<0.001,"untouched feed clears net and lands in assigned corner")
		if feed_index < 19:
			game.player.position = Vector3(-1.35,0,4.5)
			game.reset_point()
			check(game.player.position.is_equal_approx(Vector3(-1.35,0,4.5)),"between feeds player must recover from previous position")
	check(game.state == "match" and game.drill_count == 20 and game.training_good == 0,"five complete four-corner cycles finish one set")
	for entry in [["VerticalCords",42],["HorizontalCords",7]]:
		var group := game.get_node(entry[0]) as MultiMeshInstance3D
		check(group.multimesh.instance_count == entry[1] and group.material_override == game.net_cords,"each strand direction shares one mesh submission and contact shader")
		var shape := group.multimesh.mesh as BoxMesh
		check(shape.subdivide_height == 6 if entry[1] == 42 else shape.subdivide_width == 41,"net retains vertices for local impact deformation")
	var lamps: Array[Node] = game.find_children("*","SpotLight3D",true,false)
	var shadow_lamps := 0
	for lamp in lamps:
		check(lamp.get_parent().material_override.emission_enabled,"court lamp has a visible luminous fixture")
		if lamp.shadow_enabled:
			shadow_lamps += 1
	check(lamps.size() == 2 and shadow_lamps == 1,"two court lamps share one shadow-casting light budget")
	for x in [-3.05,0.0,3.05]:
		for z in [-game.BACK,0.0,game.BACK]:
			var illuminated := false
			for lamp in lamps:
				var ray: Vector3 = Vector3(x,0,z)-lamp.global_position
				if ray.length() < lamp.spot_range and ray.angle_to(-lamp.global_basis.z) < deg_to_rad(lamp.spot_angle):
					illuminated = true
			check(illuminated,"court corners, net and baselines lie inside a lamp cone")
	game.start_mode(0)
	game.ai.position.x += 0.08
	game._physics_process(0.02)
	game.ai.position.x -= 0.08
	game._physics_process(0.02)
	check(game.opponent_shoes.playing and game.opponent_shoes.position == game.ai.position,"opponent direction change emits from far court")
	check(game.shoe_audio.cooldown == 0,"opponent footwork leaves player cooldown independent")
	game.reset_point()
	game._physics_process(0.02)
	check(not game.opponent_shoes.playing and game.opponent_shoes.previous_velocity.is_zero_approx(),"serve repositioning does not trigger footwork audio")
	for server in [0,1]:
		for parity in [0,1]:
			var forward := -1.0 if server == 0 else 1.0
			for placement in ["line","short","wrong","return"]:
				game.start_mode(0)
				game.owner_side = server
				game.points[server] = parity
				game.reset_point()
				game.refresh_hud()
				var service_hint := ("右区" if parity == 0 else "左区") + ("发球" if server == 0 else "接发")
				check(game.hint_label.text.begins_with(service_hint),"HUD shows player service court and role")
				var receiving_sign := signf(game.serve_x)*forward
				var landing := Vector3(receiving_sign,0.06,forward*3)
				if placement == "line":
					landing = Vector3(0,0.06,forward*1.98)
				elif placement == "short":
					landing.z = forward*1.8
				else:
					landing.x *= -1
				game.launch(server,landing,1.8,0,false,placement != "return")
				game.step_rally(2.0)
				var fault: bool = placement in ["short","wrong"]
				check(game.owner_side == (1-server if fault else server) and game.last_call.contains("发球区错误") == fault,"diagonal service ruling and rally exemption: %d/%d/%s" % [server,parity,placement])
	game.start_mode(2)
	game.start_mode(0)
	var expected_winners: PackedInt32Array = game.profile.match_winners.duplicate()
	var before_net: int = game.profile.net_errors[0]
	var before_out: int = game.profile.out_errors[0]
	for outcome in ["NET","OUT","IN","OPPONENT"]:
		game.state = "rally"
		game.owner_side = 1
		game.swing = 0
		game.shot_bank = 0
		game.shuttle.position = game.player.position+Vector3(0.3,1.5,-0.4)
		game.choose_hit(0)
		if outcome == "OPPONENT":
			game.hit_ai(false)
			game.finish_point(0,"OUT")
		else:
			game.finish_point(0 if outcome == "IN" else 1,outcome)
	var error_profile = load("res://player_profile.gd").new()
	error_profile.load_data()
	check(error_profile.net_errors[0] == before_net+1 and error_profile.out_errors[0] == before_out+1,"stroke error totals survive reload and exclude opponent errors and legal returns")
	expected_winners[0] += 1
	check(error_profile.match_winners == expected_winners,"only a winning singles return counts toward its stroke after reload")
	var expected_landings: PackedInt32Array = game.profile.landing_counts.duplicate()
	for band in range(3):
		for column in range(2):
			game.start_mode(2)
			game.state = "rally"
			game.shot_bank = 0
			game.shuttle.position = game.player.position+Vector3(0.3,2.2,-0.4)
			game.previous_shuttle = game.shuttle.position
			game.selected_target = Vector3(-1 if column == 0 else 1,0.06,-1.5-2*band)
			game.target_selected = true
			game.choose_hit(0)
			game.dest = Vector3.ZERO
			game.step_rally(3.0)
			expected_landings[band*2+column] += 1
			check(game.profile.landing_counts == expected_landings,"actual ground contact increments only its landing zone")
	error_profile.load_data()
	check(error_profile.match_winners == expected_winners,"training targets do not count as match winners")
	check(error_profile.landing_counts == expected_landings,"landing zone totals survive reload")
	game.menu_open = true
	game.stats_open = false
	game.update_menu()
	var vibration_button: Rect2 = game.menu_rect(18)
	check(game.ui.get_rect().encloses(vibration_button),"vibration option fits the settings menu")
	var vibration_touch := InputEventScreenTouch.new()
	vibration_touch.pressed = true
	vibration_touch.position = vibration_button.get_center()
	game._input(vibration_touch)
	check(not game.profile.vibration_enabled and game.menu_labels[18].text == "击球震动：关","touch disables vibration")
	var restored_settings = load("res://player_profile.gd").new()
	restored_settings.load_data()
	check(not restored_settings.vibration_enabled,"vibration preference survives reload")
	game.play_hit(true,true)
	check(game.hit_audio.stream == game.smash_sound,"disabling vibration preserves smash audio")
	game._input(vibration_touch)
	check(game.profile.vibration_enabled,"touch restores vibration")
	game.start_mode(0)
	game.state = "rally"
	game.owner_side = 1
	game.shuttle.position = game.player.position+Vector3(0.1,3.55,-0.3)
	game.previous_shuttle = game.shuttle.position
	game.velocity = Vector3.DOWN
	check(not game.can_hit(),"high incoming shuttle outside standing reach")
	for tick in range(16):
		game._physics_process(1.0/120)
	check(game.player.position.y > 0.35 and game.shuttle.position.y > 3.20 and game.can_hit(),"airborne reach intercepts a descending shuttle above standing reach")
	game.shot_bank = 0
	game.choose_hit(2)
	check(game.owner_side == 0 and game.smash_in_flight,"action button executes airborne smash")
	game.move_ctl(game.JUMP_DURATION)
	check(is_zero_approx(game.player.position.y),"jump lands at court height")
	game.owner_side = 1
	game.stamina = 3
	game.velocity = Vector3.DOWN
	game.move_ctl(0.01)
	check(is_zero_approx(game.player.position.y),"exhausted player stays grounded")
	game.start_mode(0)
	game.menu_action(20)
	check(game.profile.recovery_assist and game.menu_labels[20].text == "辅助回位：开","menu enables recovery assist")
	game.player.position = Vector3(-2,0,6)
	game.state = "rally"
	game.owner_side = 1
	game.shuttle.position = game.player.position+Vector3(0,1.8,-0.3)
	game.choose_hit(0)
	var recovery_start: Vector3 = game.player.position
	game.move_ctl(0.1)
	check(game.player.position.x > recovery_start.x and game.player.position.z < recovery_start.z,"return from rear corner moves player toward base")
	game.stick = Vector2.LEFT
	game.move_ctl(0.1)
	game.stick = Vector2.ZERO
	var manual_position: Vector3 = game.player.position
	game.move_ctl(0.1)
	check(game.player.position.is_equal_approx(manual_position),"manual movement cancels assist until next return")
	game.start_mode(2)
	game.launch(0,Vector3(1,0.06,-5),1.5,2.0)
	check(not game.recovering,"multifeed training retains manual footwork")
	game.start_mode(0)
	game.player.position = Vector3(1,0,4)
	game.shuttle.position = Vector3(0,1.8,-3)
	game.hit_ai(false)
	game._physics_process(game.SPLIT_STEP_DURATION*0.5)
	check(game.player_legs[0].rotation.z < -0.2 and game.player_legs[1].rotation.z > 0.2,"receiver opens both feet on opponent contact")
	check(game.player.position.is_equal_approx(Vector3(1,0,4)),"split step preserves receiver position without input")
	game._physics_process(game.SPLIT_STEP_DURATION*0.5)
	check(game.player_legs[0].rotation.is_zero_approx() and game.player_legs[1].rotation.is_zero_approx(),"stationary receiver returns to ready stance")
	game.hit_ai(true)
	check(is_zero_approx(game.split_step_time),"serve does not trigger return footwork")
	game.start_mode(0)
	game.profile.difficulty = 0
	game.menu_open = true
	game.update_menu()
	var difficulty_touch := InputEventScreenTouch.new()
	difficulty_touch.pressed = true
	difficulty_touch.position = game.menu_rect(21).get_center()
	game._input(difficulty_touch)
	check(game.match_difficulty == 1 and game.menu_labels[21].text == "难度：普通","touch settings select normal difficulty")
	var difficulty_key := InputEventKey.new()
	difficulty_key.pressed = true
	difficulty_key.keycode = KEY_F2
	game.menu_open = false
	game._input(difficulty_key)
	var saved_level = load("res://player_profile.gd").new()
	saved_level.load_data()
	check(saved_level.difficulty == 2 and game.speed_label.text.contains("困难"),"keyboard difficulty is saved and HUD updates")
	game.start_mode(4)
	game.menu_action(21)
	check(game.match_difficulty == 0 and game.menu_labels[21].text == "赛事难度：简单","tournament difficulty follows the round")
	game.start_mode(0)
	check(game.match_difficulty == 2,"return from tournament restores preferred difficulty")
	for level in [0,1,2]:
		game.start_mode(0)
		game.profile.difficulty = level
		game.state = "rally"
		game.owner_side = 1
		game.selected_target = Vector3(-2.2,0.06,-5.4)
		game.target_selected = true
		game.stick = Vector2.RIGHT
		game.move_ctl(0.13)
		game.pose_player_swing()
		check(game.player_arm.rotation.y > 0.4,"player shows right-side preparation")
		game.stick = Vector2.ZERO
		game.shuttle.position = game.player.position+Vector3(0.1,1.8,-0.3)
		game.choose_hit(0)
		game.ai.position = Vector3(0,0,-3.5)
		game.step_rally(0.05)
		check(game.dest.x < 0 and game.misread_side > 0,"disguised stroke retains selected opposite target")
		check(game.ai.position.x > 0 if level < 2 else game.ai.position.x < 0,"difficulty controls initial response to feint")
		game.step_rally(0.25)
		check(game.ai.position.x < 0,"opponent corrects toward the observed shuttle")
	game.menu_action(22)
	var expected_career_wins := 0
	for result in [1,0,0,0,0,1]:
		var stage_before: int = mini(game.profile.career_victories,2)
		check(game.mode == 5 and game.match_difficulty == stage_before,"career starts at saved opponent tier")
		game.points[result] = game.profile.match_target-1
		game.finish_point(result,"IN")
		check(game.state == "match","career match closes on game point")
		game.refresh_hud()
		if result == 0:
			expected_career_wins += 1
		check(game.hint_label.text == "生涯胜场 %d · 全国公开赛冠军 %d 次" % [expected_career_wins,maxi(0,expected_career_wins-2)],"career results count national titles separately from qualifiers")
		if result == 1:
			check(game.prompt.text.contains("失利") and game.touch_label.text == "再次挑战","career loss offers a rematch")
		elif stage_before < 2:
			check(game.prompt.text == "晋级"+game.CAREER_EVENTS[stage_before+1] and game.touch_label.text == "下一站","career win names the next event")
		else:
			check(game.prompt.text.contains("冠军") and game.touch_label.text == "再战公开赛","national final shows title")
		var continue_touch := InputEventScreenTouch.new()
		continue_touch.pressed = true
		continue_touch.position = game.hit_center(0)
		game._input(continue_touch)
		check(game.state == "serve","career result button starts the next game")
		var progress = load("res://player_profile.gd").new()
		progress.load_data()
		check(game.match_difficulty == mini(progress.career_victories,2),"next career match uses persisted progress")
	check(game.profile.career_victories == 4 and game.match_difficulty == 2,"career loss does not advance and final tier remains playable")
	game.start_mode(0)
	check(game.match_difficulty == game.profile.difficulty,"leaving career restores singles settings")
	for stroke: int in [1,0]:
		game.menu_action(24 if stroke == 0 else 23)
		check(game.mode == 3 and game.prompt.text.contains(game.Rules.NAMES[stroke]),"stroke drill opens with the requested stroke")
		for attempt in range(3):
			game.reset_point()
			game.hit_ai(true)
			game.swing = 0
			game.shuttle.position = game.player.position+Vector3(0.1,2.6,-0.2)
			game.previous_shuttle = game.shuttle.position
			var zone: Rect2 = game.stroke_training_zone()
			if stroke == 0:
				check(is_equal_approx(zone.position.y,-game.BACK) and zone.size.y == 1.5,"clear drill targets the back boundary")
			else:
				check(zone.end.y == 0.0 and zone.position.y >= -2.0,"drop drill targets the forecourt")
			var spot := zone.get_center()
			game.selected_target = Vector3(spot.x,0.06,spot.y if attempt != 2 else -3.6)
			game.target_selected = true
			game.choose_hit(1-stroke if attempt == 1 else stroke)
			for tick in range(300):
				if game.state != "rally":
					break
				game.step_rally(1.0/120)
			check(game.drill_count == attempt+1 and game.training_good == 1,"drill credits only requested stroke and actual target landing")
	game.menu_action(3)
	check(game.training_stroke == 2 and game.stroke_training_zone().end.y < -1.9,"smash drill restores its own stroke and target")
	game.menu_action(25)
	var feeds: Array[Vector3] = []
	for turn in [1,2]:
		check(game.local_turn == turn and game.training_good == 0 and game.drill_count == 0,"each local player starts a fresh round")
		for ball in range(20):
			game.hit_ai(true)
			if turn == 1:
				feeds.append(game.dest)
			else:
				check(game.dest.is_equal_approx(feeds[ball]),"both local players get the same feed sequence")
			game.owner_side = 0 if ball < turn else 1
			game.finish_point(game.owner_side,"IN")
			if ball < 19:
				game.reset_point()
		game.refresh_hud()
		check(game.state == "match" and game.training_good == turn,"local player closes round after 20 feeds")
		if turn == 1:
			check(game.prompt.text.contains("交给玩家 2"),"first result waits for player handoff")
		else:
			check(game.prompt.text.contains("1 : 2") and game.prompt.text.contains("玩家 2 胜"),"final compares independent player scores")
		var next_turn := InputEventScreenTouch.new()
		next_turn.pressed = true
		next_turn.position = game.hit_center(0)
		game._input(next_turn)
	check(game.local_turn == 1 and game.first_player_hits == 0,"rematch clears both scores")
	game.menu_action(2)
	check(game.local_turn == 0,"ordinary multifeed exits the local competition")
	game.menu_action(0)
	game.profile.ai_style = 2
	game.menu_action(11)
	var saved_style = load("res://player_profile.gd").new()
	saved_style.load_data()
	check(saved_style.ai_style == game.Rules.SELF_PLAY_STYLE and game.menu_labels[11].text.contains("自我对弈"),"self-play opponent is selectable and survives reload")
	for depth in [2.0,5.0]:
		game.player.position = Vector3(1,0,2)
		game.ai.position = Vector3(-1,0,-depth)
		game.shuttle.position = game.ai.position+Vector3(0,1.8,0)
		game.hit_ai(false)
		var corner := Vector2(2.15,2.15) if depth < 3.8 else Vector2(-2.15,5.9)
		check(game.predicted_landing.distance_to(Vector3(corner.x,0.06,corner.y)) < 0.001,"learned opponent launches toward its trained corner")
	game.menu_action(11)
	check(game.opponent_style == 0,"opponent selection wraps to balanced")
	var rallies_before: int = game.profile.scored_rallies
	var strokes_before: int = game.profile.rally_strokes
	var longest_before: int = game.profile.longest_scored_rally
	for mode_id in [0,4,5,2]:
		game.start_mode(mode_id)
		for stroke_index in range(3 if mode_id != 0 else 1):
			game.launch(stroke_index%2,Vector3(0,0.06,-4),1.8,0)
		game.finish_point(0,"IN")
	var rally_profile = load("res://player_profile.gd").new()
	rally_profile.load_data()
	check(rally_profile.scored_rallies == rallies_before+3 and rally_profile.rally_strokes == strokes_before+7,"completed competitive rallies count both sides including serve, excluding training")
	check(rally_profile.longest_scored_rally == maxi(longest_before,3),"longest competitive rally survives reload")
	game.menu_open = true
	game.menu_action(15)
	var expected_mean := float(strokes_before+7)/(rallies_before+3)
	check(game.stats_panel.text.contains("平均 %.1f 拍" % expected_mean),"statistics screen shows weighted strokes per scored rally")
	game.start_mode(0)
	game.menu_action(26)
	var format_profile = load("res://player_profile.gd").new()
	format_profile.load_data()
	check(format_profile.best_of_three,"singles format persists")
	var wins_before: int = game.profile.wins
	var losses_before: int = game.profile.losses
	var score_lines := PackedStringArray()
	for game_winner in [1,0,0]:
		game.points[game_winner] = game.profile.match_target-1
		game.points[1-game_winner] = 4 + score_lines.size()
		game.finish_point(game_winner,"IN")
		score_lines.append("%d–%d" % game.points)
		game.refresh_hud()
		check(game.hint_label.text == "各局比分（你在前） " + " / ".join(score_lines),"show each finished game in order, near side first")
		if game.games_won[game_winner] == 1:
			check(game.touch_label.text == "下一局" and game.profile.wins == wins_before and game.profile.losses == losses_before,"intermediate games award no match result")
			game.choose_hit(0)
			check(game.points == [0,0] and game.state == "serve" and game.owner_side == game_winner,"game winner serves the next game at love-all")
	check(game.games_won == Vector2i(2,1) and game.profile.wins == wins_before+1 and game.profile.losses == losses_before,"deciding game awards exactly one match win")
	game.choose_hit(0)
	check(game.completed_game_scores.is_empty(),"rematch clears score history")
	check(game.games_won == Vector2i.ZERO and game.state == "serve","rematch clears games and points")
	game.start_mode(0)
	game.profile.difficulty = 1
	for parity in [0,1]:
		for receiver_depth in [2.5,5.5]:
			game.points = [0,parity]
			game.owner_side = 1
			game.reset_point()
			game.player.position.z = receiver_depth
			game.hit_ai(true)
			var expected_depth := 2.20 if receiver_depth > 3.8 else 5.85
			check(is_equal_approx(game.dest.z,expected_depth),"competitive serve targets space beyond receiver's reach")
			for frame in range(150):
				game.step_rally(1.0/60.0)
				if game.state != "rally":
					break
			check(game.points[1] == parity+1 and game.last_call.contains("界内"),"adaptive serve clears net and lands in diagonal service box")
	for server_side in [0,1]:
		for parity in [0,1]:
			game.owner_side = server_side
			game.points[server_side] = parity
			game.reset_point()
			var direction := 1.0 if parity == 0 else -1.0
			game.stick = Vector2(-direction,-1)
			game.move_ctl(3.0)
			check(game.player.position.x*direction > 0 and game.player.position.z > game.SHORT_SERVICE,"serve stance stays inside diagonal court")
			game.stick = Vector2(direction,1)
			game.move_ctl(3.0)
			check(game.player.position.x*direction < game.SIDE and game.player.position.z < game.BACK,"serve stance stays inside outer lines")
			if server_side == 0:
				check(game.shuttle.position.is_equal_approx(game.player.position+Vector3(0,1.23,-0.6)),"held shuttle tracks server before launch")
			game.state = "rally"
			game.move_ctl(3.0)
			check(game.player.position.z > game.BACK,"service stance limits end after launch")
	game.stick = Vector2.ZERO
	game.start_mode(0)
	game.profile.match_target = 21
	game.profile.best_of_three = true
	game.profile.win_by_two = true
	game.games_won = Vector2i(0,1)
	for example in [
		[20,19,"你的局点"], [19,20,"对手赛点"], [20,20,""],
		[29,29,"你的局点、对手赛点"]
	]:
		game.points = [example[0],example[1]]
		game.refresh_hud()
		var normal_prompt := "选择高远发球或短发球"
		var expected: String = normal_prompt if example[2] == "" else example[2]+" · "+normal_prompt
		check(game.prompt.text == expected,"serve prompt distinguishes game point, match point and deuce")
	game.profile.best_of_three = false
	game.profile.win_by_two = false
	game.points = [20,20]
	game.refresh_hud()
	check(game.prompt.text.begins_with("你的赛点、对手赛点"),"first-to-target awards either side match point at tie")
	for result in [[0,0],[1,9],[0,6],[1,4],[2,0]]:
		game.start_mode(3,result[0])
		for feed in range(20):
			game.owner_side = 0
			game.shot = result[0]
			var center: Vector2 = game.stroke_training_zone().get_center()
			game.shuttle.position = Vector3(center.x,0.06,center.y)
			game.finish_point(0,"IN" if feed < 2*result[1] and feed%2 == 0 else "OUT")
			if feed < 19:
				game.reset_point()
		game.refresh_hud()
		check(game.best_training_streak == (1 if result[1] > 0 else 0) and game.prompt.text.ends_with("最长连中 %d 球" % game.best_training_streak),"drill summary separates streak from total and resets each set")
	var drill_profile = load("res://player_profile.gd").new()
	drill_profile.load_data()
	check(drill_profile.drill_bests == PackedInt32Array([6,9,18]),"complete drill sets store isolated bests and preserve higher scores")
	game.start_mode(3,1)
	game.refresh_hud()
	check(game.hint_label.text == "吊球专项最佳 9 / 20","drill displays its own best on re-entry")
	game.menu_open = false
	game.stats_open = false
	game.refresh_hud()
	var hidden_summary: String = game.menu_summary.text
	game.profile.xp += 7
	game._physics_process(1.0/60.0)
	check(game.menu_summary.text == hidden_summary,"live play skips rebuilding the hidden settings menu")
	game.pointer_menu(Vector2(game.ui.size.x-80,30))
	check(game.menu_summary.visible and game.menu_summary.text.contains("经验 %d" % game.profile.xp),"opening settings refreshes the latest career totals")
	game.menu_action(15)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.menu_open and not game.stats_open and game.menu_title.visible,"Android back returns from statistics to settings")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not game.menu_open and not game.menu_title.visible,"Android back closes settings")
	game.start_replay()
	check(game.replay_on,"recording available for Android back test")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not game.replay_on and not game.menu_open,"Android back exits replay to the live court")
	game.start_mode(0)
	game.profile.best_of_three = false
	game.longest_rally = 12
	game.fastest = 95
	game.player_hit_count = 8
	game.stamina = 23
	game.points[0] = game.profile.match_target-1
	game.finish_point(0,"IN")
	game.choose_hit(0)
	check(game.state == "serve" and game.stamina == 100.0 and game.longest_rally == 0 and game.fastest == 0 and game.player_hit_count == 0,"starting a rematch resets session statistics and stamina")
	game.queue_free()
	await create_timer(0.25).timeout
	if failed:
		quit(1)
		return
	print("PASS: boot, third person, hit gating, touch movement, serve, CPU rally, player return, net and out scoring, match, restart")
	quit()
