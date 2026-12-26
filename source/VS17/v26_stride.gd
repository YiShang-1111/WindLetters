extends "res://v25_traveller.gd"
## Distinct travel curves, measured outsole contact and biomechanical support.
## Only ground poses are refined. Native jump, collision, flight and cloth
## retain ownership of their normal state graphs and their timing.
var winter:=false
var load_shift:=0.
var grade:=0.
var abs_sole:=.1212
var toe_len:=.119
var heel_len:=.0545
var anchors:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var masks:=[false,false]
var stop_rate:=0.
var _grade_soft:=0.
var _rumple:=0.
var _rumple_speed:=0.
var _predicted_speed:=0.
var offsets:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var previous:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var close_from:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var foot_lift:=Vector2.ZERO
var foot_tilt:=Vector2.ZERO
var start_lift:=Vector2.ZERO
var start_tilt:=Vector2.ZERO
var close_age:=-1.
var first_foot:=0
var close_speed:=0.
var push_off:=0.
var coast:=Vector3.ZERO
var ready_feet:=false
var starting:=false
var pivot_step:=0.
var turn_t:=-1.
var turn_dir:=0.
var turn_arc:=0.
var step_yaw:=Vector2.ZERO
var corner:=0.
var delta_time:=0.
var exchange:=-1.
var swing_first:=0
var quick_step:=Vector2.ZERO
var weight_drop:=0.
var return_lift:=Vector2.ZERO

func _init(wears_coat:bool) -> void:
	winter=wears_coat
	if winter:
		abs_sole=.08335
		toe_len=.132
		heel_len=.051

func reset(hide:=true) -> void:
	super.reset(hide)
	ready_feet=false
	pivot_step=0.
	turn_t=-1.
	corner=0.
	exchange=-1.
	quick_step=Vector2.ZERO
	weight_drop=0.
	return_lift=Vector2.ZERO
	step_yaw=Vector2.ZERO
	close_age=-1.
	offsets=[Vector3.ZERO,Vector3.ZERO]
	load_shift=0.
	grade=0.
	masks=[false,false]
	stop_rate=0.
	_grade_soft=0.
	_rumple=0.
	_rumple_speed=0.
	_predicted_speed=0.
	stance_drive=0.

