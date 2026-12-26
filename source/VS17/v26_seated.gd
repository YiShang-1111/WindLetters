extends RefCounted
## Secondary balance in the *rider's* rest space. Never steer, reposition
## the pelvis, or alter SeatPivot. Receive the evaluated game/inspection
## rig, corrected hat gesture and wardrobe copy once per physics tick.
const BONES:=[&"Spine",&"Mid",&"Chest",&"Neck",&"Head",&"UpperL",&"ForeL",&"WristL",&"UpperR",&"ForeR",&"WristR",&"ThighL",&"ShinL",&"BootL",&"ThighR",&"ShinR",&"BootR",&"Curl0L",&"Curl1L",&"Curl2L",&"HairTip"]
const SUN_SHADE:=Vector3(-.122,.085,-.153)
var rig:Skeleton3D
var idx:=PackedInt32Array()
var strength:=0.
var flow:=0.
var bend:=0.
var gaze:=0.
var lean:=0.
var drift:=0.
var drift_rate:=0.
var last:=-1.
var active_time:=0.
var surge:=0.
var previous_speed:=-1.
var summer:=false
var air_pitch:=0.
var ascent:=0.
var boot_follow:=0.
var dive:=0.
var dive_trail:=0.
var pull_load:=0.
var shade:=0.
var hand_gap:=0.
var travel:=0.
var drive:=0.
var relax:=0.
var brake:=0.
var catch_force:=0.
var recoil:=0.
var leg_load:=0.
var side_trail:=0.
var side_load:=0.
var lead:=0.
var shoulders:=0.
var shoulder_load:=0.
var waist_load:=0.
var glance:=0.
var chest_back:=0.
var trailing:=0.
var hair_lag:=0.
var saved:Array[Quaternion]=[]

func _reset()->void:
	lead=0.
	shoulders=0.
	shoulder_load=0.
	waist_load=0.
	glance=0.
	chest_back=0.
	trailing=0.
	hair_lag=0.
	travel=0.
	drive=0.
	relax=0.
	brake=0.
	catch_force=0.
	recoil=0.
	leg_load=0.
	side_trail=0.
	side_load=0.
	strength=0.
	last=-1.
	flow=0.
	lean=0.
	gaze=0.
	bend=0.
	drift=0.
	drift_rate=0.
	active_time=0.
	surge=0.
	air_pitch=0.
	dive=0.
	dive_trail=0.
	pull_load=0.
	ascent=0.
	boot_follow=0.
	shade=0.
	previous_speed=-1.

