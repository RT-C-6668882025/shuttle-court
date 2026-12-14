extends RefCounted

# Same local coordinates as the rendered string bed (metres).
const CENTER := Vector3(0,0.41,0)
const RADII := Vector2(0.145,0.19)

# Tuning values for assisted play, not measured restitution coefficients.
const MIN_TRANSFER := 0.96
const HALF_LOSS_RADII := 2.0

# Intersect the cork path with the string bed in its contact-frame pose.
# -1 leaves the existing assisted contact at the current cork position.
static func swept_fraction(previous: Vector3, current: Vector3) -> float:
	var travel := current.z-previous.z
	if absf(travel) < 0.000001:
		if maxf(absf(previous.z-CENTER.z),absf(current.z-CENTER.z)) > 0.000001:
			return -1.0
		# In the string plane, normalize the ellipse to a unit circle.
		var start := Vector2(previous.x-CENTER.x,previous.y-CENTER.y)/RADII
		var step := Vector2(current.x-previous.x,current.y-previous.y)/RADII
		if start.length_squared() <= 1.000001:
			return 0.0
		var a := step.length_squared()
		if a == 0.0:
			return -1.0
		var b := start.dot(step)
		var discriminant := b*b-a*(start.length_squared()-1.0)
		if discriminant < 0.0:
			return -1.0
		var entry := (-b-sqrt(discriminant))/a
		return entry if entry >= 0.0 and entry <= 1.0 else -1.0
	var fraction := (CENTER.z-previous.z)/travel
	if fraction < 0.0 or fraction > 1.0:
		return -1.0
	var impact := previous.lerp(current,fraction)-CENTER
	var radius := Vector2(impact.x,impact.y)/RADII
	return fraction if radius.length_squared() <= 1.000001 else -1.0

# can_hit() already accepted the stroke. Project the cork onto the string
# plane; a gap along its normal is covered by assistance. Misses beyond the
# visual rim still return, with a bounded speed loss instead of a second gate.
static func horizontal_transfer(local_cork: Vector3, tension: int = 24) -> float:
	var delta := local_cork-CENTER
	var offset := Vector2(delta.x,delta.y)/RADII
	var r2 := offset.length_squared()
	# Higher tension narrows the forgiving region without changing the
	# centre response or the maximum loss for assisted returns.
	var half_loss_radius := HALF_LOSS_RADII*sqrt(24.0/clampf(tension,20.0,30.0))
	return lerpf(1.0,MIN_TRANSFER,r2/(r2+half_loss_radius*half_loss_radius))
