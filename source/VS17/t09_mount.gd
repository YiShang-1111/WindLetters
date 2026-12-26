extends RefCounted
# Local transition only. Cruising, air recovery and automatic routes keep their own drivers.
enum {OFF, UP, DOWN, SETTLE}
const RISE:=.66
const BASE:=.035
var phase:=OFF
var clock:=0.
var span:=0.
var start:=0.
var dest:=0.
var floor_y:=0.
var last:=Vector3.ZERO
var initial:=0.
var vertical_input:=0.
var source:Skeleton3D
var pivot:Node3D
var saved:=Transform3D.IDENTITY
var ids:=PackedInt32Array()
var native:Array[Quaternion]=[]
var legs:=preload("res://v26_stride.gd").new(true)
var weight:=0.
var landing_requested:=false
var took_off:=false

func begin(g:Variant,up:bool,level:float)->void:
	start=g.pos.y
	floor_y=level
	last=g.pos
	phase=UP if up else DOWN
	initial=clampf(float(g.avatar.get("_lift")),0.,1.)
	clock=0.
	landing_requested=false
	took_off=up and start-level<.13 and initial<.18
	dest=level+(2.526 if up else BASE)
	span=RISE if up else clampf(.248+.107*(start-level),.34,.76)
	vertical_input=0.
	weight=1.
	g.vertical=0.
	if not up:
		g.planar=g.planar.limit_length(1.38)
		g.v13_steering.reset()
		g.boost_held=false
		g._notify("落地 · 移动可调整落点")
func stop()->void:
	phase=OFF
	landing_requested=false
	weight=0.
func active()->bool:
	return phase==UP or phase==DOWN

func preflight(g:Variant,level:float)->bool:
	if float(g.land.terrain_height(g.pos.x,g.pos.z))<-.30 and g.v7_special_floor(g.pos.x,g.pos.z,g.pos.y)<.33:return false
	var point:Vector3=g.pos
	for i in range(1,1+maxi(1,ceili((g.pos.y-level)/.17))):
		point.y=maxf(level+BASE,g.pos.y-.17*i)
		if not g._air_space(point,0.):return false
	return true

# The existing steering model supplies rotation and acceleration. The vertical
# path starts at the real shoe height instead of snapping to the cruise floor.
func sweep(g:Variant,dt:float)->void:
	var old:Vector3=g.pos
	clock=minf(clock+dt,span)
	var u:=clock/span
	var rise:=float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
	var up:=phase==UP
	var a:=smoothstep(.16 if took_off else .0,1.,u)
	var wanted:=lerpf(start,dest,a)
	if up:
		var goal:=rise*(17. if g.boost_held else 10.)
		vertical_input=lerpf(vertical_input,goal,1.-exp(-4.7*dt))
		var offset:=vertical_input*dt*smoothstep(.21,.76,u)
		dest=clampf(dest+offset,floor_y+1.65,maxf(352.,floor_y+10.))
		wanted=lerpf(start,dest,a)
		g.planar=g.planar.limit_length(1.9+26.*smoothstep(.14,.94,u))
	else:
		g.planar=g.planar.limit_length(1.38+.68*smoothstep(.26,.91,u))
	var travel:Vector3=g.planar*dt
	travel.y=wanted-old.y
	var steps:=maxi(1,ceili(travel.length()/.135))
	var step:=travel/float(steps)
	for j in steps:
		var candidate:Vector3=g.pos+step
		var next_floor:float=g.v7_ground(candidate.x,candidate.z,g.pos.y)
		var safe:bool=not g.v7_wall(candidate) and g._touch_horizontal(candidate).distance_squared_to(candidate)<.0012
		if not up:
			safe=safe and absf(next_floor-floor_y)<.16 and absf(next_floor-g.v7_ground(g.pos.x,g.pos.z,g.pos.y))<.09
			if safe and float(g.land.terrain_height(candidate.x,candidate.z))<-.30 and g.v7_special_floor(candidate.x,candidate.z,candidate.y)<.33:safe=false
		elif next_floor+BASE>candidate.y+.085:safe=false
		if not safe:
			candidate=Vector3(g.pos.x,candidate.y,g.pos.z)
			next_floor=g.v7_ground(g.pos.x,g.pos.z,g.pos.y)
			g.planar=Vector3.ZERO
			step.x=0.
			step.z=0.
		candidate.y=maxf(candidate.y,next_floor+BASE)
		if not g._air_space(candidate,0.):
			if not up:
				begin(g,true,next_floor)
				g._notify("落点被挡住了 · 保持骑乘")
			else:
				g.vertical=0.
				stop()
			return
		g.pos=candidate
	last=g.pos
	g.vertical=(g.pos.y-old.y)/maxf(.001,dt)
	var lift:=lerpf(initial,1.,smoothstep(.026,.82,u)) if up else initial*(1.-smoothstep(.14,.99,u))
	# The native rig advances lift by 2.6/s while flying.
	g.avatar.set("_lift",maxf(0.,lift-2.6*dt))
	if clock>=span-.00001:
		if up:
			g.vertical=vertical_input
			stop()
		else:
			if g.pos.y-g.v7_ground(g.pos.x,g.pos.z,g.pos.y)>.22 or not preflight(g,g.v7_ground(g.pos.x,g.pos.z,g.pos.y)):
				begin(g,true,g.v7_ground(g.pos.x,g.pos.z,g.pos.y))
				return
			landing_requested=true