func update(game:Variant, dt:float)->void:
	if not game.flying or not game.avatar.get("using_external"):
		saved.clear()
		_reset()
		return
	if game.air_rejoin.running or game.step_clock>=0.:
		_release(game)
		_reset()
		return
	var avatar:=game.avatar as Node3D
	summer=game.wardrobe.chosen==1 and game.wardrobe.loaded
	var sk:Skeleton3D=game.wardrobe.rig if summer else avatar.get("skeleton")
	if not is_instance_valid(sk):
		_reset()
		return
	var age:=float(avatar.get("_age"))
	if sk!=rig:
		rig=sk
		idx.clear()
		for b in BONES: idx.append(rig.find_bone(b))
		last=-1.
	if idx.has(-1) or last==age: return
	last=age
	var h:=clampf(dt,.0001,.05)
	active_time+=h
	var amt:=smoothstep(.49,.985,float(avatar.get("_lift")))*smoothstep(.075,.35,active_time)
	if game.seat_clock>=0.: amt*=smoothstep(.13,.46,game.seat_clock)
	strength=amt
	if strength<=.00001:
		_remember()
		return
	var mix:Vector2=avatar.get("_style_mix")
	var speed:float=game.planar.length()
	var accel:=clampf((speed-previous_speed)/(h*68.),-1.,1.) if previous_speed>=0. else 0.
	previous_speed=speed
	# Releasing boost lets the rider coast. Only a real stop or reversal
	# should throw her boots forward. Let the feet follow the torso.
	var district:float=game.get_meta("east_weight",0.)
	var steering=game.v13_steering
	var stopping:bool=steering.braking or steering.release_age>=9.
	var impulse:=smoothstep(.21,.95,-accel)*(.37+.63*smoothstep(9.,42.,speed)) if stopping else 0.
	catch_force=maxf(impulse,catch_force*exp(-h*(3.05 if stopping else 14.)))
	recoil=lerpf(recoil,catch_force,1.-exp(-h*16.))
	brake=lerpf(brake,recoil,1.-exp(-h*14.))
	travel=lerpf(travel,smoothstep(1.,17.,speed),1.-exp(-h*(7.-district*1.4)))
	var rush:=.68*smoothstep(18.,33.,speed)+.32*smoothstep(32.,61.,speed)
	drive=lerpf(drive,rush,1.-exp(-h*(8.-district*1.5)))
	relax=float(game.glide_open)*(1.-brake)
	var follow_wind:=float(game.glide_legs)*(1.-drive)
	var leg_goal:=(.135*travel+.27*drive+.155*follow_wind)*(1.-brake)-1.02*brake
	leg_load=lerpf(leg_load,leg_goal,1.-exp(-h*10.))
	# Track the delay even during a change of seat; its influence is
	# blended by the seated pose below. No stale swing on remount.
	side_trail=lerpf(side_trail,leg_load,1.-exp(-h*(12.-district*2.5)))
	var load_goal:=(.115*travel+.254*drive)*(1.-smoothstep(.01,.68,brake))
	side_load=lerpf(side_load,load_goal,1.-exp(-h*14.))
	var turn:=clampf(float(game.bank),-1.,1.)
	var pitch:=clampf(float(game.v14_nose)*3.4,-1.,1.)
	flow=lerpf(flow,smoothstep(1.,21.,speed)*.42+.58*smoothstep(20.,62.,speed),1.-exp(-h*6.8))
	surge=lerpf(surge,accel,1.-exp(-h*7.6))
	gaze=lerpf(gaze,turn,1.-exp(-h*16.))
	bend=lerpf(bend,turn,1.-exp(-h*6.))
	lean=lerpf(lean,turn,1.-exp(-h*3.9))
	_look_ahead(game,h,speed)
	air_pitch=lerpf(air_pitch,pitch,1.-exp(-h*8.2))
	# Brace into the wind as lift builds. On release, the upper body
	# follows the descending shaft; the boots finish their swing later.
	var pressure:=0.
	if game.v14_manual and game.v13_active and not game.inspection:
		var lift_speed:=lerpf(10.,17.,smoothstep(18.,32.,speed))
		var climb:=clampf(float(game.v13_velocity.y)/lift_speed,0.,1.)
		var angle:=clampf(float(game.v14_nose)/deg_to_rad(18.5+3.*smoothstep(17.5,64.,speed)),0.,1.)
		pressure=(.62*climb+.38*angle)*smoothstep(1.,16.,speed)
	var response:=15. if pressure>ascent else 9.5
	ascent=lerpf(ascent,pressure,1.-exp(-h*response))
	boot_follow=lerpf(boot_follow,ascent,1.-exp(-h*7.4))
	if pressure==0. and boot_follow<.0001 and ascent<.0001:
		ascent=0.
		boot_follow=0.
	# The body rides the actual shaft pitch, not the descent key.
	# At pull-out the boots carry on while the back unloads briefly.
	var downhill:=0.
	if game.v14_manual and game.v13_active and not game.inspection:
		var cap:=deg_to_rad(20.+4.*smoothstep(17.5,64.,speed))
		downhill=clampf(-float(game.v14_nose)/cap,0.,1.)*smoothstep(1.,16.,speed)
	dive=lerpf(dive,downhill,1.-exp(-h*14.))
	dive_trail=lerpf(dive_trail,dive,1.-exp(-h*8.2))
	var unload:=clampf((dive_trail-downhill)*1.55,0.,1.)
	pull_load=lerpf(pull_load,unload,1.-exp(-h*15.))
	if downhill==0. and maxf(maxf(dive,dive_trail),pull_load)<.0001:
		dive=0.
		dive_trail=0.
		pull_load=0.
	# Damped leg follow-through responds to actual acceleration / braking;
	# this does not depend on holding Shift against an obstacle.
	var goal:=clampf(flow+.28*surge+.25*air_pitch+.17*follow_wind,-.3,1.32)
	var err:=drift-goal
	var k:=exp(-5.*h)
	var co:=cos(7.*h)
	var si:=sin(7.*h)
	var next:=goal+k*(err*co+(drift_rate+5.*err)/7.*si)
	drift_rate=k*(drift_rate*co-(74.*err+5.*drift_rate)/7.*si)
	drift=next
	_articulate(age,mix)
	_remember()
	if not summer and game.v14_cloth._active and game.v14_cloth._last_id==rig.get_instance_id():
		game.v14_cloth._fit_frame(sk,avatar)

