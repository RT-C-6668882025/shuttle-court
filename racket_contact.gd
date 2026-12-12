extends RefCounted

# Same local coordinates as the rendered string bed (metres).
const CENTER := Vector3(0,0.41,0)
const RADII := Vector2(0.145,0.19)

# Tuning values for assisted play, not measured restitution coefficients.
const MIN_TRANSFER := 0.96
const HALF_LOSS_RADII := 2.0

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
