extends RefCounted
# Prototype split drag model; not a validated 6-DOF simulation.
const K := 0.105
const BRUSH_DECAY := 4.0
const KV := 0.85
const G := 9.81
static func launch_velocity(origin: Vector3, target: Vector3, seconds: float,kind: int = 0) -> Vector3:
	var t := maxf(seconds,0.15)
	var d := Vector2(target.x-origin.x,target.z-origin.z)
	var drag := K*(0.85 if kind == 1 else 1.0)
	var speed := (exp(minf(drag*d.length(),7.0))-1.0)/(drag*t)
	var h := d.normalized()*speed
	var y := ((target.y-origin.y+G*t/KV)*KV/(1.0-exp(-KV*t)))-G/KV
	return Vector3(h.x,y,h.y)

static func advance(pos: Vector3, vel: Vector3, dt: float,kind: int = 0) -> Array[Vector3]:
	var h := Vector2(vel.x,vel.z)
	var drag := K*(0.85 if kind == 1 else 1.0)
	var factor := 1.0+drag*h.length()*dt
	var offset := h.normalized()*log(factor)/drag
	var decay := exp(-KV*dt)
	var dy := (vel.y+G/KV)*(1.0-decay)/KV-G*dt/KV
	var next_h := h/factor
	return [pos+Vector3(offset.x,dy,offset.y),Vector3(next_h.x,(vel.y+G/KV)*decay-G/KV,next_h.y)]

static func swept_distance(a: Vector3,b: Vector3,center: Vector3) -> float:
	var delta := b-a
	var length_squared := delta.length_squared()
	if length_squared == 0.0:
		return a.distance_to(center)
	var t := clampf((center-a).dot(delta)/length_squared,0.0,1.0)
	return (a+delta*t).distance_to(center)

# Local +Y points from the cork toward the skirt. Preserve roll between ticks.
static func advance_attitude(attitude: Basis, velocity: Vector3, dt: float, brush_rate: float = 0.0) -> Basis:
	var speed := velocity.length()
	if speed < 0.001 or dt <= 0.0:
		return attitude
	var tail := attitude.y.normalized()
	var desired := -velocity/speed
	var axis := tail.cross(desired)
	var angle := atan2(axis.length(),clampf(tail.dot(desired),-1,1))
	# On an exactly reversed hit the cross product has no preferred axis.
	axis = axis.normalized() if axis.length_squared() > 1e-12 else attitude.x.normalized()
	var turn := angle*(1.0-exp(-18.0*dt))
	var aligned := attitude.rotated(axis,turn)
	var spin := minf(speed*1.3,42.0)*dt
	var brush_angle := brush_rate*(1.0-exp(-BRUSH_DECAY*dt))/BRUSH_DECAY
	return aligned.rotated(aligned.y.normalized(),spin+brush_angle).orthonormalized()

# Called only after the endpoint brackets a crossing. Height crossings use the
# descending branch, including launches that initially rise from ground level.
static func crossing_time(origin: Vector3, vel: Vector3, dt: float, kind: int, axis: int, level: float) -> float:
	var low := 0.0
	var high := dt
	var increasing := axis == Vector3.AXIS_Z and vel.z > 0
	for i in range(20):
		var mid := (low+high)*0.5
		var pos := advance(origin,vel,mid,kind)[0]
		if (pos[axis] < level) == increasing:
			low = mid
		else:
			high = mid
	return high

# The transient term of the vertical displacement is bounded by
# max(vel.y + terminal_speed, 0) / KV, giving a bracket for ground contact.
static func predict_landing(origin: Vector3, vel: Vector3, kind: int) -> Vector3:
	var terminal_speed := G/KV
	var height := maxf(origin.y-0.06,0.0)
	var upper_time := (height+maxf(vel.y+terminal_speed,0.0)/KV)/terminal_speed
	var landing_time := crossing_time(origin,vel,upper_time,kind,Vector3.AXIS_Y,0.06)
	return advance(origin,vel,landing_time,kind)[0]

# Choose a reachable height on the descending branch. A low shot may never
# reach shoulder height, so start at its apex and stay on the receiver's side.
static func ai_intercept(origin: Vector3, vel: Vector3, duration: float, kind: int) -> Vector3:
	var apex_time := log(1.0+maxf(vel.y,0.0)*KV/G)/KV
	var apex := advance(origin,vel,apex_time,kind)
	var contact_time := apex_time
	if apex[0].y > 1.65:
		contact_time += crossing_time(apex[0],apex[1],maxf(0.0,duration-apex_time),kind,Vector3.AXIS_Y,1.65)
	var contact := advance(origin,vel,contact_time,kind)[0]
	if contact.z > -0.60:
		var net_clearance_time := crossing_time(origin,vel,duration,kind,Vector3.AXIS_Z,-0.60)
		contact = advance(origin,vel,net_clearance_time,kind)[0]
	return contact