# The native dismount disables the hat grip and changes arm bases
# immediately. Carry only the two arms across this seam, not a second
# timeline or another transform for the moving broom or player.
func _remember()->void:
	if saved.size()!=6: saved.resize(6)
	for j in 6: saved[j]=rig.get_bone_pose_rotation(idx[5+j])

func _release(game:Variant)->void:
	if saved.size()!=6 or not is_instance_valid(rig): return
	var showing:Skeleton3D=game.wardrobe.rig if game.wardrobe.chosen==1 else game.avatar.get("skeleton")
	if showing!=rig: return
	var drop:bool=game.air_rejoin.running
	var elapsed:float=game.air_rejoin.t if drop else game.step_clock
	if drop and elapsed>.311: return
	for j in 6:
		var sign_side:=1. if j<3 else -1.
		var k:=j%3
		var b:=idx[5+j]
		var dir:=Vector3.ZERO
		if drop:
			match k:
				0: dir=Vector3(.208,-.040*sign_side,-.369*sign_side)
				1: dir=Vector3(-.23,-.041*sign_side,.102*sign_side)
				2: dir=Vector3(.05,-.028*sign_side,-.048*sign_side)
		else:
			match k:
				0: dir=Vector3(-.053,0.,.543*sign_side)
				1: dir=Vector3(.175,.051*sign_side,.192*sign_side)
				2: dir=Vector3(-.029,0.,.037*sign_side)
		var start:=(.005 if j<3 else .034)+.006*k
		var finish:=(.259 if drop else .374)+.009*k
		var value:=saved[j].slerp(Quaternion.from_euler(dir),smoothstep(start,finish,elapsed))
		if drop:
			value=value.slerp(rig.get_bone_pose_rotation(b),smoothstep(.177,.31,elapsed))
		rig.set_bone_pose_rotation(b,value.normalized())
	if not summer and game.v14_cloth._active and game.v14_cloth._last_id==rig.get_instance_id():
		game.v14_cloth._fit_frame(rig,game.avatar)

func _add(i:int, e:Vector3)->void:
	var b:=idx[i]
	rig.set_bone_pose_rotation(b,(Quaternion.from_euler(e*strength)*rig.get_bone_pose_rotation(b)).normalized())

func _pose(i:int)->Transform3D:
	return rig.get_bone_global_pose(idx[i])

# Side-saddle hips face across the shaft. Express the lean in the
# broom's axes, then take it back into each joint's parent space.
func _tilt(i:int,angles:Vector3)->void:
	var parent:=rig.get_bone_parent(idx[i])
	var axes:=rig.get_bone_global_pose(parent).basis.orthonormalized()
	var correction:=axes.transposed()*Basis.from_euler(angles*strength)*axes
	rig.set_bone_pose_rotation(idx[i],(correction.get_rotation_quaternion()*rig.get_bone_pose_rotation(idx[i])).normalized())

