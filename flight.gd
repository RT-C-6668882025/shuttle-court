extends RefCounted
# Prototype split drag model; not a validated 6-DOF simulation.
const K := 0.105
const KV := 0.85
const G := 9.81
static func launch_velocity(origin: Vector3, target: Vector3, seconds: float) -> Vector3:
	var t := maxf(seconds,0.15)
	var d := Vector2(target.x-origin.x,target.z-origin.z)
	var speed := (exp(minf(K*d.length(),7.0))-1.0)/(K*t)
	var h := d.normalized()*speed
	var y := ((target.y-origin.y+G*t/KV)*KV/(1.0-exp(-KV*t)))-G/KV
	return Vector3(h.x,y,h.y)

static func advance(pos: Vector3, vel: Vector3, dt: float) -> Array[Vector3]:
	var h := Vector2(vel.x,vel.z)
	var factor := 1.0+K*h.length()*dt
	var offset := h.normalized()*log(factor)/K
	var decay := exp(-KV*dt)
	var dy := (vel.y+G/KV)*(1.0-decay)/KV-G*dt/KV
	var next_h := h/factor
	return [pos+Vector3(offset.x,dy,offset.y),Vector3(next_h.x,(vel.y+G/KV)*decay-G/KV,next_h.y)]

static func swept_distance(a: Vector3,b: Vector3,center: Vector3) -> float:
	var delta := b-a
	var t := clampf((center-a).dot(delta)/maxf(delta.length_squared(),0.000001),0.0,1.0)
	return (a+delta*t).distance_to(center)
