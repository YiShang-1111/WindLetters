extends RefCounted
# One brief gesture per stop. Reuse the displayed skeleton, never change
# the camera, facing, physics position or input state.
enum {QUIET, WATER, SIGN, HAT}
const GRIP:=preload("res://v23_hat_grip.gd")
const UPPER:=[&"Chest",&"Neck",&"Head",&"UpperL",&"ForeL",&"WristL",&"Curl0L",&"Curl1L",&"Curl2L"]
var grip:=GRIP.new()
var kind:=QUIET
var age:=0.
var still:=0.
var rest:=0.
var scanned:=false
var spent:=false
var gust:=0.
var turn:=0.
var pitch:=0.
var look:=0.
var hold:=0.
var leaving:=-1.
var rig:Skeleton3D
var ids:=PackedInt32Array()
var saved:Array[Quaternion]=[]
var base:=Vector3.ZERO
var pose:=Vector3.ZERO
var release_pose:=Vector3.ZERO
var plaques:Array[Label3D]=[]
var focus:=""
var aim:=Vector3.ZERO
var gap:=0.

func restore()->void:
	if is_instance_valid(rig):
		for i in saved.size():rig.set_bone_pose_rotation(ids[i],saved[i])
	saved.clear()
	if hold>0.:grip._pin(0.)

func _end()->void:
	kind=QUIET
	age=0.
	leaving=-1.
	look=0.
	hold=0.
	pose=Vector3.ZERO
	focus=""
	gap=0.

func _start(which:int,label:String,horizontal:float,vertical:float)->void:
	kind=which
	focus=label
	turn=horizontal
	pitch=vertical
	spent=true
	age=0.
	rest=24. if which==HAT else 13.

func _nearby(game:Variant)->void:
	var p:Vector3=game.pos
	var basis:Basis=game.avatar.global_basis.orthonormalized()
	var gaze:=-basis.z
	var town:Variant=game.v7_wonders
	if not is_instance_valid(town):return
	if plaques.is_empty():
		var street:Node=town.find_child("T05_EastStreet",true,false)
		if street:
			for item in street.get_children():
				if item is Label3D and item.name.begins_with("Name_"):plaques.append(item)
	var best:=INF
	var sign_node:Label3D
	for label in plaques:
		if not is_instance_valid(label) or not label.is_visible_in_tree():continue
		var delta:=label.global_position-p
		if delta.y<2. or delta.y>5.5:continue
		delta.y=0.
		var d:=delta.length()
		if d<1.25 or d>7.4:continue
		var face:=gaze.dot(delta/d)
		if face<.49 or label.global_basis.z.dot(-delta/d)<.61:continue
		var score:=d+5.*(1.-face)
		if score<best:
			sign_node=label
			best=score
	if sign_node:
		aim=sign_node.global_position
		var rel:=basis.transposed()*(aim-p-Vector3.UP*1.46)
		var angle:=atan2(-rel.x,-rel.z)
		var up:=atan2(rel.y,Vector2(rel.x,rel.z).length())
		_start(SIGN,sign_node.text,clampf(angle,-.73,.73),clampf(up*.88,.16,.46))
		return
	for b in town.data.bridges:
		if b.waters.is_empty():continue
		var offset:=Vector2(p.x-float(b.x),p.z-float(b.z))
		if offset.length_squared()>780.:continue
		var axis:=Vector2.from_angle(deg_to_rad(float(b.angle_deg)))
		var side:=axis.orthogonal()
		var across:=offset.dot(side)
		var dist:=float(b.deck_width)*.5-absf(across)
		if dist<.47 or dist>2.85 or absf(offset.dot(axis))>float(b.span)*.46:continue
		var out:=Vector3(side.x,0.,side.y)*signf(across)
		if gaze.dot(out)<.44:continue
		if absf(p.y-game.v7_ground(p.x,p.z,p.y+.15))>.28:continue
		aim=p+out*(dist+3.8)
		aim.y=.05
		var rel:=basis.transposed()*(aim-p)
		_start(WATER,b.id,clampf(atan2(-rel.x,-rel.z),-.73,.73),-.49)
		return