# Read the angular step before the broom finishes easing into the arc.
# A yaw change across +/- PI must never swing the head the long way.
func _look_ahead(game:Variant,h:float,speed:float)->void:
	var active:bool=game._can_walk() and not game.inspection
	var desire:=0.
	if active and speed>1. and not game.v13_steering.braking:
		var rate:=clampf(game.v13_steering.turn_step/h*.29,-1.,1.)
		var velocity:Vector3=game.planar
		var angle:=angle_difference(game.avatar.rotation.y,atan2(-velocity.x,-velocity.z))
		desire=(.82*rate+.18*clampf(angle*3.,-1.,1.))*smoothstep(1.,10.,speed)
	var back:=1. if active and Input.is_physical_key_pressed(KEY_Z) else 0.
	glance=move_toward(glance,back,h*(2.7 if back>0. else 3.1))
	var eyes:=smoothstep(0.,1.,glance)
	chest_back=lerpf(chest_back,eyes,1.-exp(-h*8.7))
	lead=lerpf(lead,desire,1.-exp(-h*16.))
	shoulders=lerpf(shoulders,lead,1.-exp(-h*8.3))
	# Follow the actual turn, not the mouse or the absolute camera yaw.
	# At speed the steering limit falls, so a full arc needs less yaw
	# rate. Filter in seconds, letting the lower back follow the chest.
	var pressure:=0.
	if active and not game.v13_steering.braking:
		var limit:=lerpf(3.95,1.90,smoothstep(18.,64.,speed))
		var yaw_rate:float=game.v13_steering.turn_step/h
		pressure=clampf(yaw_rate/limit,-1.,1.)*smoothstep(2.5,16.,speed)
	pressure*=1.-.68*eyes
	var engage:=smoothstep(.02,.52,absf(pressure))
	shoulder_load=lerpf(shoulder_load,pressure,1.-exp(-h*lerpf(10.,17.,engage)))
	waist_load=lerpf(waist_load,shoulder_load,1.-exp(-h*lerpf(7.5,9.,engage)))
	var facing:=lerpf(lead,1.65,eyes)
	trailing=lerpf(trailing,facing,1.-exp(-h*5.6))
	hair_lag=clampf(facing-trailing,-1.,1.)*strength

