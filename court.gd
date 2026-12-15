extends Node3D

const Flight = preload("res://flight.gd")
const RacketContact = preload("res://racket_contact.gd")
const Rules = preload("res://game_rules.gd")
const Profile = preload("res://player_profile.gd")
const SIDE := 2.59
const BACK := 6.70
const SHORT_SERVICE := 1.98
const STANCE_MARGIN := 0.30
const NET := 1.524
const WHITE := Color("#e6eee8")
const LIME := Color("#dafa81")
const GREEN := Color("#286b5c")
const NAVY := Color("#172531")
const Cork := Color("#eadaad")
var player := Node3D.new()
var camera := Camera3D.new()
var racket := Node3D.new()
var ai := Node3D.new()
var ai_racket := Node3D.new()
var shuttle := Node3D.new()
var marker: MeshInstance3D
var score: Label
var prompt: Label
var touch_label: Label
var ui := Control.new()
var points := [0, 0]
var owner_side := 0
var state := "serve"
var from := Vector3.ZERO
var dest := Vector3.ZERO
var ai_receive_position := Vector3.ZERO
var predicted_landing := Vector3.ZERO
var time := 0.0
var duration := 1.0
var arch := 3.0
var cooldown := 0.0
var swing := 0.0
var ai_swing := 0.0
var move_id := -1
var look_id := -1
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var pitch := -0.07
var last_call := ""
var service_in_flight := false
var serve_x := 0.85
var tap_sound: AudioStreamWAV
var smash_sound: AudioStreamWAV
var crowd_audio := AudioStreamPlayer.new()
class ShoeAudio extends AudioStreamPlayer3D:
	var previous_velocity := Vector3.ZERO
	var cooldown := 0.0

	func track(foot_position: Vector3, movement: Vector3, dt: float) -> void:
		cooldown = maxf(0,cooldown-dt)
		if cooldown == 0 and previous_velocity.length() > 2.8 and movement.dot(previous_velocity) < previous_velocity.length_squared()*0.45:
			position = foot_position
			play()
			cooldown = 0.25
		previous_velocity = movement

	func reset() -> void:
		stop()
		previous_velocity = Vector3.ZERO
		cooldown = 0.0

var shoe_audio := ShoeAudio.new()
var opponent_shoes := ShoeAudio.new()
var net_cords := ShaderMaterial.new()
var net_contact_time := 1.0
var rebound_velocity := Vector3.ZERO
var velocity := Vector3.ZERO
var previous_shuttle := Vector3.ZERO
var swing_buffer := 0.0
var shot := 0
var shot_names := Rules.NAMES
var shot_label: Label
var speed_label: Label
const DIFFICULTY_NAMES := ["简单","普通","困难"]
var hit_speed := 0.0
var ai_legs: Array[Node3D] = []
var ai_arm: Node3D
var gait := 0.0
var ai_prev := Vector3.ZERO
var player_legs: Array[Node3D] = []
var backhand := false
var player_arm: Node3D
var player_prev := Vector3.ZERO
var player_gait := 0.0
const JUMP_DURATION := 0.54
const JUMP_HEIGHT := 0.52
const SPLIT_STEP_DURATION := 0.18
var split_step_time := 0.0
var jump_time := 0.0
var jumped_this_return := false
var lunge_time := 0.0
var lunge_cooldown := 0.0
var lunge_direction := Vector2.ZERO
var hit_labels: Array[Label] = []
var play_only_labels: Array[Label] = []
var preparation_side := 0.0
var misread_side := 0.0
var aim_bias := 0.0
var target_selected := false
var selected_target := Vector3.ZERO
var chinese_font := SystemFont.new()
var hint_label: Label
var camera_initialized := false
var profile := Profile.new()
var mode := 0
var shot_bank := 0
var power_label: Label
var power := 1.0
var stamina := 100.0
var menu_open := false
var menu_labels: Array[Label] = []
var menu_title: Label
var menu_summary: Label
var torso: MeshInstance3D
var player_hit_count := 0
var rally_shuttle_kind := 0
var rally_hits := 0
var longest_rally := 0
var fastest := 0.0
var drill_count := 0
const ROUND_NAMES := ["八强赛","半决赛","决赛"]
const ROUND_STYLES := [0,2,1]
const CAREER_EVENTS := ["市级选拔","省级挑战","全国公开赛"]
var career_stage := 0
var tournament_round := 0
var match_difficulty: int:
	get:
		if mode == 5:
			return career_stage
		return tournament_round if mode == 4 else profile.difficulty
var opponent_style: int:
	get:
		if mode == 5:
			return ROUND_STYLES[career_stage]
		return ROUND_STYLES[tournament_round] if mode == 4 else profile.ai_style
var training_good := 0
var training_streak := 0
var best_training_streak := 0
var last_quality := 1.0
const REPLAY_LIMIT := 1200
var replay_nodes: Array[Node3D] = []
var frames: Array[Transform3D] = []
var last_frames: Array[Transform3D] = []
var next_frame := 0
var replay_start := 0
var marker_was_visible := false
const REPLAY_SPEEDS := [0.4, 0.2, 1.0]
var replay_speed_index := 0
var replay_paused := false
var replay_on := false
var replay_index := 0.0
var live_camera_transform := Transform3D.IDENTITY
var live_camera_initialized := false
var replay_saved: Array[Transform3D] = []
var player_return_kind := -1
var brush_rate := 0.0
var smash_in_flight := false
var trail: Array[Vector3] = []
var surface_audio := AudioStreamPlayer3D.new()
var floor_sound: AudioStreamWAV
var net_sound: AudioStreamWAV
var hit_audio := AudioStreamPlayer3D.new()
const FEED_CORNERS := [Vector2(-2,2.1),Vector2(2,5.9),Vector2(2,2.1),Vector2(-2,5.9)]
const FEED_NAMES := ["左前场","右后场","右前场","左后场"]
var four_corner_feeds := false
const REPLAY_PATH := "user://saved_rally_v1.bin"
var replay_save_label := "保存上回合"
var training_stroke := 2
var local_turn := 0
var first_player_hits := 0
var games_won := Vector2i.ZERO
var completed_game_scores := PackedStringArray()
var doubles_court: Control
var config_count := 29
var menu_selection := 0
var recovering := false
var stats_open := false
var stats_panel: Label

func _ready() -> void:
	profile.load_data()
	arena()
	add_child(player)
	add_child(camera)
	camera.fov = 79.0
	camera.current = true
	build_player()
	player_arm.add_child(racket)
	build_racket(racket, false)
	chinese_font.font_names = PackedStringArray(["Noto Sans CJK SC","Noto Sans SC","Noto Sans CJK","sans-serif"])
	chinese_font.allow_system_fallback = true
	add_child(ai)
	box(ai, Vector3(0.37, 0.58, 0.23), Vector3(0, 1.24, 0), Color("#f38765"))
	ball(ai, 0.135, Vector3(0, 1.68, 0), Cork)
	for x in [-0.12, 0.12]:
		var leg := Node3D.new()
		ai.add_child(leg)
		leg.position = Vector3(x,0.83,0)
		ai_legs.append(leg)
		box(leg,Vector3(0.12,0.69,0.14),Vector3(0,-0.35,0),NAVY)
		box(leg,Vector3(0.16,0.10,0.27),Vector3(0,-0.745,0.04),WHITE)
	ai_arm = Node3D.new()
	ai.add_child(ai_arm)
	ai_arm.position = Vector3(0.26,1.48,0)
	box(ai_arm,Vector3(0.12,0.42,0.13),Vector3(0,-0.21,0.05),Cork)
	ai.add_child(ai_racket)
	build_racket(ai_racket, false)
	add_child(shuttle)
	ball(shuttle,0.035,Vector3.ZERO,Cork)
	for i in range(16):
		var angle := TAU*i/16.0
		var feather := box(shuttle,Vector3(0.018,0.105,0.004),Vector3(sin(angle)*0.036,0.063,cos(angle)*0.036),WHITE)
		feather.rotation = Vector3(0,angle,0)
		feather.rotate_object_local(Vector3.RIGHT,0.26)
	var disk := CylinderMesh.new()
	disk.top_radius = 0.22
	disk.bottom_radius = 0.22
	disk.height = 0.008
	marker = mesh(self, disk, Vector3.ZERO, LIME)
	replay_nodes.assign([player,ai,shuttle,player_arm,racket,ai_arm,ai_racket])
	replay_nodes.append_array(player_legs)
	replay_nodes.append_array(ai_legs)
	load_saved_rally()
	build_hud()
	build_sound()
	reset_point()
	update_camera(1.0)
	refresh_hud()

func build_player() -> void:
	torso = box(player,Vector3(0.43,0.60,0.25),Vector3(0,1.24,0),Color("#53aef0"))
	apply_outfit()
	ball(player,0.135,Vector3(0,1.69,0),Cork)
	box(player,Vector3(0.34,0.20,0.23),Vector3(0,0.85,0),NAVY)
	for x in [-0.12,0.12]:
		var leg := Node3D.new()
		player.add_child(leg)
		leg.position = Vector3(x,0.82,0)
		player_legs.append(leg)
		box(leg,Vector3(0.12,0.66,0.14),Vector3(0,-0.34,0),NAVY)
		box(leg,Vector3(0.16,0.10,0.27),Vector3(0,-0.74,-0.04),WHITE)
	player_arm = Node3D.new()
	player.add_child(player_arm)
	player_arm.position = Vector3(0.27,1.48,0)
	box(player_arm,Vector3(0.13,0.43,0.14),Vector3(0,-0.19,-0.08),Cork)
	box(player,Vector3(0.12,0.42,0.13),Vector3(-0.27,1.18,-0.05),Cork)
	