func _tilt(i:int,angles:Vector3)->void:
	var bone:=ids[i]
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis.orthonormalized()
	var delta:=parent.transposed()*Basis.from_euler(angles)*parent
	rig.set_bone_pose_rotation(bone,(delta.get_rotation_quaternion()*saved[i]).normalized())

func update(game:Variant,dt:float)->void:
	var h:=clampf(dt,0.,.09)
	var p:Vector3=game.pos
	var summer:bool=game.wardrobe.chosen==1
	var sk:Skeleton3D=game.wardrobe.rig if summer else game.avatar.get("skeleton")
	if not game.started or not game._can_walk() or game.map_open or game.inspection:
		_end()
		still=0.
		gust=0.
		return
	rest=maxf(0.,rest-h)
	var jump:=base.distance_squared_to(p)>2.25
	base=p
	if jump or sk!=rig or not is_instance_valid(sk) or not game._v26_ground_ready() or game.t09.active():
		_end()
		still=0.
		gust=0.
		scanned=false
		spent=false
		if sk!=rig:
			rig=sk
			ids.clear()
			if sk:
				for key in UPPER:ids.append(sk.find_bone(key))
		return
	if ids.has(-1):return
	var moving:bool=game.gait.state!=0 or game.contact_speed>.035 or game.quarter_time>=0. or not game._v26_input().is_zero_approx()
	if moving:
		still=0.
		gust=0.
		scanned=false
		spent=false
		if kind!=QUIET and leaving<0.:
			leaving=0.
			release_pose=pose
	else:
		still+=h
		var power:float=game.air_field.incident.length()*game.air_field.exposed
		gust=gust+h if power>3.04 else 0.
		if kind==QUIET and not spent and rest<=0. and still>=2.15:
			if not scanned:
				scanned=true
				_nearby(game)
			if kind==QUIET and not summer and gust>.19 and still>2.85:
				_start(HAT,"阵风",.083,-.127)
	if kind==QUIET:return
	age+=h
	if leaving>=0.:
		leaving+=h
		var release:=.34 if kind==HAT else .24
		if leaving>=release:
			_end()
			return
		pose=release_pose*(1.-smoothstep(0.,release,leaving))
	else:
		var hat:=kind==HAT
		var end:=2.85 if hat else (3.21 if kind==SIGN else 2.97)
		if age>=end:
			_end()
			return
		var glance:=smoothstep(0.,.51,age)*(1.-smoothstep(end-.76,end-.09,age))
		var follow:=smoothstep(.12,.71,age)*(1.-smoothstep(end-.62,end,age))
		var reach:=smoothstep(.08,.88,age)*(1.-smoothstep(end-.91,end-.05,age)) if hat else 0.
		pose=Vector3(glance,follow,reach)
	look=pose.x
	hold=pose.z
	for i in (9 if kind==HAT else 3):saved.append(sk.get_bone_pose_rotation(ids[i]))
	var roll:=.046 if kind==HAT else -.061*turn
	var bias:=.23 if kind==WATER else .14
	_tilt(0,Vector3(pitch*bias,turn*.22,roll*.28)*pose.y)
	_tilt(1,Vector3(pitch*(.63-bias),turn*.36,roll*.32)*look)
	_tilt(2,Vector3(pitch*.37,turn*.42,roll*.40)*look)
	if hold>.00001:
		grip.apply(game.avatar,false,true,hold)
		gap=sk.get_bone_global_pose(ids[5]).origin.distance_to(sk.get_bone_global_pose(ids[2])*GRIP.WRIST_IN_HEAD)
	if not summer and game.v14_cloth._active:
		game.v14_cloth._fit_frame(sk,game.avatar)
