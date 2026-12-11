extends Node3D

const Flight = preload("res://flight.gd")
const SIDE := 2.59
const BACK := 6.70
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
var serve_x := 0.85
var audio := AudioStreamPlayer.new()
var velocity := Vector3.ZERO
var previous_shuttle := Vector3.ZERO
var swing_buffer := 0.0
var shot := 0
var shot_names := ["高远球","吊球","杀球"]
var shot_label: Label
var speed_label: Label
var difficulty := 0
var hit_speed := 0.0
var ai_legs: Array[Node3D] = []
var ai_arm: Node3D
var gait := 0.0
var ai_prev := Vector3.ZERO
var player_legs: Array[Node3D] = []
var player_arm: Node3D
var player_prev := Vector3.ZERO
var player_gait := 0.0
var hit_labels: Array[Label] = []
var aim_bias := 0.0
var chinese_font := SystemFont.new()
var hint_label: Label
var camera_initialized := false

func _ready() -> void:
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
	build_hud()
	build_sound()
	reset_point()
	update_camera(1.0)
	refresh_hud()

func build_player() -> void:
	box(player,Vector3(0.43,0.60,0.25),Vector3(0,1.24,0),Color("#53aef0"))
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
	
func update_camera(dt: float) -> void:
	var tracking := Vector3(0,1.45,-0.25)
	if state == "rally":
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
	for i in range(24):
		var a := TAU * i / 24.0
		var b := TAU * (i+1) / 24.0
		var p := Vector2(cos(a)*0.145, sin(a)*0.19)
		var q := Vector2(cos(b)*0.145, sin(b)*0.19)
		var mid := (p+q)*0.5
		box(parent, Vector3(p.distance_to(q)+0.01, 0.018, 0.027), Vector3(mid.x, 0.41+mid.y, 0), LIME).rotation.z = (q-p).angle()
	for i in range(-3, 4):
		var x := i * 0.035
		var y := i * 0.044
		box(parent, Vector3(0.005, 0.36*sqrt(1.0-pow(x/0.145,2)), 0.006), Vector3(x, 0.41, 0), WHITE)
		box(parent, Vector3(0.275*sqrt(1.0-pow(y/0.19,2)), 0.005, 0.006), Vector3(0, 0.41+y, 0), WHITE)

func arena() -> void:
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-57, -22, 0)
	light.light_energy = 1.2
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
	for i in range(42):
		box(self, Vector3(0.009,0.76,0.013), Vector3(-3.02+i*6.04/41.0,1.14,0), NAVY)
	for i in range(7):
		box(self, Vector3(6.11,0.010,0.013), Vector3(0,0.78+i*0.115,0), NAVY)
	box(self, Vector3(6.20,0.037,0.025), Vector3(0,NET,0), WHITE)
	for x in [-9.5, 9.5]:
		box(self, Vector3(0.22,6.5,24), Vector3(x,3.25,0), NAVY)
	for z in [-11.8,11.8]:
		box(self, Vector3(19,6.5,0.20), Vector3(0,3.25,z), NAVY)
	for x in range(-8,9,2):
		box(self, Vector3(1.25,0.12,0.07), Vector3(x,3.6,-11.65), LIME)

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
	for i in range(3):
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
	if i == 0:
		return Vector2(ui.size.x-105,ui.size.y-90)
	return Vector2(ui.size.x-105,ui.size.y-90-i*112.0)

func action_ready() -> bool:
	return state == "match" or (swing <= 0.25 and ((state == "serve" and owner_side == 0) or can_hit()))

func choose_hit(i: int) -> void:
	if not action_ready():
		return
	if i > 0 and state != "rally":
		return
	shot = i
	hit()

func draw_pad() -> void:
	var s := ui.size
	var center := Vector2(117,s.y-79)
	ui.draw_circle(center,62.0,Color(0.04,0.09,0.12,0.65))
	ui.draw_arc(center,62.0,0,TAU,48,Color(0.86,0.96,0.84,0.65),2)
	if move_id >= 0:
		ui.draw_circle(stick_origin+stick*47,17,Color(0.82,0.94,0.62,0.65))
	for i in range(3):
		if i > 0 and state != "rally":
			continue
		var c := hit_center(i)
		var enabled := action_ready()
		ui.draw_circle(c,48,Color("#188453") if enabled else Color(0.07,0.10,0.13,0.64))
		ui.draw_arc(c,48,0,TAU,48,LIME if enabled else Color("#62747d"),3)
	# Screen-space ring keeps the shuttle visible even at a distance.
	if state == "rally" or state == "serve":
		if not camera.is_position_behind(shuttle.global_position):
			var p := camera.unproject_position(shuttle.global_position)
			p = Vector2(clampf(p.x,24,s.x-24),clampf(p.y,110,s.y-24))
			var color := LIME if can_hit() else Color("#f7dc69")
			ui.draw_arc(p,13,0,TAU,24,color,2.5)
			ui.draw_circle(p,2.2,color)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x < 230 and e.position.y < 70:
				difficulty = (difficulty+1)%3
				return
			for i in range(3):
				if e.position.distance_to(hit_center(i)) < 58.0 and (i == 0 or state == "rally"):
					choose_hit(i)
					return
			if e.position.x < ui.size.x*0.62 and move_id < 0:
				move_id = e.index
				stick_origin = e.position
		elif e.index == move_id:
			move_id = -1
			stick = Vector2.ZERO
		ui.queue_redraw()
	elif e is InputEventScreenDrag and e.index == move_id:
		stick = ((e.position-stick_origin)/56.0).limit_length()
		ui.queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in range(3):
			if e.position.distance_to(hit_center(i)) < 58.0 and (i == 0 or state == "rally"):
				choose_hit(i)
				return
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_SPACE or e.keycode == KEY_1:
			choose_hit(0)
		elif e.keycode == KEY_2:
			choose_hit(1)
		elif e.keycode == KEY_3:
			choose_hit(2)
		elif e.keycode == KEY_F2:
			difficulty = (difficulty+1)%3

