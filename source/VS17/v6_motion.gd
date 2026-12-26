extends RefCounted
## Ground impulse / held-jump boost / state selection adapted from
## GDQuest's player/player.gd (MIT, copyright (c) 2023-present GDQuest).
## Traversal over this game's height map and all Elaina pose curves are original.
enum {IDLE, MOVE, PREP, RISE, FALL, LAND}
const TAKEOFF := 0.10
const LANDING := 0.25
const GRAVITY := -22.0
const JUMP_IMPULSE := 5.9
const HOLD_BOOST := 8.0
const BUFFER := 0.13
var state := IDLE
var clock := 0.0
var buffered := 0.0
var y_velocity := 0.0
var grounded := true
var running := 0.0
var walking := 0.0
var phase := 0.0
var velocity_seen := 0.0
var impact := 0.0
var load_side := 1.0
var anticipation := 0.0
var turn_follow := 0.
var speed_change := 0.
var ground_factor:=1.
var stride_blend := 0.
const RUN_DISTANCE := 3.267
const WALK_DISTANCE := 1.58
const HIP_HEIGHT := .8683

func reset() -> void:
	state = IDLE
	clock = 0.0
	buffered = 0.0
	y_velocity = 0.0
	grounded = true
	impact = 0.0
	anticipation = 0.0
	velocity_seen = 0.0
	walking = 0.0
	running = 0.0
	phase = 0.0
	turn_follow = 0.
	speed_change = 0.
	stride_blend = 0.

func enter(next: int) -> void:
	if state != next:
		state = next
		clock = 0.0

func step(y: float, floor_y: float, dt: float, just_pressed: bool, held: bool, speed: float) -> float:
	clock += dt
	buffered = BUFFER if just_pressed else maxf(0.,buffered-dt)
	var is_just_jumping := buffered > 0.0 and grounded and state != PREP and (state != LAND or clock >= 0.09)
	if is_just_jumping:
		buffered = 0.0
		load_side = -1.0 if cos(phase)<0.0 else 1.0
		enter(PREP)
	if state == PREP:
		if clock < TAKEOFF:
			anticipation = sin(PI*0.5 * clock/TAKEOFF)
			return floor_y
		anticipation = 1.0
		grounded = false
		y_velocity = JUMP_IMPULSE
		enter(RISE)
	elif grounded and floor_y < y - 0.26:
		grounded = false
		y_velocity = -1.1
		anticipation = 0.0
		enter(FALL)
	if not grounded:
		# Air boost only on the ascending portion, as in GDQuest's controller.
		var is_air_boosting := held and y_velocity > 0.0 and state == RISE and clock < 0.23
		y_velocity += (GRAVITY + (HOLD_BOOST if is_air_boosting else 0.0))*dt
		var next_y := y + y_velocity*dt
		if next_y <= floor_y:
			impact = clampf(-y_velocity/7.5,0.26,1.)
			grounded = true
			y_velocity = 0.0
			anticipation = 0.0
			enter(LAND)
			return floor_y
		if y_velocity < 0.0:
			enter(FALL)
		return next_y
	if state != LAND or clock >= LANDING:
		enter(MOVE if speed > 0.24 else IDLE)
	return floor_y