func play(model:Node3D,skeleton:Skeleton3D,actor:Node3D,world_pos:Vector3,moved:Vector3,
		move_intent:Vector3,turn_rate:float,dt:float,ground_test:Callable,native_phase:float,native_mix:float,quarter:=-1.,direction:=0.) -> void:
	if not is_instance_valid(skeleton) or not is_instance_valid(model) or not _bind(skeleton): return
	var step:=clampf(dt,.0001,.05)
	age+=step
	delta_time=step
	var dist:=Vector2(moved.x,moved.z).length()
	if dist>.6:
		reset()
		dist=0.
	var speed:=clampf(dist/step,0.,6.)
	var prior:=speed_seen
	if turn_t>=0. and quarter<0.:return_lift=foot_lift
	turn_t=quarter
	turn_dir=direction
	turn_arc=sin(PI*turn_t) if turn_t>=0. else 0.
	var weight_swap:=turn_dir*sin(TAU*turn_t)*turn_arc if turn_t>=0. else 0.
	var cut:=smoothstep(2.,9.,absf(turn_rate))*smoothstep(.55,1.6,prior) if turn_t<0. else 0.
	# At a hard reversal, transfer weight to the nearer foot while
	# the extended foot folds under the hips, then exchange their roles.
	if exchange<0. and cut>.82 and ready_feet and move_intent.length_squared()>.01:
		exchange=0.
		var l:=previous[0].distance_squared_to(world_pos)
		var r:=previous[1].distance_squared_to(world_pos)
		swing_first=0 if l>r else 1
		# On fast cuts release the foot that has just landed; the
		# other foot can finish its normal swing as it comes through.
		if prior>3.0 and absf(foot_lift.x-foot_lift.y)>.1:
			swing_first=0 if foot_lift.x<foot_lift.y else 1
	if exchange>=0.:
		exchange+=step
		if exchange>.35 or turn_t>=0. or move_intent.is_zero_approx():
			exchange=-1.
	weight_drop=sin(PI*exchange/.35) if exchange>=0. else 0.
	corner=lerpf(corner,cut,1.-exp(-step*(28. if cut>corner else 10.)))
	for i in 2:
		return_lift[i]=move_toward(return_lift[i],0.,step*.68)
		step_yaw[i]=move_toward(step_yaw[i],0.,step*9.)
	starting=speed>.06 and prior<.035 and drive<.03
	if starting:
		if not winter:phase=.731 if turn_rate>3. else .231
		pivot_step=smoothstep(2.4,7.,absf(turn_rate))
	else:pivot_step=maxf(0.,pivot_step-step*5.5)
	# A trailing foot steps in after the swing leg lands. Predict the
	# remaining displacement with the same damped rate as ground motion.
	if move_intent.length_squared()>.01 or turn_t>=0.:
		close_age=-1.
	elif ready_feet and close_age<0. and prior>.16 and speed<prior:
		close_age=0.
		close_speed=prior
		start_lift=foot_lift
		start_tilt=foot_tilt
		first_foot=0 if foot_lift.x>foot_lift.y else 1
		if maxf(foot_lift.x,foot_lift.y)<.008:
			first_foot=0 if phase>.28 and phase<.79 else 1
		for i in 2:close_from[i]=previous[i]
		var rear:=actor.global_basis.z.dot(close_from[1-first_foot]-world_pos)
		push_off=smoothstep(.24,.53,rear+speed*.073)*smoothstep(1.3,3.7,prior)
	if close_age>=0.:
		close_age+=step
		coast=Vector3(moved.x,0.,moved.z)/maxf(.001,exp(11.8*step)-1.)
		if close_age>.62 or dist>.36:close_age=-1.
	if not previous_active:
		phase=native_phase
		speed_seen=speed
		run=native_mix
		drive=smoothstep(.12,1.45,speed)
		stance_drive=drive
	previous_active=true
	speed_seen=lerpf(speed_seen,speed,1.-exp(-step*(19. if speed>speed_seen else 13.)))
	var run_goal:=smoothstep(2.03,4.15,speed_seen)
	run=lerpf(run,run_goal,1.-exp(-step*14.5))
	var deliberate:=speed>.18
	if deliberate:
		stop_done=false
		stop_t=-1.
		stop_rate=maxf(speed,stop_rate*exp(-step*2.1))
	elif not stop_done and drive>.14:
		stop_done=true
		stop_speed=clampf(maxf(.42,prior),.42,2.2)
		stop_t=0.
	if stop_t>=0.: stop_t+=step
	var finish:=(1.-curve01(.027,.281,stop_t)) if stop_t>=0. else 0.
	var little_close:=stop_speed*.47*finish if finish>.0001 else 0.
	var actor_base:=actor.global_transform.basis.orthonormalized()
	var course:=actor_base.z
	course.y=0.
	course=course.normalized()
	var front:=world_pos-course*.36
	var back:=world_pos+course*.36
	var ahead:float=ground_test.call(front.x,front.z,world_pos.y+.30)
	var behind:float=ground_test.call(back.x,back.z,world_pos.y+.30)
	var gradient:=clampf((ahead-behind)/.72,-1.,1.)
	grade=lerpf(grade,gradient,1.-exp(-step*16.))
	grade_load=lerpf(grade_load,smoothstep(.045,.58,absf(gradient)),1.-exp(-step*13.))
	var cycle:=lerpf(WALK_CYCLE,3.267,run)*(1.-.24*grade_load)
	if winter:
		# Match the controller's step phase, including its hat/cloth pulses.
		cycle=lerpf(1.58,3.267,native_mix)*(1.-.24*grade_load)
		phase=native_phase
	else:
		phase=fposmod(phase+(dist+little_close*step)/cycle,1.)
	var want:=smoothstep(.08,1.39,speed_seen)
	if finish>0.: want=maxf(want,.32*finish)
	drive=lerpf(drive,want,1.-exp(-step*(17. if want>drive else 13.)))
	if drive<.001: drive=0.
	var planted:=smoothstep(.23,1.32,speed_seen)
	stance_drive=lerpf(stance_drive,planted,1.-exp(-step*(15. if deliberate else 12.5)))
	if stance_drive<.001: stance_drive=0.
	var heading_delta:=0.
	if move_intent.length_squared()>.06 and speed>.22:
		heading_delta=angle_difference(actor.rotation.y,atan2(-move_intent.x,-move_intent.z))
	var signalled:=clampf(heading_delta*.57+turn_rate*.029,-.43,.43)*maxf(drive,smoothstep(.19,1.1,speed))
	if turn_t>=0.:
		signalled=turn_dir*.55*sin(PI*pow(turn_t,.65))*(1.-smoothstep(.53,.87,turn_t))
	turn_look=lerpf(turn_look,signalled,1.-exp(-step*21.))
	turn_chest=lerpf(turn_chest,turn_look,1.-exp(-step*6.15))
	var elastic:=12.8
	var hair_goal:=turn_chest-.68*turn_look
	var error:=hair_lag-hair_goal
	var carry:=(hair_v+elastic*error)*step
	var damp:=exp(-step*elastic)
	hair_v=(hair_v-elastic*carry)*damp
	hair_lag=hair_goal+(error+carry)*damp
	weight=lerpf(weight,1.,1.-exp(-step*14.))
	_predicted_speed=lerpf(_predicted_speed,speed,1.-exp(-step*6.2))
	load_shift=lerpf(load_shift,clampf((speed-_predicted_speed)*.76,-1.,1.),1.-exp(-step*12.))
	# In the stop, soften knees once, then gradually let the shoulders come up.
	var settle:=sin(PI*clampf(stop_t/.29,0.,1.))*clampf(stop_rate*.41,.22,1.) if stop_t>0. else 0.
	var theta:=phase*TAU
	var stance:=lerpf(.532,.232,native_mix) if winter else lerpf(.558,.232,run)
	stance-=grade_load*lerpf(.086,.040,run)
	var br:=sin(age*2.24)
	var support:=lerpf(sin(theta-.16),cos(theta-.72),run)*drive
	var pace:=cos(theta+lerpf(-.11,.16,run))*drive
	var landing:=cos(2.*theta-lerpf(.46,1.12,run))
	var rear_swing:=sin(theta-.75)*drive
	var impact:=sin(theta*2.-.98)*drive
	var front_load:=lerpf(.014,.383,run)*drive+.025*load_shift+.045*grade*drive
	# Climb into the grade. Downhill, shift back over softened knees.
	var hill:=clampf(grade*2.35,-1.,1.)*drive
	front_load+=hill*(.12 if hill>0. else .22)
	var roll:=.043*turn_chest+.006*support
	var model_basis:=Basis.from_euler(Vector3(-front_load,0.,roll))
	var wire:=Vector3(-lerpf(.021,.024,run)*support,0.,.004*impact-.008*settle)
	wire.x+=.044*weight_swap
	wire.z-=.038*hill
	var parent_floor:=world_pos-Vector3.UP*.035
	var u_r:=fposmod(phase+.5,1.)
	var left_stride:=_stride_key(phase,stance,cycle)
	var right_stride:=_stride_key(u_r,stance,cycle)
	var left_bound:=_contact_goal(0,_left_rest,left_stride,phase,stance,actor_base,parent_floor,ground_test)
	var right_bound:=_contact_goal(1,_right_rest,right_stride,u_r,stance,actor_base,parent_floor,ground_test)
	var left_goal:=Vector3(left_bound.x,left_bound.y,left_bound.z)
	var right_goal:=Vector3(right_bound.x,right_bound.y,right_bound.z)
	slope_ankles=Vector2(left_bound.w-left_stride.z,right_bound.w-right_stride.z)
	var pelvis:=Vector3(-.008*drive+.009*run*impact,-lerpf(.085,.173,run)*pace,(.025+.032*run)*support)
	pelvis.y-=.085*weight_swap
	var pelvis_basis:=Basis.from_euler(pelvis)
	var shift:=Vector3(0.,.86830,0.)
	var centre:=Vector3(0.,.90782,-.00412)-shift
	var lh:=wire+shift+model_basis*(centre+pelvis_basis*Vector3(-.07646,-.03949,.0123))
	var rh:=wire+shift+model_basis*(centre+pelvis_basis*Vector3(.07646,-.03949,.0123))
	var range_l:=_range_for(actor_base.transposed()*(left_goal-world_pos),lh)
	var range_r:=_range_for(actor_base.transposed()*(right_goal-world_pos),rh)
	# Choose a broad, twice-per-cycle support curve first. The swing ankle
	# follows the torso, never yanking it downward to chase a distant point.
	var walk_down:=.071+.025*landing
	var run_down:=.063+.045*cos(2.*theta-1.24)
	var ankle_offset:=.0 if winter else .034
	var normal:=lerpf(.042,lerpf(walk_down,run_down,run),drive)-ankle_offset
	normal+=.010*settle+.009*maxf(-load_shift,0.)+.0018*br
	normal+=.024*grade_load+.018*weight_drop+.024*turn_arc+.017*corner+.020*maxf(0.,-hill)
	var contour:=clampf(absf(grade)*.175,0.,.105)*maxf(drive,.2)
	_grade_soft=lerpf(_grade_soft,contour,1.-exp(-step*12.))
	var support_drop:=maxf(range_l*_floor_contact(phase,stance),range_r*_floor_contact(u_r,stance))
	var excess:=clampf(support_drop-normal-_grade_soft,0.,.115)
	# Bounded critically damped correction handles slopes and small steps.
	var rate:=23.
	var dev:=_rumple-excess
	var c:=(_rumple_speed+rate*dev)*step
	var decay:=exp(-rate*step)
	_rumple_speed=(_rumple_speed-rate*c)*decay
	_rumple=excess+(dev+c)*decay
	wire.y=-(normal+_grade_soft+_rumple)
	var on_world:=Transform3D(actor_base*model_basis,world_pos+actor_base*(wire+shift-model_basis*shift))
	if winter:
		var pivot:=actor.get("_motion") as Node3D
		if not is_instance_valid(pivot): return
		pivot.global_transform=pivot.global_transform.interpolate_with(on_world*model.transform.affine_inverse(),weight)
	else:
		model.global_transform=model.global_transform.interpolate_with(on_world,weight)
	var torso:=lerpf(.045,.346,run)*drive+.047*load_shift+.055*grade*drive+.018*settle+.013*impact+.003*br+.038*run*drive*cos(2.*theta+.19)
	torso+=.067*hill+.052*turn_arc
	var counter:=lerpf(.157,.404,run)*cos(theta+lerpf(-.22,.18,run))*drive
	_pose("Pelvis",pelvis,weight)
	_pose("Spine",Vector3(-.45*torso,.35*counter+.20*turn_chest,-.021*support),weight)
	_pose("Mid",Vector3(-.33*torso,.35*counter+.25*turn_chest,-.019*support+.018*turn_chest),weight)
	_pose("Chest",Vector3(-.22*torso,.30*counter+.29*turn_chest,-.018*support+.038*turn_chest),weight)
	_pose("Neck",Vector3(.48*torso+.30*front_load,-.22*counter+.25*turn_look,.011*support),weight)
	_pose("Head",Vector3(.42*torso+.45*front_load+.009*br+.008*impact,.61*turn_look-.20*turn_chest-.22*counter,-.077*turn_look+.019*support),weight)
	var billow:=(.10+.32*run)*drive+.025*load_shift
	_pose("Tresses",Vector3(-billow-.025*impact+.019*br,.14*hair_lag+.041*rear_swing,-.13*turn_chest+.024*support),weight)
	_pose("HairTip",Vector3(-.56*billow+.04*sin(theta*2.-1.59)*drive,.58*hair_lag+.036*sin(theta-.96)*drive,-.16*turn_look+.040*sin(theta-1.13)*drive),weight)
	_pose("LockL",Vector3(-.028*drive,.14*hair_lag,.028*support),weight)
	_pose("LockR",Vector3(-.028*drive,.14*hair_lag,-.022*support),weight)
	if winter:
		for n in ["Coat","Pleat","Ribbons","Pendant"]:
			if not ids.has(n): ids[n]=rig.find_bone(n)
		_pose("Coat",Vector3(-(.155+.316*run)*drive-.036*impact-.045*load_shift,.058*pace+.052*rear_swing,-.101*turn_chest-.029*support),weight)
		_pose("Pleat",Vector3((.213+.166*run)*drive+.042*impact,.063*pace,-.024*support),weight)
		_pose("Ribbons",Vector3(-.034*drive+.029*impact,.022*pace,.044*rear_swing),weight)
		_pose("Pendant",Vector3(.042*impact,.039*rear_swing,.092*sin(theta-1.07)*drive-.083*turn_chest),weight)
	_place_leg("L",left_goal,left_bound.w,-1.,model_basis)
	_place_leg("R",right_goal,right_bound.w,1.,model_basis)
	_swing_arm("L",-1.,theta,br)
	_swing_arm("R",1.,theta+PI,br)
	var left_contact:=foot_lift.x<.002 if close_age>=0. or turn_t>=0. else phase<stance
	var right_contact:=foot_lift.y<.002 if close_age>=0. or turn_t>=0. else u_r<stance
	ready_feet=true
	foot_role[0]=1. if left_contact else 0.
	foot_role[1]=1. if right_contact else 0.
	stance_plant=int(left_contact)+int(right_contact)
	if speed>.23: contact_count+=stance_plant
	ankle_world[0]=rig.to_global(rig.get_bone_global_pose(_id("BootL")).origin)
	ankle_world[1]=rig.to_global(rig.get_bone_global_pose(_id("BootR")).origin)
	var err_l:=ankle_world[0].distance_to(left_goal)
	var err_r:=ankle_world[1].distance_to(right_goal)
	landmark_error=maxf(err_l,err_r)
	stance_error=maxf(err_l if left_contact else 0.,err_r if right_contact else 0.)
	ankle_y_pose=Vector2(left_stride.y,right_stride.y)
	stop_peak=maxf(stop_peak,finish)
	stride_debug=Vector4(drive,run,turn_look,finish)

