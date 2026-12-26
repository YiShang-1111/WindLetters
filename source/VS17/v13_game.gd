extends "res://v11_game.gd"

const FLIGHT_FEEL := preload("res://v13_flight_model.gd")
const SURFACE_WAKE := preload("res://v18_spray.gd")
var v13_steering := FLIGHT_FEEL.new()
var v13_velocity := Vector3.ZERO
var v13_player_sample := Vector3.ZERO
var v13_wake: Node3D
var v13_droplets:AudioStreamPlayer
var v13_water_level := 0.
var v13_active := false
var v13_qa := false
var v13_qa_tick := 0
var v13_cruise := 0.
var v13_boost_peak := 0.
var v13_tangent := Vector3.ZERO
var v13_release_quarter := 0.
var v13_release_end := 0.
var v13_rot_first := 0.
var v13_rot_elapsed := 0.
var v13_credit := Vector3.ZERO
var v13_peak_y := 0.

func _ready() -> void:
	super._ready()
	v13_player_sample=pos
	v13_wake=SURFACE_WAKE.new()
	v13_wake.name="Surface ripples and spray"
	add_child(v13_wake)
	_v13_water_ear()
	v13_qa="--broom-smoke" in OS.get_cmdline_user_args()
	if v13_qa:
		_begin()
		set_test_position(Vector3(184.,295.,665.),0.)
		flying=true
		vertical=0.
		planar=Vector3.ZERO
		yaw=0.
		pitch=0.
		boost_gear=2

func _toggle_flight() -> void:
	var was := flying
	super._toggle_flight()
	if flying!=was:
		v13_steering.reset()
		v13_velocity=Vector3.ZERO
		if flying:
			_notify("骑乘 · Shift 加速 / Q 换档 · 松开 Shift 滑回巡航")

func _move(dt:float) -> void:
	if not flying:
		if v13_steering.previous_target!=0.: v13_steering.reset()
		super._move(dt)
		return
	boost_held=Input.is_physical_key_pressed(KEY_SHIFT)
	var z:=float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	var x:=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var aim:=Vector3(x,0.,z).normalized().rotated(Vector3.UP,yaw)
	var limit:float=GEAR_LIMITS[boost_gear] if boost_held else CRUISE
	var before:=planar
	# A camera whip with forward held is an arc, not a reverse key.
	planar=v13_steering.advance(planar,aim,limit,dt,z<0.,yaw)

	# Keep the old lift volumes, ascending through cloud and platform
	# bounds, and collision sweep. No change to input, terrain or flight caps.
	var rise:=float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
	var lift:=float(airstream.lift_at(pos)) if rise>=0. else 0.
	if rise>=0. and pos.y>86. and pos.y<238.:
		lift+=(1.-smoothstep(27.,96.,Vector2(pos.x+515.,pos.z+502.).length()))*4.9
	var goal:=rise*(17. if boost_held else 10.)+lift
	var ease:=4.7 if rise!=0. else 5.2
	vertical=lerpf(vertical,goal,1.-exp(-dt*ease))
	_sweep_flight(dt)

	if planar.length_squared()>.1 and not v13_steering.braking:
		var target_heading := atan2(-planar.x,-planar.z)+v13_steering.nose_lead
		var old_heading:=avatar.rotation.y
		avatar.rotation.y=lerp_angle(old_heading,target_heading,1.-exp(-dt*10.2))
		turning=angle_difference(old_heading,avatar.rotation.y)/dt
	elif aim.length_squared()>.1 and before.length()<1.:
		avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-aim.x,-aim.z),1.-exp(-dt*8.))
	var speed_factor:=smoothstep(2.5,26.,planar.length())
	var bank_target:=clampf(v13_steering.turn_step/maxf(dt,.001)*.37,-1.,1.)*speed_factor
	bank=lerpf(bank,bank_target,1.-exp(-dt*7.6))

func _physics_process(dt:float) -> void:
	if v13_qa: _v13_keys()
	v13_player_sample=pos
	super._physics_process(dt)
	if v13_qa: _v13_measure()