func _articulate(t:float,mix:Vector2)->void:
	var side:=mix.x
	var hat:=mix.y
	var astride:=maxf(0.,1.-side-hat)
	var light:=1. if summer else 0.
	var hand_l:=_pose(7)
	var hand_r:=_pose(10)
	var hat_contact:=_pose(4).affine_inverse()*hand_l
	var breath:=sin(1.98*t+.29*sin(.84*t))
	var slow:=sin(1.32*t+.26*cos(.81*t))
	var settle:=sin(2.64*t+.15*slow)
	var look:=sin(1.24*t+.6*sin(.75*t))
	var chin:=(.018+.015*light)*(1.-flow)*look
	var forward:=(-.034*astride-.022*side+.026*hat-(.089+.025*light)*flow-.038*surge+.05*air_pitch+
		.018*breath+.008*slow)
	var bank:=.053*bend-.044*lean+.009*slow
	var yaw:=.078*bend+.024*slow
	# Keep the saddle fixed. Uncurl the chest on the catch, with the
	# lower back still inclined enough to keep the handle within reach.
	var scale_pose:=astride+.55*side+.35*hat
	var bow:=(-.098*travel-.27*drive)*(1.-smoothstep(.0,.65,brake))*scale_pose
	var open:=(.13*(1.-travel)+.32*brake)*scale_pose
	var saddle:=smoothstep(.32,.99,side)
	var reach:=saddle*side_load
	var twist:=.92*reach
	# Reserve the old local bend for small breathing and balance motions.
	bow*=1.-.88*saddle
	forward+=bow+saddle*(.066*flow+.025*surge)
	_add(0,Vector3(forward*.44+.20*bow-.26*open,yaw*.34,bank*.47))
	_add(1,Vector3(forward*.33-.08*bow+.18*open,yaw*.33,bank*.37))
	_add(2,Vector3(forward*.23-.12*bow+open,yaw*.33,bank*.16+.008*breath))
	if saddle>0.:
		_tilt(0,Vector3(-.63*reach,-.23*twist,.012*travel*saddle))
		_tilt(1,Vector3(-.26*reach,-.34*twist,0.))
		_tilt(2,Vector3(-.11*reach,-.43*twist,0.))
	var back:=smoothstep(0.,1.,glance)
	var torso:=lerpf(.145*shoulders,.49,chest_back)*(1.-.42*side-.14*hat)
	var balance:=.057*shoulders*(1.-back)
	if absf(torso)+absf(balance)>.00001:
		_tilt(1,Vector3(0.,.32*torso,.45*balance))
		_tilt(2,Vector3(0.,.68*torso,.55*balance))
	# In the broom frame, first lower the inside shoulder. As the waist
	# takes the load, remove part of that bend rather than stacking all
	# of it on the seat roll. Keep the pelvis and thigh chain fixed.
	var support:=astride+.78*side+.52*hat
	# Shoulders open first. Keep the eyes near the horizon and the
	# brim hand in head space, even through a seat change.
	var unwind:=relax*support*(.085+.094*drive)*(1.-.76*back)
	unwind*=1.-.68*maxf(maxf(dive,ascent),absf(waist_load))
	if unwind>.00001:
		_tilt(0,Vector3(.23*unwind,0.,0.))
		_tilt(1,Vector3(.36*unwind,0.,0.))
		_tilt(2,Vector3(.41*unwind,0.,0.))
	var weight:=support*(.86+.14*drive)*(1.-.55*brake)
	var waist:=.116*waist_load*weight
	var shoulder:=(.144*shoulder_load-.092*waist_load)*weight
	var chest_pitch:=.063*absf(shoulder_load)*weight
	if absf(waist)+absf(shoulder)+chest_pitch>.00001:
		_tilt(0,Vector3(-.38*chest_pitch,0.,.77*waist))
		_tilt(1,Vector3(-.40*chest_pitch,0.,.23*waist+.43*shoulder))
		_tilt(2,Vector3(-.22*chest_pitch,0.,.57*shoulder))
	# Side seats face across the shaft, so apply the fold in the
	# broom frame. Pivot low on the spine and keep the hips planted.
	var brace:=ascent*(.30+.13*drive)*(astride+.70*side+.52*hat)
	brace*=(1.-.54*back)*(1.-.65*brake)*(1.-.18*absf(waist_load))
	if brace>.00001:
		_tilt(0,Vector3(-.58*brace,0.,0.))
		_tilt(1,Vector3(-.30*brace,0.,0.))
		_tilt(2,Vector3(-.12*brace,0.,0.))
	# Bank and dive share a reach budget. Fold from the waist, allowing
	# the head to look ahead under the brim. No pelvis translation.
	var diving:=(dive*(.166+.045*drive)-.104*pull_load)*support
	diving*=(1.-.70*back)*(1.-.65*brake)*(1.-.36*absf(waist_load))
	if absf(diving)>.00001:
		_tilt(0,Vector3(-.56*diving,0.,0.))
		_tilt(1,Vector3(-.31*diving,0.,0.))
		_tilt(2,Vector3(-.13*diving,0.,0.))
	var free:=1. if summer else 1.-smoothstep(.12,.92,hat)
	if unwind*free>.00001:
		_tilt(3,Vector3(-.31*unwind*free,0.,0.))
		_tilt(4,Vector3(-.37*unwind*free,0.,0.))
	# In pose 3 the hat + left arm move together in Chest space. No
	# additive neck motion or second wrist blend while the brim is held.
	var lift:=-.86*forward+.24*bow-.56*open-.073*air_pitch+.018*settle-.019*side
	var across:=.138*gaze-.049*bend+chin
	_add(3,Vector3(.45*lift,.44*across,-.035*bend)*free)
	_add(4,Vector3(.55*lift,.56*across,-.031*gaze+.012*slow)*free)
	if saddle>0.:
		_tilt(3,Vector3(.35*reach,.32*twist,0.))
		_tilt(4,Vector3(.42*reach,.44*twist,0.))
	# Keep the eyes closer to the horizon. A hand on the brim stays
	# in the same frame as the head through the existing arm solve.
	if free>.001 and absf(waist)+absf(shoulder)+chest_pitch>.00001:
		var steady:=Vector3(.72*chest_pitch,0.,-.55*(waist+shoulder))*free
		_tilt(3,.42*steady)
		_tilt(4,.58*steady)
	if brace*free>.00001:
		_tilt(3,Vector3(.29*brace*free,0.,0.))
		_tilt(4,Vector3(.39*brace*free,0.,0.))
	if absf(diving)*free>.00001:
		var sight:=(.90*diving+.139*dive*(1.-back))*free
		_tilt(3,Vector3(.43*sight,0.,0.))
		_tilt(4,Vector3(.57*sight,0.,0.))
	# The gaze leads, then eases out as the shoulders arrive. Look back
	# over the left shoulder without rotating the camera or flight path.
	var head_turn:=lerpf(.50*lead-.15*shoulders,1.19-.19*side-.40*hat,back)
	var nod:=.055*absf(lead)*(1.-back)+.018*back
	if absf(head_turn)+nod>.00001:
		_tilt(3,Vector3(.35*nod,.43*head_turn,.033*lead))
		_tilt(4,Vector3(.65*nod,.57*head_turn,.049*lead))
		# Lift the chin in the face's own plane as it passes the shoulder.
		# World pitch would only roll the hat at ninety degrees.
		var chin_up:=back*(.253*astride+.109*side+.063*hat)
		for i in [3,4]:
			var old:=rig.get_bone_pose_rotation(idx[i])
			rig.set_bone_pose_rotation(idx[i],(old*Quaternion(Vector3.RIGHT,.5*chin_up*strength)).normalized())
	_add(20,Vector3(-.06*surge-.062*air_pitch,.058*(lean-gaze),.05*lean+.021*settle))
	# Keep the bearing hand on the curved wooden grip even as the chest
	# shifts. The second style takes the spare hand lightly onto the lap.
	# Pass the hands outside the moving knee during a change of seat.
	# Aim the receiving palm down the shaft; do not pull the original
	# hat pinch off the brim or change the summer visor trajectory.
	var cover:=clampf(side+hat,0.,1.)
	var opening:=smoothstep(.002,.134,cover)*(1.-smoothstep(.62,.936,cover))
	var right_pin:=Vector3(.0385,.906,-.382)*astride+Vector3(.032,.852,-.194)*side+Vector3(.036,.876,-.316)*hat
	var pin_mix:=smoothstep(.7,.99,maxf(astride,maxf(side,hat)))
	var load_r:=hand_r.origin.lerp(right_pin,pin_mix).lerp(Vector3(.216,1.012,-.256),opening)
	# Limit the opening by actual arm span, including costume and breath.
	if strength>.99 and astride>.99:
		var span:=_pose(8).origin.distance_to(_pose(9).origin)+_pose(9).origin.distance_to(_pose(10).origin)
		for n in 3:
			var over:=_pose(8).origin.distance_to(load_r)-span+.002
			if over<=0.:break
			_add(0,Vector3(-minf(.05,over*7.),0.,0.))
	hand_gap=0.
	_reach(8,load_r,hand_r.basis,0.,strength)
	var spare:=Vector3(-.041,.901,-.308)*astride+Vector3(-.268,.957,.025)*side
	var load_l:=hand_l.origin.lerp(spare,pin_mix)
	# Slide the spare hand a short distance along the same skirt fold.
	load_l+=Vector3(-.032,.012,-.14)*reach
	load_l.y+=side*.094*smoothstep(.0,.082,hat)*(1.-smoothstep(.109,.26,hat))
	load_l=load_l.lerp(Vector3(-.322,1.039,-.15),opening)
	var w:=strength*(1.-smoothstep(.01,.43,hat))
	if w>.0001:
		_reach(5,load_l,hand_l.basis,0.,w)
	if not summer and hat>.45 and absf(head_turn)+nod>.00001:
		var hold:=_pose(4)*hat_contact
		_reach(5,hold.origin,hold.basis,0.,strength*smoothstep(.45,.98,hat))
	shade=strength*smoothstep(.15,.96,hat) if summer else 0.
	if shade>.0001:
		var head:=_pose(4)
		var target:=head*(SUN_SHADE+Vector3(-.009*settle,.012*breath,-.009*flow))
		var fingers:=Vector3(.96,.26+.054*slow,-.19).normalized()
		var palm:=Vector3(0.,-1.,.14).slide(fingers).normalized()
		var rest:=Basis(Vector3(-.819152,-.573576,0.),Vector3(.573576,-.819152,0.),Vector3.BACK)
		var aim:=head.basis*Basis(fingers,palm,fingers.cross(palm))*rest.transposed()
		_reach(5,target,aim,shade,shade)
		for j in 3:
			var bone:=idx[17+j]
			rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(Quaternion(Vector3.BACK,.073+.041*j),shade))
	# Offset the two lower legs, let loose ankles settle after a pitch
	# change, and keep the original skirt / thigh support line intact.
	for q in 2:
		var i:=11+3*q
		var sign_side:=-1. if q==0 else 1.
		var loose:=sin(2.5*t+.37*slow+.66*sign_side)
		var wave:=(.053+.024*light)*(1.-flow*.78)*loose
		var knee:=(-.042-.056*sign_side+wave)*astride+(-.145+.103*sign_side+wave)*side+(.078-.062*sign_side+wave*.6)*hat
		var push:=(.16+.03*light)*drift+.012*drift_rate
		push+=leg_load*(astride+.42*side+.63*hat)*(.98+.055*sign_side)
		# The trailing boot folds back first. On braking the front boot
		# leads, so the two ankles never have to pass through each other.
		var lag:=.18*tanh((side_trail-leg_load)/.18)
		var follow:=minf(lag,0.) if q==1 else maxf(lag,0.)
		# On the rebound the delayed load changes sign. Keep it from
		# sending the leading boot forward a second time during a stop.
		if q==1:follow*=1.-smoothstep(.05,.28,brake)
		var sweep:=leg_load+.83*follow
		var tuck:=(.061-.035*travel)*sign_side
		push+=saddle*(.63*leg_load+.90*follow+tuck+.022*loose*(1.-flow))
		var swing:=(-.042*lean+.012*settle)*astride+(.013*lean-.057*drift)*side+.018*hat*lean
		_add(i,Vector3(.015*settle-.013*sign_side*slow-.012*air_pitch,0.,0.))
		var local:=_pose(i).basis.transposed()
		var trail:=local*Vector3(-push,-.016*lean,swing+.042*lean*side)
		_add(i+1,Vector3(knee,0.,0.)+trail)
		_add(i+2,Vector3(-.48*knee-.037*side+.025*sign_side+.06*drift+.031*loose+.34*leg_load*scale_pose,.022*sign_side,.023*lean-.012*settle))
		if saddle>0.:
			_tilt(i+2,Vector3(.38*sweep,.11*sign_side,-.043*loose*(1.-flow))*saddle)
		# At speed the long toes of the riding boots can meet, even
		# while the ankles are clear. Fan just the boots in seat space.
		if not summer and saddle>.0001:
			_tilt(i+2,Vector3(0.,-.095*sign_side*saddle*travel,0.))
		if hat>.0001:
			_brim_leg(i,sign_side,loose,hat)
		# Swing both legs from the hip. Keep the fitted brim pose and
		# avoid curling the boots back into the hem at full boost.
		var trail_up:=boot_follow*(1.-.85*brake)*(.24*astride+.124*side+.073*hat)
		# The downward seat already lifts the feet. Let the knees swing
		# slightly further back, with less travel for tucked side poses.
		trail_up+=dive_trail*(1.-.85*brake)*(.175*astride+.102*side+.058*hat)
		if trail_up>.00001:
			_tilt(i,Vector3(-trail_up*(.52+.20*drive),0.,0.))
			_tilt(i+1,Vector3(-trail_up*(.48-.20*drive),0.,0.))
			_tilt(i+2,Vector3(.43*trail_up,0.,0.))
		# Both knees are on the same side. Stagger them fore and aft
		# before the trailing boots load up, and keep space on release.
		if saddle>.0001:
			var room_up:=.044*maxf(maxf(ascent,boot_follow),maxf(dive,dive_trail))*saddle
			if room_up>.00001:_tilt(i,Vector3(0.,-sign_side*room_up,0.))
		# During the start of a side-to-brim change the curled toes
		# can meet even with separated ankles. Ease out the inward
		# toe turn at low speed, before the knees open.
		var room:=smoothstep(.5,.92,side)*(1.-smoothstep(.2,.86,travel))
		if room>.0001:
			_tilt(i+1,Vector3(.043*sign_side*room,0.,0.))
			_tilt(i+2,Vector3(0.,-.136*sign_side*room,0.))

