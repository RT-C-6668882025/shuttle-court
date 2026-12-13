extends RefCounted
const NAMES := ["高远球","吊球","杀球","平抽球","挑球","搓球","推球","扑球"]
const RACKETS := ["均衡","进攻","速度"]
const STYLES := ["均衡","进攻","防守","自我对弈"]
static func shot_plan(kind: int,height: float,power: float,aim: float,tension: int,racket_kind: int) -> Vector3:
	var z := float([-5.8,-2.0,-4.8,-4.2,-6.0,-1.1,-3.0,-1.7][kind])
	var t := float([1.78,1.40,0.87,1.08,1.95,1.15,1.32,0.95][kind])
	t /= clampf(power,0.75,1.25)
	t *= 1.0-float(tension-24)*0.009
	if racket_kind == 1 and kind == 2:
		t *= 0.92
	if height < 1.3:
		t = maxf(t,1.7 if z < -3.0 else 1.35)
	return Vector3(clampf(aim,-2.45,2.45),z,clampf(t,0.65,2.35))
static func match_won(a: int,b: int,target: int, win_by_two: bool = true) -> bool:
	if not win_by_two:
		return a >= target
	return (a >= target and a-b >= 2) or a >= (30 if target == 21 else target+4)
static func contact_quality(relative: Vector3,reach: float) -> float:
	return clampf(1.0-Vector2(relative.x,relative.z).length()/maxf(reach,0.1)*0.45,0.55,1.0)
const SELF_PLAY_STYLE := 3
const POLICY_CORNERS := [Vector2(-2.15,2.15),Vector2(2.15,2.15),Vector2(-2.15,5.9),Vector2(2.15,5.9)]
# Greedy actions after training with seed 12013. The self-play test regenerates them.
const POLICY_ACTIONS := [1,1,1,0,0,0,1,0,3,2,2,2,3,2,3,3]

static func policy_zone(position: Vector2) -> int:
	return int(position.x > 0) + 2*int(position.y > 3.8)

static func ai_target(p: Vector3,style: int,difficulty: int,turn: int,hitter: Vector3 = Vector3.ZERO) -> Vector2:
	if style == SELF_PLAY_STYLE:
		var state := policy_zone(Vector2(p.x,p.z)) + 4*policy_zone(Vector2(hitter.x,-hitter.z))
		return POLICY_CORNERS[POLICY_ACTIONS[state]]
	if difficulty == 0:
		return Vector2(clampf(p.x+randf_range(-0.7,0.7),-2.35,2.35),clampf(p.z+randf_range(-0.5,0.65),2.1,6.2))
	var x := -2.15 if p.x > 0 else 2.15
	var z := 5.9 if p.z < 3.8 else 2.15
	if style == 1:
		z = 2.4 if turn%3==0 else 5.8
	elif style == 2:
		z = 6.1
		x *= 0.72
	return Vector2(x,z)

# Shot indices use NAMES. Low contact calls for a lift even for attacking AI.
static func ai_stroke(contact: Vector3, target: Vector2, style: int, difficulty: int) -> int:
	if contact.y < 1.25:
		return 4
	if style == SELF_PLAY_STYLE:
		return 1 if target.y < 3.0 else 0
	if difficulty == 0 or style == 2:
		return 0
	if contact.y >= 1.8 and style == 1:
		return 2
	if target.y < 3.0:
		return 1
	return 3 if contact.y >= 1.55 else 0

static func recovery_base(landing: Vector3, style: int) -> Vector3:
	var depth := -3.55 + clampf((3.8-landing.z)*0.2,-0.5,0.5)
	if style == 1:
		depth += 0.4
	elif style == 2:
		depth -= 0.4
	return Vector3(clampf(landing.x*0.35,-0.85,0.85),0,depth)
