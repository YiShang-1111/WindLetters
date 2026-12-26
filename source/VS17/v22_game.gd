extends "res://v21_game.gd"

const RETURN_FLOW:=preload("res://v22_air_loop.gd")
const ARMATURE_TAGS:=["Pelvis","Spine","Mid","Chest","Neck","Head","UpperL","ForeL","WristL","UpperR","ForeR","WristR",
	"ThighL","ThighR","ShinL","ShinR","BootL","BootR","Coat","Pleat","HairTip"]

var air_rejoin:=RETURN_FLOW.new()
var air_broom:Node3D
var air_glints:CPUParticles3D
var air_native:Node3D
var air_skel:Skeleton3D
var air_joint:={}
var air_lens:=0.
var air_catches:=0
var air_cutoffs:=0
var air_detaches:=0
var air_floor:=0.
var air_return_frame:=0
var air_max_separation:=0.
var air_peak_fall:=0.
var air_output_prev:=Vector3.ZERO
var air_label:Label

func _ready() -> void:
	super._ready()
	var layer:=CanvasLayer.new()
	layer.layer=6
	layer.name="Broom return status"
	add_child(layer)
	air_label=Label.new()
	air_label.anchor_left=.5
	air_label.anchor_right=.5
	air_label.anchor_top=1.
	air_label.anchor_bottom=1.
	air_label.offset_left=-176.
	air_label.offset_right=176.
	air_label.offset_top=-122.
	air_label.offset_bottom=-96.
	air_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	air_label.add_theme_font_override("font",load("res://assets/TypeSans.otf"))
	air_label.add_theme_font_size_override("font_size",17)
	air_label.add_theme_color_override("font_color",Color("fff0ca"))
	air_label.add_theme_color_override("font_outline_color",Color(.06,.085,.13,.93))
	air_label.add_theme_constant_override("outline_size",5)
	layer.add_child(air_label)
	air_label.hide()

func _check_points() -> void:
	if not air_rejoin.running: super._check_points()

func _toggle_flight() -> void:
	if air_rejoin.running:
		_notify("扫帚正在绕回来 · 接住后再按 F 落地")
		return
	var level:=v7_ground(pos.x,pos.z,pos.y)
	if flying and not inspection and pos.y-level>=RETURN_FLOW.MINIMUM:
		if _start_air_rejoin(level):
			_notify("松手 · 扫帚会绕回来接住你")
		else:
			_notify("这里没有足够的空域绕圈 · 换到开阔处再试")
		return
	super._toggle_flight()

func _unhandled_input(event:InputEvent) -> void:
	if air_rejoin.running and event is InputEventKey and event.pressed and not event.echo and _can_walk():
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_C,KEY_B]:
			_notify("等扫帚接住后再切换骑姿或环绕")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _move(dt:float) -> void:
	if not air_rejoin.running:
		super._move(dt)
		return
	if not flying or pos.distance_squared_to(air_rejoin.last)>2.4:
		_end_air_rejoin(true,false)
		super._move(dt)
		return
	var before:=pos
	var next_time:=minf(air_rejoin.total,air_rejoin.t+clampf(dt,0.,.05))
	var at:=air_rejoin.fall_position(next_time)
	if not _air_space(at,.91):
		_end_air_rejoin(true,true)
		return
	pos=at
	air_rejoin.t=next_time
	air_rejoin.last=pos
	planar=Vector3(at.x-before.x,0.,at.z-before.z)/maxf(.001,dt)
	vertical=-air_rejoin.fall_speed(next_time)
	air_peak_fall=maxf(air_peak_fall,-vertical)
	bank=lerpf(bank,0.,1.-exp(-dt*9.5))
	boost_held=false
	if next_time>=air_rejoin.total-.00006:
		air_rejoin.ready_to_catch=true

func _update_meadow(eyepoint:Vector3,boots:Vector3,mounted:bool,dt:float) -> void:
	super._update_meadow(eyepoint,boots,mounted and not air_rejoin.running,dt)