func apply_outfit() -> void:
	if is_instance_valid(torso):
		torso.material_override.albedo_color = [Color("#53aef0"),Color("#ef6a68"),Color("#ead569")][profile.outfit]

func update_camera(dt: float) -> void:
	if profile.first_person:
		camera.position = player.position+Vector3(0,1.67,-0.20)
		camera.look_at(Vector3(clampf(shuttle.position.x,-2.4,2.4),clampf(shuttle.position.y,1.0,3.7),minf(shuttle.position.z,player.position.z-1.0)),Vector3.UP)
		camera.fov = 95.0
		camera_initialized = false
		return
	camera.fov = 79.0
	var tracking := Vector3(0,1.45,-0.25)
	if state == "rally" or replay_on:
		tracking.x = clampf(shuttle.position.x*0.20,-0.65,0.65)
		tracking.y = clampf(1.35+shuttle.position.y*0.22,1.45,2.65)
	var desired := Vector3(player.position.x*0.25,7.1,10.75)
	var blend := 1.0 if not camera_initialized else 1.0-exp(-dt*6.0)
	camera.position = camera.position.lerp(desired,blend)
	var next_basis := camera.transform.looking_at(tracking,Vector3.UP).basis
	camera.basis = camera.basis.slerp(next_basis,blend).orthonormalized()
	camera_initialized = true

func mesh(parent: Node3D, shape: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.86
	n.material_override = mat
	n.mesh = shape
	parent.add_child(n)
	n.position = pos
	return n

func box(parent: Node3D, dims: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = dims
	return mesh(parent, shape, pos, color)

func ball(parent: Node3D, radius: float, pos: Vector3, color: Color) -> void:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 12
	shape.rings = 6
	mesh(parent, shape, pos, color)

func build_racket(parent: Node3D, near_cam: bool) -> void:
	if near_cam:
		box(parent, Vector3(0.105, 0.30, 0.12), Vector3(0, -0.15, 0.015), Cork).rotation.z = -0.28
	box(parent, Vector3(0.036, 0.30, 0.036), Vector3(0, 0.09, 0), Color("#233347"))
	var center := RacketContact.CENTER
	var radii := RacketContact.RADII
	for i in range(24):
		var a := TAU * i / 24.0
		var b := TAU * (i+1) / 24.0
		var p := Vector2.from_angle(a)*radii
		var q := Vector2.from_angle(b)*radii
		var mid := (p+q)*0.5
		box(parent, Vector3(p.distance_to(q)+0.01, 0.018, 0.027), center+Vector3(mid.x,mid.y,0), LIME).rotation.z = (q-p).angle()
	for i in range(-3, 4):
		var x := i * 0.035
		var y := i * 0.044
		box(parent, Vector3(0.005, 0.36*sqrt(1.0-pow(x/radii.x,2)), 0.006), center+Vector3(x,0,0), WHITE)
		box(parent, Vector3(0.275*sqrt(1.0-pow(y/radii.y,2)), 0.005, 0.006), center+Vector3(0,y,0), WHITE)

func arena() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = NAVY
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#b4c4d7")
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	box(self, Vector3(20, 0.20, 24), Vector3(0,-0.12,0), Color("#483b32"))
	box(self, Vector3(6.10,0.02,13.40), Vector3(0,-0.009,0), GREEN)
	for x in [-3.05,-SIDE,SIDE,3.05]:
		box(self, Vector3(0.037,0.006,13.40), Vector3(x,0.006,0), WHITE)
	for z in [-BACK,-5.94,-1.98,1.98,5.94,BACK]:
		box(self, Vector3(6.10,0.006,0.038), Vector3(0,0.006,z), WHITE)
	for z in [-4.34,4.34]:
		box(self, Vector3(0.037,0.006,4.72), Vector3(0,0.006,z), WHITE)
	for x in [-3.08,3.08]:
		box(self, Vector3(0.062,1.58,0.062), Vector3(x,0.79,0), WHITE)
	net_cords.shader = preload("res://net_cords.gdshader")
	net_cords.set_shader_parameter("cord_color",NAVY)
	var vertical := BoxMesh.new()
	vertical.size = Vector3(0.009,0.76,0.013)
	vertical.subdivide_height = 6
	build_net_strands("VerticalCords",vertical,42,Vector3(-3.02,1.14,0),Vector3.RIGHT*6.04/41.0)
	var horizontal := BoxMesh.new()
	horizontal.size = Vector3(6.11,0.010,0.013)
	horizontal.subdivide_width = 41
	build_net_strands("HorizontalCords",horizontal,7,Vector3(0,0.78,0),Vector3.UP*0.115)
	box(self, Vector3(6.20,0.037,0.025), Vector3(0,NET,0), WHITE)
	for x in [-9.5, 9.5]:
		box(self, Vector3(0.22,6.5,24), Vector3(x,3.25,0), NAVY)
	for z in [-11.8,11.8]:
		box(self, Vector3(19,6.5,0.20), Vector3(0,3.25,z), NAVY)
	for x in range(-8,9,2):
		box(self, Vector3(1.25,0.12,0.07), Vector3(x,3.6,-11.65), LIME)
	# Light each half from a visible overhead fixture. Only the main lamp
	# renders a shadow map on the mobile compatibility renderer.
	for end in [-1,1]:
		var fixture := box(self,Vector3(1.8,0.12,0.55),Vector3(end*1.25,7.8,end*4.3),WHITE)
		var diffuser := fixture.material_override as StandardMaterial3D
		diffuser.emission_enabled = true
		diffuser.emission = Color("#f7f2de")
		var lamp := SpotLight3D.new()
		fixture.add_child(lamp)
		lamp.position.y = -0.09
		lamp.look_at(Vector3(0,0,end*3.15),Vector3.UP)
		lamp.spot_range = 15.0
		lamp.spot_angle = 54.0
		lamp.spot_attenuation = 0.7
		lamp.light_color = Color("#fff3df")
		lamp.light_energy = 2.2
		lamp.spot_angle_attenuation = 0.65
		lamp.shadow_enabled = end == -1
	for side in [-1,1]:
		for row in range(3):
			box(self,Vector3(1.4,0.32,15.2),Vector3(side*(4.7+row*1.25),0.25+row*0.43,0),Color("#324555"))

	var seats := PackedVector3Array()
	for side in [-1,1]:
		for row in range(3):
			for seat in range(12):
				seats.append(Vector3(side*(4.7+row*1.25),0.41+row*0.43,(seat-5.5)*1.2))
	var body := BoxMesh.new()
	body.size = Vector3(0.30,0.53,0.41)
	var head := SphereMesh.new()
	head.radius = 0.13
	head.height = 0.26
	head.radial_segments = 8
	head.rings = 4
	build_crowd_batch("CrowdBodies",body,seats,0.265,[Color("#477486"),Color("#9d685e"),Color("#536282")])
	build_crowd_batch("CrowdHeads",head,seats,0.65,[Color("#ae8266"),Color("#805e4a"),Color("#c29778")])

func build_net_strands(batch_name: String, shape: BoxMesh, count: int, start: Vector3, spacing: Vector3) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = count
	for i in range(count):
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,start+i*spacing))
	var strands := MultiMeshInstance3D.new()
	strands.name = batch_name
	strands.multimesh = batch
	strands.material_override = net_cords
	strands.extra_cull_margin = 0.22
	add_child(strands)

func build_crowd_batch(batch_name: String, shape: Mesh, seats: PackedVector3Array, height: float, colors: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = seats.size()
	for i in range(seats.size()):
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,seats[i]+Vector3.UP*height))
		batch.set_instance_color(i,colors[i%colors.size()])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	var audience := MultiMeshInstance3D.new()
	audience.name = batch_name
	audience.multimesh = batch
	audience.material_override = material
	audience.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(audience)

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score = label(34,Control.PRESET_CENTER_TOP,Vector2(430,62),Vector2(0,10))
	prompt = label(24,Control.PRESET_CENTER_TOP,Vector2(800,66),Vector2(0,65))
	var move := label(21,Control.PRESET_BOTTOM_LEFT,Vector2(154,98),Vector2(40,-30))
	move.text = "移动"
	var bank_label := label(17,Control.PRESET_BOTTOM_RIGHT,Vector2(215,38),Vector2(-25,-272))
	bank_label.text = "切换球路 / TAB"
	power_label = label(17,Control.PRESET_BOTTOM_RIGHT,Vector2(215,42),Vector2(-25,-324))
	play_only_labels.assign([move,bank_label,power_label])
	for i in range(4):
		var l := label(24,Control.PRESET_TOP_LEFT,Vector2(140,78),Vector2.ZERO)
		hit_labels.append(l)
	touch_label = hit_labels[0]
	shot_label = label(18,Control.PRESET_TOP_RIGHT,Vector2(210,48),Vector2(-225,12))
	shot_label.text = "第三人称 · 自动跟球"
	speed_label = label(18,Control.PRESET_TOP_LEFT,Vector2(215,48),Vector2(12,12))
	hint_label = label(18,Control.PRESET_BOTTOM_LEFT,Vector2(400,42),Vector2(165,-15))
	hint_label.text = "左侧移动 · 绿色按钮可击球"
	get_viewport().size_changed.connect(func(): ui.queue_redraw())
	ui.draw.connect(draw_pad)
	build_menu()