func animate(actor: Node3D, dt: float, meters: float, speed: float, turn_rate: float) -> void:
	if not actor.get("using_external"):
		return
	var sk := actor.get("skeleton") as Skeleton3D
	var root := actor.get("_motion") as Node3D
	if not sk or not root:
		return
	var h := 0.8683
	var lift: float = actor.get("_lift")
	var influence := 1.-smoothstep(0.00,0.90,lift)
	if influence < .01: return
	# Distance drives the phase while planted. A short, decaying follow-through
	# lets the trailing leg finish its swing when the player releases Shift.
	# Push off under the hips, never at the full landing reach.
	if grounded and state in [MOVE,IDLE] and speed>.06 and velocity_seen<.035 and walking<.03:
		phase=(.713 if turn_rate>3. else .213)*TAU
	var alpha := 1.-exp(-15.*dt)
	velocity_seen = lerpf(velocity_seen,speed,alpha)
	turn_follow = lerpf(turn_follow,clampf(turn_rate,-6.,6.),1.-exp(-10.*dt))
	speed_change = lerpf(speed_change,clampf((speed-velocity_seen)*.86,-1.,1.),1.-exp(-11.*dt))
	walking = lerpf(walking,smoothstep(.07,1.46,velocity_seen),alpha)
	running = lerpf(running,smoothstep(2.04,4.05,velocity_seen),1.-exp(-17.*dt))
	stride_blend = lerpf(stride_blend,smoothstep(2.03,4.10,speed),1.-exp(-20.*dt))
	var walk := walking
	var run := running
	var walk_period := WALK_DISTANCE if state==MOVE or state==IDLE else 1.34
	var period := lerpf(walk_period,RUN_DISTANCE,stride_blend)*ground_factor
	if grounded:
		var finish := maxf(0.,velocity_seen*.85-speed)*dt
		phase = fposmod(phase + TAU*(meters+finish)/period,TAU)
	var run_mix := run*influence
	if state == PREP: run_mix *= 1.-smoothstep(0.,.10,clock)
	if state == FALL: run_mix *= 1.-smoothstep(0.,.09,clock)
	if state == RISE: run_mix = 0.
	if state == LAND: run_mix *= smoothstep(.055,.22,clock)
	if run_mix > .9999:
		_sprint(sk,root,1.,float(actor.get("_age")))
		return
	# Keep jump curves and the sprint clip independent. Only the grounded
	# layer changes; half a stride always separates left and right contacts.
	var stroll_mix := influence
	if state == PREP: stroll_mix *= 1.-smoothstep(0.,.10,clock)
	if state == FALL: stroll_mix *= 1.-smoothstep(0.,.09,clock)
	if state == RISE: stroll_mix = 0.
	if state == LAND: stroll_mix *= smoothstep(.055,.22,clock)
	if stroll_mix>=.9999:
		_stroll(sk,root,1.,float(actor.get("_age")))
		if run_mix>.0001: _sprint(sk,root,run_mix,float(actor.get("_age")))
		return
	var cruise := sin(phase)
	var pace := cos(phase)
	var air_mix := 0.0
	var opening := 0.0
	var stretch := 0.0
	var crouch := 0.0
	var compress := 0.0
	match state:
		PREP:
			crouch = anticipation
		RISE:
			crouch = 1.-smoothstep(0.,.095,clock)
			air_mix = smoothstep(.015,.14,clock)
			stretch = sin(PI*clampf(clock/.22,0.,1.))
		FALL:
			air_mix = 1.0
			opening = smoothstep(.025,.24,clock)
		LAND:
			air_mix = 1.-smoothstep(0.,.13,clock)
			opening = air_mix
			compress = impact*smoothstep(0.,.075,clock)*(1.-smoothstep(.075,LANDING,clock))
	var sway := lerpf(.012,.020,run)*cruise*walk*(1.-air_mix)
	var dip := .016*walk + .016*run + .013*(1.+cos(2.*phase))*walk
	var drop := (-dip*(1.-air_mix) - .115*crouch - .135*compress + .015*stretch)
	var turn := turn_follow
	var lean := lerpf(.045,.19,run)*walk*(1.-air_mix)+.30*crouch+.27*compress+.13*air_mix
	var neutral := sin(float(actor.get("_age"))*2.2)
	root.position = root.position.lerp(Vector3(sway,h+drop+.006*neutral,0.),influence)
	root.rotation = root.rotation.lerp(Vector3(0.,.052*cruise*walk,-.013*turn-.028*pace*walk),influence)
	bone(sk,"Pelvis",.035*cruise*walk,.062*pace*walk,.028*cruise*walk,influence)
	bone(sk,"Spine",-lean*.48,-.075*pace*walk,-.017*cruise*walk,influence)
	bone(sk,"Mid",-lean*.30,-.050*pace*walk,.008*turn,influence)
	bone(sk,"Chest",-lean*.22,-.045*pace*walk,.010*turn,influence)
	bone(sk,"Neck",.34*lean,.006*turn,0.,influence)
	bone(sk,"Head",.46*lean+.012*neutral,-.024*pace*walk,.009*turn,influence)
	bone(sk,"Coat",-.055*walk-.13*run-.18*air_mix-.09*stretch,-.075*cruise*walk,-.024*turn,influence)
	bone(sk,"Pleat",.11*walk+.16*run+.25*air_mix+.08*crouch,0.,0.,influence)
	bone(sk,"Tresses",-.055*walk-.17*run-.17*air_mix+.025*neutral,0.,-.027*turn,influence)
	for i in 2:
		var side := 1.0 if i==0 else -1.0
		var tag := "L" if i==0 else "R"
		var stride := fposmod(phase/TAU+.5*i,1.0)
		var stance := lerpf(.62,.47,run)
		var z := 0.0
		var y := 0.0
		var extent := lerpf(.373,.337,run)
		if stride < stance:
			z = lerpf(-extent,extent,stride/stance)
		else:
			var swing := (stride-stance)/(1.-stance)
			z = lerpf(extent,-extent,smoothstep(0.,1.,swing))
			y = lerpf(.10,.23,run)*pow(maxf(0.,sin(PI*swing)),1.2)
		z *= walk
		y *= walk
		var q := -z/maxf(.18,extent)
		var offset := side*load_side
		z = lerpf(z,(-.11*offset-.055)*(1.-.55*opening),air_mix) - .075*crouch - .075*compress
		y = lerpf(y,(.15+.09*offset)*(1.-.78*opening),air_mix)
		leg(sk,tag,z,y-drop,.14*crouch+.06*compress-.12*stretch,influence)
		var swing_arm := (-q*lerpf(.21,.47,run)*walk*(1.-air_mix) + .18*offset*air_mix + .32*crouch-.43*stretch-.29*compress)
		bone(sk,"Upper"+tag,swing_arm,0.,side*(.50-.07*run-.22*opening-.10*stretch),influence)
		bone(sk,"Fore"+tag,.25+.72*run+.26*air_mix+.22*stretch,0.,-side*.075,influence)
		bone(sk,"Wrist"+tag,.02-.10*air_mix,0.,-side*.04,influence)

	if stroll_mix>.0001:
		_stroll(sk,root,stroll_mix,float(actor.get("_age")))
	if run_mix>.0001:
		_sprint(sk,root,run_mix,float(actor.get("_age")))

