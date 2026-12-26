extends RefCounted
## Only the summer wardrobe's mirrored Skeleton3D and its local render root
## are touched. The source driver, movement, collision and mounts are read.
const WALK_CYCLE:=1.35
const RUN_CYCLE:=2.38
const NAMES:=["Pelvis","Spine","Mid","Chest","Neck","Head","Tresses","HairTip","LockL","LockR","ThighL","ShinL","BootL","ThighR","ShinR","BootR","UpperL","ForeL","WristL","Curl0L","Curl1L","Curl2L","UpperR","ForeR","WristR","Curl0R","Curl1R","Curl2R"]
var rig:Skeleton3D
var ids:={}
var age:=0.
var speed_seen:=0.
var drive:=0.
var run:=0.
var phase:=0.
var stop_t:=-1.
var stop_speed:=0.
var stop_done:=true
var turn_look:=0.
var turn_chest:=0.
var hair_lag:=0.
var hair_v:=0.
var previous_active:=false
var weight:=0.
var contact_count:=0
var stance_plant:=0
var stride_debug:=Vector4.ZERO
var landmark_error:=0.
var stance_error:=0.
var slope_ankles:=Vector2.ZERO
var stop_peak:=0.
var ankle_world:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var foot_role:=PackedFloat32Array([0.,0.])
var ankle_y_pose:=Vector2.ZERO
var stance_drive:=1.
var grade_load:=0.
var _left_rest:=Vector3.ZERO
var _right_rest:=Vector3.ZERO

static func curve01(a:float,b:float,x:float) -> float:
	var k:=clampf((x-a)/(b-a),0.,1.)
	return k*k*k*(k*(6.*k-15.)+10.)

func reset(hide:=true) -> void:
	speed_seen=0.
	drive=0.
	run=0.
	phase=0.
	stop_t=-1.
	stop_done=true
	turn_look=0.
	turn_chest=0.
	hair_lag=0.
	hair_v=0.
	stance_drive=1.
	grade_load=0.
	contact_count=0
	stance_plant=0
	stride_debug=Vector4.ZERO
	landmark_error=0.
	stance_error=0.
	slope_ankles=Vector2.ZERO
	stop_peak=0.
	if hide:
		previous_active=false
		weight=0.

func _bind(skeleton:Skeleton3D) -> bool:
	if skeleton==rig: return true
	rig=skeleton
	ids.clear()
	for n in NAMES: ids[n]=rig.find_bone(n)
	if ids.values().has(-1): return false
	_left_rest=rig.get_bone_global_rest(_id("BootL")).origin
	_right_rest=rig.get_bone_global_rest(_id("BootR")).origin
	reset()
	return true

func _id(s:String) -> int:
	return ids.get(s,-1)