func _update_meadow(eyepoint:Vector3,boots:Vector3,mounted:bool,dt:float) -> void:
	# Measured travel (rather than throttle) prevents a wake into a wall.
	var real_step:=(boots-v13_player_sample)/maxf(dt,.001)
	v13_active=mounted and started and _can_walk() and not inspection
	var velocity_is_local := Vector2(real_step.x,real_step.z).length_squared()<75.*75. and absf(real_step.y)<40.
	v13_velocity=real_step if v13_active and velocity_is_local else Vector3.ZERO
	if is_instance_valid(meadow_detail) and meadow_detail.has_method("set_broom_wash"):
		var force:=0.
		if v13_active and velocity_is_local and Vector2(real_step.x,real_step.z).length_squared()>36. and not land.in_city(boots.x,boots.z):
			var terrain:=float(land.terrain_height(boots.x,boots.z))
			var floor_y:=v7_special_floor(boots.x,boots.z,boots.y)
			if terrain>.28 and boots.y-terrain<5.2 and floor_y<=terrain+.47:
				force=(1.-smoothstep(2.1,5.1,boots.y-terrain))*smoothstep(5.8,20.,Vector2(real_step.x,real_step.z).length())
		var foot:=boots+Vector3.UP*.66
		meadow_detail.set_broom_wash(foot,v13_velocity,force,dt)
	super._update_meadow(eyepoint,boots,mounted,dt)
	if is_instance_valid(v13_wake):
		var contact:=float(v13_wake.sample(land,boots,v13_velocity,v13_active and velocity_is_local,dt))
		v13_water_level=lerpf(v13_water_level,contact,1.-exp(-dt*(11. if contact>v13_water_level else 6.2)))
		if is_instance_valid(v13_droplets):
			if v13_water_level>.012 and not v13_droplets.playing:
				v13_droplets.play()
			elif v13_water_level<=.012 and v13_droplets.playing:
				v13_droplets.stop()
			v13_droplets.volume_db = lerpf(-48.,-24.,sqrt(v13_water_level))
			v13_droplets.pitch_scale = lerpf(.85,1.10,smoothstep(10.,50.,Vector2(v13_velocity.x,v13_velocity.z).length()))

func _v13_water_ear() -> void:
	# Short seamless non-tonal foley loop. Silent until an actual skim.
	const N:=15876
	var wave:=PackedByteArray()
	wave.resize(N*2)
	var r:=RandomNumberGenerator.new()
	r.seed=169034
	var a:=0.
	var b:=0.
	for i in N:
		var x:=r.randf_range(-1.,1.)
		a=lerpf(a,x,.29)
		b=lerpf(b,x,.031)
		var t:=float(i)/N
		var seam:=smoothstep(.0,.071,t)*smoothstep(1.,.929,t)
		var grain:=.75+.14*sin(TAU*t*5.)+.1*sin(TAU*t*11.)
		wave.encode_s16(i*2,roundi(((a-b)*.63+x*.18)*seam*grain*24000.))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	stream.data=wave
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=N
	v13_droplets=AudioStreamPlayer.new()
	v13_droplets.name="Low water rush"
	v13_droplets.stream=stream
	v13_droplets.volume_db=-58.
	add_child(v13_droplets)

func _v13_keys() -> void:
	v13_qa_tick+=1
	match v13_qa_tick:
		4: qa_key(KEY_W,true)
		75: qa_key(KEY_SHIFT,true)
		165: yaw=PI*.5
		222: qa_key(KEY_SHIFT,false)
		298:
			qa_key(KEY_W,false)
			qa_key(KEY_SPACE,true)
			v13_credit=pos
		327:
			qa_key(KEY_SPACE,false)
			qa_key(KEY_CTRL,true)
		357: qa_key(KEY_CTRL,false)

func _v13_measure() -> void:
	match v13_qa_tick:
		70: v13_cruise=planar.length()
		158:
			v13_boost_peak=planar.length()
			v13_tangent=planar.normalized()
		168:
			v13_rot_first=rad_to_deg(v13_tangent.angle_to(planar.normalized()))
			assert(planar.length()>62.,"Curving flight should not lose its boost")
		213: v13_rot_elapsed=rad_to_deg(v13_tangent.angle_to(planar.normalized()))
		237: v13_release_quarter=planar.length()
		289: v13_release_end=planar.length()
		324: assert(pos.y-v13_credit.y>2.45,"Space still climbs")
		341: v13_peak_y=pos.y
		357: assert(pos.y<v13_peak_y-1.0 and vertical < -4.,"Ctrl still descends: %.2f, %.2f" % [v13_peak_y-pos.y,vertical])
		370:
			assert(absf(v13_cruise-17.5)<.1,"Cruise")
			assert(v13_boost_peak>63.7 and v13_boost_peak<=64.001,"Same top gear")
			assert(v13_rot_first>4. and v13_rot_first<14. and v13_rot_elapsed>78.,"Progressive banked turn")
			assert(v13_release_quarter>34. and v13_release_quarter<48.,"Coast after Shift")
			assert(absf(v13_release_end-17.5)<.12,"Settled cruise %.3f" % v13_release_end)
			assert(planar.length()<.1,"Settled hover %.3f" % planar.length())
			var test := FLIGHT_FEEL.new()
			var drag := Vector3.FORWARD*48.
			drag=test.advance(drag,Vector3.BACK,17.5,1./60.)
			assert(test.braking and drag.z<0. and drag.length()<48.)
			for i in 75: drag=test.advance(drag,Vector3.BACK,17.5,1./60.)
			assert(drag.z>=16.9 and absf(drag.x)<.02,"Opposite key brakes before reversing")
			_gear_collision_qa()
			print("BROOM_V13_OK: cruise %.2f boost %.2f, yaw after four ticks %.1f and after .81s %.1f, release .25s %.2f / 1.13s %.2f" % [v13_cruise,v13_boost_peak,v13_rot_first,v13_rot_elapsed,v13_release_quarter,v13_release_end])
			get_tree().quit()