func leg(sk: Skeleton3D, tag: String, z: float, lift: float, toe: float, weight: float) -> void:
	var knee_id := sk.find_bone("Shin"+tag)
	var boot_id := sk.find_bone("Boot"+tag)
	if knee_id < 0 or boot_id < 0: return
	var thigh := sk.get_bone_rest(knee_id).origin
	var shin := sk.get_bone_rest(boot_id).origin
	var a := Vector2(thigh.y,thigh.z).length()
	var b := Vector2(shin.y,shin.z).length()
	var y := thigh.y+shin.y+lift-.012
	var f := thigh.z+shin.z+z
	var d := clampf(Vector2(y,f).length(),absf(a-b)+.003,a+b-.003)
	var rest_hip := atan2(-thigh.z,-thigh.y)
	var rest_knee := atan2(-shin.z,-shin.y)-rest_hip
	var knee := -acos(clampf((d*d-a*a-b*b)/(2.*a*b),-1.,1.))
	var hip := atan2(-f,-y)-atan2(b*sin(knee),a+b*cos(knee))
	var upper := hip-rest_hip
	var lower := knee-rest_knee
	bone(sk,"Thigh"+tag,upper,0.,0.,weight)
	bone(sk,"Shin"+tag,lower,0.,0.,weight)
	bone(sk,"Boot"+tag,-upper-lower+toe,0.,0.,weight)

