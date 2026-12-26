extends RefCounted
## Independent orbit around the avatar. It never rewrites movement yaw.

const MIN_DISTANCE := 1.16
const MAX_DISTANCE := 7.25
var azimuth := PI
var inclination := -0.09
var distance := 2.75

func open(facing_yaw: float, mounted: bool) -> void:
	center_front(facing_yaw)
	distance = 3.35 if mounted else 2.75

func center_front(facing_yaw: float) -> void:
	azimuth = wrapf(facing_yaw + PI,-PI,PI)
	inclination = -0.083

func rotate(horizontal: float, vertical: float) -> void:
	azimuth = wrapf(azimuth + horizontal,-PI,PI)
	inclination = clampf(inclination + vertical,-1.22,0.88)

func dolly(in_ticks: float) -> void:
	distance = clampf(distance * exp(-0.125 * in_ticks),MIN_DISTANCE,MAX_DISTANCE)

func intended_offset() -> Vector3:
	return Vector3(0.0,-sin(inclination),cos(inclination)).rotated(Vector3.UP,azimuth)*distance