func _range_for(foot:Vector3,hip:Vector3) -> float:
	var v:=foot-hip
	var hz:=Vector2(v.x,v.z).length_squared()
	return clampf(-v.y-sqrt(maxf(.24,.777*.777-hz)),0.,.235)

func _hermite(p:float,q:float,a:float,b:float,t:float) -> float:
	return lerpf(p,q,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*a-t*b)

func _rock(a:float) -> float:
	return abs_sole*sin(a)+(heel_len if a>0. else -toe_len)*(1.-cos(a))

# Position and derivative with respect to swing time. At both ends
# the horizontal derivative matches the moving stance foot exactly.
func _recovery(q:float,rear:float,lead:float,span:float)->Vector2:
	var track:=[Vector4(rear,0.,span,0.),Vector4(.680,.333,0.,1.10),
		Vector4(.473,.391,-2.13,-.21),Vector4(.007,.277,-3.31,-.93),
		Vector4(-.345,.142,-1.1,-.77),Vector4(-.373,.084,.12,-.98),
		Vector4(lead,0.,span,0.)]
	const TIMES:=[0.,.236,.46,.64,.79,.89,1.]
	for k in 6:
		if q>TIMES[k+1]:continue
		var h:float=TIMES[k+1]-TIMES[k]
		var f:float=(q-TIMES[k])/h
		var a:Vector4=track[k]
		var b:Vector4=track[k+1]
		return Vector2(_hermite(a.x,b.x,h*a.z,h*b.z,f),_hermite(a.y,b.y,h*a.w,h*b.w,f))
	return Vector2(lead,0.)

