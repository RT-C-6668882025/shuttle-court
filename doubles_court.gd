extends Control

const Doubles = preload("res://doubles.gd")
const Flight = preload("res://flight.gd")
var game := Doubles.new()
var players := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var ball := Vector3.ZERO
var velocity := Vector3.ZERO
var landing := Vector2.ZERO
var shuttle_kind := 0
var local_versus := false
var flying := false
var pause_time := 0.0
var status := ""
var font: Font

func set_formation() -> void:
	var server := game.server()
	var receiver := game.receiver()
	for i in range(4):
		var direction := 1.0 if i < 2 else -1.0
		var lateral := direction if game.right_service() else -direction
		var in_box := i == server or i == receiver
		players[i] = Vector2(lateral if in_box else -lateral, direction*(2.8 if in_box else 4.4))
	ball = Vector3(players[server].x,1.1,players[server].y)
	pause_time = 0.7

func scale_factor() -> float:
	return minf(size.x/9.5,(size.y-124.0)/15.0)

func screen(point: Vector2) -> Vector2:
	return size*0.5+Vector2(0,15)+point*scale_factor()

func available_player(side: int) -> int:
	var closest := -1
	var contact := Vector2(ball.x,ball.z)
	for i in range(side*2,side*2+2):
		if game.can_hit(i) and (closest < 0 or players[i].distance_to(contact) < players[closest].distance_to(contact)):
			closest = i
	return closest

func strike(side: int, target: Vector2) -> bool:
	if game.winner >= 0 or game.next_side() != side or (not flying and pause_time > 0):
		return false
	var hitter := available_player(side)
	if hitter < 0:
		return false
	if flying and (ball.z*(1 if side == 0 else -1) <= 0 or ball.y > 2.6 or players[hitter].distance_to(Vector2(ball.x,ball.z)) > 1.15):
		return false
	game.hit(hitter)
	landing = target
	velocity = Flight.launch_velocity(ball,Vector3(target.x,0.06,target.y),1.35,shuttle_kind)
	flying = true
	status = ""
	queue_redraw()
	return true

func tap(position_on_screen: Vector2) -> void:
	var target := (position_on_screen-screen(Vector2.ZERO))/scale_factor()
	if is_zero_approx(target.y) or absf(target.x) > Doubles.SIDE+0.6 or absf(target.y) > Doubles.BACK+0.6:
		return
	if local_versus:
		var side := 0 if target.y > 0 else 1
		strike(side,Vector2(target.x,-target.y))
	elif target.y < 0:
		strike(0,target)

func _physics_process(dt: float) -> void:
	if game.winner >= 0:
		return
	pause_time = maxf(0,pause_time-dt)
	if flying:
		var sample := Flight.advance(ball,velocity,dt,shuttle_kind)
		var next := sample[0]
		if ball.z != 0 and ball.z*next.z <= 0:
			var t := Flight.crossing_time(ball,velocity,dt,shuttle_kind,Vector3.AXIS_Z,0)
			if Flight.advance(ball,velocity,t,shuttle_kind)[0].y < 1.55:
				game.finish_point(game.next_side())
				end_point("触网")
				return
		if next.y <= 0.06:
			var t := Flight.crossing_time(ball,velocity,dt,shuttle_kind,Vector3.AXIS_Y,0.06)
			var impact := Flight.advance(ball,velocity,t,shuttle_kind)[0]
			var legal := game.lands_in(impact)
			game.land(impact)
			end_point("界内" if legal else "界外或发球区错误")
			return
		ball = next
		velocity = sample[1]
		var runner := -1
		for i in range(4):
			if game.can_hit(i) and (runner < 0 or players[i].distance_to(landing) < players[runner].distance_to(landing)):
				runner = i
		if runner >= 0:
			players[runner] = players[runner].move_toward(landing,dt*3.8)
	if not local_versus and game.next_side() == 1:
		var target := Vector2(1.8 if players[0].x+players[1].x <= 0 else -1.8,5.2)
		if not flying:
			target.x = 1.8 if game.right_service() else -1.8
		if not flying or (velocity.y < 0 and game.lands_in(Vector3(landing.x,0.06,landing.y))):
			strike(1,target)
	queue_redraw()

func end_point(result: String) -> void:
	flying = false
	status = result
	if game.winner < 0:
		set_formation()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#14232f"))
	var corner := Vector2(Doubles.SIDE,Doubles.BACK)
	var court := Rect2(screen(-corner),screen(corner)-screen(-corner))
	draw_rect(court,Color("#186855"))
	if not flying and game.winner < 0:
		var end_sign := -1.0 if game.serving_side == 0 else 1.0
		var across := end_sign if game.right_service() else -end_sign
		if local_versus:
			end_sign = -end_sign
		var box := Rect2(screen(Vector2(0,end_sign*Doubles.SHORT_SERVICE)),Vector2.ZERO)
		box = box.expand(screen(Vector2(across*Doubles.SIDE,end_sign*Doubles.LONG_SERVICE)))
		draw_rect(box,Color("#2d836a"))
	draw_rect(court,Color.WHITE,false,2)
	for depth in [-Doubles.LONG_SERVICE,-Doubles.SHORT_SERVICE,0.0,Doubles.SHORT_SERVICE,Doubles.LONG_SERVICE]:
		draw_line(screen(Vector2(-Doubles.SIDE,depth)),screen(Vector2(Doubles.SIDE,depth)),Color.WHITE,2)
	for sign_z in [-1,1]:
		draw_line(screen(Vector2(0,sign_z*Doubles.SHORT_SERVICE)),screen(Vector2(0,sign_z*Doubles.BACK)),Color.WHITE,2)
	for i in range(4):
		draw_circle(screen(players[i]),12,Color.SKY_BLUE if i < 2 else Color.CORAL)
		draw_string(font,screen(players[i])+Vector2(-5,6),str(i%2+1))
	draw_circle(screen(Vector2(ball.x,ball.z)),4,Color.BLACK)
	draw_circle(screen(Vector2(ball.x,ball.z))-Vector2(0,ball.y*5),6,Color.YELLOW)
	var cue := "来球进入近场时点对面场地回击"
	if game.winner >= 0:
		cue = "我方获胜" if game.winner == 0 else "对方获胜"
	elif not flying:
		cue = ("点对角发球区发球" if game.serving_side == 0 else "准备接发") + (" · 右区" if game.right_service() else " · 左区")
	var scoreboard := "双打　我方 %d : %d 对方"
	if local_versus:
		scoreboard = "同屏双打　蓝队 %d : %d 红队"
		var team := "蓝队" if game.next_side() == 0 else "红队"
		if game.winner >= 0:
			cue = "蓝队获胜" if game.winner == 0 else "红队获胜"
		elif flying:
			cue = team+"接球 · 点自己半场，落点沿球网镜像"
		else:
			cue = team+"发球 · 点自己半场的亮区"
	draw_string(font,Vector2(0,32),scoreboard % [game.points.x,game.points.y],HORIZONTAL_ALIGNMENT_CENTER,size.x,26)
	draw_string(font,Vector2(0,size.y-15),status+"　"+cue,HORIZONTAL_ALIGNMENT_CENTER,size.x,22)
	draw_string(font,Vector2(15,32),"‹ 返回设置",HORIZONTAL_ALIGNMENT_LEFT,-1,22)