func label(font: int, anchor: int, dims: Vector2, offset: Vector2) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",chinese_font)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_shadow_color", Color(0,0,0,0.88))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	ui.add_child(l)
	l.set_anchors_and_offsets_preset(anchor)
	l.size = dims
	l.position += offset
	if anchor == Control.PRESET_CENTER_TOP:
		l.position.x -= dims.x * 0.5
	elif anchor == Control.PRESET_CENTER:
		l.position -= dims * 0.5
	elif anchor == Control.PRESET_BOTTOM_LEFT:
		l.position.y -= dims.y
	elif anchor == Control.PRESET_BOTTOM_RIGHT:
		l.position -= dims
	return l

func hit_center(i: int) -> Vector2:
	return Vector2(ui.size.x-85-float(i%2)*112.0,ui.size.y-82-floorf(float(i)/2.0)*112.0)

# The touch margin extends beyond each painted circle. In the overlap,
# choose the closest visible button regardless of its position in the array.
func hit_button_at(point: Vector2) -> int:
	var closest := -1
	var distance_sq := 58.0*58.0
	for i in range(4):
		var candidate := point.distance_squared_to(hit_center(i))
		if hit_button_visible(i) and candidate < distance_sq:
			distance_sq = candidate
			closest = i
	return closest

func build_menu() -> void:
	stats_panel = label(24,Control.PRESET_TOP_LEFT,Vector2.ZERO,Vector2.ZERO)
	menu_title = label(30,Control.PRESET_TOP_LEFT,Vector2(650,52),Vector2.ZERO)
	menu_summary = label(19,Control.PRESET_TOP_LEFT,Vector2(850,50),Vector2.ZERO)
	for i in range(config_count):
		menu_labels.append(label(20,Control.PRESET_TOP_LEFT,Vector2(200,65),Vector2.ZERO))
	update_menu()

func menu_rect(i: int) -> Rect2:
	var w := minf(250.0,(ui.size.x-110.0)/3.0)
	var h := minf(67.0,(ui.size.y-160.0)/ceilf(config_count/3.0))
	return Rect2(Vector2(ui.size.x*0.5-1.5*w+float(i%3)*w,112.0+floorf(float(i)/3.0)*h),Vector2(w-9,h-8))

func update_menu() -> void:
	stats_panel.visible = menu_open and stats_open
	if stats_panel.visible:
		var rows := PackedStringArray(["运动员等级 %d　移动加成 +%.2f 米/秒　体力恢复 %.2f/秒" % [profile.athlete_level,profile.movement_bonus,profile.recovery_rate], "回球次数  ·  最高初速（公里/时）  ·  触网 / 出界  ·  比赛直接得分  ·  使用占比"])
		var classified_hits := 0
		for count in profile.shot_counts:
			classified_hits += count
		for i in range(Rules.NAMES.size()):
			var share := "%.1f%%" % (100.0*profile.shot_counts[i]/classified_hits) if classified_hits > 0 else "—"
			rows.append("%s    %d 次    %.1f    %d / %d    %d    %s" % [Rules.NAMES[i],profile.shot_counts[i],profile.shot_peaks[i],profile.net_errors[i],profile.out_errors[i],profile.match_winners[i],share])
		var landings: PackedInt32Array = profile.landing_counts
		rows.append("界内回球落点（左 / 右）　前场 %d / %d　中场 %d / %d　后场 %d / %d" % Array(landings))
		if profile.scored_rallies > 0:
			rows.append("比赛回合 %d · 平均 %.1f 拍 · 最长 %d 拍（含发球）" % [profile.scored_rallies,float(profile.rally_strokes)/profile.scored_rallies,profile.longest_scored_rally])
		else:
			rows.append("比赛回合：暂无记录")
		rows.append("点击或按回车返回")
		stats_panel.text = "\n".join(rows)
		stats_panel.size = ui.size
	menu_title.visible = menu_open and not stats_open
	menu_summary.visible = menu_title.visible
	menu_title.position = Vector2(ui.size.x*0.5-325,12)
	menu_summary.position = Vector2(ui.size.x*0.5-425,61)
	menu_title.text = "羽毛球对决 · 玩法与设置（方向键选择，回车确认）"
	menu_summary.text = "冠军 %d · 胜 %d / 负 %d · 经验 %d · 击球 %d · 最快 %d 公里/时" % [profile.titles,profile.wins,profile.losses,profile.xp,profile.hits,int(profile.top_speed)]
	var captions := ["单打比赛","自由练习","多球训练","杀球专项","锦标赛","镜头："+("第一人称" if profile.first_person else "第三人称"),"球拍："+Rules.RACKETS[profile.racket_kind],"磅数：%d" % profile.tension,"球种："+["羽毛球","尼龙球"][profile.shuttle_kind],"服装："+["蓝色","红色","黄色"][profile.outfit],"规则：%d 分" % profile.match_target,"对手："+Rules.STYLES[opponent_style],"上回合慢动作","力度：%d%%" % roundi(power*100),"返回球场","个人技术分析","胜制："+("净胜两分" if profile.win_by_two else "先到目标分"),"多球喂球："+("四角循环" if four_corner_feeds else "随机"),"击球震动："+("开" if profile.vibration_enabled else "关"),replay_save_label,"辅助回位："+("开" if profile.recovery_assist else "关"),("赛事难度：" if mode in [4,5] else "难度：")+DIFFICULTY_NAMES[match_difficulty],"生涯："+CAREER_EVENTS[mini(profile.career_victories,2)],"吊球专项","高远球专项","双人轮流多球赛","单打："+("三局两胜" if profile.best_of_three else "一局定胜"),"双打 · 战术俯视","双打 · 同屏对战"]
	for i in range(config_count):
		var l := menu_labels[i]
		l.visible = menu_title.visible
		var rect := menu_rect(i)
		l.position = rect.position
		l.size = rect.size
		l.text = captions[i]

func menu_action(i: int) -> void:
	if i <= 4:
		start_mode(i)
	elif i == 5:
		profile.first_person = not profile.first_person
		update_camera(0.0)
	elif i == 6:
		profile.racket_kind = (profile.racket_kind+1)%3
	elif i == 7:
		profile.tension = 20 if profile.tension >= 30 else profile.tension+2
	elif i == 8:
		profile.shuttle_kind = (profile.shuttle_kind+1)%2
	elif i == 9:
		profile.outfit = (profile.outfit+1)%3
		apply_outfit()
	elif i in [27,28]:
		doubles_court = preload("res://doubles_court.gd").new()
		doubles_court.local_versus = i == 28
		doubles_court.shuttle_kind = profile.shuttle_kind
		doubles_court.font = chinese_font
		doubles_court.game.start(0,2,profile.match_target,profile.win_by_two)
		doubles_court.set_formation()
		ui.add_child(doubles_court)
		doubles_court.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elif i == 26:
		profile.best_of_three = not profile.best_of_three
		if mode == 0:
			start_mode(0)
	elif i == 10 or i == 16:
		if i == 10:
			profile.match_target = 21 if profile.match_target == 11 else 11
		else:
			profile.win_by_two = not profile.win_by_two
		if mode in [0,4,5]:
			games_won = Vector2i.ZERO
			completed_game_scores.clear()
			points = [0,0]
			owner_side = 0
			reset_point()
	elif i == 11 and mode not in [4,5]:
		profile.ai_style = (profile.ai_style+1)%Rules.STYLES.size()
	elif i == 12:
		menu_open = false
		start_replay()
	elif i == 13:
		cycle_power()
	elif i == 14:
		menu_open = false
	elif i == 15:
		stats_open = true
	elif i == 17:
		four_corner_feeds = not four_corner_feeds
	elif i == 18:
		profile.vibration_enabled = not profile.vibration_enabled
	elif i == 25:
		start_mode(2)
		local_turn = 1
	elif i == 24:
		start_mode(3,0)
	elif i == 23:
		start_mode(3,1)
	elif i == 22:
		start_mode(5)
	elif i == 21 and mode not in [4,5]:
		profile.difficulty = (profile.difficulty+1)%3
	elif i == 20:
		profile.recovery_assist = not profile.recovery_assist
		recovering = false
	elif i == 19:
		replay_save_label = "还没有可保存的回合" if last_frames.is_empty() else ("已保存上回合" if save_rally() else "保存失败，可重试")
	profile.save_data()
	update_menu()
	refresh_hud()

func cycle_power() -> void:
	match roundi(power*100):
		80: power = 1.0
		100: power = 1.2
		_: power = 0.8

func start_mode(new_mode: int, drill_stroke: int = 2) -> void:
	crowd_audio.stop()
	local_turn = 0
	first_player_hits = 0
	games_won = Vector2i.ZERO
	completed_game_scores.clear()
	mode = new_mode
	training_stroke = drill_stroke
	if mode == 3:
		shot_bank = 0
	career_stage = mini(profile.career_victories,2)
	menu_open = false
	replay_on = false
	points = [0,0]
	owner_side = 1 if mode in [1,2,3] else 0
	drill_count = 0
	training_good = 0
	tournament_round = 0
	reset_session_stats()
	reset_point()
	update_menu()

func reset_session_stats() -> void:
	training_streak = 0
	best_training_streak = 0
	longest_rally = 0
	player_hit_count = 0
	fastest = 0
	stamina = 100.0

func capture_frame() -> void:
	var width := replay_nodes.size()
	if next_frame*width == frames.size():
		frames.resize(frames.size()+width)
	for i in range(width):
		frames[next_frame*width+i] = replay_nodes[i].transform
	next_frame = (next_frame+1)%REPLAY_LIMIT

