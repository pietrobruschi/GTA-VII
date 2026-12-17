extends RefCounted
## Shared fictional connector profile. Analisi 1 is at -180m; descent begins after it.

const DESCENT_START_Z: float = -205.0
const DESCENT_END_Z: float = -405.0
const DROP_METRES: float = 4.0

static func height_at(z: float) -> float:
	var progress: float = clampf((DESCENT_START_Z - z) / (DESCENT_START_Z - DESCENT_END_Z), 0.0, 1.0)
	# Smooth entry/exit, with a maximum 3% grade rather than abrupt ramp joints.
	return -DROP_METRES * progress * progress * (3.0 - 2.0 * progress)

static func slope_at(z: float) -> float:
	var progress: float = clampf((DESCENT_START_Z - z) / (DESCENT_START_Z - DESCENT_END_Z), 0.0, 1.0)
	return DROP_METRES * 6.0 * progress * (1.0 - progress) / (DESCENT_START_Z - DESCENT_END_Z)
