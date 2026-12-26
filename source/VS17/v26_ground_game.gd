extends "res://v23_game.gd"
## Run the winter layer between native animation and the cloth fit pass.
## The summer layer follows the wardrobe's pose copy, as in V25.
const V26_STRIDE:=preload("res://v26_stride.gd")
var summer_gait:=V26_STRIDE.new(false)
var coat_gait:=V26_STRIDE.new(true)
var quarter_time:=-1.
var quarter_from:=0.
var quarter_sign:=0.
const TURN_DURATION:=.55

# Arrow keys are reserved for a standing turn only in normal play.
# WASD, jump and takeoff interrupt immediately. No camera or root motion.
func _move(dt:float)->void:
	var old:=avatar.rotation.y
	super._move(dt)
	if not _v26_ground_ready() or map_open or gait.state!=0 or planar.length_squared()>.0001 or not _v26_input().is_zero_approx():
		quarter_time=-1.
		quarter_sign=0.
		if not flying and gait.grounded and turning!=0. and not _v26_input().is_zero_approx():
			var delta_yaw:=clampf(angle_difference(old,avatar.rotation.y),-12.*dt,12.*dt)
			avatar.rotation.y=old+delta_yaw
			turning=delta_yaw/maxf(.001,dt)
		return
	var request:=int(Input.is_physical_key_pressed(KEY_LEFT))-int(Input.is_physical_key_pressed(KEY_RIGHT))
	if quarter_time>=TURN_DURATION:
		quarter_time=-1.
	if quarter_time<0. and request!=0:
		quarter_from=old
		quarter_time=0.
		quarter_sign=float(request)
	if quarter_time>=0.:
		quarter_time=minf(TURN_DURATION,quarter_time+dt)
		var t:=quarter_time/TURN_DURATION
		avatar.rotation.y=quarter_from+quarter_sign*PI*.5*smoothstep(.09,.91,t)
		turning=angle_difference(old,avatar.rotation.y)/maxf(.001,dt)

var _v26_ground_start:=Vector3.ZERO

class V26Driver extends "res://v6_motion.gd":
	var after_animate:Callable
	func animate(actor:Node3D,dt:float,meters:float,speed:float,turn_rate:float) -> void:
		super.animate(actor,dt,meters,speed,turn_rate)
		after_animate.call(dt)

func _ready() -> void:
	var driver:=V26Driver.new()
	driver.after_animate=_v26_boots
	gait=driver
	super._ready()

func _v26_ground_ready() -> bool:
	return not flying and not inspection and not air_rejoin.running and step_clock<0. and _can_walk() and gait.grounded and int(gait.state) in [0,1] and bool(avatar.get("using_external")) and float(avatar.get("_lift"))<.035

func _v26_input() -> Vector3:
	return Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		0.,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).rotated(Vector3.UP,yaw)

func _v26_boots(dt:float) -> void:
	if wardrobe.chosen!=0 or not _v26_ground_ready():
		if coat_gait.previous_active: coat_gait.reset()
		return
	coat_gait.play(avatar.get("model"),avatar.get("skeleton"),avatar,pos,pos-_v26_ground_start,_v26_input(),turning,dt,v7_ground,gait.phase/TAU,gait.stride_blend,quarter_time/TURN_DURATION,quarter_sign)

func _physics_process(dt:float) -> void:
	_v26_ground_start=pos
	if not _v26_ground_ready():quarter_time=-1.
	gait.ground_factor=1.-.24*coat_gait.grade_load if not flying and wardrobe.chosen==0 else 1.
	super._physics_process(dt)
	if flying and coat_gait.previous_active: coat_gait.reset()
	if wardrobe.chosen==1 and wardrobe.loaded and _v26_ground_ready():
		summer_gait.play(wardrobe.model,wardrobe.rig,avatar,pos,pos-_v26_ground_start,_v26_input(),turning,dt,v7_ground,gait.phase/TAU,gait.stride_blend,quarter_time/TURN_DURATION,quarter_sign)
	elif summer_gait.previous_active:
		summer_gait.reset()