func save_rally() -> bool:
	var temp_path := REPLAY_PATH+".tmp"
	var file := FileAccess.open(temp_path,FileAccess.WRITE)
	if file == null:
		return false
	file.store_32(replay_nodes.size())
	file.store_32(replay_start)
	var ok := file.store_var(last_frames)
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(temp_path,REPLAY_PATH) == OK

func load_saved_rally() -> void:
	if not FileAccess.file_exists(REPLAY_PATH):
		return
	var file := FileAccess.open(REPLAY_PATH,FileAccess.READ)
	var width := replay_nodes.size()
	if file == null or file.get_length() < 12 or file.get_length() > REPLAY_LIMIT*width*128+128:
		return
	if file.get_32() != width:
		return
	var start := file.get_32()
	var length := file.get_32()
	if length != file.get_length()-file.get_position():
		return
	var poses = bytes_to_var(file.get_buffer(length))
	if not poses is Array or poses.is_empty() or poses.size()%width != 0 or poses.size() > REPLAY_LIMIT*width or start >= poses.size()/width:
		return
	for pose in poses:
		if not pose is Transform3D or not pose.is_finite():
			return
	last_frames.assign(poses)
	replay_start = start

func start_replay() -> void:
	if replay_on or last_frames.is_empty():
		return
	live_camera_transform = camera.transform
	live_camera_initialized = camera_initialized
	camera_initialized = false
	replay_saved.clear()
	for node in replay_nodes:
		replay_saved.append(node.transform)
	marker_was_visible = marker.visible
	marker.visible = false
	replay_index = 0.0
	replay_speed_index = 0
	replay_paused = false
	replay_on = true
	tick_replay(0)

func stop_replay() -> void:
	for i in range(replay_nodes.size()):
		replay_nodes[i].transform = replay_saved[i]
	camera.transform = live_camera_transform
	camera_initialized = live_camera_initialized
	marker.visible = marker_was_visible
	replay_on = false

func tick_replay(dt: float) -> void:
	if replay_paused:
		return
	replay_index += dt*Engine.physics_ticks_per_second*float(REPLAY_SPEEDS[replay_speed_index])
	var width := replay_nodes.size()
	var frame_count := floori(float(last_frames.size())/width)
	if replay_index >= frame_count:
		stop_replay()
		return
	show_replay_pose(dt,width,frame_count)

func show_replay_pose(dt: float,width: int,frame_count: int) -> void:
	var current_frame := floori(replay_index)
	var next := mini(current_frame+1,frame_count-1)
	var first := ((replay_start+current_frame)%frame_count)*width
	var second := ((replay_start+next)%frame_count)*width
	var fraction := replay_index-current_frame
	for i in range(width):
		replay_nodes[i].transform = last_frames[first+i].interpolate_with(last_frames[second+i],fraction)
	update_camera(dt)

func action_ready() -> bool:
	return not menu_open and not replay_on and (state == "match" or (swing <= 0.25 and ((state == "serve" and owner_side == 0) or can_hit())))

func hit_button_visible(i: int) -> bool:
	return i == 0 or state == "rally" or (i == 1 and state == "serve" and owner_side == 0)

func choose_hit(i: int) -> void:
	if not action_ready():
		return
	if not hit_button_visible(i):
		return
	shot = (i+shot_bank*4) if state == "rally" else 0
	hit(state == "serve" and i == 1)

func replay_track() -> Rect2:
	return Rect2(80,ui.size.y-58,ui.size.x-160,8)

func replay_step_button(direction: int) -> Rect2:
	var track := replay_track()
	var center := Vector2(track.position.x-44 if direction < 0 else track.end.x+44,track.get_center().y)
	return Rect2(center-Vector2(26,26),Vector2(52,52))

func step_replay_frame(direction: int) -> void:
	var width := replay_nodes.size()
	var count := floori(float(last_frames.size())/width)
	var adjacent := ceili(replay_index)-1 if direction < 0 else floori(replay_index)+1
	replay_index = clampi(adjacent,0,count-1)
	replay_paused = true
	camera_initialized = false
	show_replay_pose(0,width,count)

func draw_pad() -> void:
	var s := ui.size
	if replay_on:
		var track := replay_track()
		var last_frame := floori(float(last_frames.size())/replay_nodes.size())-1
		var progress := clampf(replay_index/maxi(last_frame,1),0.0,1.0)
		var elapsed := Rect2(track.position,Vector2(track.size.x*progress,track.size.y))
		if replay_paused:
			for direction in [-1,1]:
				var button := replay_step_button(direction)
				var center := button.get_center()
				ui.draw_rect(button,NAVY)
				ui.draw_colored_polygon(PackedVector2Array([
					center+Vector2(direction*9,0),center+Vector2(-direction*7,-9),center+Vector2(-direction*7,9)
				]),WHITE)
		ui.draw_rect(track,Color("#62747d"))
		ui.draw_rect(elapsed,LIME)
		ui.draw_circle(Vector2(elapsed.end.x,track.get_center().y),10,LIME)
		return
	if menu_open:
		ui.draw_rect(Rect2(Vector2.ZERO,s),Color("#14232f"))
		if stats_open:
			return
		for i in range(config_count):
			ui.draw_rect(menu_rect(i),Color("#2b4657"))
			if i == menu_selection:
				ui.draw_rect(menu_rect(i),LIME,false,3.0)
		return
	if mode == 3 and state in ["serve","rally"]:
		var zone := stroke_training_zone()
		var corners := PackedVector2Array()
		for corner in [zone.position,Vector2(zone.end.x,zone.position.y),zone.end,Vector2(zone.position.x,zone.end.y)]:
			var floor_point := Vector3(corner.x,0.02,corner.y)
			if camera.is_position_behind(floor_point):
				break
			corners.append(camera.unproject_position(floor_point))
		if corners.size() == 4:
			ui.draw_colored_polygon(corners,Color(0.3,0.85,1,0.30))
	if state == "rally":
		var intensity := smash_trail_intensity()
		var tint := Color("#efe673").lerp(Color("#ff782d"),intensity)
		for i in range(1,trail.size()):
			var a := trail[i-1]
			var b := trail[i]
			if not camera.is_position_behind(a) and not camera.is_position_behind(b):
				var weight := float(i)/float(trail.size())
				tint.a = weight*0.8
				ui.draw_line(camera.unproject_position(a),camera.unproject_position(b),tint,2.0+3.0*intensity*weight)
		if smash_in_flight and time < 0.15 and not camera.is_position_behind(from):
			var progress := time/0.15
			ui.draw_arc(camera.unproject_position(from),6.0+progress*14.0,0,TAU,24,Color(1,0.76,0.36,1.0-progress),2.0)
	ui.draw_rect(Rect2(Vector2(s.x-265,8),Vector2(245,48)),Color(0.08,0.15,0.20,0.8))
	ui.draw_rect(Rect2(Vector2(s.x-240,s.y-310),Vector2(215,38)),Color(0.08,0.15,0.20,0.8))
	if state == "rally":
		ui.draw_rect(power_label.get_rect(),Color(0.08,0.15,0.20,0.8))
	var center := stick_origin if move_id >= 0 else Vector2(117,s.y-79)
	ui.draw_circle(center,62.0,Color(0.04,0.09,0.12,0.65))
	ui.draw_arc(center,62.0,0,TAU,48,Color(0.86,0.96,0.84,0.65),2)
	if move_id >= 0:
		ui.draw_circle(stick_origin+stick*47,17,Color(0.82,0.94,0.62,0.65))
	for i in range(4):
		if not hit_button_visible(i):
			continue
		var c := hit_center(i)
		var enabled := action_ready()
		ui.draw_circle(c,48,Color("#188453") if enabled else Color(0.07,0.10,0.13,0.64))
		ui.draw_arc(c,48,0,TAU,48,LIME if enabled else Color("#62747d"),3)
	if target_selected and state == "rally" and not replay_on and not camera.is_position_behind(selected_target):
		var spot := camera.unproject_position(selected_target)
		ui.draw_arc(spot,9,0,TAU,20,Color("#71e6ff"),2)
		ui.draw_line(spot-Vector2(5,0),spot+Vector2(5,0),Color.WHITE,1)
		ui.draw_line(spot-Vector2(0,5),spot+Vector2(0,5),Color.WHITE,1)
	# Screen-space ring keeps the shuttle visible even at a distance.
	if state == "rally" or state == "serve":
		if not camera.is_position_behind(shuttle.global_position):
			var p := camera.unproject_position(shuttle.global_position)
			p = Vector2(clampf(p.x,24,s.x-24),clampf(p.y,110,s.y-24))
			var color := LIME if can_hit() else Color("#f7dc69")
			ui.draw_arc(p,13,0,TAU,24,color,2.5)
			ui.draw_circle(p,2.2,color)