func _stride_key(u:float,stance:float,cycle:float) -> Vector3:
	# Solve roll about the heel then ball instead of dragging a flat shoe.
	var h:=lerpf(.176,.103,run)
	var t:=lerpf(-.738,-.822,run)
	var start:=lerpf(-.326 if winter else -.313,-.307 if winter else -.293,run)
	# A steep climb brings a boot closer to the stance hip sooner;
	# descending does the opposite, using a shorter landing reach.
	
	start*=1.-.24*grade_load
	start+=.024*grade_load*signf(grade)
	start+=.034*corner
	var pitch:=h
	var z:=start
	var clearance:=0.
	if u<=stance:
		var r:=u/stance
		pitch=h*(1.-curve01(0.,.254,r))+t*curve01(lerpf(.57,.50,run),1.,r)
		z=start+u*cycle+_rock(pitch)
	else:
		var q:=(u-stance)/(1.-stance)
		var span:=cycle*(1.-stance)
		var rear:=start+stance*cycle+_rock(t)
		var lead:=start+_rock(h)
		var r:=lerpf(.37,.39,run)
		var back:=lerpf(.071,.13,run)
		if q<r:
			z=_hermite(rear,back,span*r,-lerpf(1.14,1.22,run)*r,q/r)
		else:
			var f:=(q-r)/(1.-r)
			z=_hermite(back,lead,-lerpf(1.14,1.22,run)*(1.-r),span*(1.-r),f)
		var arc:=maxf(0.,sin(PI*q))
		var walk_lift:=.068*pow(arc,1.42)*(1.02+.23*cos(PI*q))
		# One stride is 20 frames at 30 fps. Take the heel up behind
		# the hip, fold, then drive the knee forward before the ankle.
		# Values in the swing curve are measured from the support plane.
		var sprint:=_recovery(q,rear,lead,span)
		var power:=smoothstep(.05,.96,run)*(1.-.54*grade_load)
		# Keep the ankle inside reachable space as the slope steepens.
		var short:=1.-.24*grade_load
		var toe_shift:=lerpf(rear-.36*short,lead+.30*short,smoothstep(.0,1.,q))
		var trim:=grade_load*toe_shift*(1.-smoothstep(.0,.21,q)+smoothstep(.76,1.,q))
		z=lerpf(z,sprint.x*short+trim,power)
		if grade_load>0.:
			var fade:=smoothstep(.0,.22,q)*(1.-smoothstep(.77,1.,q))
			z*=1.-.25*grade_load*fade
			if q<.17:z=lerpf(rear+span*q,z,smoothstep(0.,.17,q))
			if q>.86:z=lerpf(z,lead-span*(1.-q),smoothstep(.86,1.,q))
		clearance=lerpf(walk_lift,sprint.y,run)+.028*grade_load*arc
		var push:=t-lerpf(.075,.210,run)*sin(PI*clampf(q/.56,0.,1.))
		var swing:=curve01(.07+.11*run,.76+.05*run,q)
		pitch=lerpf(push,h+.055,swing)-.055*curve01(.77,1.,q)
		var point:=t-.36*smoothstep(.0,.28,q)+.32*smoothstep(.38,.62,q)
		point=lerpf(point,h,smoothstep(.61,.92,q))
		pitch=lerpf(pitch,point,power)
	# A resting person does not continually rotate their foot at the heel.
	return Vector3((z-.0325)*stance_drive*(1.-.57*corner),clearance*drive*(1.-.38*corner),pitch*drive*(1.-.38*corner))