func bone(sk: Skeleton3D, n: String, x: float, y: float, z: float, weight: float) -> void:
	var id := sk.find_bone(n)
	if id < 0: return
	var q := Quaternion.from_euler(Vector3(x,y,z))
	sk.set_bone_pose_rotation(id,sk.get_bone_pose_rotation(id).slerp(q,weight))

# V8: a contact-driven stride authored for this skeleton, not a faster walk.
# Entries are phase, ankle travel along +Z (rear), vertical travel, toe pitch.
# Tangents are per normalized stride. The first and last share a derivative,
# so foot position and speed are both continuous across the cycle boundary.
const STEP_KEYS := [
	Vector4(.000,-.258,-.014, .160), # heel strike
	Vector4(.066,-.080,-.021, .000), # transfer onto sole
	Vector4(.137, .111,-.019,-.012), # mid stance
	Vector4(.190, .241, .019,-.345), # heel leaves ground
	Vector4(.236, .333, .074,-.909), # push off
	Vector4(.345, .477, .244,-1.166),
	Vector4(.456, .415, .327,-1.075), # folded recovery
	Vector4(.605, .185, .265,-.683),
	Vector4(.756,-.072, .173,-.218), # lead knee
	Vector4(.866,-.268, .113, .075),
	Vector4(.930,-.329, .070, .207),
	Vector4(1.00,-.258,-.014, .160),
]
const STEP_SPEED := [
	Vector3(2.69,-.53,-2.4),Vector3(2.69,0.,0.),Vector3(2.69,.12,-1.2),
	Vector3(2.18,1.33,-11.6),Vector3(1.90,1.31,-7.0),Vector3(.06,1.24,0.),
	Vector3(-1.19,0.,1.95),Vector3(-1.64,-.65,2.81),Vector3(-1.94,-.55,3.03),
	Vector3(-1.48,-.72,2.63),Vector3(.02,-.83,0.),Vector3(2.69,-.53,-2.4),
]

func _ankle(u:float) -> Vector3:
	for k in STEP_KEYS.size()-1:
		var a:Vector4 = STEP_KEYS[k]
		var b:Vector4 = STEP_KEYS[k+1]
		if u>b.x: continue
		var dt := b.x-a.x
		var t := (u-a.x)/dt
		var pa := Vector3(a.y,a.z,a.w)
		var pb := Vector3(b.y,b.z,b.w)
		var va:Vector3 = STEP_SPEED[k]
		var vb:Vector3 = STEP_SPEED[k+1]
		return pa.lerp(pb,t*t*(3.-2.*t))+dt*t*(1.-t)*((1.-t)*va-t*vb)
	return Vector3.ZERO

func _pose_q(sk:Skeleton3D,name:String,q:Quaternion,w:float) -> void:
	var id := sk.find_bone(name)
	if id<0: return
	sk.set_bone_pose_rotation(id,q if w>=1. else sk.get_bone_pose_rotation(id).slerp(q,w))

