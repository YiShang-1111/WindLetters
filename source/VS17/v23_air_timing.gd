extends "res://v22_air_loop.gd"
## Small visual/physical cues at the boundaries of the existing safe loop.
## End height, collision preflight and net fall time remain the V22 values.
func release_beat(seconds:float) -> float:
	return smoothstep(.0,.090,seconds)*(1.-smoothstep(.091,.268,seconds))

func catch_breath(seconds:float) -> float:
	var left:=total-seconds
	return (1.-smoothstep(.10,.50,left))*smoothstep(.024,.114,left)

func fall_position(seconds:float) -> Vector3:
	var point:=super.fall_position(seconds)
	point.y+=.139*release_beat(seconds)
	return point

func broom_position(seconds:float) -> Vector3:
	var point:=super.broom_position(seconds)
	point.y-=.27*release_beat(seconds)+.21*catch_breath(seconds)
	point+=heading*.18*smoothstep(.025,.17,seconds)*(1.-smoothstep(.17,.36,seconds))
	return point

func broom_basis(seconds:float) -> Basis:
	var frame:=super.broom_basis(seconds)
	return frame*Basis(Vector3.RIGHT,-.104*release_beat(seconds)+.048*catch_breath(seconds))

static func ease(a:float,b:float,x:float) -> float:
	var u:=clampf((x-a)/(b-a),0.,1.)
	return u*u*u*(u*(6.*u-15.)+10.)