func settled(g:Variant)->void:
	phase=SETTLE
	clock=0.
	last=g.pos
	landing_requested=false
func clear()->void:
	if is_instance_valid(pivot):pivot.transform=saved
	if is_instance_valid(source):
		for i in ids.size():source.set_bone_pose_rotation(ids[i],native[i])
	pivot=null
	source=null
	ids.clear()
	native.clear()

func add_turn(tag:String,angles:Vector3)->void:
	var id:=source.find_bone(tag)
	if id>=0:
		var q:=source.get_bone_pose_rotation(id)
		source.set_bone_pose_rotation(id,(q*Quaternion.from_euler(angles)).normalized())
func pose(g:Variant,dt:float)->void:
	if phase==OFF or not g.avatar.get("using_external"):return
	if phase==SETTLE:
		if g.flying or not g.gait.grounded or g.gait.state>=2:
			stop()
			return
		clock+=dt
		weight=1.-smoothstep(.14,.37,clock)
		weight*=1.-smoothstep(.20,2.5,g.planar.length())
		if weight<.001:
			stop()
			return
	var summer:bool=g.wardrobe.loaded and g.wardrobe.chosen==1
	source=g.wardrobe.rig if summer else g.avatar.get("skeleton")
	pivot=g.avatar.get("_motion")
	if not is_instance_valid(source) or not is_instance_valid(pivot):
		pivot=null
		source=null
		return
	saved=pivot.transform
	for s in ["ThighL","ShinL","BootL","ThighR","ShinR","BootR","Spine","Chest","Head","Neck","Coat","Pleat","HairTip","UpperL","UpperR"]:
		var id:int=source.find_bone(s)
		if id<0:continue
		ids.append(id)
		native.append(source.get_bone_pose_rotation(id))
	var up:=phase==UP
	var tail:=phase==SETTLE
	var u:=1. if tail else clock/span
	var t:=clock if tail else (clock-span)
	var push:=sin(PI*smoothstep(0.,.31,u)) if up and took_off else 0.
	var reach:=smoothstep(.12,.72,u)*(1.-smoothstep(-.14,.06,t)) if not up else 0.
	var load:=smoothstep(-.074,.092,t)*(1.-smoothstep(.092,.328,t)) if not up else 0.
	var gaze:=smoothstep(.0,.21,u)*(1.-smoothstep(.31,.82,u)) if up else 0.
	var launch:=smoothstep(.14,.54,u)*(1.-smoothstep(.54,1.,u)) if up else 0.
	var flow:=smoothstep(.22,.62,u)*(1.-smoothstep(.62,1.,u)) if up else -smoothstep(.13,.76,u)*(1.-smoothstep(-.065,.17,t))
	var shift:=(.02*push-.032*load-.024*reach)*weight
	pivot.position.x+=shift
	if up:
		pivot.position.y-=(.044*(1.-smoothstep(.06,.35,u))+.064*push) if took_off else 0.
	elif not tail:
		pivot.position.y-=.044*smoothstep(.54,.98,u)
	pivot.position.y-=.092*load*weight
	# Extend through the chest after the push. Delay the upper-body
	# recovery through impact while the existing foot solver holds the boots.
	var arc10:=sin(PI*smoothstep(.32,.95,u)) if up else 0.
	var settle10:=sin(PI*smoothstep(.061,.323,t)) if not up else 0.
	var bend:=(.230*push+.242*load-.063*reach-.098*arc10+.052*settle10)*weight
	add_turn("Spine",Vector3(-bend*.58,.022*reach,-shift*.73))
	add_turn("Chest",Vector3(-bend*.42,0.,shift*.51))
	add_turn("Neck",Vector3(.069*gaze-.064*reach+.067*load-.033*arc10,0.,0.)*weight)
	add_turn("Head",Vector3(.108*gaze-.074*reach+.083*load,0.,-.022*reach)*weight)
	add_turn("Coat",Vector3(-.205*flow-.092*load,.042*flow,.017*launch)*weight)
	add_turn("Pleat",Vector3(.115*flow+.067*load,0.,0.)*weight)
	add_turn("HairTip",Vector3(-.142*flow-.085*load,0.,0.)*weight)
	var floor0:float=g.v7_ground(g.pos.x,g.pos.z,g.pos.y)
	var clearance:float=maxf(0.,g.pos.y-floor0-BASE)
	if legs._bind(source):
		var tilt:=Basis(Vector3.UP,-g.avatar.rotation.y)*source.global_basis.orthonormalized()
		for i in 2:
			var tag:="L" if i==0 else "R"
			var sign0:float=-1. if i==0 else 1.
			var lift:=0.
			var z:=.032
			var roll:=0.
			var support:=0.
			if up:
				if not took_off:continue
				support=1.-smoothstep(.206 if i==0 else .29,.56,u)
				lift=clearance*(.91 if i==0 else .96)+(.145 if i==0 else .022)*smoothstep(.09,.35,u)
				z+=.112*smoothstep(.135,.43,u)
				roll=-.24*smoothstep(.151,.42,u)
			else:
				support=smoothstep(.32,.79,u)*weight
				var trailing:=1.-smoothstep(-.012,.128,t)
				lift=clearance*.93+(.137*trailing if i==1 else 0.)
				z+=.132*trailing if i==1 else -.062*(1.-smoothstep(-.135,.002,t))
				roll=-.22*trailing if i==1 else -.14*reach
			if support<=.0001:continue
			var local:=Vector3(sign0*.0764,0.,z)
			var target:Vector3=g.pos+local.rotated(Vector3.UP,g.avatar.rotation.y)
			var surface:float=g.v7_ground(target.x,target.z,g.pos.y)
			var delta:=clampf(surface-floor0,-.048,.048)
			var seat_clearance:=.007*(1.-smoothstep(.07,.24,absf(t))) if not up else 0.
			target.y=floor0+delta+(.1212 if summer else .08335)+lift+.132*absf(sin(roll))+seat_clearance
			legs.weight=support
			legs._place_leg(tag,target,roll,sign0,tilt)
	if not summer and g.v14_cloth._active and g.v14_cloth._last_id==source.get_instance_id():
		g.v14_cloth._fit_frame(source,g.avatar)