func _physics_process(dt:float) -> void:
	v14_cloth.fit_detached=air_rejoin.running
	if air_label: air_label.visible=air_rejoin.running and _can_walk() and not air_rejoin.ready_to_catch
	if air_rejoin.running and (not flying or pos.distance_squared_to(air_rejoin.last)>2.4):
		_end_air_rejoin(true,false)
	super._physics_process(dt)
	if not air_rejoin.running: return
	if air_rejoin.ready_to_catch:
		_end_air_rejoin(false,true)
		return
	_air_pose()
	v14_cloth.tick(avatar,absf(vertical),true,dt)
	_air_render_broom()
	if air_label and air_label.visible:
		var left:=air_rejoin.total-air_rejoin.t
		air_label.text="扫帚正在接近" if left<.54 else "扫帚正绕回来   ·   %.1f 秒" % left
	if is_instance_valid(gear_widget): gear_widget.hide()

func _setup_camera(dt:float,snap:=false) -> void:
	# Preserve user orbit, zoom and camera collision. Ease in a slightly
	# wider framing while the broom peels away, then follow the rider down.
	if is_instance_valid(cam): cam.fov-=air_lens
	super._setup_camera(dt,snap)
	if not is_instance_valid(cam): return
	var weight:=0.
	if air_rejoin.running and not inspection:
		var u:=air_rejoin.phase(air_rejoin.t)
		weight=smoothstep(.018,.14,u)*(1.-smoothstep(.74,.99,u))
		var guide:=air_rejoin.broom_position(air_rejoin.t)
		var look:=pos+Vector3.UP*1.05
		var delta:=guide-look
		var back:=cam.global_position-look
		var spread:=Vector2(delta.x,delta.z).length()
		var reach:=minf(13.,maxf(0.,spread-3.2)*.59)*weight
		if reach>.05 and back.length_squared()>.32:
			var old_eye:=cam.global_position
			var extend:=back.normalized()*reach
			# Widen the picture only through clear air. Do not overwrite
			# base view_pos; mouse steering and normal recovery stay intact.
			for i in range(1,9):
				var probe:=old_eye+extend*float(i)/8.
				if not _air_space(probe,.53): break
				cam.global_position=probe
		delta.y=clampf(delta.y,-1.15,1.15)
		var pull:=delta.limit_length(20.)*weight*.32
		if pull.length_squared()>.001: cam.look_at(look+pull,Vector3.UP)
	var desired:=weight*7.
	air_lens=desired if snap else lerpf(air_lens,desired,1.-exp(-dt*8.))
	cam.fov+=air_lens

func _start_air_rejoin(level:float) -> bool:
	var source:=avatar.get("broom") as Node3D
	var skeleton:=avatar.get("skeleton") as Skeleton3D
	if not is_instance_valid(source) or not is_instance_valid(skeleton) or not avatar.get("using_external"):
		return false
	if not source.visible or not _air_build_copy(source): return false
	var flat:=Vector3(planar.x,0.,planar.z)
	var heading:=flat.normalized() if flat.length()>1.2 else -avatar.global_basis.z
	heading.y=0.
	heading=heading.normalized()
	if heading.length_squared()<.8: heading=Vector3.FORWARD
	var drift:=flat.limit_length(15.)*.35
	var rest:=source.global_transform
	var preferred_radius:=clampf(7.2+.73*sqrt(maxf(0.,pos.y-level)),9.0,27.)
	var destination_ok:=false
	for shift:Vector3 in [drift,drift*.32,Vector3.ZERO]:
		var dst:=pos+shift
		var bottom:=v7_ground(dst.x,dst.z,pos.y)
		if pos.y-bottom<RETURN_FLOW.MINIMUM or absf(bottom-level)>6.3: continue
		air_rejoin.stage(pos,shift,heading,bottom,rest)
		if not _air_rider_clear(): continue
		air_floor=bottom
		destination_ok=true
		break
	if not destination_ok: return false
	var route:=false
	for ratio:float in [1.,.76,.57]:
		for side:float in [1.,-1.]:
			air_rejoin.configure(preferred_radius*ratio,side)
			if _air_broom_clear():
				route=true
				break
		if route: break
	if not route: return false
	air_rejoin.running=true
	air_detaches+=1
	air_output_prev=rest.origin
	air_max_separation=0.
	air_peak_fall=0.
	air_native=source
	air_broom.global_transform=rest
	air_broom.show()
	if is_instance_valid(air_glints):
		air_glints.restart()
		air_glints.emitting=true
	air_native.hide()
	_v22_bind_joints(skeleton)
	v13_steering.reset()
	v13_velocity=Vector3.ZERO
	return true

