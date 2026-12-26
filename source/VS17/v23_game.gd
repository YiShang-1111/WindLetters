extends "res://v22_game.gd"
const ACTING:=preload("res://v23_air_timing.gd")
const SETTLE:=.46
const BRIM_GRIP:=preload("res://v23_hat_grip.gd")
var brim_grip:=BRIM_GRIP.new()
const STEP_DOWN:=.425
var seat_clock:=-1.
var seat_saved:=Transform3D.IDENTITY
var seat_owned:=false
var seat_secondary:=0.
var air_acting:Vector4=Vector4.ZERO
var step_from:=Vector3.ZERO
var step_floor:=0.
var step_clock:=-1.
var catch_origin:=Vector3.ZERO
var just_caught:=false

func _toggle_flight() -> void:
	if step_clock>=0.: return
	if just_caught and flying and not air_rejoin.running:
		var floor_y:=v7_ground(pos.x,pos.z,pos.y)
		var water:=float(land.terrain_height(pos.x,pos.z))<-.30 and v7_special_floor(pos.x,pos.z,pos.y)<.33
		if not water and pos.y>=floor_y+.11 and pos.y<=floor_y+4.8:
			if not _air_space(Vector3(pos.x,floor_y+.038,pos.z),.0):
				_notify("落点被挡住了 · 换个位置再落地")
				return
			step_from=pos
			step_floor=floor_y
			step_clock=0.
			just_caught=false
			seat_clock=-1.
			_notify("慢慢落稳，再迈下扫帚")
			return
	super._toggle_flight()

func _move(dt:float) -> void:
	if step_clock<0.:
		super._move(dt)
		return
	var next:=minf(STEP_DOWN,step_clock+dt)
	var goal:=lerpf(step_from.y,step_floor+.038,ACTING.ease(0.,STEP_DOWN,next))
	var old:=pos
	var probe:=Vector3(step_from.x,goal,step_from.z)
	if not _air_space(probe,0.):
		step_clock=-1.
		planar=Vector3.ZERO
		vertical=0.
		_notify("落点被挡住了 · 保持骑乘")
		return
	pos=probe
	step_clock=next
	# Let the existing native mount animation unwind during the descent,
	# so it's already standing when the soles reach the ground.
	if avatar.get("using_external"):
		var release:=1.-ACTING.ease(.26,.96,next/STEP_DOWN)
		avatar.set("_lift",minf(float(avatar.get("_lift")),release))
	planar=Vector3.ZERO
	vertical=(goal-old.y)/maxf(.001,dt)
	v13_steering.reset()
	if next>=STEP_DOWN-.0002:
		step_clock=-1.
		super._toggle_flight()

func _update_meadow(eyepoint:Vector3,boots:Vector3,mounted:bool,dt:float) -> void:
	super._update_meadow(eyepoint,boots,mounted and step_clock<0.,dt)

func _check_points() -> void:
	if step_clock<0.: super._check_points()

func _unhandled_input(event:InputEvent) -> void:
	if step_clock>=0. and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_C,KEY_B]:
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _ready() -> void:
	air_rejoin=ACTING.new()
	super._ready()

func _physics_process(dt:float) -> void:
	_reset_seat_visual()
	if step_clock>=0. and (not flying or Vector2(pos.x-step_from.x,pos.z-step_from.z).length_squared()>.01):
		step_clock=-1.
	super._physics_process(dt)
	if flying and not air_rejoin.running and seat_clock>=0.:
		_v23_settle(dt)
	elif not flying or air_rejoin.running:
		seat_clock=-1.
	if not air_rejoin.running:
		air_acting=Vector4.ZERO
		if just_caught and (not flying or pos.distance_squared_to(catch_origin)>16.): just_caught=false
	if step_clock>=0.: _step_down_pose()
	var eligible:=flying and not air_rejoin.running and wardrobe.chosen==0 and step_clock<0. and bool(avatar.get("using_external"))
	brim_grip.apply(avatar,flying,eligible)
	var grip_mix:Vector2=avatar.get("_style_mix") if eligible else Vector2.ZERO
	if eligible and grip_mix.y>.001:
		var rig:=avatar.get("skeleton") as Skeleton3D
		if is_instance_valid(rig) and int(v14_cloth.stats().bound_surfaces)>0:
			v14_cloth._fit_frame(rig,avatar)