func move_ctl(dt: float) -> void:
	var v := stick
	v.x += float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	v.y += float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	v = v.limit_length()
	if absf(v.x)>0.15:
		aim_bias = v.x
	player.position += Vector3(v.x,0,v.y)*dt*5.4
	player.position.x = clampf(player.position.x,-3.65,3.65)
	player.position.z = clampf(player.position.z,0.6,7.1)

func _physics_process(dt: float) -> void:
	move_ctl(dt)
	swing_buffer = maxf(0.0,swing_buffer-dt)
	swing = maxf(0.0,swing-dt*3.8)
	ai_swing = maxf(0.0,ai_swing-dt*3.4)
	var swing_arc := sin(swing*PI)
	player_arm.rotation.x = -0.4-swing_arc*1.65
	player_arm.rotation.z = -0.25+swing_arc*0.55
	racket.position = Vector3(0,-0.40,-0.10)
	racket.rotation = Vector3(-0.25-swing_arc*0.55,0,0.45)
	var player_speed := player.position.distance_to(player_prev)/maxf(dt,0.001)
	player_gait += player_speed*dt*5.5
	for i in range(player_legs.size()):
		player_legs[i].rotation.x = sin(player_gait+PI*i)*minf(player_speed*0.14,0.75)
	player_prev = player.position
	ai_racket.position = Vector3(0.32,1.05,-0.12+sin(ai_swing*PI)*0.3)
	ai_racket.rotation.z = 0.22-sin(ai_swing*PI)*1.1
	var ai_speed := ai.position.distance_to(ai_prev)/maxf(dt,0.001)
	gait += ai_speed*dt*5.5
	for i in range(ai_legs.size()):
		ai_legs[i].rotation.x = sin(gait+PI*i)*minf(ai_speed*0.13,0.65)
	ai_arm.rotation.x = -sin(ai_swing*PI)*1.7
	ai_prev = ai.position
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
	update_camera(dt)
	refresh_hud()

func build_sound() -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(2200)
	for i in range(1100):
		var t := i / 22050.0
		var wave := (sin(t * TAU * 1210.0) + 0.32 * sin(t * TAU * 1930.0)) * exp(-100.0*t)
		data.encode_s16(i * 2, int(wave * 12400))
	wav.data = data
	audio.stream = wav
	add_child(audio)

func play_hit(haptic: bool) -> void:
	audio.play()
	if haptic and OS.has_feature("android"):
		Input.vibrate_handheld(20)

func reset_point() -> void:
	state = "serve"
	serve_x = 0.85 if points[owner_side] % 2 == 0 else -0.85
	player.position = Vector3(serve_x,0,3.6)
	player.rotation.y = 0.0
	aim_bias = 0.0
	swing = 0.0
	player_prev = player.position
	ai.position = Vector3(-serve_x,0,-3.6)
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
	var reach := float([1.95,1.55,1.20][difficulty])
	var p := shuttle.position-player.position
	var prev := previous_shuttle-player.position
	var d := Vector2(p.x,p.z).length()
	if p.y >= 0.18 and p.y <= 3.20 and d <= reach:
		return true
	return Flight.swept_distance(prev,p,Vector3(0,1.60,0)) <= reach*0.76

func hit() -> void:
	if not action_ready():
		return
	if state == "match":
		points = [0,0]
		owner_side = 0
		reset_point()
		refresh_hud()
		return
	swing = 1.0
	if state == "serve" and owner_side == 0:
		shuttle.position = player.position+Vector3(0,1.18,-0.5)
		play_hit(true)
		launch(0,Vector3(-serve_x*1.6,0.06,-4.5),1.57,2.10)
	elif can_hit():
		player_return()
	refresh_hud()