# The brim pose already tucks the knees. Adding the full wind swing
# folds the shins back into the hem. Aim each ankle in rider space,
# preserving segment length, the seat pivot and the upper-body gesture.
func _brim_leg(i:int,side_sign:float,loose:float,weight:float)->void:
	var blend:=smoothstep(.025,.96,weight)
	# Stagger knee height as well as width. When the boots trail at
	# speed the closest pair is the outer knee and the inner calf.
	_tilt(i,Vector3(0.,-.077,.082)*side_sign*blend)
	var thigh:=_pose(i)
	var shin:=_pose(i+1)
	var ankle:=_pose(i+2)
	var delay:=side_trail-leg_load
	var swing:=.59+.095*flow+.45*leg_load+.16*delay*(1.-side_sign)
	swing+=.028*loose*(1.-.6*flow)+.034*air_pitch-.045*side_sign
	swing=clampf(swing,.22,.94)
	# Keep both calves out on the seated side of the shaft. The outer
	# knee and boot travel on a slightly wider arc than the inner pair.
	var out:=.158-.056*side_sign+.045*flow
	var axis:=Vector3(-out,-cos(swing),sin(swing)).normalized()
	var align:=Quaternion(shin.origin.direction_to(ankle.origin),axis)
	var desired:=Basis(align)*shin.basis
	_write(i+1,thigh.basis.transposed()*desired,blend*strength)
	var toes:=Basis(Vector3.UP,.37-.061*side_sign)*Basis(Vector3.RIGHT,-.23-.67*swing+.02*loose)
	_write(i+2,desired.transposed()*toes,blend*strength)