func _contact_goal(index:int,rest:Vector3,key:Vector3,u:float,stance:float,
	along:Basis,origin:Vector3,ground_test:Callable) -> Vector4:
	var side:float=-1. if index==0 else 1.
	var side_swing:=sin(PI*clampf((u-stance)/(1.-stance),0.,1.))
	if u>stance and pivot_step>0.:
		key.y=maxf(key.y,.043*sin(PI*pivot_step*.84)*side_swing)
	var lateral:=side*((-.012-.007*run if winter else -.008-.008*run)+.017*side_swing)*drive
	var at:=origin+along*Vector3(rest.x+lateral,0.,rest.z+key.x)
	# Plant in world space from the first push. Release the correction
	# through toe-off. Limit lateral reach to the same side of the hips.
	var pivot:=at-along.z*_rock(key.z)
	if turn_t>=0.:
		# Inside foot opens first, outside boot follows on the second beat.
		# Both rotate about the standing point, with an outward step arc.
		var first:=side*turn_dir<0.
		var progress:=clampf((turn_t-(.03 if first else .51))/.46,0.,1.)
		var sweep:=smoothstep(.0,1.,progress)
		var height:=pow(maxf(0.,sin(PI*progress)),1.5)
		var yaw_gap:=turn_dir*PI*.5*(sweep-smoothstep(.09,.91,turn_t))
		# The supporting boot pivots on the ball, freeing its heel.
		# Do not let the heels converge at the exchange of support.
		var pivot_angle:=turn_dir*PI*.5*(.68*sweep+.32*smoothstep(.11,.89,turn_t))
		step_yaw[index]=pivot_angle-turn_dir*PI*.5*smoothstep(.09,.91,turn_t)
		key=Vector3(0.,height*(.092 if first else .073),-.12*height)
		at=origin+along*Vector3(rest.x+side*.057*height,0.,rest.z-.043*height).rotated(Vector3.UP,yaw_gap)
		var foot_dir:=along.z.rotated(Vector3.UP,step_yaw[index])
		at+=(foot_dir-along.z.rotated(Vector3.UP,yaw_gap))*.115
		masks[index]=false
		offsets[index]=Vector3.ZERO
	elif close_age>=0.:
		var leading:=index==first_foot
		var delay:=0. if leading else lerpf(.117,.166,smoothstep(1.,4.9,close_speed))
		# On a late release the trailing leg is already extended.
		# Toe off before reach runs out, then finish the recovery step.
		delay*=1.-.91*push_off
		var length:=.19-.047*push_off if leading else .235+.039*push_off
		var progress:=clampf((close_age-delay)/length,0.,1.)
		var blend:=smoothstep(0.,1.,progress)
		var dest:=origin+coast+along*Vector3(rest.x,0.,rest.z)
		var distance:=Vector2(dest.x-close_from[index].x,dest.z-close_from[index].z).length()
		var lift:=minf(.077,distance*.24)
		key.y=start_lift[index]*(1.-blend)+lift*sin(PI*progress)
		key.z=start_tilt[index]*(1.-blend)
		if not leading:
			key.y+=.083*push_off*sin(PI*progress)
			key.z-=.18*push_off*sin(PI*progress)
		at=close_from[index].lerp(dest,blend)+along.z*_rock(key.z)
		masks[index]=false
		offsets[index]=Vector3.ZERO
	elif u<stance and (drive>.001 or starting):
		if not masks[index] or starting:
			anchors[index]=previous[index] if ready_feet and starting else pivot
			masks[index]=true
		var local:=along.transposed()*(anchors[index]-pivot)
		if corner>.02:
			local.x=side*clampf(local.x*side,-.029,.043+.062*corner)
		else:
			local.x=clampf(local.x,-.043,.043)
		# During the walk/run blend the support interval shrinks
		# faster than the stride grows. Keep the ball of the foot planted.
		local.z=clampf(local.z,-.34,.18)
		local.y=0.
		local.z=clampf(local.z,-.36-(rest.z+key.x),.405-(rest.z+key.x))
		offsets[index]=along*local
		at+=offsets[index]
	else:
		if u>=stance:
			at+=offsets[index]*(1.-smoothstep(0.,.28,u-stance))
		else:offsets[index]=Vector3.ZERO
		masks[index]=false
	var lift_goal:=0.
	if turn_t<0. and close_age<0. and ready_feet:
		if exchange>=0.:
			var step_progress:=clampf((exchange-(0. if index==swing_first else .146))/.191,0.,1.)
			lift_goal=.091*sin(PI*step_progress)
		if corner>.13 and u>=stance:
			lift_goal=maxf(lift_goal,.055*corner*smoothstep(.0,.045,u-stance)*(1.-smoothstep(.955,1.,u)))
	quick_step[index]=move_toward(quick_step[index],lift_goal,1.36*delta_time)
	key.y=maxf(key.y,maxf(quick_step[index],return_lift[index]))
	if turn_t<0. and (corner>.001 or close_age>=0. or offsets[index].length_squared()>.0001):
		var distance:=side*along.x.dot(at-origin)
		at+=along.x*side*maxf(.052-distance,0.)
	foot_lift[index]=key.y
	foot_tilt[index]=key.z
	previous[index]=at-along.z*_rock(key.z)
	var heel:=at+along.z*heel_len
	var toe:=at-along.z*toe_len
	var probe:=origin.y+.35
	var hy:float=ground_test.call(heel.x,heel.z,probe)
	var ty:float=ground_test.call(toe.x,toe.z,probe)
	var influence:=_floor_contact(u,stance) if close_age<0. else 1.-smoothstep(.01,.16,key.y)
	var incline:=clampf(atan2(ty-hy,heel_len+toe_len),-.50,.50)*influence
	var a:=key.z+incline
	var c:=cos(a)
	var s:=sin(a)
	# Sample the rotated heel and toe, including the offset from ankle height.
	var shoe_axis:=along.z.rotated(Vector3.UP,step_yaw[index]-side*.043)
	heel=at+shoe_axis*(heel_len*c-abs_sole*s)
	toe=at+shoe_axis*(-toe_len*c-abs_sole*s)
	hy=ground_test.call(heel.x,heel.z,probe)
	ty=ground_test.call(toe.x,toe.z,probe)
	var lower:=lerpf(-.04,-.27,influence)
	var upper:=lerpf(.13,.30,influence)+.13*grade_load
	var h:=clampf(hy-origin.y,lower,upper)+abs_sole*c+heel_len*s
	var t:=clampf(ty-origin.y,lower,upper)+abs_sole*c-toe_len*s
	if winter:
		t=maxf(t,clampf(ty-origin.y,lower,upper)+.0646*c-.167*s)
	# Keep the heel below the hip even when the trailing ground rises.
	# Preserve minimum outsole clearance across the rotated footprint.
	var base:=maxf(h,t)+(.003 if winter else .0055)+.0015*grade_load
	var roof:=lerpf(.61,.476,smoothstep(.12,.56,absf(grade)))
	var height:=base+key.y
	if height>roof-.055:
		height=maxf(base+minf(.085,key.y*.60),roof-.055+.055*(1.-exp(-(height-roof+.055)/.055)))
	at.y=origin.y+height
	return Vector4(at.x,at.y,at.z,a)

