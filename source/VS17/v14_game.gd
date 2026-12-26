extends "res://v13_game.gd"

const WIND_CLOTH := preload("res://v14_windcloth.gd")
var v14_cloth := WIND_CLOTH.new()

# Tilt the common SEAT frame, after the animated pose has been evaluated.
# The shaft and both hands remain in the same reference frame. This is
# purely visual; sweep collision, camera, input and saved states don't tilt.
var v14_seat:Node3D
var v14_nose:=0.
var v14_pitch_velocity:=0.
var v14_roll:=0.
var v14_roll_rate:=0.
var v14_manual:=false
var v14_qatick:=0
var v14_qa:=false
var v14_samples:=PackedFloat32Array()
var v14_last_max:=0.
var v14_last_min:=0.
var v14_cruise_wind:=0.
var v14_boost_wind:=0.
var glide_speed:=0.
var glide_air:=0.
var glide_open:=0.
var glide_legs:=0.
var glide_start:=0.
var glide_resume:=0.

# Only an actual return to cruise builds a glide. No input, velocity,
# height or steering changes. Preserve the separate braking response.
func _glide(dt:float,active:bool,speed:float)->void:
	if not active or not v14_manual:
		glide_speed=0.
		glide_resume=0.
		glide_start=0.
		glide_open=0.
		glide_air=0.
		glide_legs=0.
		return
	var h:=clampf(dt,0.,.095)
	var age:float=v13_steering.release_age
	var cruise:=age<1.55 and v13_steering.previous_target<=18. and not v13_steering.braking
	if not cruise:
		glide_start=0.
	elif age<=dt+.00001:
		glide_start=clampf(maxf(speed,glide_speed)-17.5,0.,46.5)
	glide_speed=speed
	var load:=smoothstep(0.,17.,glide_start)*(.60+.40*smoothstep(14.,46.,glide_start))
	var ease:=smoothstep(0.,.32,age)*(1.-smoothstep(.36,1.14,age))
	var trail:=smoothstep(.12,.49,age)*(1.-smoothstep(.54,1.03,age))
	var wind:=maxf(0.,17.5+glide_start*(1.-smoothstep(.0,1.23,age))-speed) if cruise else 0.
	# Reapplying thrust halfway through the gesture should not snap the
	# shoulders forward. A full stop still yields promptly to the brake.
	var resume:=v13_steering.previous_target>18. and age<9. and not v13_steering.braking
	glide_resume=minf(.30,glide_resume+h) if resume else 0.
	var return_rate:=lerpf(3.8,16.,smoothstep(.0,.30,glide_resume))
	var rate:=1.-exp(-h*(17. if cruise else (return_rate if resume else 22.)))
	glide_open=lerpf(glide_open,load*ease,rate)
	glide_legs=lerpf(glide_legs,load*trail,rate)
	glide_air=lerpf(glide_air,wind*load,rate)
	if glide_start==0. and maxf(glide_air,maxf(glide_open,glide_legs))<.0001:
		glide_open=0.
		glide_legs=0.
		glide_air=0.

func _ready() -> void:
	super._ready()
	v14_seat=avatar.get_node_or_null("SeatPivot") as Node3D
	v14_qa="--attitude-smoke" in OS.get_cmdline_user_args()
	if v14_qa:
		_begin()
		set_test_position(Vector3(46.,143.,690.),0.)
		flying=true
		vertical=0.
		planar=Vector3.ZERO
		yaw=0.
		pitch=0.