func _sprint(sk:Skeleton3D,root:Node3D,w:float,age:float) -> void:
	var p := phase
	var turn := turn_follow/6.
	var pulse := cos(2.*p-1.10)
	var sweep := cos(p+.21)
	var support := cos(p-.68)
	var follow := sin(p-.33)
	# Each half cycle starts with loading, then push-off and a short flight.
	# The left-right bias is a few millimetres, not independently timed feet.
	var down := -.047-.041*pulse-.004*support+.002*sin(2.7*age)
	var shift := Vector3(-.021*support,HIP_HEIGHT+down,.008*sin(2.*p-.48))
	var tilt := -.071-.017*speed_change
	var base := Quaternion.from_euler(Vector3(tilt,0.,.074*turn))
	var pelvis := Quaternion.from_euler(Vector3(-.018+.016*sin(2.*p-.7),-.125*sweep,.042*support))
	root.position = root.position.lerp(shift,w)
	root.quaternion = root.quaternion.slerp(base,w)
	_pose_q(sk,"Pelvis",pelvis,w)
	var lean := .177+.036*cos(2.*p-1.74)+.075*speed_change
	var twist := .262*cos(p+.018)
	bone(sk,"Spine",-.42*lean,.34*twist,-.030*support,w)
	bone(sk,"Mid",-.34*lean,.35*twist,-.036*support+.021*turn,w)
	bone(sk,"Chest",-.24*lean,.31*twist,-.025*cos(p-.33)+.024*turn,w)
	bone(sk,"Neck",.43*lean+.031,-.061*sweep+.044*turn,.018*support,w)
	bone(sk,"Head",.41*lean+.032+.013*sin(p*2.-.8),-.061*sweep+.066*turn,.024*support-.063*turn,w)
	# Different root and tip delays prevent the cloak and hair from behaving
	# like a single sheet, and keep motion when both heels are off the floor.
	bone(sk,"Coat",-.343-.050*sin(2.*p-.87)-.062*speed_change,.064*follow+.078*sweep,-.068*turn-.034*support,w)
	bone(sk,"Pleat",.402+.052*cos(2.*p+.93),.086*sweep,-.026*support,w)
	bone(sk,"Tresses",-.294-.041*sin(2.*p-1.14),.066*sin(p-.69),-.115*turn+.041*follow,w)
	bone(sk,"HairTip",-.141+.076*cos(2.*p-1.98),.041*sin(p-.89),-.053*turn+.057*sin(p-1.21),w)
	bone(sk,"Ribbons",-.051+.041*sin(p*2.-1.12),.024*sweep,.052*follow,w)
	bone(sk,"Pendant",.053*sin(2.*p-1.09),.052*sin(p-.53),.113*sin(p-1.09)-.071*turn,w)
	for i in 2:
		var side := 1. if i==0 else -1.
		var tag := "L" if i==0 else "R"
		var u := fposmod(p/TAU+.5*i,1.)
		_run_leg(sk,tag,side,u,shift,base,pelvis,w)
		_run_arm(sk,tag,side,u*TAU,turn,w)

func _run_leg(sk:Skeleton3D,tag:String,side:float,u:float,shift:Vector3,base:Quaternion,pelvis:Quaternion,w:float) -> void:
	var thigh_id := sk.find_bone("Thigh"+tag)
	var shin_id := sk.find_bone("Shin"+tag)
	var foot_id := sk.find_bone("Boot"+tag)
	if thigh_id<0 or shin_id<0 or foot_id<0: return
	var key := _ankle(u)
	var pivot := sk.get_bone_rest(sk.find_bone("Pelvis")).origin-Vector3.UP*HIP_HEIGHT
	var hip := shift+base*(pivot+pelvis*sk.get_bone_rest(thigh_id).origin)
	var boot := sk.get_bone_global_rest(foot_id).origin
	var lateral := side*(.013+.015*cos(TAU*u-.76))
	var goal := boot+Vector3(lateral,key.y,key.x)
	# Solve in a yaw-free running plane, then remove the parent rotation.
	# This keeps pelvic counter-twist and inward turns out of the planted foot.
	var v := goal-hip
	var yz := Vector2(v.y,v.z).length()
	var plane := Quaternion(Vector3.RIGHT,atan2(-v.z,-v.y))*Quaternion(Vector3.BACK,atan2(v.x,yz))
	var a := sk.get_bone_rest(shin_id).origin
	var b := sk.get_bone_rest(foot_id).origin
	var d := clampf(v.length(),absf(a.length()-b.length())+.002,a.length()+b.length()-.002)
	var angle := acos(clampf((d*d+a.length_squared()-b.length_squared())/(2.*a.length()*d),-1.,1.))
	var knee := -acos(clampf((d*d-a.length_squared()-b.length_squared())/(2.*a.length()*b.length()),-1.,1.))
	var bind_a := atan2(-a.z,-a.y)
	var bind_b := atan2(-b.z,-b.y)
	var upper := plane*Quaternion(Vector3.RIGHT,angle-bind_a)
	var lower := Quaternion(Vector3.RIGHT,knee-bind_b+bind_a)
	var toe := Quaternion.from_euler(Vector3(key.z,side*.035,side*.015*sin(u*TAU)))
	_pose_q(sk,"Thigh"+tag,(base*pelvis).inverse()*upper,w)
	_pose_q(sk,"Shin"+tag,lower,w)
	_pose_q(sk,"Boot"+tag,(upper*lower).inverse()*toe,w)