func _air_space(p:Vector3,margin:float) -> bool:
	if p.y<v7_ground(p.x,p.z,p.y)+margin: return false
	if v7_wall(p): return false
	return _touch_horizontal(p).distance_squared_to(p)<.0012

func _air_rider_clear() -> bool:
	var n:=clampi(ceili(air_rejoin.height/.92),14,192)
	for i in range(n+1):
		var p:=air_rejoin.fall_position(air_rejoin.total*float(i)/n)
		if not _air_space(p,1.24): return false
	return true

func _air_broom_clear() -> bool:
	var n:=clampi(ceili((TAU*air_rejoin.radius+air_rejoin.height)/1.15),28,238)
	for i in range(n+1):
		var seconds:=air_rejoin.total*float(i)/n
		var u:=air_rejoin.phase(seconds)
		var handoff:=smoothstep(.79,1.,u)
		var seat:=air_rejoin.fall_position(seconds)+air_rejoin.seat_offset
		var p:=air_rejoin.broom_position(seconds).lerp(seat,handoff)
		if not _air_space(p,.73): return false
		var front:Vector3=-air_rejoin.broom_basis(seconds).slerp(air_rejoin.start_basis,handoff).z
		if not _air_space(p+front*.94,.56) or not _air_space(p-front*1.02,.54): return false
	return true

func _air_build_copy(src:Node3D) -> bool:
	if is_instance_valid(air_broom): return true
	var branches:=src.find_children("*","MeshInstance3D",true,false)
	if branches.is_empty(): return false
	air_broom=Node3D.new()
	air_broom.name="Broom · free orbit"
	add_child(air_broom)
	var inv:=src.global_transform.affine_inverse()
	for branch in branches:
		var m:=branch as MeshInstance3D
		if not m or not m.mesh: continue
		var copy:=MeshInstance3D.new()
		copy.mesh=m.mesh
		copy.material_override=m.material_override
		copy.cast_shadow=m.cast_shadow
		for i in m.mesh.get_surface_count():
			copy.set_surface_override_material(i,m.get_surface_override_material(i))
		air_broom.add_child(copy)
		copy.transform=inv*m.global_transform
	if air_broom.get_child_count()==0:
		air_broom.queue_free()
		air_broom=null
		return false
	_air_make_glints()
	air_broom.hide()
	return true

func _air_make_glints() -> void:
	# A short trace lets the player track the small broom against a forest
	# or dark city. The ordinary broom and its own wind dust stay untouched.
	air_glints=CPUParticles3D.new()
	air_glints.name="Faint sweep glints"
	air_glints.emitting=false
	air_glints.amount=45
	air_glints.lifetime=.50
	air_glints.local_coords=false
	air_glints.direction=Vector3.BACK
	air_glints.spread=30.
	air_glints.gravity=Vector3(0.,-.24,0.)
	air_glints.initial_velocity_min=.19
	air_glints.initial_velocity_max=.64
	air_glints.scale_amount_min=.59
	air_glints.scale_amount_max=1.40
	air_glints.position=Vector3(0.,.08,.83)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var bead:=SphereMesh.new()
	bead.radius=.042
	bead.height=.084
	bead.radial_segments=5
	bead.rings=2
	bead.material=mat
	air_glints.mesh=bead
	air_glints.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.30,1.])
	ramp.colors=PackedColorArray([Color(.99,.92,.67,.81),Color(.94,.81,.58,.56),Color(.67,.57,.80,0.)])
	air_glints.color_ramp=ramp
	air_broom.add_child(air_glints)

func _air_render_broom() -> void:
	if not is_instance_valid(air_native) or not is_instance_valid(air_broom): return
	var seconds:=air_rejoin.t
	var u:=air_rejoin.phase(seconds)
	var mesh_point:=air_rejoin.broom_position(seconds)
	var home:=air_native.global_transform
	var handoff:=smoothstep(.79,1.,u)
	var curve:=mesh_point.lerp(home.origin,handoff)
	var orient:=air_rejoin.broom_basis(seconds).slerp(home.basis.orthonormalized(),handoff)
	air_broom.global_transform=Transform3D(orient,curve)
	air_output_prev=curve
	air_native.hide()
	air_max_separation=maxf(air_max_separation,curve.distance_to(home.origin))