func update(model:Node3D,skeleton:Skeleton3D,actor:Node3D,world_pos:Vector3,moved:Vector3,
	move_intent:Vector3,turn_rate:float,dt:float,ground_test:Callable,apply_ground:bool) -> void:
	if not apply_ground:
		if previous_active: reset()
		return
	if not is_instance_valid(skeleton) or not is_instance_valid(model) or not _bind(skeleton): return
	previous_active=true
	var step:=clampf(dt,.0001,.05)
	age+=step
	var dist:=Vector2(moved.x,moved.z).length()
	if dist>.60:
		reset(false)
		weight=0.
		dist=0.
	var speed:=clampf(dist/step,0.,6.)
	var prior:=speed_seen
	speed_seen=lerpf(speed_seen,speed,1.-exp(-step*(19. if speed>speed_seen else 13.)))
	run=lerpf(run,smoothstep(2.03,4.15,speed_seen),1.-exp(-step*13.1))
	var deliberate:=speed>.18
	if deliberate:
		stop_done=false
		stop_t=-1.
	elif not stop_done and drive>.14:
		stop_done=true
		stop_speed=clampf(maxf(.42,prior),.42,2.2)
		stop_t=0.
	if stop_t>=0.:
		stop_t+=step
	var finish:=(1.-curve01(.027,.281,stop_t)) if stop_t>=0. else 0.
	var little_close:=stop_speed*.47*finish if finish>.0001 else 0.
	var course:=actor.global_transform.basis.orthonormalized().z
	course.y=0.
	course=course.normalized()
	var front:=world_pos-course*.36
	var back:=world_pos+course*.36
	var ahead:float=ground_test.call(front.x,front.z,world_pos.y+.30)
	var behind:float=ground_test.call(back.x,back.z,world_pos.y+.30)
	var gradient:=clampf((ahead-behind)/.72,-1.,1.)
	grade_load=lerpf(grade_load,smoothstep(.19,.67,absf(gradient)),1.-exp(-step*13.))
	# On a steep grade take slightly shorter steps at the same gameplay
	# speed. Long flat-ground strides overreach in the downhill half.
	var cycle:=lerpf(WALK_CYCLE,RUN_CYCLE,run)*(1.-.21*grade_load)
	phase=fposmod(phase+(dist+little_close*step)/cycle,1.)
	var want:=smoothstep(.08,1.43,speed_seen)
	if finish>.0: want=maxf(want,.38*finish)
	drive=lerpf(drive,want,1.-exp(-step*(16.5 if want>drive else 12.7)))
	if drive<.001: drive=0.
	var planted:=smoothstep(.31,1.06,speed_seen)
	# Squash stride length rather than bending knees in place as the
	# final swing foot closes. Direction input at a wall cannot drive this.
	stance_drive=lerpf(stance_drive,planted,1.-exp(-step*(12. if deliberate else 10.)))
	var heading_delta:=0.
	if move_intent.length_squared()>.06 and speed>0.22:
		var want_yaw:=atan2(-move_intent.x,-move_intent.z)
		heading_delta=angle_difference(actor.rotation.y,want_yaw)
	var signalled:=clampf(heading_delta*.57+turn_rate*.029,-.43,.43)*maxf(drive,smoothstep(.19,1.1,speed))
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
	var theta:=phase*TAU
	var stance:=lerpf(.578,.365,run)-.055*grade_load*drive
	var pitch:=lerpf(.010,-.027,run)*drive
	var stroke:=sin(theta)
	var pace:=cos(theta-.18)
	var landing:=cos(2.*theta-.31)
	var br:=sin(age*2.24)
	var local_roll:=.023*stroke*drive+.039*turn_chest
	var model_basis:=Basis.from_euler(Vector3(pitch,0.,local_roll))
	var wire:=Vector3(-.014*stroke*drive,0.,.017*run*drive-.010*finish)
	var parent_floor:=Vector3(world_pos.x,world_pos.y-.035,world_pos.z)
	var actor_base:=actor.global_transform.basis.orthonormalized()
	var u_r:=fposmod(phase+.5,1.)
	var left_stride:=_foot_curve(phase,stance,cycle,run)
	var right_stride:=_foot_curve(u_r,stance,cycle,run)
	var left_weight:=_floor_contact(phase,stance)
	var right_weight:=_floor_contact(u_r,stance)
	var left_bound:=_foot_goal(_left_rest,left_stride,-1.,actor_base,parent_floor,ground_test,left_weight)
	var right_bound:=_foot_goal(_right_rest,right_stride,1.,actor_base,parent_floor,ground_test,right_weight)
	var left_goal:=Vector3(left_bound.x,left_bound.y,left_bound.z)
	var right_goal:=Vector3(right_bound.x,right_bound.y,right_bound.z)
	slope_ankles=Vector2(left_bound.w-left_stride.z,right_bound.w-right_stride.z)
	var range_l:=_drop_needed(left_goal,actor_base,world_pos,-1.)
	var range_r:=_drop_needed(right_goal,actor_base,world_pos,1.)
	var base_drop:=.004+.026*drive+(.007+.010*run)*landing*drive+.010*finish
	wire.y=-maxf(base_drop,maxf(range_l,range_r))+.0019*br
	var on_world:=Transform3D(actor_base*model_basis,world_pos+actor_base*wire)
	model.global_transform=model.global_transform.interpolate_with(on_world,weight)
	_pose("Pelvis",Vector3(.006*drive,-.073*pace*drive,.028*stroke*drive),weight)
	_pose("Spine",Vector3(-(.035+.075*run)*drive,.070*pace*drive+.24*turn_chest,-.011*stroke*drive),weight)
	_pose("Mid",Vector3(-.028*run*drive,.047*pace*drive+.26*turn_chest,-.016*stroke*drive),weight)
	_pose("Chest",Vector3(-.021*drive,.035*pace*drive+.29*turn_chest,-.013*stroke*drive+.023*turn_chest),weight)
	_pose("Neck",Vector3(.018+.024*run*drive,-.028*pace*drive+.27*turn_look,-.012*stroke*drive),weight)
	_pose("Head",Vector3(.021+.032*run*drive+.009*br,.62*turn_look-.18*turn_chest-.032*pace*drive,-.031*turn_look+.014*stroke*drive),weight)
	_pose("Tresses",Vector3(-.085*drive-.108*run*drive+.023*br,.12*hair_lag+.044*sin(theta-.65)*drive,-.13*turn_chest),weight)
	_pose("HairTip",Vector3(-.040*drive-.085*run*drive+.032*sin(theta*2.-1.12)*drive,.54*hair_lag+.047*sin(theta-.91)*drive,-.14*turn_look+.03*sin(theta-1.1)*drive),weight)
	_pose("LockL",Vector3(-.023*drive,.16*hair_lag,.028*stroke*drive),weight)
	_pose("LockR",Vector3(-.023*drive,.16*hair_lag,-.021*stroke*drive),weight)
	_solve_leg("L",left_goal,left_bound.w,-1.,weight)
	_solve_leg("R",right_goal,right_bound.w,1.,weight)
	_arm("L",-1.,theta,br)
	_arm("R",1.,theta+PI,br)
	var left_contact:=phase<stance
	var right_contact:=u_r<stance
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