func _v14_pitch(dt:float) -> void:
	if not is_instance_valid(v14_seat): return
	var flight:=v13_active and flying and not inspection
	var climb:=clampf(v13_velocity.y,-19.,19.) if flight else 0.
	var horizontal:=Vector2(v13_velocity.x,v13_velocity.z).length() if flight else 0.
	var target:=0.
	if flight and absf(climb)>.14:
		var apparent:=lerpf(23.,42.,smoothstep(15.,64.,horizontal))
		target=clampf(atan2(climb,apparent),deg_to_rad(-18.),deg_to_rad(16.))
		# Scale the upward attitude to actual lift.
		if climb>0. and v14_manual:
			var travel:=smoothstep(1.,16.,horizontal)
			var boost:=smoothstep(17.5,64.,horizontal)
			var lift:=clampf(climb/lerpf(10.,17.,smoothstep(18.,32.,horizontal)),0.,1.)
			var arc:=deg_to_rad(18.5+3.*boost)*lift*(1.35-.35*lift)
			target=lerpf(target,arc,travel)
		if target<0.:
			var floor_y:=v7_ground(pos.x,pos.z,pos.y-.1)
			var clearance:=maxf(0.,pos.y-floor_y-1.65)
			target*=lerpf(.37,1.,smoothstep(.16,2.95,clearance))
			if v14_manual and horizontal>1.:
				# Predict visual clearance along the actual path, including
				# sideslip. Never change the altitude, inputs or collision.
				var speed_mix:=smoothstep(17.5,64.,horizontal)
				var drop:=clampf(-climb/lerpf(10.,17.,smoothstep(18.,32.,horizontal)),0.,1.)
				var trim:=deg_to_rad(20.+4.*speed_mix)*drop*(1.26-.26*drop)
				var room:=pos.y-floor_y
				var ahead:=lerpf(.24,.34,speed_mix)
				for j in range(1,7):
					var t:=ahead*j/6.
					var probe:=pos+planar*t
					var surface:=v7_ground(probe.x,probe.z,pos.y-.1)
					if surface>pos.y+.5:continue
					var projected:=pos.y+climb*t-surface
					room=minf(room,projected)
				var limit:=smoothstep(.55,3.9+.10*absf(climb),room)
				target=lerpf(target,-trim*limit,smoothstep(1.,16.,horizontal))
	var step:=clampf(dt,0.,.095)
	# Critically damped angular response, capped at small angles so that
	# seated/side-saddle variants stay attached to the shaft.
	var rate:=12.8 if flight else 17.0
	if flight and climb>=0. and target<v14_nose and v14_nose>0.:
		rate=lerpf(rate,10.4,smoothstep(2.,16.,horizontal))
	var error:=v14_nose-target
	var weight:=exp(-rate*step)
	var carry:=(v14_pitch_velocity+rate*error)*step
	v14_pitch_velocity=(v14_pitch_velocity-rate*carry)*weight
	v14_nose=clampf(target+(error+carry)*weight,deg_to_rad(-24.),deg_to_rad(21.5))
	if not flying and absf(v14_nose)<.0012:
		v14_nose=0.
		v14_pitch_velocity=0.
	if absf(v14_nose)>.0001:
		v14_seat.rotate_object_local(Vector3.RIGHT,v14_nose)

func _move(dt:float) -> void:
	super._move(dt)
	v14_manual=flying

# Positive yaw turns -Z toward -X. Positive roll therefore brings the
# rider's head into the turn. Replace only the native shared seat roll,
# leaving the camera, the steering model and all local grips untouched.
func _v14_bank(dt:float)->void:
	if not flying or not is_instance_valid(v14_seat):
		v14_roll=0.
		v14_roll_rate=0.
		return
	if not v14_manual or not v13_active or inspection:
		v14_roll=v14_seat.rotation.z
		v14_roll_rate=0.
		return
	var speed:=planar.length()
	var omega:=v13_steering.turn_step/maxf(.001,dt)
	var rush:=smoothstep(17.5,64.,speed)
	var effort:=clampf(omega/lerpf(3.95,1.90,smoothstep(18.,64.,speed)),-1.,1.)
	# Fine steering stays quiet; pressure increases up to a full-speed arc.
	var load_turn:=effort*(1.24-.24*absf(effort))*smoothstep(2.,16.,speed)
	var mix:Vector2=avatar.get("_style_mix")
	var cap:=lerpf(19.,31.,rush)
	# The brim pose already carries the head to the left of the shaft.
	cap*=1.-.10*mix.x-(.46 if effort>0. else .045)*mix.y
	var goal:=deg_to_rad(cap)*load_turn
	if absf(goal)>.001:
		var room:=pos.y-v7_ground(pos.x,pos.z,pos.y-.1)
		goal*=lerpf(.44,1.,smoothstep(.20,1.62,room))
	# Exact critically damped step. Carry angular velocity through a
	# reversal, relaxing more slowly as steering returns to neutral.
	var rate:=lerpf(11.,lerpf(17.,12.,rush),smoothstep(.03,.55,absf(load_turn)))
	var step:=clampf(dt,0.,.095)
	var decay:=exp(-rate*step)
	var err:=v14_roll-goal
	var carry:=(v14_roll_rate+rate*err)*step
	v14_roll_rate=(v14_roll_rate-rate*carry)*decay
	v14_roll=goal+(err+carry)*decay
	if absf(goal)<.00001 and absf(v14_roll)<.00005 and absf(v14_roll_rate)<.001:
		v14_roll=0.
		v14_roll_rate=0.
	v14_seat.rotation.z=v14_roll