func pointer_menu(p: Vector2) -> bool:
	if replay_on:
		var track := replay_track()
		if replay_paused and replay_step_button(-1).has_point(p):
			step_replay_frame(-1)
		elif replay_paused and replay_step_button(1).has_point(p):
			step_replay_frame(1)
		elif track.grow(20).has_point(p):
			var width := replay_nodes.size()
			var frame_count := floori(float(last_frames.size())/width)
			replay_index = clampf((p.x-track.position.x)/track.size.x,0.0,1.0)*(frame_count-1)
			replay_paused = true
			camera_initialized = false
			show_replay_pose(0,width,frame_count)
		elif shot_label.get_global_rect().has_point(p):
			replay_speed_index = (replay_speed_index+1)%REPLAY_SPEEDS.size()
		elif prompt.get_global_rect().has_point(p):
			replay_paused = not replay_paused
		else:
			stop_replay()
		refresh_hud()
		return true
	if menu_open:
		if stats_open:
			stats_open = false
			refresh_hud()
			return true
		for i in range(config_count):
			if menu_rect(i).has_point(p):
				menu_selection = i
				menu_action(i)
				break
		return true
	if p.x > ui.size.x-275 and p.y < 65:
		menu_open = true
		release_stick()
		update_menu()
		refresh_hud()
		return true
	if p.x > ui.size.x-260 and p.y > ui.size.y-320 and p.y < ui.size.y-265:
		shot_bank = 1-shot_bank
		refresh_hud()
		return true
	if state == "rally" and power_label.get_rect().has_point(p):
		cycle_power()
		refresh_hud()
		return true
	if state != "rally" or p.y < 75:
		return false
	if hit_button_at(p) >= 0:
		return false
	var floor_hit = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(p),camera.project_ray_normal(p))
	if floor_hit == null:
		return false
	var target: Vector3 = floor_hit
	if absf(target.x) > SIDE or target.z >= 0 or target.z < -BACK:
		return false
	selected_target = Vector3(target.x,0.06,target.z)
	target_selected = true
	ui.queue_redraw()
	return true

func release_stick() -> void:
	move_id = -1
	stick = Vector2.ZERO
	ui.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if doubles_court != null:
			close_doubles()
			return
		if replay_on:
			stop_replay()
		elif stats_open:
			stats_open = false
		elif menu_open:
			menu_open = false
		else:
			get_tree().quit()
			return
		release_stick()
		refresh_hud()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if move_id >= 0:
			release_stick()
		if replay_on and not replay_paused:
			replay_paused = true
			refresh_hud()

func close_doubles() -> void:
	doubles_court.queue_free()
	doubles_court = null
	refresh_hud()