func player_return() -> void:
	swing_buffer = 0.0
	var x := clampf(aim_bias*2.10,-2.35,2.35)
	var z := -5.55
	var flight := 1.68
	if shot == 1:
		z = -2.10
		flight = 1.40
	elif shot == 2:
		z = -4.60
		flight = 0.86 if shuttle.position.y > 2.0 else 1.40
	# Assisted low-contact shots lift over the net rather than diving into it.
	if shuttle.position.y < 1.2:
		flight = maxf(flight,1.65)
	play_hit(true)
	launch(0,Vector3(x,0.06,z),flight,2.12)

func hit_ai(serving: bool) -> void:
	ai_swing = 1.0
	play_hit(false)
	var x := clampf(player.position.x + randf_range(-1.75,1.75),-2.43,2.43)
	var z := clampf(player.position.z + randf_range(0.4,1.4),2.15,6.2)
	if difficulty == 0 and not serving:
		x = clampf(player.position.x+randf_range(-0.85,0.85),-2.35,2.35)
		z = clampf(player.position.z+randf_range(-0.5,0.75),2.15,6.2)
	if difficulty == 2 and not serving:
		x = -2.25 if player.position.x > 0.0 else 2.25
		z = 5.9 if player.position.z < 3.8 else 2.1
	if serving:
		x = serve_x*1.55
		z = 4.7
	launch(1,Vector3(x,0.06,z),[2.12,1.74,1.48][difficulty],2.25)

func launch(side: int, target: Vector3, flight: float, hump: float) -> void:
	state = "rally"
	owner_side = side
	from = shuttle.position
	dest = target
	time = 0.0
	duration = flight
	arch = hump
	previous_shuttle = shuttle.position
	velocity = Flight.launch_velocity(from,dest,duration)
	hit_speed = velocity.length()*3.6
	marker.visible = side == 1
	marker.position = Vector3(target.x,0.014,target.z)

func step_rally(dt: float) -> void:
	var old := shuttle.position
	previous_shuttle = old
	var step := minf(dt,maxf(0.0,duration-time))
	time = minf(duration,time+dt)
	var t := time/duration
	var result := Flight.advance(old,velocity,step)
	var next := result[0]
	velocity = result[1]
	shuttle.position = next
	if next.distance_squared_to(old) > 0.000001:
		shuttle.basis = Basis(Quaternion(Vector3.UP,(old-next).normalized()))
	if old.z*next.z <= 0.0 and absf(old.z-next.z) > 0.00001:
		var crossing := old.lerp(next,old.z/(old.z-next.z))
		if crossing.y < NET+0.05 and absf(crossing.x) <= 3.13:
			finish_point(1-owner_side,"NET")
			return
	if owner_side == 0:
		var retreat := Vector3(clampf(dest.x,-2.5,2.5),0,clampf(dest.z-0.28,-6.35,-1.18))
		ai.position = ai.position.move_toward(retreat,dt*float([3.8,4.0,5.3][difficulty]))
		if absf(dest.x) <= SIDE and absf(dest.z) <= BACK and t > 0.64 and t < 0.94 and next.z < -0.35 and next.y > 0.42 and next.y < 2.04 and Vector2(ai.position.x-next.x,ai.position.z-next.z).length() < 0.90:
			hit_ai(false)
			return
	else:
		ai.position = ai.position.move_toward(Vector3(0,0,-3.55),dt*2.0)
	if time >= duration:
		var in_bounds := absf(dest.x) <= SIDE and absf(dest.z) <= BACK and (dest.z < 0 if owner_side == 0 else dest.z > 0)
		finish_point(owner_side if in_bounds else 1-owner_side, "IN" if in_bounds else "OUT")

func finish_point(winner: int, call: String) -> void:
	points[winner] += 1
	owner_side = winner
	last_call = str({"NET":"触网","IN":"界内","OUT":"出界"}.get(call,call)) + (" · 你得分" if winner == 0 else " · 对手得分")
	marker.visible = false
	if (points[winner] >= 11 and points[winner]-points[1-winner] >= 2) or points[winner] >= 15:
		state = "match"
		return
	state = "point"
	cooldown = 1.6

func refresh_hud() -> void:
	score.text = "你  %02d : %02d  对手" % points
	speed_label.text = "%s · %d 公里/时" % [["简单","普通","困难"][difficulty],int(hit_speed)]
	var ready := action_ready()
	for i in range(3):
		var l := hit_labels[i]
		l.position = hit_center(i)-l.size*0.5
		l.visible = i == 0 or state == "rally"
		l.text = shot_names[i]
		l.modulate = Color.WHITE if ready else Color("#a0a9ac")
	match state:
		"serve":
			prompt.text = "点击发球，开始比赛" if owner_side == 0 else "对手准备发球"
			touch_label.text = "发球" if owner_side == 0 else "等待"
		"rally":
			prompt.text = "可以击球！选择右侧球路" if ready else ("移动到落点附近，等待按钮亮起" if owner_side == 1 else "对手接球中")
		"point":
			prompt.text = last_call
			touch_label.text = "等待"
		"match":
			prompt.text = "你赢了！" if owner_side == 0 else "对手获胜"
			touch_label.text = "再来一局"
	ui.queue_redraw()