func _foot_curve(u:float,stance:float,cycle:float,power:float) -> Vector3:
	var extent:=cycle*stance*.5
	if u<stance:
		var r:=u/stance
		var heel:=1.-curve01(.0,.25,r)
		var toe:=curve01(.58,1.,r)
		var pitch:=lerpf(.17,.176,power)*heel-lerpf(.56,.71,power)*toe
		return Vector3((-extent+u*cycle)*stance_drive,0.,pitch*drive)
	var q:=(u-stance)/(1.-stance)
	# Hermite reversal shares velocity at toe-off and at heel contact.
	var s:=q*q*(3.-2.*q)
	var carry:=q*(1.-q)*(1.-2.*q)*cycle*(1.-stance)*.72
	var back:=(lerpf(extent,-extent,s)+carry)*stance_drive
	var lift:=pow(maxf(0.,sin(PI*q)),1.65)*lerpf(.092,.195,power)*(1.+power*.12)
	var row:=lift
	var toe:=lerpf(lerpf(-.56,-.71,power),lerpf(.17,.176,power),curve01(.07,.89,q))
	return Vector3(back,row*drive,toe*drive)

func _floor_contact(u:float,stance:float) -> float:
	if u<=stance: return 1.
	var swing:=clampf((u-stance)/(1.-stance),0.,1.)
	return 1.-.70*pow(maxf(0.,sin(PI*swing)),1.2)

func _foot_goal(rest:Vector3,curve:Vector3,side:float,along:Basis,ground_origin:Vector3,ground_test:Callable,near_floor:float) -> Vector4:
	var lateral:=side*(.009+.011*run)*drive
	var rel:=Vector3(rest.x+lateral,0.,rest.z+curve.x)
	var at:=ground_origin+along*rel
	var heel:=at+along*Vector3(0.,0.,.0545)
	var toe:=at+along*Vector3(0.,0.,-.1210)
	var probe:=ground_origin.y+.35
	var heel_ground:float=ground_test.call(heel.x,heel.z,probe)
	var toe_ground:float=ground_test.call(toe.x,toe.z,probe)
	# Tilt the outsole to the grade, then set the heel/toe support point.
	# The airborne foot doesn't have to chase a dip in the ground.
	var incline:=clampf(atan2(toe_ground-heel_ground,.1755),-.49,.49)*near_floor
	var sole_angle:=curve.z+incline
	var c:=cos(sole_angle)
	var s:=sin(sole_angle)
	var lower:=lerpf(-.109,-.305,near_floor)
	var top:=lerpf(.18,.30,near_floor)
	var a:=clampf(heel_ground-ground_origin.y,lower,top)+.1202*c+.0545*s
	var b:=clampf(toe_ground-ground_origin.y,lower,top)+.1211*c-.1210*s
	at.y=ground_origin.y+maxf(a,b)+.003+curve.y
	return Vector4(at.x,at.y,at.z,sole_angle)