func _input(e: InputEvent) -> void:
	if doubles_court != null:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			close_doubles()
		elif (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			if e.position.x < 145 and e.position.y < 55:
				close_doubles()
			else:
				doubles_court.tap(e.position)
		return
	if e is InputEventScreenTouch and (e.canceled or not e.pressed):
		if e.index == move_id:
			release_stick()
		return
	if e is InputEventScreenTouch and e.pressed and pointer_menu(e.position):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and pointer_menu(e.position):
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if replay_on:
			if e.keycode == KEY_SPACE:
				replay_paused = not replay_paused
				refresh_hud()
			elif e.keycode in [KEY_LEFT,KEY_RIGHT]:
				step_replay_frame(-1 if e.keycode == KEY_LEFT else 1)
				refresh_hud()
			elif e.keycode == KEY_ESCAPE:
				stop_replay()
				refresh_hud()
			return
		if e.keycode == KEY_ESCAPE:
			menu_open = stats_open or not menu_open
			stats_open = false
			release_stick()
			update_menu()
			refresh_hud()
			return
		if menu_open:
			if stats_open:
				if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
					stats_open = false
					refresh_hud()
				return
			match e.keycode:
				KEY_UP:
					menu_selection = maxi(menu_selection-3,menu_selection%3)
				KEY_DOWN:
					if menu_selection+3 < config_count:
						menu_selection += 3
				KEY_LEFT:
					if menu_selection%3 > 0:
						menu_selection -= 1
				KEY_RIGHT:
					if menu_selection%3 < 2 and menu_selection+1 < config_count:
						menu_selection += 1
				KEY_ENTER, KEY_KP_ENTER:
					menu_action(menu_selection)
			ui.queue_redraw()
			return
		if e.keycode == KEY_TAB:
			shot_bank = 1-shot_bank
			refresh_hud()
			return
	if menu_open or replay_on:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if mode not in [4,5] and e.position.x < 230 and e.position.y < 70:
				menu_action(21)
				return
			var button := hit_button_at(e.position)
			if button >= 0:
				choose_hit(button)
				return
			if e.position.x < ui.size.x*0.62 and move_id < 0:
				move_id = e.index
				stick_origin = e.position
		ui.queue_redraw()
	elif e is InputEventScreenDrag and e.index == move_id:
		var offset: Vector2 = e.position-stick_origin
		stick = offset.normalized()*clampf((offset.length()-5.0)/51.0,0.0,1.0)
		ui.queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var button := hit_button_at(e.position)
		if button >= 0:
			choose_hit(button)
			return
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_SPACE or e.keycode == KEY_1:
			choose_hit(0)
		elif e.keycode == KEY_2:
			choose_hit(1)
		elif e.keycode == KEY_3:
			choose_hit(2)
		elif e.keycode == KEY_4:
			choose_hit(3)
		elif e.keycode == KEY_Q and state == "rally":
			cycle_power()
			refresh_hud()
		elif e.keycode == KEY_F2 and mode not in [4,5]:
			menu_action(21)

func move_ctl(dt: float) -> void:
	var v := stick
	v.x += float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	v.y += float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	v = v.limit_length()
	var manual_side := v.x
	if absf(v.x)>0.15:
		aim_bias = v.x
	var base_speed := 5.75 if profile.racket_kind == 2 else 5.4
	var cue := 0.0
	if state == "rally" and owner_side == 1 and target_selected and absf(manual_side) >= 0.5:
		cue = signf(manual_side)
	preparation_side = move_toward(preparation_side,cue,dt*8.0)
	var speed := (base_speed+profile.movement_bonus)*lerpf(0.72,1.0,stamina/100.0)
	if not v.is_zero_approx():
		recovering = false
	elif recovering and state == "rally" and owner_side == 0 and jump_time <= 0 and lunge_time <= 0 and dt > 0:
		var mirrored := Rules.recovery_base(Vector3(predicted_landing.x,0,-predicted_landing.z),0)
		var offset := Vector2(mirrored.x-player.position.x,-mirrored.z-player.position.z)
		v = (offset/(dt*speed)).limit_length(0.5)
	stamina = clampf(stamina+dt*(profile.recovery_rate if v.is_zero_approx() else -4.0*v.length()),0.0,100.0)
	lunge_cooldown = maxf(0,lunge_cooldown-dt)
	var to_ball := Vector2(shuttle.position.x-player.position.x,shuttle.position.z-player.position.z)
	if not jumped_this_return and jump_time == 0 and state == "rally" and owner_side == 1 and stamina >= 15.0:
		if shuttle.position.y >= 3.0 and velocity.y < 0 and shuttle.position.z > 0.3 and to_ball.length() < 1.1 and shuttle.position.y <= 3.9:
			jump_time = JUMP_DURATION
			jumped_this_return = true
			stamina -= 5.0
	jump_time = maxf(0.0,jump_time-dt)
	var phase := jump_time/JUMP_DURATION
	player.position.y = 4.0*JUMP_HEIGHT*phase*(1.0-phase)
	if jump_time == 0 and state == "rally" and owner_side == 1 and lunge_cooldown == 0 and stamina >= 12.0:
		if shuttle.position.z > 0.3 and shuttle.position.y < 1.3 and velocity.y < 0 and to_ball.length() > 1.05 and to_ball.length() < 2.7 and v.dot(to_ball.normalized()) > 0.75:
			lunge_direction = to_ball.normalized()
			lunge_time = 0.16
			lunge_cooldown = 0.75
			stamina -= 8.0
	var extra_step := lunge_direction*minf(dt,lunge_time)*3.0
	lunge_time = maxf(0,lunge_time-dt)
	player.position += Vector3(v.x*dt*speed+extra_step.x,0,v.y*dt*speed+extra_step.y)
	if state == "serve" and mode in [0,4,5]:
		var side_sign := signf(serve_x)
		player.position.x = side_sign*clampf(side_sign*player.position.x,STANCE_MARGIN,SIDE-STANCE_MARGIN)
		player.position.z = clampf(player.position.z,SHORT_SERVICE+STANCE_MARGIN,BACK-STANCE_MARGIN)
	else:
		player.position.x = clampf(player.position.x,-3.65,3.65)
		player.position.z = clampf(player.position.z,0.6,7.1)
	if state == "serve" and owner_side == 0:
		shuttle.position = player.position + Vector3(0,1.23,-0.6)

func pose_player_swing() -> void:
	# The physics hit has already happened. Start at contact, then recover.
	var extension := sin(swing*PI*0.5)
	var side := -1.0 if backhand else 1.0
	player_arm.rotation = Vector3(-0.4-extension*1.25,side*extension*0.55+preparation_side*(1.0-extension)*0.5,-0.25+side*extension*1.1)
	racket.position = Vector3(0,-0.40,-0.10)
	racket.rotation = Vector3(-0.25-extension*0.55,-side*extension*0.8,0.45-side*extension*0.35)

func pose_player_steps(movement: Vector3, dt: float) -> void:
	if state != "rally" or jump_time > 0.0 or lunge_time > 0.0:
		split_step_time = 0.0
	split_step_time = maxf(0.0,split_step_time-dt)
	var split := sin(PI*split_step_time/SPLIT_STEP_DURATION)
	var speed := movement.length()
	player_gait = fmod(player_gait+speed*dt*5.5,TAU)
	var lateral := absf(movement.x) > absf(movement.z) and absf(movement.x) > 0.1
	var toward_target := (predicted_landing.x-player.position.x)*signf(movement.x)
	var crossover := lateral and state == "rally" and owner_side == 1 and toward_target > 1.6
	for i in range(player_legs.size()):
		var leg := player_legs[i]
		var beat := sin(player_gait+PI*i)
		var lift := beat*clampf(speed*0.14,0,0.75)
		var side_angle := 0.0
		if lateral and lunge_time <= 0:
			# A small chasse keeps the feet ordered. A cross step gives the
			# passing foot depth clearance as it moves across the other foot.
			side_angle = beat*signf(movement.x)*minf(absf(movement.x)/3.0,1.0)*(0.42 if crossover else 0.105)
			lift = beat*(0.28 if crossover else 0.09)*minf(speed/3.0,1.0)
		var lead := i == (1 if lunge_direction.x >= 0 else 0)
		var reach := sin(PI*lunge_time/0.16) if lead else 0.0
		leg.rotation.x = lift+reach*lunge_direction.y*0.55
		leg.rotation.z = side_angle+reach*lunge_direction.x*0.55+split*signf(leg.position.x)*0.22

func _physics_process(dt: float) -> void:
	if menu_open:
		return
	if replay_on:
		tick_replay(dt)
		refresh_hud()
		return
	move_ctl(dt)
	swing_buffer = maxf(0.0,swing_buffer-dt)
	swing = maxf(0.0,swing-dt*3.8)
	ai_swing = maxf(0.0,ai_swing-dt*3.4)
	pose_player_swing()
	var movement := (player.position-player_prev)/maxf(dt,0.001)
	movement.y = 0.0
	if jump_time <= 0:
		shoe_audio.track(player.position,movement,dt)
	else:
		shoe_audio.reset()
	pose_player_steps(movement,dt)
	player_prev = player.position
	ai_racket.position = Vector3(0.32,1.05,-0.12+sin(ai_swing*PI)*0.3)
	ai_racket.rotation.z = 0.22-sin(ai_swing*PI)*1.1
	var ai_movement := (ai.position-ai_prev)/maxf(dt,0.001)
	opponent_shoes.track(ai.position,ai_movement,dt)
	var ai_speed := ai_movement.length()
	gait += ai_speed*dt*5.5
	for i in range(ai_legs.size()):
		ai_legs[i].rotation.x = sin(gait+PI*i)*minf(ai_speed*0.13,0.65)
	ai_arm.rotation.x = -sin(ai_swing*PI)*1.7
	ai_prev = ai.position
	if net_contact_time < 1.0:
		net_contact_time = minf(net_contact_time+dt,1.0)
		net_cords.set_shader_parameter("elapsed",net_contact_time)
	if state in ["point","match"] and rebound_velocity != Vector3.ZERO:
		step_rebound(dt)
	match state:
		"serve":
			if owner_side == 1:
				cooldown -= dt
				if cooldown <= 0.0:
					hit_ai(true)
		"rally":
			step_rally(dt)
		"point":
			cooldown -= dt
			if cooldown <= 0.0:
				reset_point()
	if state == "rally":
		capture_frame()
	update_camera(dt)
	refresh_hud()

func build_sound() -> void:
	tap_sound = court_sound("tap",0.05)
	smash_sound = court_sound("smash",0.14)
	add_child(hit_audio)
	floor_sound = court_sound("floor",0.09)
	net_sound = court_sound("net",0.065)
	add_child(surface_audio)
	shoe_audio.stream = court_sound("shoe",0.12)
	shoe_audio.volume_db = -8.0
	add_child(shoe_audio)
	opponent_shoes.stream = shoe_audio.stream
	opponent_shoes.volume_db = shoe_audio.volume_db
	add_child(opponent_shoes)
	crowd_audio.stream = court_sound("crowd",0.95)
	crowd_audio.volume_db = -8.0
	add_child(crowd_audio)

func court_sound(kind: String, seconds: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var count := int(seconds*wav.mix_rate)
	var data := PackedByteArray()
	data.resize(count*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 24
	var murmur := 0.0
	for i in range(count):
		var t := float(i)/wav.mix_rate
		var wave := (sin(t*TAU*1210.0)+0.32*sin(t*TAU*1930.0))*exp(-100.0*t)*0.37
		if kind == "smash":
			wave = (0.65*noise.randf_range(-1.0,1.0)*exp(-110*t)
					+ 0.35*sin(TAU*(740*t-1200*t*t))*exp(-34*t))
		elif kind == "floor":
			wave = (0.65*sin(TAU*285*t)+0.25*sin(TAU*840*t))*exp(-68*t)
		elif kind == "net":
			wave = (0.4*noise.randf_range(-1,1)+0.18*sin(TAU*145*t))*exp(-90*t)
		elif kind == "crowd":
			murmur = lerpf(murmur,noise.randf_range(-1,1),0.24)
			var voices := sin(TAU*(330*t+38*t*t))+0.6*sin(TAU*(435*t-24*t*t))
			wave = (0.65*murmur+0.07*voices)*sin(PI*t/seconds)
		elif kind == "shoe":
			wave = sin(TAU*(1550*t+2300*t*t)+0.3*sin(TAU*105*t))*sin(PI*t/seconds)*0.42
		data.encode_s16(i*2,roundi(clampf(wave,-1.0,1.0)*32767.0))
	wav.data = data
	return wav

func play_surface_contact(sound: AudioStreamWAV, normal_speed: float) -> void:
	surface_audio.position = shuttle.position
	surface_audio.stream = sound
	surface_audio.volume_db = lerpf(-26,-4,clampf(normal_speed/10.0,0.0,1.0))
	surface_audio.play()

func play_hit(haptic: bool, smash: bool = false) -> void:
	hit_audio.position = shuttle.position
	hit_audio.stream = smash_sound if smash else tap_sound
	hit_audio.play()
	if haptic and profile.vibration_enabled and OS.has_feature("android"):
		Input.vibrate_handheld(30 if smash else 20)

func reset_point() -> void:
	net_contact_time = 1.0
	net_cords.set_shader_parameter("elapsed",1.0)
	rebound_velocity = Vector3.ZERO
	split_step_time = 0.0
	recovering = false
	player_return_kind = -1
	brush_rate = 0.0
	service_in_flight = false
	smash_in_flight = false
	jump_time = 0
	player.position.y = 0.0
	jumped_this_return = false
	lunge_time = 0
	lunge_cooldown = 0
	lunge_direction = Vector2.ZERO
	for leg in player_legs:
		leg.rotation = Vector3.ZERO
	target_selected = false
	shoe_audio.reset()
	opponent_shoes.reset()
	state = "serve"
	frames.clear()
	next_frame = 0
	trail.clear()
	rally_hits = 0
	serve_x = 0.85 if points[owner_side] % 2 == 0 else -0.85
	if mode != 2 or (not four_corner_feeds and local_turn == 0) or drill_count == 0:
		player.position = Vector3(serve_x,0,3.6)
	player.rotation.y = 0.0
	aim_bias = 0.0
	preparation_side = 0.0
	misread_side = 0.0
	swing = 0.0
	backhand = false
	pose_player_swing()
	player_prev = player.position
	ai.position = Vector3(-serve_x,0,-3.6)
	ai_prev = ai.position
	shuttle.position = (player.position if owner_side == 0 else ai.position) + Vector3(0,1.23,-0.6 if owner_side == 0 else 0.6)
	shuttle.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	previous_shuttle = shuttle.position
	swing_buffer = 0.0
	hit_speed = 0.0
	cooldown = 1.1
	marker.visible = false
	last_call = ""

func can_hit() -> bool:
	if state != "rally" or owner_side != 1 or shuttle.position.z < 0.30:
		return false
	var reach := float([1.95,1.55,1.20][match_difficulty])
	var p := shuttle.position-player.position
	var prev := previous_shuttle-player.position
	var d := Vector2(p.x,p.z).length()
	if p.y >= 0.18 and p.y <= 3.20 and d <= reach:
		return true
	return Flight.swept_distance(prev,p,Vector3(0,1.60,0)) <= reach*0.76

func hit(short_serve: bool = false) -> void:
	if not action_ready():
		return
	if state == "match":
		if mode == 0 and profile.best_of_three and games_won[owner_side] == 1:
			points = [0,0]
			reset_point()
			refresh_hud()
			return
		games_won = Vector2i.ZERO
		if local_turn > 0:
			if local_turn == 1:
				first_player_hits = training_good
				local_turn = 2
			else:
				first_player_hits = 0
				local_turn = 1
			release_stick()
		career_stage = mini(profile.career_victories,2)
		if mode == 4 and owner_side == 0 and tournament_round < 2:
			tournament_round += 1
		else:
			tournament_round = 0
			completed_game_scores.clear()
		points = [0,0]
		owner_side = 1 if mode in [1,2,3] else 0
		drill_count = 0
		training_good = 0
		reset_session_stats()
		reset_point()
		refresh_hud()
		return
	swing = 1.0
	if state == "serve" and owner_side == 0:
		backhand = short_serve
		pose_player_swing()
		shuttle.position = player.position+Vector3(-0.18 if backhand else 0.28,1.18,-0.5)
		play_hit(true)
		var depth := -2.15 if short_serve else -5.75
		var flight_time := 1.22 if short_serve else 1.8
		launch(0,Vector3(-serve_x*1.6,0.06,depth),flight_time,2.10,false,true)
	elif can_hit():
		player_return()
	refresh_hud()

func player_return() -> void:
	backhand = player.to_local(shuttle.global_position).x < 0
	pose_player_swing()
	var fraction := RacketContact.swept_fraction(racket.to_local(previous_shuttle),racket.to_local(shuttle.position))
	if fraction >= 0.0:
		shuttle.position = previous_shuttle.lerp(shuttle.position,fraction)
	swing_buffer = 0.0
	var plan := Rules.shot_plan(shot,shuttle.position.y,power,aim_bias*2.35,profile.tension,profile.racket_kind)
	last_quality = Rules.contact_quality(shuttle.position-player.position,1.95)
	stamina = maxf(0,stamina-(7.0 if shot == 2 else 3.0))
	play_hit(true,shot == 2)
	var target := selected_target if target_selected else Vector3(plan.x,0.06,plan.y)
	var deceptive := target_selected and absf(preparation_side) >= 0.8 and target.x*preparation_side < -0.7
	var shown_side := signf(preparation_side)
	target_selected = false
	var transfer := RacketContact.horizontal_transfer(racket.to_local(shuttle.global_position),profile.tension)
	launch(0,target,plan.z/lerpf(0.91,1.0,last_quality),2.12,shot == 2,false,transfer)
	if deceptive:
		misread_side = shown_side
	if shot == 5:
		brush_rate = -32.0 if backhand else 32.0
	player_return_kind = shot
	player_hit_count += 1
	profile.record_hit(hit_speed,shot)
	fastest = maxf(fastest,hit_speed)
	if mode == 1:
		training_good += 1

func hit_ai(serving: bool) -> void:
	ai_swing = 1.0
	var target := Vector2(serve_x*1.55,4.7)
	var flight := float([2.12,1.74,1.48][match_difficulty])
	var stroke := 0
	if serving:
		if mode in [0,4,5] and match_difficulty > 0:
			var short_serve := player.position.z > 3.8
			target.y = 2.20 if short_serve else 5.85
			flight = 1.22 if short_serve else 1.80
		elif mode == 2 and (four_corner_feeds or local_turn > 0):
			target = FEED_CORNERS[drill_count % FEED_CORNERS.size()]
		elif mode == 2:
			target = Vector2(randf_range(-2.0,2.0),randf_range(2.5,6.0))
		elif mode == 3:
			target = Vector2(player.position.x,clampf(player.position.z+0.25,2.5,6.1))
	else:
		target = Rules.ai_target(player.position,opponent_style,match_difficulty,rally_hits,ai.position)
		stroke = Rules.ai_stroke(shuttle.position,target,opponent_style,match_difficulty)
		if match_difficulty > 0 or opponent_style == Rules.SELF_PLAY_STYLE:
			var plan := Rules.shot_plan(stroke,shuttle.position.y,1.0,target.x,24,0)
			if stroke == 4:
				target.y = -plan.y
			flight = plan.z
	play_hit(false,stroke == 2)
	launch(1,Vector3(target.x,0.06,target.y),flight,2.25,stroke == 2,serving)

func smash_trail_intensity() -> float:
	return clampf(velocity.length()/24.0,0.0,1.0) if smash_in_flight else 0.0

func launch(side: int, target: Vector3, flight: float, hump: float, smash: bool = false, serving: bool = false, transfer: float = 1.0) -> void:
	player_return_kind = -1
	brush_rate = 0.0
	misread_side = 0.0
	preparation_side = 0.0
	jumped_this_return = false
	split_step_time = SPLIT_STEP_DURATION if side == 1 and not serving and jump_time <= 0.0 and lunge_time <= 0.0 else 0.0
	recovering = profile.recovery_assist and side == 0 and not serving and mode in [0,4,5]
	service_in_flight = serving and mode in [0,4,5]
	if rally_hits == 0 or state != "rally":
		rally_shuttle_kind = profile.shuttle_kind
	state = "rally"
	rally_hits += 1
	longest_rally = maxi(longest_rally,rally_hits)
	owner_side = side
	from = shuttle.position
	smash_in_flight = smash
	trail.clear()
	trail.append(from)
	dest = target
	time = 0.0
	duration = flight
	arch = hump
	previous_shuttle = shuttle.position
	velocity = Flight.launch_velocity(from,dest,duration,rally_shuttle_kind)
	# Keep vertical flight timing and intended aim. All consumers below use
	# the actual launch velocity, including AI interception and statistics.
	velocity *= Vector3(transfer,1.0,transfer)
	hit_speed = velocity.length()*3.6
	predicted_landing = Flight.predict_landing(from,velocity,rally_shuttle_kind)
	if side == 0:
		var intercept := Flight.ai_intercept(from,velocity,duration,rally_shuttle_kind)
		ai_receive_position = Vector3(clampf(intercept.x,-2.5,2.5),0,clampf(intercept.z-0.28,-6.35,-0.6))
	marker.visible = side == 1
	marker.position = Vector3(predicted_landing.x,0.014,predicted_landing.z)

func step_rally(dt: float) -> void:
	var old := shuttle.position
	previous_shuttle = old
	var step := dt
	var result := Flight.advance(old,velocity,step,rally_shuttle_kind)
	var next := result[0]
	var landed := next.y <= 0.06 and result[1].y <= 0
	if landed:
		step = Flight.crossing_time(old,velocity,step,rally_shuttle_kind,Vector3.AXIS_Y,0.06)
		result = Flight.advance(old,velocity,step,rally_shuttle_kind)
		next = result[0]
		next.y = 0.06
	var net_fault := false
	if old.z*next.z <= 0 and absf(old.z-next.z) > 0.00001:
		var net_time := Flight.crossing_time(old,velocity,step,rally_shuttle_kind,Vector3.AXIS_Z,0.0)
		var net_sample := Flight.advance(old,velocity,net_time,rally_shuttle_kind)
		var crossing := net_sample[0]
		if crossing.y < NET+0.05 and absf(crossing.x) <= 3.13:
			net_fault = true
			step = net_time
			result = net_sample
			next = crossing
			next.z = 0.0
	time += step
	velocity = result[1]
	shuttle.position = next
	trail.append(next)
	if trail.size()>13:
		trail.pop_front()
	shuttle.basis = Flight.advance_attitude(shuttle.basis,velocity,step,brush_rate)
	brush_rate *= exp(-Flight.BRUSH_DECAY*step)
	if net_fault:
		play_surface_contact(net_sound,absf(velocity.z))
		net_contact_time = 0.0
		net_cords.set_shader_parameter("elapsed",0.0)
		net_cords.set_shader_parameter("contact",Vector2(next.x,next.y))
		net_cords.set_shader_parameter("impulse",clampf(velocity.z*0.02,-0.22,0.22))
		rebound_velocity = Vector3(velocity.x*0.08,minf(velocity.y*0.12,-0.15),-velocity.z*0.08)
		finish_point(1-owner_side,"NET")
		return
	if landed:
		play_surface_contact(floor_sound,absf(velocity.y))
		# A single damped hop after the first contact. Scoring and replay keep
		# the actual point of impact, even if the shuttle hops outside a line.
		rebound_velocity = Vector3(velocity.x*0.15,-velocity.y*0.20,velocity.z*0.15)
		# Include line hits even with sub-millimetre solver rounding.
		var in_bounds := absf(next.x) <= SIDE+0.0001 and absf(next.z) <= BACK+0.0001 and (next.z < 0 if owner_side == 0 else next.z > 0)
		if in_bounds and service_in_flight and not in_service_box(next):
			finish_point(1-owner_side,"SERVICE")
		else:
			finish_point(owner_side if in_bounds else 1-owner_side, "IN" if in_bounds else "OUT")
		return
	if owner_side == 0:
		if mode in [2,3]:
			return
		var receive_target := ai_receive_position
		if misread_side != 0.0 and time < float([0.22,0.10,0.0][match_difficulty]):
			receive_target.x = misread_side*2.0
		ai.position = ai.position.move_toward(receive_target,dt*float([3.8,4.0,5.3][match_difficulty]))
		if (not service_in_flight or in_service_box(predicted_landing)) and absf(predicted_landing.x) <= SIDE+0.0001 and absf(predicted_landing.z) <= BACK+0.0001 and velocity.y < 0 and next.z < -0.35 and next.y > 0.42 and next.y < 2.04 and Vector2(ai.position.x-next.x,ai.position.z-next.z).length() < 0.90:
			hit_ai(false)
			return
	else:
		ai.position = ai.position.move_toward(Rules.recovery_base(predicted_landing,opponent_style),dt*2.0)

# The far server faces +Z, so their right service court has negative X.
# Court width, back line and receiving half are checked by the caller.
func in_service_box(landing: Vector3) -> bool:
	var receiving_sign := signf(serve_x) if owner_side == 1 else -signf(serve_x)
	return receiving_sign*landing.x >= -0.0001 and absf(landing.z) >= SHORT_SERVICE-0.0001

func step_rebound(dt: float) -> void:
	var origin := shuttle.position
	var result := Flight.advance(origin,rebound_velocity,dt,rally_shuttle_kind)
	var settling := result[0].y <= 0.06 and result[1].y <= 0
	if settling:
		dt = Flight.crossing_time(origin,rebound_velocity,dt,rally_shuttle_kind,Vector3.AXIS_Y,0.06)
		result = Flight.advance(origin,rebound_velocity,dt,rally_shuttle_kind)
	shuttle.position = result[0]
	shuttle.basis = Flight.advance_attitude(shuttle.basis,result[1],dt)
	rebound_velocity = result[1]
	if settling:
		shuttle.position.y = 0.06
		play_surface_contact(floor_sound,absf(rebound_velocity.y))
		rebound_velocity = Vector3.ZERO

func stroke_training_zone() -> Rect2:
	var left := -SIDE if drill_count % 2 == 0 else 0.4
	if training_stroke == 0:
		return Rect2(left,-BACK,SIDE-0.4,1.5)
	if training_stroke == 1:
		return Rect2(left,-1.98,SIDE-0.4,1.98)
	return Rect2(left,-BACK,SIDE-0.4,BACK-1.98)

func finish_point(winner: int, call: String) -> void:
	if state == "rally" and mode in [0,4,5] and rally_hits > 0:
		profile.scored_rallies += 1
		profile.rally_strokes += rally_hits
		profile.longest_scored_rally = maxi(profile.longest_scored_rally,rally_hits)
	if player_return_kind >= 0:
		if call == "IN":
			if winner == 0 and mode in [0,4,5]:
				profile.match_winners[player_return_kind] += 1
			var depth_band := clampi(floori(-shuttle.position.z*3.0/BACK),0,2)
			var column := 0 if shuttle.position.x < 0 else 1
			profile.landing_counts[depth_band*2+column] += 1
		elif call == "NET":
			profile.net_errors[player_return_kind] += 1
		elif call == "OUT":
			profile.out_errors[player_return_kind] += 1
		player_return_kind = -1
	capture_frame()
	replay_start = next_frame if frames.size() == REPLAY_LIMIT*replay_nodes.size() else 0
	replay_save_label = "保存上回合"
	last_frames = frames
	frames = []
	next_frame = 0
	if mode in [1,2,3]:
		var feedback := "自由练习"
		if mode in [2,3]:
			var landed_in := owner_side == 0 and call == "IN"
			var zone := stroke_training_zone().grow(0.0001)
			var on_target := zone.has_point(Vector2(shuttle.position.x,shuttle.position.z))
			var success := landed_in and (mode == 2 or (shot == training_stroke and on_target))
			training_streak = training_streak + 1 if success else 0
			best_training_streak = maxi(training_streak,best_training_streak)
			if success:
				training_good += 1
				feedback = "命中"
			elif owner_side == 1:
				feedback = "未接到来球"
			elif not landed_in:
				feedback = "触网" if call == "NET" else "出界"
			else:
				feedback = "请用"+Rules.NAMES[training_stroke] if shot != training_stroke else "未进目标区"
		drill_count += 1
		owner_side = 1
		last_call = "%s · 已练 %d 球" % [feedback,drill_count]
		marker.visible = false
		state = "match" if mode != 1 and drill_count >= 20 else "point"
		if mode == 3 and drill_count == 20:
			profile.drill_bests[training_stroke] = maxi(profile.drill_bests[training_stroke],training_good)
		profile.save_data()
		cooldown = 0.9
		return
	profile.save_data()
	crowd_audio.play()
	points[winner] += 1
	owner_side = winner
	last_call = str({"NET":"触网","IN":"界内","OUT":"出界","SERVICE":"发球区错误"}.get(call,call)) + (" · 你得分" if winner == 0 else " · 对手得分")
	marker.visible = false
	if Rules.match_won(points[winner],points[1-winner],profile.match_target,profile.win_by_two):
		if mode == 0 and profile.best_of_three:
			games_won[winner] += 1
			completed_game_scores.append("%d–%d" % points)
			if games_won[winner] < 2:
				state = "match"
				return
		if mode == 4:
			completed_game_scores.append("%s %d–%d" % [ROUND_NAMES[tournament_round],points[0],points[1]])
		if mode == 5 and winner == 0:
			profile.career_victories += 1
		profile.record_match(winner == 0,mode == 4 and tournament_round == 2)
		state = "match"
		return
	state = "point"
	cooldown = 1.6

func refresh_hud() -> void:
	score.text = "你  %02d : %02d  对手" % points
	if mode in [1,2,3]:
		score.text = "训练 %d 球 · 命中 %d" % [drill_count,training_good]
	elif mode == 5:
		score.text = "%s · %02d : %02d" % [CAREER_EVENTS[career_stage],points[0],points[1]]
	elif mode == 4:
		score.text = "%s · %s型 · %02d : %02d" % [ROUND_NAMES[tournament_round],Rules.STYLES[opponent_style],points[0],points[1]]
	shot_label.text = "玩法 / 设置"
	hint_label.text = "体力 %d%% · 最长 %d 拍" % [int(stamina),longest_rally]
	speed_label.text = "%s · %d 公里/时" % [DIFFICULTY_NAMES[match_difficulty],int(hit_speed)]
	var ready := action_ready()
	for i in range(4):
		var l := hit_labels[i]
		l.position = hit_center(i)-l.size*0.5
		l.visible = hit_button_visible(i)
		l.text = shot_names[i+shot_bank*4]
		l.modulate = Color.WHITE if ready else Color("#a0a9ac")
	match state:
		"serve":
			prompt.text = "选择高远发球或短发球" if owner_side == 0 else "对手准备发球"
			touch_label.text = "正手高远" if owner_side == 0 else "等待"
			hit_labels[1].text = "反手短发"
			if mode in [0,4,5]:
				var service_court := "右区" if serve_x > 0 else "左区"
				hint_label.text = service_court + ("发球" if owner_side == 0 else "接发") + " · " + hint_label.text
				var chances := PackedStringArray()
				for side in range(2):
					if Rules.match_won(points[side]+1,points[1-side],profile.match_target,profile.win_by_two):
						var game_only := mode == 0 and profile.best_of_three and games_won[side] == 0
						chances.append(("你的" if side == 0 else "对手") + ("局点" if game_only else "赛点"))
				if not chances.is_empty():
					prompt.text = "、".join(chances) + " · " + prompt.text
		"rally":
			prompt.text = "可以击球！选择右侧球路" if ready else ("移动到落点附近，等待按钮亮起" if owner_side == 1 else "对手接球中")
		"point":
			prompt.text = last_call
			touch_label.text = "等待"
		"match":
			prompt.text = "你赢了！" if owner_side == 0 else "对手获胜"
			touch_label.text = "再来一局"
	if mode == 0 and profile.best_of_three:
		score.text = "局 %d : %d　分 %02d : %02d" % [games_won.x,games_won.y,points[0],points[1]]
		if state == "match":
			hint_label.text = "各局比分（你在前） " + " / ".join(completed_game_scores)
		if state == "match" and games_won[owner_side] == 1:
			prompt.text = "你拿下本局" if owner_side == 0 else "对手拿下本局"
			touch_label.text = "下一局"
	if mode == 3 and state in ["serve","rally"]:
		prompt.text = "点击蓝色区域瞄准，来球时"+Rules.NAMES[training_stroke] if owner_side == 1 else "等待落点"
	if mode == 2 and (four_corner_feeds or local_turn > 0) and state == "serve":
		prompt.text = "准备接第 %d 球 · %s" % [drill_count+1,FEED_NAMES[drill_count % FEED_NAMES.size()]]
	if mode == 2 and state == "rally" and owner_side == 0:
		prompt.text = "等待落点"
	if mode in [2,3] and state == "match":
		prompt.text = "训练完成 · %d / %d 命中 · 最长连中 %d 球" % [training_good,drill_count,best_training_streak]
	if mode == 3 and profile.drill_bests[training_stroke] >= 0:
		hint_label.text = "%s专项最佳 %d / 20" % [Rules.NAMES[training_stroke],profile.drill_bests[training_stroke]]
	if local_turn > 0:
		score.text = "玩家 %d · 已打 %d 球 · 命中 %d" % [local_turn,drill_count,training_good]
		if state == "match":
			if local_turn == 1:
				prompt.text = "玩家 1 命中 %d 球 · 请将设备交给玩家 2" % training_good
				touch_label.text = "玩家 2 开始"
			else:
				var result := "平局" if training_good == first_player_hits else ("玩家 2 胜" if training_good > first_player_hits else "玩家 1 胜")
				prompt.text = "玩家 1　%d : %d　玩家 2 · %s" % [first_player_hits,training_good,result]
				touch_label.text = "重新比赛"
	if mode == 5 and state == "match":
		var national_titles := maxi(0,profile.career_victories-(CAREER_EVENTS.size()-1))
		hint_label.text = "生涯胜场 %d · 全国公开赛冠军 %d 次" % [profile.career_victories,national_titles]
		if owner_side != 0:
			prompt.text = CAREER_EVENTS[career_stage]+"失利"
			touch_label.text = "再次挑战"
		elif career_stage+1 < CAREER_EVENTS.size():
			prompt.text = "晋级"+CAREER_EVENTS[career_stage+1]
			touch_label.text = "下一站"
		else:
			prompt.text = CAREER_EVENTS[career_stage]+"冠军！"
			touch_label.text = "再战公开赛"
	if mode == 4 and state == "match":
		hint_label.text = " / ".join(completed_game_scores)
		if owner_side == 0 and tournament_round < 2:
			prompt.text = "晋级" + ROUND_NAMES[tournament_round+1]
			touch_label.text = "下一轮"
		else:
			prompt.text = "锦标赛冠军！" if owner_side == 0 else ROUND_NAMES[tournament_round]+"止步"
			touch_label.text = "重新参赛"
	if replay_on:
		shot_label.text = "点此变速 · %.1f 倍" % REPLAY_SPEEDS[replay_speed_index]
		var final_frame := floori(float(last_frames.size())/replay_nodes.size())-1
		var ticks := float(Engine.physics_ticks_per_second)
		speed_label.text = "录像 %.2f / %.2f 秒" % [minf(replay_index,final_frame)/ticks,final_frame/ticks]
		prompt.text = ("已暂停 · 点此继续" if replay_paused else "慢动作 · 点此暂停")+" · 点进度条定位 · 点场地退出"
	for l in hit_labels:
		l.visible = l.visible and not menu_open and not replay_on
	for l in play_only_labels:
		l.visible = not menu_open and not replay_on
	power_label.visible = power_label.visible and state == "rally"
	power_label.text = "回球力度 %d%% / Q" % roundi(power*100)
	for l in [score,prompt,shot_label,speed_label,hint_label]:
		l.visible = not menu_open
	if menu_open or menu_title.visible or stats_panel.visible:
		update_menu()
	ui.queue_redraw()