# Resolve an arm in its existing elbow plane, preserving twist and wrist
# basis. The optional outward pole keeps the summer visor clear of hair.
func _reach(i:int,target:Vector3,orient:Basis,visor:float,w:float)->void:
	var upper:=_pose(i)
	var joint:=_pose(i+1)
	var palm:=_pose(i+2)
	var shoulder:=upper.origin
	var arm:=joint.origin-shoulder
	var fore:=palm.origin-joint.origin
	var ray:=shoulder.direction_to(target)
	var a:=arm.length()
	var b:=fore.length()
	var span:=clampf(shoulder.distance_to(target),absf(a-b)+.0005,a+b-.00045)
	var along:=(span*span+a*a-b*b)/(2.*span)
	var away:=sqrt(maxf(0.,a*a-along*along))
	var pole:=arm.slide(ray)
	var outside:=Vector3(-1. if i==5 else 1.,-.2,.22)
	pole+=outside.slide(ray)*.036
	if visor==0.:
		pole=pole.lerp(Vector3(outside.x*.44,-.74,.92).slide(ray)*.19,.58*travel*(1.-brake))
	if visor>0.:
		pole=pole.lerp(Vector3(-1.,-.46,-.43).slide(ray)*.29,visor)
	if pole.length_squared()<.000001: pole=outside.slide(ray)
	var elbow:=shoulder+ray*along+pole.normalized()*away
	var end:=shoulder+ray*span
	var humerus:=Basis(Quaternion(arm.normalized(),shoulder.direction_to(elbow)))*upper.basis
	var lower:=Basis(Quaternion(fore.normalized(),elbow.direction_to(end)))*joint.basis
	var upper_local:=_pose(2).basis.transposed()*humerus
	var lower_local:=humerus.transposed()*lower
	var palm_local:=lower.transposed()*orient
	_write(i,upper_local,w)
	_write(i+1,lower_local,w)
	_write(i+2,palm_local,w)
	if w>.999: hand_gap=maxf(hand_gap,_pose(i+2).origin.distance_to(target))

func _write(i:int, frame:Basis,w:float)->void:
	var bone:=idx[i]
	var old:=rig.get_bone_pose_rotation(bone)
	rig.set_bone_pose_rotation(bone,old.slerp(frame.orthonormalized().get_rotation_quaternion(),w).normalized())