func _run_arm(sk:Skeleton3D,tag:String,side:float,u:float,turn:float,w:float) -> void:
	# In this bind pose upper and lower arms run diagonally outward by 55°.
	# Work in a hanging-arm frame: a world-X elbow flex on the raw bind bone
	# twists the cloth around its axis instead of bringing the hand forward.
	var arm_id := sk.find_bone("Fore"+tag)
	if arm_id<0: return
	var rest := sk.get_bone_rest(arm_id).origin
	var align := Quaternion(Vector3.BACK,side*atan2(absf(rest.x),-rest.y))
	var drive := -cos(u+.21+side*.027)
	var follow := -cos(u-.15)
	var pitch := .066+.660*drive+.052*sin(2.*u-.48)+.021*side
	var open := .378-.064*drive+.017*side-.035*turn*side
	var upper := Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.BACK,-side*open)*align
	var bend := 1.07+.146*follow+.087*sin(u-.72)
	var yaw := -.136*follow+.007+.013*side
	var fore := Quaternion(Vector3.UP,side*yaw)*Quaternion(Vector3.RIGHT,pitch+bend)*Quaternion(Vector3.BACK,-side*.054)*align
	_pose_q(sk,"Upper"+tag,upper,w)
	_pose_q(sk,"Fore"+tag,upper.inverse()*fore,w)
	bone(sk,"Wrist"+tag,-.058+.089*sin(u-.4),side*.083*cos(u-.51),side*.078,w)
	for j in 3:
		bone(sk,"Curl"+str(j)+tag,.025,0.,side*(.34+.037*j+.052*drive),w)

# V9 · Keep the front heel down before the opposite toe lifts. Keys specify
# phase, ankle travel (+Z rear), height relative to bind, sole pitch. The
# first 55% includes the heel, a constant-speed plant, then rolling the ankle
# over the ball of this particular curved boot. The passing foot stays low.
const WALK_KEYS := [
	Vector4(.000,-.346,-.011, .228),
	Vector4(.078,-.242,-.022, .000),
	Vector4(.320, .140,-.022, .000),
	Vector4(.390, .240,-.008,-.110),
	Vector4(.465, .318, .027,-.413),
	Vector4(.506, .351, .050,-.685),
	Vector4(.552, .385, .074,-.948),
	Vector4(.610, .369, .126,-.954),
	Vector4(.690, .208, .134,-.554),
	Vector4(.778,-.033, .083,-.183),
	Vector4(.860,-.258, .063, .087),
	Vector4(.936,-.384, .043, .300),
	Vector4(1.00,-.346,-.011, .228),
]
const WALK_SLOPES := [
	Vector3(1.39,-.39,-2.44),Vector3(1.58,0.,0.),Vector3(1.58,0.,0.),
	Vector3(1.19,.33,-2.88),Vector3(.916,.56,-5.94),Vector3(.786,.51,-6.2),
	Vector3(.49,.69,-2.49),Vector3(-1.15,.67,2.86),Vector3(-2.57,-.37,5.04),
	Vector3(-2.81,-.42,3.46),Vector3(-2.45,-.15,3.05),Vector3(-.24,-.59,0.),
	Vector3(1.39,-.39,-2.44),
]