func _physics_process(dt:float) -> void:
	v14_manual=false
	if v14_qa: _v14_keys()
	super._physics_process(dt)
	_v14_bank(dt)
	_v14_pitch(dt)
	var moving_air := v13_active and flying and not inspection
	var speed:=planar.length()
	_glide(dt,moving_air,speed)
	v14_cloth.tick(avatar,minf(64.,speed+.77*glide_air),moving_air,dt)
	if v14_qa: _v14_measure()

func _v14_keys() -> void:
	v14_qatick+=1
	match v14_qatick:
		5: qa_key(KEY_W,true)
		31: qa_key(KEY_SPACE,true)
		75: qa_key(KEY_SPACE,false)
		129: qa_key(KEY_CTRL,true)
		182: qa_key(KEY_CTRL,false)
		239:
			qa_key(KEY_SHIFT,true)
			boost_gear=2
			qa_key(KEY_SPACE,true)
		308:
			qa_key(KEY_SPACE,false)
			qa_key(KEY_SHIFT,false)
			qa_key(KEY_W,false)
		370:
			flying=false
			set_test_position(Vector3(0.,float(land.height_at(0.,674.))+.04,674.),0.)
		400: qa_key(KEY_F,true)
		402: qa_key(KEY_F,false)
		454: qa_key(KEY_CTRL,true)
		477: qa_key(KEY_CTRL,false)
		496: qa_key(KEY_F,true)
		498: qa_key(KEY_F,false)

func _v14_measure() -> void:
	assert(is_instance_valid(v14_seat),"Expected the native seat pivot")
	var broom:=avatar.get("broom") as Node3D
	assert(is_instance_valid(broom) and broom.get_parent()==v14_seat,"Native seat and native broom must keep their shared frame")
	var pose_angle:=rad_to_deg(v14_nose)
	v14_last_max=maxf(v14_last_max,pose_angle)
	v14_last_min=minf(v14_last_min,pose_angle)
	var trim:Dictionary=v14_cloth.stats()
	match v14_qatick:
		66:
			v14_samples.append(pose_angle)
			assert(pose_angle>9. and pose_angle<=16.1 and -v14_seat.global_basis.z.y>.12,"Space should lift the pointed end")
		125:
			v14_samples.append(pose_angle)
			assert(absf(pose_angle)<1.,"Steady flight returns to level")
			v14_cruise_wind=float(trim.strength)
			assert(trim.bound_surfaces==2 and trim.brim_vertices>0 and trim.cape_vertices>0,"Bind only actual textile surfaces")
			assert(v14_cruise_wind>.15 and v14_cruise_wind<.6,"Subtle wind at cruise")
		169:
			v14_samples.append(pose_angle)
			assert(pose_angle< -10. and pose_angle>= -18.1 and -v14_seat.global_basis.z.y< -.12,"Ctrl should lower the pointed end")
		238: assert(absf(pose_angle)<1.25,"Lift release settles without oscillating: %.2f" % pose_angle)
		291:
			assert(pose_angle>9.,"At speed, still visibly tilts when climbing")
			v14_boost_wind=float(trim.strength)
			assert(v14_boost_wind>v14_cruise_wind+.42,"Stronger wind at high gear")
		395:
			assert(absf(pose_angle)<.1,"No pose offset when walking")
			assert(float(trim.strength)<.009,"No flight cloth gust when walking")
		415: assert(flying and v14_last_max>10.,"F takeoff stays compatible")
		514:
			assert(not flying and absf(pose_angle)<.5,"Landing restores neutral pitch")
			print("ATTITUDE_V14_OK: positive / settled / negative = ",v14_samples,", extremes ",v14_last_max," / ",v14_last_min)
			print("WIND_V14_KEYS_OK: %.3f → %.3f, brim %d, cloak %d, pin surfaces %d" % [v14_cruise_wind,v14_boost_wind,trim.brim_vertices,trim.cape_vertices,trim.bound_surfaces])
			get_tree().quit()