func _end_air_rejoin(early:bool,notify_user:bool) -> void:
	super._end_air_rejoin(early,notify_user)
	seat_clock=-1. if early or not flying else 0.
	just_caught=not early and flying
	catch_origin=pos

func _reset_seat_visual() -> void:
	if seat_owned and is_instance_valid(v14_seat):
		v14_seat.transform=seat_saved
	seat_owned=false

func _v23_settle(dt:float) -> void:
	if not is_instance_valid(v14_seat): return
	var t:=seat_clock
	seat_clock+=dt
	if t>=SETTLE:
		seat_clock=-1.
		seat_secondary=0.
		return
	var sink:=sin(PI*clampf(t/.258,0.,1.))*exp(-t*3.12)
	var lift:=sin(PI*clampf((t-.202)/.252,0.,1.))*.224
	var response:=sink-lift
	seat_secondary=response
	# Broom and rider rebound together from her weight. Flight coordinates
	# are untouched and a fast second F still lands immediately.
	seat_saved=v14_seat.transform
	seat_owned=true
	v14_seat.position.y-=.102*response
	v14_seat.rotate_object_local(Vector3.RIGHT,.107*response)

func _step_down_pose() -> void:
	var sk:=avatar.get("skeleton") as Skeleton3D
	if not is_instance_valid(sk): return
	if sk!=air_skel: _v22_bind_joints(sk)
	var u:=step_clock/STEP_DOWN
	var feet:=ACTING.ease(.07,.84,u)
	var chest:=ACTING.ease(.14,.87,u)
	_air_bone("Spine",Vector3(.10*(sin(PI*u)),0.,.027*sin(PI*u)),chest)
	_air_bone("Chest",Vector3(.065*(sin(PI*u)),0.,0.),chest)
	_air_bone("Head",Vector3(.12*sin(PI*u),0.,0.),chest)
	for side:float in [-1.,1.]:
		var tag:="L" if side<0. else "R"
		_air_bone("Thigh"+tag,Vector3(-.022+.06*side*(1.-u),0.,.033*side),feet)
		_air_bone("Shin"+tag,Vector3(-.09*sin(PI*u),0.,0.),feet)
		_air_bone("Boot"+tag,Vector3(.024,0.,0.),feet)
		if u>.41:
			var arms:=ACTING.ease(.41,.93,u)
			_air_bone("Upper"+tag,Vector3(.037,0.,.68*side),arms)
			_air_bone("Fore"+tag,Vector3(-.05,0.,.045*side),arms)
	if wardrobe.loaded: wardrobe.apply_pose(avatar)

func _v22_bind_joints(skeleton:Skeleton3D) -> void:
	super._v22_bind_joints(skeleton)
	for side in ["L","R"]:
		for i in 3:
			var name:="Curl%d%s" % [i,side]
			air_joint[name]=skeleton.find_bone(name)