func _walking_key(u:float) -> Vector3:
	for i in WALK_KEYS.size()-1:
		var a:Vector4 = WALK_KEYS[i]
		var b:Vector4 = WALK_KEYS[i+1]
		if u>b.x: continue
		var h := b.x-a.x
		var t := (u-a.x)/h
		var p := Vector3(a.y,a.z,a.w)
		var q := Vector3(b.y,b.z,b.w)
		var v:Vector3 = WALK_SLOPES[i]
		var w:Vector3 = WALK_SLOPES[i+1]
		return p.lerp(q,t*t*(3.-2.*t))+t*(1.-t)*h*((1.-t)*v-t*w)
	return Vector3.ZERO

func _stroll(sk:Skeleton3D,root:Node3D,w:float,age:float) -> void:
	var amount := clampf(walking,0.,1.)
	var p := phase
	var turn := turn_follow/6.*amount
	var support := sin(p-.16)*amount
	var sweep := cos(p-.08)*amount
	var lift := -cos(2.*p-.29)
	var chest := cos(p-.235)*amount
	var breath := sin(age*2.2)
	# Pelvis travels over the support foot. Ease the stride length at rest
	# before solving legs, rather than fading knee rotations on planted feet.
	var down := -.032+amount*(-.031+.024*lift)+.0015*breath
	var shift := Vector3(-.024*support,HIP_HEIGHT+down,.0018*sin(2.*p)*amount)
	var bank := .039*turn
	var base := Quaternion.from_euler(Vector3(-.019*amount,0.,bank))
	var pelvis := Quaternion.from_euler(Vector3(-.007*amount,-.093*sweep,.033*support))
	root.position = root.position.lerp(shift,w)
	root.quaternion = root.quaternion.slerp(base,w)
	_pose_q(sk,"Pelvis",pelvis,w)
	var lean := (.044+.009*cos(2.*p-.49)+.056*speed_change)*amount+.004*breath
	var twist := .174*chest
	bone(sk,"Spine",-.43*lean,.36*twist,-.026*support,w)
	bone(sk,"Mid",-.35*lean,.34*twist,-.016*support+.018*turn,w)
	bone(sk,"Chest",-.22*lean,.30*twist,-.024*support+.016*turn,w)
	bone(sk,"Neck",.57*lean,-.032*sweep+.049*turn,.013*support,w)
	bone(sk,"Head",.64*lean+.008*breath,-.042*chest+.066*turn,.017*support-.039*turn,w)
	var lag := sin(p-.67)*amount
	var bob := sin(2.*p-.91)*amount
	bone(sk,"Coat",-.165*amount-.021*bob-.048*speed_change,.049*sweep+.041*lag,-.036*turn-.022*support,w)
	bone(sk,"Pleat",.214*amount+.043*bob,.054*sweep,-.019*support,w)
	bone(sk,"Tresses",-.109*amount-.024*bob+.018*breath,.041*lag,-.068*turn+.022*support,w)
	bone(sk,"HairTip",.019*breath-.082*amount+.036*bob,.029*lag,-.035*turn+.028*lag,w)
	bone(sk,"Ribbons",-.022*amount+.017*bob,.019*sweep,.038*lag,w)
	bone(sk,"Pendant",.029*bob,.036*lag,.073*lag-.054*turn,w)
	for i in 2:
		var side := 1. if i==0 else -1.
		var tag := "L" if i==0 else "R"
		var u := fposmod(p/TAU+.5*i,1.)
		_walk_leg(sk,tag,side,u,shift,base,pelvis,amount,w)
		_walk_arm(sk,tag,side,TAU*u,amount,breath,turn,w)