func _place_leg(tag:String,goal:Vector3,sole:float,side:float,tilt:Basis) -> void:
	var thigh:=_id("Thigh"+tag)
	var shin:=_id("Shin"+tag)
	var foot:=_id("Boot"+tag)
	var hip:=rig.get_bone_global_pose(thigh).origin
	var a:=rig.get_bone_rest(shin).origin
	var b:=rig.get_bone_rest(foot).origin
	var line:=rig.to_local(goal)-hip
	var yz:=Vector2(line.y,line.z).length()
	var plane:=Quaternion(Vector3.RIGHT,atan2(-line.z,-line.y))*Quaternion(Vector3.BACK,atan2(line.x,yz))
	var limit:=a.length()+b.length()-.010
	var reach:=maxf(line.length(),absf(a.length()-b.length())+.005)
	if reach>limit: reach=limit+.008*(1.-exp((limit-reach)/.008))
	var bend:=acos(clampf((reach*reach+a.length_squared()-b.length_squared())/(2.*reach*a.length()),-1.,1.))
	var angle:=-acos(clampf((reach*reach-a.length_squared()-b.length_squared())/(2.*a.length()*b.length()),-1.,1.))
	var bias_a:=atan2(-a.z,-a.y)
	var bias_b:=atan2(-b.z,-b.y)
	var upper:=plane*Quaternion(Vector3.RIGHT,bend-bias_a)
	var lower:=Quaternion(Vector3.RIGHT,angle+bias_a-bias_b)
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis.orthonormalized().get_rotation_quaternion()
	var shoe:=tilt.get_rotation_quaternion().inverse()*Quaternion(Vector3.UP,step_yaw[0 if side<0. else 1])*Quaternion.from_euler(Vector3(sole,-side*.043,-.005*side*drive))
	_quat(thigh,parent.inverse()*upper,weight)
	_quat(shin,lower,weight)
	_quat(foot,(upper*lower).inverse()*shoe,weight)

