extends RefCounted
## A gravity/drag fall with a short continuous braking phase on the catch.
## In this frame the broom's full turn is independent of camera motion.
const TERMINAL:=40.
const DRAG_TIME:=1.48
const HOVER:=2.40
const MINIMUM:=7.6

var anchor:=Vector3.ZERO
var drift:=Vector3.ZERO
var heading:=Vector3.FORWARD
var wing:=Vector3.RIGHT
var seat_offset:=Vector3.ZERO
var start_basis:=Basis.IDENTITY
var radius:=9.
var sign_side:=1.
var height:=0.
var brake:=.44
var braking_at:=0.
var total:=0.
var t:=0.
var running:=false
var ready_to_catch:=false
var last:=Vector3.ZERO

func stage(origin:Vector3,shift:Vector3,direction:Vector3,floor_y:float,broom_pose:Transform3D) -> void:
	anchor=origin
	drift=Vector3(shift.x,0.,shift.z)
	heading=direction
	seat_offset=broom_pose.origin-origin
	start_basis=broom_pose.basis.orthonormalized()
	height=origin.y-(floor_y+HOVER)
	brake=lerpf(.385,.565,smoothstep(7.,100.,height))
	var lo:=0.
	var hi:=maxf(1.4,height/TERMINAL+DRAG_TIME+.75)
	for i in 22:
		var v:=(lo+hi)*.5
		if _free_distance(v)+_free_speed(v)*brake*.5<height: lo=v
		else: hi=v
	braking_at=(lo+hi)*.5
	total=braking_at+brake
	t=0.
	ready_to_catch=false
	last=origin

func configure(r:float,side:float) -> void:
	radius=r
	sign_side=side
	wing=Vector3(-heading.z,0.,heading.x)*side

func _free_speed(seconds:float) -> float:
	return TERMINAL*(1.-exp(-seconds/DRAG_TIME))

func _free_distance(seconds:float) -> float:
	return TERMINAL*(seconds-DRAG_TIME*(1.-exp(-seconds/DRAG_TIME)))

func phase(seconds:float) -> float:
	return clampf(seconds/maxf(.01,total),0.,1.)

func fall_position(seconds:float) -> Vector3:
	var u:=phase(seconds)
	var s:=maxf(0.,seconds)
	var drop:=_free_distance(minf(s,braking_at))
	if s>braking_at:
		var recovery:=clampf((s-braking_at)/brake,0.,1.)
		drop+=_free_speed(braking_at)*brake*(recovery-.5*recovery*recovery)
	var coast:=(1.-exp(-5.6*u))/(1.-exp(-5.6))
	return anchor+drift*coast-Vector3.UP*clampf(drop,0.,height)

func fall_speed(seconds:float) -> float:
	if seconds<=braking_at: return _free_speed(maxf(0.,seconds))
	return _free_speed(braking_at)*(1.-clampf((seconds-braking_at)/brake,0.,1.))

func _angle(u:float) -> float:
	return TAU*u*u*(3.-2.*u)

func broom_position(seconds:float) -> Vector3:
	var u:=phase(seconds)
	var a:=_angle(u)
	var rider:=fall_position(seconds)
	var arc:=radius*(wing*(1.-cos(a))+heading*sin(a))
	var dipping:=sin(PI*u)*lerpf(.68,4.,smoothstep(8.,120.,height))
	var scoop:=smoothstep(.62,.88,u)*(1.-smoothstep(.90,1.,u))*.58
	var exit_flow:=.58*sin(TAU*u)*smoothstep(0.,.28,u)*(1.-smoothstep(.59,.85,u))
	return rider+seat_offset+arc+Vector3.UP*(-dipping-scoop+exit_flow)

func broom_basis(seconds:float) -> Basis:
	var u:=phase(seconds)
	var a:=_angle(u)
	var look:=heading*cos(a)+wing*sin(a)
	look.y=lerpf(.20,-.20,smoothstep(.14,.72,u))+.31*smoothstep(.73,1.,u)
	var bank:=sign_side*lerpf(.17,.33,sin(PI*u))
	var frame:=Basis.looking_at(look,Vector3.UP)*Basis(Vector3.BACK,bank)
	return start_basis.slerp(frame,smoothstep(.0,.15,u))

func pose_weight() -> float:
	var entering:=smoothstep(.015,minf(.25,total*.22),t)
	var mounted:=smoothstep(braking_at-.08,total-.002,t)
	return entering*(1.-mounted)