func _air_pose() -> void:
	var sk:=avatar.get("skeleton") as Skeleton3D
	if not is_instance_valid(sk): return
	if sk!=air_skel: _v22_bind_joints(sk)
	var t:=air_rejoin.t
	var left:=air_rejoin.total-t
	var u:=air_rejoin.phase(t)
	var strong:=smoothstep(2.,23.,-vertical)
	var anticipatory:float=air_rejoin.release_beat(t)
	var collect:=1.-ACTING.ease(.18,.57,left)
	var catch_arm:=1.-ACTING.ease(.025,.34,left)
	var catch_body:=1.-ACTING.ease(.015,.29,left)
	var cloth_follow:=1.-ACTING.ease(.012,.23,left)
	var core:=ACTING.ease(.028,.295,t)*(1.-catch_body)
	var legs:=ACTING.ease(.047,.236,t)*ACTING.ease(.028,.33,left)
	var arms:=ACTING.ease(.034,.31,t)*(1.-catch_arm)
	var gaze:=ACTING.ease(.013,.24,t)*ACTING.ease(.061,.35,left)
	var ripple:=sin(t*4.8)
	var absorb:float=air_rejoin.catch_breath(t)
	air_acting=Vector4(arms,legs,collect,catch_body)
	_air_bone("Pelvis",Vector3(.025+.07*strong-.034*ripple+.10*collect,air_rejoin.sign_side*.046*collect,.028*ripple),core)
	_air_bone("Spine",Vector3(.092+.13*strong+.098*collect,0.,-.034*ripple),core)
	_air_bone("Mid",Vector3(.061+.018*strong+.041*absorb,0.,-.023*ripple),core)
	_air_bone("Chest",Vector3(-.04+.084*collect,-air_rejoin.sign_side*.066*collect,.018*ripple),core)
	_air_bone("Neck",Vector3(.08+.11*strong+.09*absorb,air_rejoin.sign_side*(.045+.13*collect),-.02*ripple),gaze)
	_air_bone("Head",Vector3(.025+.13*strong,.038*ripple+air_rejoin.sign_side*.13*collect,.019*ripple),gaze*.78)
	for side:float in [-1.,1.]:
		var tag:="L" if side<0. else "R"
		var delay:=.041 if side>0. else .0
		var wave:=sin(t*4.62+side*.78)
		var hand:=ACTING.ease(.024+delay,.278+delay,t)*(1.-catch_arm)
		var foot:=legs*(1.-.23*(1.-ACTING.ease(.097,.289,t))*float(side>0.))
		var fan:=.24+.30*strong+.018*wave
		var tuck:=ACTING.ease(.15,.55,collect)
		# Hands open first, then follow the torso. During the inward scoop
		# one hand reaches forward and both knees tuck before the seat meets it.
		_air_bone("Upper"+tag,Vector3(.165+.156*strong+.03*wave+.31*absorb,
			.027*side-(side*.08)*absorb,side*(fan-.14*absorb)),hand)
		_air_bone("Fore"+tag,Vector3(-.27+.056*wave+.089*absorb,.058*side,-side*(.078+.03*collect)),hand)
		_air_bone("Wrist"+tag,Vector3(.02,.066*side,.054*side),hand)
		for i in 3:
			var amount:=ACTING.ease(.011+delay,.107+delay,t)*(1.-catch_arm)
			_air_bone("Curl%d%s" % [i,tag],Vector3(.061*float(i+1)*absorb,.041*side*anticipatory,-side*(.019+.026*i)),amount)
		var thigh:=lerpf(-.12-.29*strong+side*.104+.046*wave,.67+side*.094,tuck)
		var knee:=lerpf(-.24-.35*strong-.105*side+.04*wave,-.81-.082*side,tuck)
		_air_bone("Thigh"+tag,Vector3(thigh,.047*collect*side,side*(.054+.077*strong+.031*tuck)),foot)
		_air_bone("Shin"+tag,Vector3(knee,0.,side*.026*absorb),foot)
		_air_bone("Boot"+tag,Vector3(.082+.152*strong-.16*tuck,0.,-.029*side),foot)
	var wind:=ACTING.ease(.043,.34,t)*(1.-cloth_follow)
	_air_bone("Coat",Vector3(-.31-.66*strong-.076*ripple-.13*absorb,.065*ripple,.033*ripple),wind)
	_air_bone("Pleat",Vector3(.17+.22*strong+.11*collect,.024*ripple,0.),wind)
	_air_bone("HairTip",Vector3(-.22-.53*strong-.061*ripple,.028*ripple,.017*ripple),wind)
	if wardrobe.loaded: wardrobe.apply_pose(avatar)