func _drop_needed(foot:Vector3,bearing:Basis,base:Vector3,side:float) -> float:
	var v:=bearing.transposed()*(foot-base)
	var hz:=Vector2(v.x-side*.076,v.z-.008).length()
	var k:=sqrt(maxf(.29,.776*.776-hz*hz))
	return clampf(.868-v.y-k+.007,0.,.186+.039*grade_load)

func _solve_leg(tag:String,goal:Vector3,sole:float,side:float,blend:float) -> void:
	var thigh:=_id("Thigh"+tag)
	var shin:=_id("Shin"+tag)
	var foot:=_id("Boot"+tag)
	var hip:=rig.get_bone_global_pose(thigh).origin
	var a:=rig.get_bone_rest(shin).origin
	var b:=rig.get_bone_rest(foot).origin
	var target:=rig.to_local(goal)
	var line:=target-hip
	var yz:=Vector2(line.y,line.z).length()
	var slice:=Quaternion(Vector3.RIGHT,atan2(-line.z,-line.y))*Quaternion(Vector3.BACK,atan2(line.x,yz))
	var reach:=clampf(line.length(),absf(a.length()-b.length())+.005,a.length()+b.length()-.003)
	var bend:=acos(clampf((reach*reach+a.length_squared()-b.length_squared())/(2.*reach*a.length()),-1.,1.))
	var angle:=-acos(clampf((reach*reach-a.length_squared()-b.length_squared())/(2.*a.length()*b.length()),-1.,1.))
	var bias_a:=atan2(-a.z,-a.y)
	var bias_b:=atan2(-b.z,-b.y)
	var upper:=slice*Quaternion(Vector3.RIGHT,bend-bias_a)
	var lower:=Quaternion(Vector3.RIGHT,angle+bias_a-bias_b)
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(thigh)).basis.orthonormalized().get_rotation_quaternion()
	var shoe:=Quaternion.from_euler(Vector3(sole,.037*side,-.007*side*drive))
	_quat(thigh,parent.inverse()*upper,blend)
	_quat(shin,lower,blend)
	_quat(foot,(upper*lower).inverse()*shoe,blend)

func _arm(tag:String,side:float,u:float,breath:float) -> void:
	var rest:=rig.get_bone_rest(_id("Fore"+tag)).origin
	var align:=Quaternion(Vector3.BACK,-side*atan2(absf(rest.x),-rest.y))
	var lead:=-cos(u-.14)
	var follow:=-cos(u-.45)
	var width:=lerpf(.267,.312,run)-.040*lead*drive+.047*side*turn_chest
	var shoulder:=.026+lerpf(.265,.472,run)*lead*drive+.016*sin(2.*u-.76)*drive+.012*breath
	var elbow:=lerpf(.195,.66,run)+lerpf(.050,.136,run)*follow*drive+.020*sin(u-.72)*drive
	var upper:=Quaternion(Vector3.RIGHT,shoulder)*Quaternion(Vector3.BACK,side*width)*align
	var lower:=Quaternion(Vector3.UP,side*(.025-.096*follow*drive))*Quaternion(Vector3.RIGHT,shoulder+elbow)*Quaternion(Vector3.BACK,side*.17)*align
	_quat(_id("Upper"+tag),upper,weight)
	_quat(_id("Fore"+tag),upper.inverse()*lower,weight)
	_pose("Wrist"+tag,Vector3(-.018+.077*sin(u-.67)*drive,-side*.058*follow*drive,side*.036),weight)
	for j in 3:
		_pose("Curl%d%s" % [j,tag],Vector3(.016,0.,-side*(.09+.027*j+.044*run*drive)+.02*lead*drive),weight)

func _pose(bone:String,angles:Vector3,blend:float) -> void:
	_quat(_id(bone),Quaternion.from_euler(angles),blend)

func _quat(bone:int,value:Quaternion,blend:float) -> void:
	rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(value.normalized(),blend).normalized())
