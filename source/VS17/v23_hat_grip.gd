extends RefCounted

# In the source hand the thumb is bound to the wrist; other fingers have
# three shared hinge joints. The palm and its thumb move as one rigid body.
const WRIST_IN_HEAD:=Vector3(-.370235,-.028477,-.188093)
const PIN:=Vector2(-.350,-.123)
const PALM:=Basis(Vector3(.300554,-.953764,-.000569),Vector3(-.898875,-.283058,-.334517),Vector3(.318889,.101052,-.942390))
const FLEX:=Vector3(6.085,45.937,32.652)
const ARM:=[&"Head",&"UpperL",&"ForeL",&"WristL",&"Curl0L",&"Curl1L",&"Curl2L"]
const DIGITS:=Vector3(-.819152,-.573576,0.)
var _id:=-1
var _indices:=PackedInt32Array()
var _fabric:ShaderMaterial
var _start:=-1.
var _holding:=0.

func _pin(amt:float) -> void:
	if _fabric and _holding!=amt:
		_fabric.set_shader_parameter("brim_hold",amt)
		_fabric.set_shader_parameter("brim_anchor",PIN if amt>0. else Vector2.ZERO)
	_holding=amt

func apply(avatar:Node3D,flying:bool,grip_allowed:bool,standing:float=0.) -> void:
	if not is_instance_valid(avatar) or (not flying and standing<=0.) or not grip_allowed or not avatar.get("using_external"):
		_pin(0.)
		_start=-1.
		return
	var sk:=avatar.get("skeleton") as Skeleton3D
	if not sk:
		_pin(0.)
		return
	if sk.get_instance_id()!=_id:
		_pin(0.)
		_id=sk.get_instance_id()
		_indices.clear()
		for b in ARM: _indices.append(sk.find_bone(b))
		_fabric=null
		var body:=sk.get_node_or_null("Traveller") as MeshInstance3D
		if body and body.mesh:
			for i in body.mesh.get_surface_count():
				var mat:=body.mesh.surface_get_material(i)
				if mat and mat.resource_name=="Silk":
					_fabric=body.get_surface_override_material(i) as ShaderMaterial
					break
	if _indices.has(-1): return
	var age:=float(avatar.get("_age"))
	if _start<0. or age<_start: _start=age
	var styles:Vector2=avatar.get("_style_mix")
	var power:=smoothstep(.14,.995,styles.y)*smoothstep(.3,.97,float(avatar.get("_lift")))*smoothstep(0.,.15,age-_start)
	if not flying:power=standing
	_pin(power)
	if power<.00001: return
	var head:=sk.get_bone_global_pose(_indices[0])
	var a:=_indices[1]
	var b:=_indices[2]
	var c:=_indices[3]
	var shoulder:=sk.get_bone_global_pose(a).origin
	var goal:=head*WRIST_IN_HEAD
	var hand:=(head.basis*PALM).orthonormalized()
	var axis:=shoulder.direction_to(goal)
	var radius:=shoulder.distance_to(goal)
	var arm:=sk.get_bone_rest(b).origin
	var fore:=sk.get_bone_rest(c).origin
	var prox:=arm.length()
	var dist:=fore.length()
	radius=clampf(radius,absf(prox-dist)+.001,prox+dist-.001)
	var along:=(radius*radius+prox*prox-dist*dist)/(2.*radius)
	var away:=sqrt(maxf(0.,prox*prox-along*along))
	var pole:=(-(hand*DIGITS)+Vector3(0.,0.,-.2)).slide(axis).normalized()
	var elbow:=shoulder+axis*along+pole*away
	var upper:=Basis(Quaternion(arm.normalized(),shoulder.direction_to(elbow)))
	var lower:=Basis(Quaternion(upper*fore.normalized(),elbow.direction_to(goal)))*upper
	lower=Basis(elbow.direction_to(goal),deg_to_rad(76.))*lower
	var parent:=sk.get_bone_global_pose(sk.get_bone_parent(a)).basis.orthonormalized()
	_mix(sk,a,(parent.transposed()*upper).get_rotation_quaternion(),power)
	_mix(sk,b,(upper.transposed()*lower).get_rotation_quaternion(),power)
	_mix(sk,c,(lower.transposed()*hand).get_rotation_quaternion(),power)
	for j in 3:
		_mix(sk,_indices[4+j],Quaternion(Vector3.BACK,deg_to_rad(FLEX[j])),power)

func _mix(sk:Skeleton3D,index:int,target:Quaternion,weight:float) -> void:
	var native:=sk.get_bone_pose_rotation(index)
	# In a banked B transition the native wrist crosses the 180-degree
	# shortest-path boundary. Keep the same arc during the whole gesture.
	if index==_indices[3]:
		if native.w<0.: native=-native
		if target.x>0.: target=-target
		sk.set_bone_pose_rotation(index,native.slerpni(target,weight).normalized())
	else:
		sk.set_bone_pose_rotation(index,native.slerp(target,weight).normalized())