func _walk_leg(sk:Skeleton3D,tag:String,side:float,u:float,shift:Vector3,base:Quaternion,pelvis:Quaternion,amount:float,w:float) -> void:
	var hip_id := sk.find_bone("Thigh"+tag)
	var knee_id := sk.find_bone("Shin"+tag)
	var boot_id := sk.find_bone("Boot"+tag)
	if hip_id<0 or knee_id<0 or boot_id<0: return
	var key := _walking_key(u)
	var pivot := sk.get_bone_rest(sk.find_bone("Pelvis")).origin-Vector3.UP*HIP_HEIGHT
	var hip := shift+base*(pivot+pelvis*sk.get_bone_rest(hip_id).origin)
	var boot := sk.get_bone_global_rest(boot_id).origin
	var passing := 1.-cos(TAU*clampf((u-.552)/.448,0.,1.))
	var side_step := side*amount*(.022-.007*passing)
	var target := boot+Vector3(side_step,lerpf(-.022,key.y,amount),key.x*amount)
	var line := target-hip
	var plane := Quaternion(Vector3.RIGHT,atan2(-line.z,-line.y))*Quaternion(Vector3.BACK,atan2(line.x,Vector2(line.y,line.z).length()))
	var a := sk.get_bone_rest(knee_id).origin
	var b := sk.get_bone_rest(boot_id).origin
	var span := a.length()+b.length()
	var reach := clampf(line.length(),absf(a.length()-b.length())+.001,span-.001)
	# A soft reach limit avoids straight-knee pops when banking into turns.
	var limit := span-.014
	if reach>limit:
		reach=limit+.011*(1.-exp((limit-reach)/.011))
	var alpha := acos(clampf((reach*reach+a.length_squared()-b.length_squared())/(2.*a.length()*reach),-1.,1.))
	var bend := -acos(clampf((reach*reach-a.length_squared()-b.length_squared())/(2.*a.length()*b.length()),-1.,1.))
	var bind_a := atan2(-a.z,-a.y)
	var bind_b := atan2(-b.z,-b.y)
	var upper := plane*Quaternion(Vector3.RIGHT,alpha-bind_a)
	var lower := Quaternion(Vector3.RIGHT,bend+bind_a-bind_b)
	var sole := Quaternion.from_euler(Vector3(key.z*amount,side*(.051+.011*passing),.006*passing*side*amount))
	_pose_q(sk,"Thigh"+tag,(base*pelvis).inverse()*upper,w)
	_pose_q(sk,"Shin"+tag,lower,w)
	_pose_q(sk,"Boot"+tag,(upper*lower).inverse()*sole,w)

func _walk_arm(sk:Skeleton3D,tag:String,side:float,u:float,amount:float,breath:float,turn:float,w:float) -> void:
	var arm_id := sk.find_bone("Fore"+tag)
	if arm_id<0: return
	var rest := sk.get_bone_rest(arm_id).origin
	var align := Quaternion(Vector3.BACK,side*atan2(absf(rest.x),-rest.y))
	var reach := -cos(u-.17+side*.022)*amount
	var follow := -cos(u-.47)*amount
	var pitch := -.053+.378*reach+.026*sin(2.*u-.28)*amount+.007*breath
	var width := .417-.052*reach+.041*amount-.025*side*turn
	var upper := Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.BACK,-side*width)*align
	var bend := .204+.113*amount+.088*follow+.039*sin(u-.35)*amount
	var yaw := -.062*follow-.019
	var fore := Quaternion(Vector3.UP,side*yaw)*Quaternion(Vector3.RIGHT,pitch+bend)*Quaternion(Vector3.BACK,-side*(.223-.061*reach))*align
	_pose_q(sk,"Upper"+tag,upper,w)
	_pose_q(sk,"Fore"+tag,upper.inverse()*fore,w)
	bone(sk,"Wrist"+tag,-.029+.052*sin(u-.68)*amount,.032*side*follow,.037*side,w)
	for j in 3:
		bone(sk,"Curl"+str(j)+tag,.009,0.,side*(.115+.015*j+.051*amount+.021*reach),w)
