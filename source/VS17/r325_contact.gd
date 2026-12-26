extends RefCounted
## Pose-space contact pass. The movement body, camera target, world collision
## and air path never move. Undo just this pass before the native driver runs.
var _sk:Skeleton3D
var _bones:=PackedInt32Array()
var _base:Array[Quaternion]=[]
var _shaft:Node3D
var _native:=Transform3D.IDENTITY
var _model:Node3D
var _sole:=Transform3D.IDENTITY
var _sole_offset:=0.
var switch_arc:=0.
var drop:=0.

func clear()->void:
	if is_instance_valid(_shaft):_shaft.transform=_native
	if is_instance_valid(_model):_model.transform=_sole
	if is_instance_valid(_sk):
		for j in _base.size():_sk.set_bone_pose_rotation(_bones[j],_base[j])
	_base.clear()
	_shaft=null
	_model=null

func _heel(g:Variant,sk:Skeleton3D)->void:
	# The open shoes have an extra 38 mm of depth vs. the leather boots.
	# Sample toe/heel orientation during the short interval when the jump
	# graph or step-down owns the pose instead of the normal gait IK.
	if g.summer_gait.previous_active and g.summer_gait.weight>.97:return
	if g.inspection or g.air_rejoin.running:return
	if g.flying and (g.step_clock<0. or g.step_clock<.29):return
	var p:Vector3=g.pos
	var floor_y:float=g.v7_ground(p.x,p.z,p.y+.08)
	if p.y-floor_y>.28:return
	var lowest:=INF
	for title in [&"BootL",&"BootR"]:
		var id:=sk.find_bone(title)
		if id<0:return
		var pose:=sk.global_transform*sk.get_bone_global_pose(id)
		var base:=pose.origin.y-.1213*pose.basis.y.y-.036*absf(pose.basis.x.y)
		lowest=minf(lowest,base+minf(-.122*pose.basis.z.y,.056*pose.basis.z.y))
	_sole_offset=clampf(floor_y+.0011-lowest,0.,.045)
	if _sole_offset>.0001:
		_model=g.wardrobe.model
		_sole=_model.transform
		_model.global_position+=Vector3.UP*_sole_offset

func _arc(sk:Skeleton3D,peak:float)->void:
	# The right boot steps across the shaft, not through it. The knee
	# precedes the ankle, and the foot keeps part of the native flexion.
	if peak<=.0001:return
	if _sk!=sk:
		_sk=sk
		_bones.clear()
		for key in [&"ThighR",&"ShinR",&"BootR"]:_bones.append(sk.find_bone(key))
	if _bones.has(-1):return
	var native:Array[Basis]=[]
	for b in _bones:
		native.append(sk.get_bone_global_pose(b).basis.orthonormalized())
		_base.append(sk.get_bone_pose_rotation(b))
	var parent:=sk.get_bone_global_pose(sk.get_bone_parent(_bones[0])).basis.orthonormalized()
	var angle:=Vector3(.641,1.48,1.04)
	for i in 3:
		var aiming:=Basis(Vector3.RIGHT,angle[i]*peak)*native[i]
		sk.set_bone_pose_rotation(_bones[i],(parent.transposed()*aiming).get_rotation_quaternion().normalized())
		parent=aiming

func apply(g:Variant)->void:
	var a:=g.avatar as Node3D
	switch_arc=0.
	drop=0.
	_sole_offset=0.
	if not is_instance_valid(a) or not a.get("using_external"):return
	var summer:bool=g.wardrobe.loaded and g.wardrobe.chosen==1
	var sk:Skeleton3D=g.wardrobe.rig if summer else a.get("skeleton")
	if not is_instance_valid(sk):return
	if summer:_heel(g,sk)
	if g.air_rejoin.running:
		# The straw flares 17 cm away from the centre. It now dips under
		# the boots as it leaves, then rejoins the preflighted free orbit.
		# This child offset cannot change player movement or return timing.
		if not is_instance_valid(g.air_broom) or g.air_rejoin.t>g.air_rejoin.total*.22:return
		var path:Vector3=g.air_broom.global_position
		var lateral:=Vector2(path.x-g.pos.x,path.z-g.pos.z).length()
		var trough:=.628*smoothstep(.26,.731,lateral)*(1.-smoothstep(1.10,2.21,lateral))
		if trough<.0001:return
		var lowered:=path-Vector3.UP*trough
		var pole:Vector3=g.air_broom.global_basis.z
		if g._air_space(lowered,.73) and g._air_space(lowered-pole*.94,.56) and g._air_space(lowered+pole*1.02,.54):
			_shaft=g.air_broom
			_native=_shaft.transform
			_shaft.global_position=lowered
		return
	var broom:=a.get("broom") as Node3D
	if not is_instance_valid(broom) or not broom.visible:return
	var lift:=float(a.get("_lift"))
	var style:Vector2=a.get("_style_mix")
	var s:=clampf(style.x+style.y,0.,1.)
	var ready:=smoothstep(.37,.86,lift)
	if g.step_clock>=0.:ready*=1.-smoothstep(.13,.69,g.step_clock/.425)
	# The tack seats lower under the near thigh when riding side-saddle.
	var pull:=.114*(1.-smoothstep(0.,.4,lift))+.055*(1.-smoothstep(.37,.851,lift))
	if g.step_clock>=0.:pull=maxf(pull,.043*smoothstep(.18,.43,g.step_clock/.425))
	switch_arc=smoothstep(.002,.176,s)*(1.-smoothstep(.40,.83,s))*ready
	var guide:=.022*smoothstep(.41,.70,s)*(1.-smoothstep(.70,.98,s))
	drop=(.039*style.x+.054*style.y+guide)*ready+pull+.088*switch_arc
	if drop<.00001 and switch_arc<.00001:return
	_arc(sk,switch_arc)
	_shaft=broom
	_native=broom.transform
	var local:=sk.global_transform.affine_inverse()*broom.global_transform
	var bloom:=smoothstep(0.,.39,local.basis.z.length())
	# A forming broom previously squashed length alone: the curved handle
	# remained full-height and appeared inside both thighs for a few frames.
	local.basis=Basis(Vector3.RIGHT,-.562*switch_arc)*local.basis.scaled_local(Vector3(.04+.96*bloom,.10+.90*bloom,1.))
	local.origin.y-=drop
	broom.global_transform=sk.global_transform*local
	if not summer and g.v14_cloth._active and g.v14_cloth._last_id==sk.get_instance_id():
		g.v14_cloth._fit_frame(sk,a)