func _end_air_rejoin(early:bool,notify_user:bool) -> void:
	air_rejoin.running=false
	air_rejoin.ready_to_catch=false
	v14_cloth.fit_detached=false
	if air_label: air_label.hide()
	if is_instance_valid(air_glints): air_glints.emitting=false
	if is_instance_valid(air_broom): air_broom.hide()
	if is_instance_valid(air_native): air_native.visible=flying
	vertical=0.
	planar=Vector3.ZERO
	v13_steering.reset()
	v13_velocity=Vector3.ZERO
	if early:
		air_cutoffs+=1
		if notify_user: _notify("扫帚提前接回 · 前方地形挡住了路线")
		return
	air_catches+=1
	air_return_frame=Engine.get_physics_frames()
	if notify_user:
		if float(land.terrain_height(pos.x,pos.z))<-.30 and v7_special_floor(pos.x,pos.z,pos.y)<.33:
			_notify("扫帚接住了 · 飞到岸上再按 F 落地")
		else:
			_notify("扫帚接住了 · 再按 F 落地")
	if has_method("_chime"): _chime()

func _v22_bind_joints(skeleton:Skeleton3D) -> void:
	air_skel=skeleton
	air_joint.clear()
	for tag in ARMATURE_TAGS:
		air_joint[tag]=skeleton.find_bone(tag)

func _air_pose() -> void:
	var sk:=avatar.get("skeleton") as Skeleton3D
	if not is_instance_valid(sk): return
	if sk!=air_skel: _v22_bind_joints(sk)
	var mix:=air_rejoin.pose_weight()
	if mix<.0002: return
	var u:=air_rejoin.phase(air_rejoin.t)
	var flutter:=sin(air_rejoin.t*5.1)
	var strong:=smoothstep(2.,23.,-vertical)
	var face:=.055+(.19-.11*strong)*sin(PI*u)
	_air_bone("Pelvis",Vector3(.07+.065*strong,0.,.042*flutter),mix)
	_air_bone("Spine",Vector3(.075+.12*strong,0.,-.043*flutter),mix)
	_air_bone("Mid",Vector3(.051+.028*strong,0.,-.019*flutter),mix)
	_air_bone("Chest",Vector3(-.02,.018*flutter,0.),mix)
	_air_bone("Neck",Vector3(face,0.,-.021*flutter),mix)
	_air_bone("Head",Vector3(face*.54,.041*flutter,0.),mix*.74)
	for side in [-1.,1.]:
		var s:=float(side)
		var tag:="L" if s<0. else "R"
		var wave:=sin(air_rejoin.t*4.62+s*.78)
		_air_bone("Upper"+tag,Vector3(.15+.18*strong+.035*wave,.026*s,s*(.32+.29*strong+.038*wave)),mix)
		_air_bone("Fore"+tag,Vector3(-.28+.07*wave,.048*s,-s*.083),mix)
		_air_bone("Wrist"+tag,Vector3(.045,.045*s,.045*s),mix)
		_air_bone("Thigh"+tag,Vector3(-.12-.26*strong+s*.12+.051*wave,0.,s*(.05+.093*strong)),mix)
		_air_bone("Shin"+tag,Vector3(-.33-.29*strong-.13*s+.038*wave,0.,0.),mix)
		_air_bone("Boot"+tag,Vector3(.095+.14*strong,0.,-.034*s),mix)
	_air_bone("Coat",Vector3(-.34-.66*strong-.08*flutter,.046*flutter,.034*flutter),mix)
	_air_bone("Pleat",Vector3(.17+.25*strong,.027*flutter,0.),mix)
	_air_bone("HairTip",Vector3(-.23-.54*strong-.07*flutter,.023*flutter,0.),mix)
	if wardrobe.loaded: wardrobe.apply_pose(avatar)

func _air_bone(name:String,rot:Vector3,amount:float) -> void:
	var id:int=air_joint.get(name,-1)
	if id<0: return
	var rest:=air_skel.get_bone_pose_rotation(id)
	air_skel.set_bone_pose_rotation(id,rest.slerp(Quaternion.from_euler(rot),amount))