func _swing_arm(tag:String,side:float,u:float,breath:float) -> void:
	var rest:=rig.get_bone_rest(_id("Fore"+tag)).origin
	var align:=Quaternion(Vector3.BACK,-side*atan2(absf(rest.x),-rest.y))
	var lag:=lerpf(-.155,.17,run)+side*.025
	var lead:=-cos(u+lag)
	var follow:=-cos(u+lag-.36)
	# Keep the summer hand sweep clear of the swinging thigh.  The
	# shoulder and forearm each divert part of the hand-sized gap.
	var open:=lerpf(.419,.321,run) if winter else lerpf(.266,.292,run)
	var width:=open-.047*lead*drive+.055*side*turn_chest+.012*sin(u-.64)*drive
	if winter: width+=.045*maxf(-lead,0.)*drive
	var stroke:=lerpf(.343,.957,run) if winter else lerpf(.286,.925,run)
	var shoulder:=-.036-.156*side*turn_dir*turn_arc+stroke*lead*drive+.022*sin(2.*u-.76)*drive+.009*breath+.281*run*drive-.036*load_shift
	shoulder+=.073*run*drive
	var bend:=lerpf(.286,1.239,run) if winter else lerpf(.218,1.19,run)
	var elbow:=lerpf(.177,bend,drive)+lerpf(.071,.432,run)*follow*drive+.038*sin(u-.72)*drive
	var lower_open:=lerpf(.22,.124,run) if winter else lerpf(.182,.11,run)
	var upper:=Quaternion(Vector3.RIGHT,shoulder)*Quaternion(Vector3.BACK,side*width)*align
	var lower:=Quaternion(Vector3.UP,side*(.019+.109*follow*drive))*Quaternion(Vector3.RIGHT,shoulder+elbow)*Quaternion(Vector3.BACK,side*(lower_open-.032*lead*drive))*align
	_quat(_id("Upper"+tag),upper,weight)
	_quat(_id("Fore"+tag),upper.inverse()*lower,weight)
	_pose("Wrist"+tag,Vector3(-.027+.075*sin(u-.69)*drive,-side*.076*follow*drive,-side*.046),weight)
	for j in 3:
		var flex:=.10+.024*j+(.48 if winter else .41)*run*drive+.031*lead*drive
		_pose("Curl%d%s" % [j,tag],Vector3(.016,0.,-side*flex),weight)
