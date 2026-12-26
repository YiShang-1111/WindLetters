extends Node3D
var game:Variant
var fabric:ShaderMaterial
var gesso:ShaderMaterial
var shopfill:Array[OmniLight3D]=[]
var lamps:Array[OmniLight3D]=[]
var seeds:Array[CPUParticles3D]=[]
func build(g:Variant)->void:
	game=g
	prepare03()
	activity12()
	var relief17:=FileAccess.get_file_as_bytes("res://ranges17.bin")
	assert(relief17.size()==3072*256*4)
	var relief_image:=Image.create_from_data(3072,256,false,Image.FORMAT_RGBA8,relief17)
	relief_image.generate_mipmaps()
	g.sky_mat.set_shader_parameter("ranges17",ImageTexture.create_from_image(relief_image))
	var samples:=FileAccess.get_file_as_bytes("res://vs06_air.bin")
	if samples.size()==2560*448*3:
		var air06:=Image.create_from_data(2560,448,false,Image.FORMAT_RGB8,samples)
		air06.generate_mipmaps()
		g.sky_mat.set_shader_parameter("air_field06",ImageTexture.create_from_image(air06))
	else:push_error("Atmospheric field missing")
	var kit:=g.find_child("LanternWalk",true,false) as MeshInstance3D
	if not kit:
		push_error("LanternWalk missing")
		return
	fabric=kit.material_override as ShaderMaterial
	gesso=g.v7_wonders.get_node("EastLimewash").material_override as ShaderMaterial
	var pigment14:=preload("res://pigment14.gd").obtain(g)
	gesso.set_shader_parameter("pigment14",pigment14)
	for pavement in receivers:
		if pavement!=receivers[0]:pavement.set_shader_parameter("pigment14",pigment14)
	gesso.set_shader_parameter("tree_bounce",receivers[0].get_shader_parameter("plaza_contact"))
	gesso.set_shader_parameter("paper",g.land._robetta_terrain_paint.get_shader_parameter("grain"))
	fabric.set_shader_parameter("paper",g.land._robetta_terrain_paint.get_shader_parameter("grain"))
	for anchor:Vector3 in kit.get_meta("displays"):
		var spill:=OmniLight3D.new()
		spill.light_color=Color("ffc07b")
		spill.omni_range=6.45
		spill.omni_attenuation=1.24
		spill.shadow_enabled=false
		add_child(spill)
		spill.global_position=anchor
		spill.visible=false
		shopfill.append(spill)
	for point:Vector3 in kit.get_meta("lanterns"):
		var lamp:=OmniLight3D.new()
		lamp.light_color=Color("92dfff")
		lamp.omni_range=5.8
		lamp.omni_attenuation=1.19
		add_child(lamp)
		lamp.global_position=point
		lamp.visible=false
		lamps.append(lamp)
	for point:Vector3 in [Vector3(54.,21.,50.),Vector3(55.,21.,81.),Vector3(72.,21.,55.),Vector3(68.,21.,79.)]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color("ffb2a2") if point.z>65. else Color("ffdbbb")
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		var petal:=SphereMesh.new()
		petal.height=.021
		petal.radius=.062
		petal.radial_segments=5
		petal.rings=2
		petal.material=m
		var pool:=CPUParticles3D.new()
		pool.mesh=petal
		pool.amount=28
		pool.lifetime=6.
		pool.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		pool.emission_box_extents=Vector3(2.6,.39,2.)
		pool.direction=Vector3(-1.,-.34,.28)
		pool.spread=18.
		pool.gravity=Vector3(-.13,-.17,.037)
		pool.initial_velocity_min=.48
		pool.initial_velocity_max=1.19
		pool.angular_velocity_max=140.
		pool.angular_velocity_min=-90.
		pool.scale_amount_min=.45
		pool.scale_amount_max=1.18
		pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		pool.global_position=point
		pool.emitting=false
		seeds.append(pool)
func _physics_process(_dt:float):
	if not fabric:return
	var p:Vector3=game.pos
	var lane:=Vector2(clampf(p.x,7.,83.),66.)
	var w:float=(1.-smoothstep(18.,43.,Vector2(p.x,p.z).distance_to(lane)))*(1.-smoothstep(34.,72.,p.y))
	if not game.painted_light or not game.started:w=0.
	game.set_meta("east_weight",w)
	# Visual coverage is independent of street-only controls and gameplay.
	var ring16:=1.-smoothstep(55.,78.,Vector2(p.x,p.z-66.).length())
	var lane16:=1.-smoothstep(19.,36.,Vector2(p.x-clampf(p.x,35.,102.),p.z-66.).length())
	var lift16:=1.-smoothstep(34.,72.,p.y)
	var area16:float=maxf(ring16,lane16)*lift16 if game.painted_light and game.started else 0.
	game.set_meta("light16",area16)
	# The panorama belongs to the sky. Keep the existing street mask for
	# atmospheric grading and portrait light only.
	var active09:bool=game.painted_light and game.started
	var local06:float=(1.-smoothstep(18.,43.,Vector2(p.x,p.z).distance_to(lane)))*(1.-smoothstep(68.,118.,p.y))
	game.sky_mat.set_shader_parameter("skyline06",1. if active09 else 0.)
	game.set_meta("view06",local06 if active09 else 0.)
	game.grade_fill.set_shader_parameter("plaza",area16)
	game.sky_mat.set_shader_parameter("plaza",w)
	var time:Vector3=game.visual_mix
	update03(p,area16,time)
	animate12(p,time)
	fabric.set_shader_parameter("hour",time)
	gesso.set_shader_parameter("hours",time)
	gesso.set_shader_parameter("paint_mix",1. if game.painted_light else 0.)
	var spill_dir:=Vector3.ZERO
	var spill_level:=0.
	for spill in shopfill:
		var intensity:=w*(time.z+.45*time.y)*(1.-smoothstep(19.,33.,spill.global_position.distance_to(p)))
		spill.visible=intensity>.01 and not game.weather.simple
		spill.light_energy=intensity*1.91
		if spill.visible:
			var delta:=spill.global_position-p-Vector3.UP*1.24
			var flux:=intensity*(1.-smoothstep(1.35,5.4,delta.length()))
			spill_dir+=delta.normalized()*flux
			spill_level+=flux
	if spill_level>.001:spill_dir/=spill_level
	game.set_meta("arcade_bounce",Vector4(spill_dir.x,spill_dir.y,spill_dir.z,minf(1.,spill_level)))
	fabric.set_shader_parameter("breeze",1.+game.v16_climate.climate.y)
	for light in lamps:
		var power:=w*(time.z+.54*time.y)*(1.-smoothstep(24.,51.,light.global_position.distance_to(p)))
		light.visible=power>.01 and not game.weather.simple
		light.light_energy=power*1.61
	for pool in seeds:
		pool.emitting=w>.1 and not game.weather.simple and game.v16_climate.climate.y<.3


var receivers:Array[ShaderMaterial]=[]
var shoes03:=PackedInt32Array()
var rig03:Skeleton3D
var last03:=Vector4(-9.,0.,0.,0.)
var stepping03:=false
func prepare03()->void:
	var field:=FileAccess.get_file_as_bytes("res://vs03_coverage.bin")
	if field.size()!=1024*640*3:
		push_error("Street coverage map has wrong size")
		return
	var mask:=Image.create_from_data(1024,640,false,Image.FORMAT_RGB8,field)
	mask.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(mask)
	var raw16:=FileAccess.get_file_as_bytes("res://canopy16.bin")
	assert(raw16.size()==1536*1152*4)
	var image16:=Image.create_from_data(1536,1152,false,Image.FORMAT_RGBA8,raw16)
	image16.generate_mipmaps()
	var tree16:=ImageTexture.create_from_image(image16)
	var pigment16:=preload("res://pigment14.gd").obtain(game)
	game.set_meta("canopy16",tree16)
	game.set_meta("speckle16",pigment16)
	var ground:ShaderMaterial=game.land._robetta_terrain_paint
	receivers.append(ground)
	for label in ["R315_PiazzaStone","R37_EastCobbles","R3_01_Roads"]:
		var pavement:MeshInstance3D=game.v7_wonders.get_node_or_null(label)
		if pavement and pavement.material_override is ShaderMaterial:
			receivers.append(pavement.material_override as ShaderMaterial)
	for mat in receivers:
		mat.set_shader_parameter("plaza_contact",texture)
		mat.set_shader_parameter("canopy16",tree16)
		mat.set_shader_parameter("speckle16",pigment16)
func update03(p:Vector3,w:float,hours:Vector3)->void:
	var sun_dir:Vector3=game.sun.global_basis.z
	var ray:=Vector2(sun_dir.x,sun_dir.z)*5.07/maxf(.28,sun_dir.y)
	var key:=Vector4(ray.x,ray.y,hours.x*(1.-smoothstep(.12,.73,float(game.v16_climate.climate.y))),w)
	if not key.is_equal_approx(last03):
		for mat in receivers:mat.set_shader_parameter("plaza_key",key)
		last03=key
	var contact:bool=w>.001 and absf(p.y-16.)<1.04 and not game.flying and not game.inspection and not game.air_rejoin.running
	var summer:bool=game.wardrobe.loaded and game.wardrobe.chosen==1
	if contact:
		var sk:Skeleton3D=game.wardrobe.rig if summer else game.avatar.get("skeleton")
		if sk!=rig03:
			rig03=sk
			shoes03.clear()
			if is_instance_valid(sk):
				for id in [&"BootL",&"BootR"]:shoes03.append(sk.find_bone(id))
		contact=is_instance_valid(sk) and shoes03.size()==2 and not shoes03.has(-1)
	if contact:
		var height:float=game.v7_ground(p.x,p.z,p.y)
		var boot_depth:=.1212 if summer else .08335
		var sample:=Vector4.ZERO
		var feet:Array[Vector4]=[]
		for j in 2:
			var b:=rig03.global_transform*rig03.get_bone_global_pose(shoes03[j])
			var centre:=b.origin-b.basis.y*boot_depth
			var heel:=centre+b.basis.z*(.0545 if summer else .051)
			var toe:=centre-b.basis.z*(.119 if summer else .132)
			feet.append(Vector4(heel.x,heel.z,toe.x,toe.z))
			sample[2*j]=maxf(0.,heel.y-height)
			sample[2*j+1]=maxf(0.,toe.y-height)
		var anchor:=Vector4(p.x,p.z,height,w)
		for mat in receivers:
			mat.set_shader_parameter("plaza_step",anchor)
			mat.set_shader_parameter("plaza_lift",sample)
			mat.set_shader_parameter("plaza_left",feet[0])
			mat.set_shader_parameter("plaza_right",feet[1])
	elif stepping03:
		for mat in receivers:mat.set_shader_parameter("plaza_step",Vector4.ZERO)
	stepping03=contact
var flock12:Node3D
var wing12:ShaderMaterial
var smoke12:Array[CPUParticles3D]=[]
func activity12():
	flock12=Node3D.new()
	flock12.name="FountainSwallows"
	add_child(flock12)
	wing12=ShaderMaterial.new()
	wing12.shader=preload("res://swallows12.gdshader")
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.,1.]:
		var a:=Vector3(.05*side,0.,-.126)
		var b:=Vector3(.053*side,.012,.114)
		var c:=Vector3(.256*side,.074,-.083)
		var d:=Vector3(.235*side,.035,.06)
		var e:=Vector3(.51*side,.008,.19)
		var front:=Vector3(0.,.025,-.247)
		var spine:=Vector3(0.,.081,-.067)
		var tail:=Vector3(.115*side,-.012,.36)
		for v:Vector3 in [a,b,c,c,b,d,d,e,c,b,tail,Vector3(0.,0.,.114),front,spine,a,a,spine,b,spine,b,Vector3(0.,0.,.134),front,a,Vector3(0.,-.041,.06),a,b,Vector3(0.,-.041,.06)]:
			st.set_uv(Vector2(absf(v.x),v.y))
			st.add_vertex(v)
	var mesh:=st.commit()
	for i in 7:
		var bird:=MeshInstance3D.new()
		bird.mesh=mesh
		bird.material_override=wing12
		bird.position=Vector3((1. if i%2 else -1.)*(i*.612),sin(i*3.8)*.78,i*1.14)
		bird.scale=Vector3.ONE*(1.15+.26*sin(i*2.15))
		bird.extra_cull_margin=.6
		flock12.add_child(bird)
	var vapor:=ShaderMaterial.new()
	vapor.shader=preload("res://steam12.gdshader")
	for at:Vector3 in [Vector3(61,38.91,47.38),Vector3(71.05,41.93,84.36)]:
		var pool:=CPUParticles3D.new()
		var puff:=QuadMesh.new()
		puff.size=Vector2(2.86,2.86)
		puff.material=vapor
		pool.mesh=puff
		pool.amount=22
		pool.lifetime=4.9
		pool.preprocess=4.6
		pool.local_coords=false
		pool.direction=Vector3.UP
		pool.initial_velocity_min=.81
		pool.initial_velocity_max=1.18
		pool.spread=9.
		pool.gravity=Vector3(.35,.18,0.)
		pool.scale_amount_curve=Curve.new()
		pool.scale_amount_curve.add_point(Vector2(0.,.229))
		pool.scale_amount_curve.add_point(Vector2(1.,1.54))
		pool.color_ramp=Gradient.new()
		pool.color_ramp.colors=PackedColorArray([Color(1.,1.,1.,.73),Color(1.,1.,1.,.0)])
		pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		pool.global_position=at
		smoke12.append(pool)
func animate12(p:Vector3,light:Vector3):
	var wind:Vector3=game.air_field.incident
	var t:float=game.air_field.seconds
	var motion:=Vector3(wind.x,wind.z,t)
	fabric.set_shader_parameter("wind12",motion)
	game.set_meta("sway16",motion)
	var aim15:Vector3=game.pos
	var show15:bool=game.started and not game.inspection and not game.map_open and game.cam.global_position.distance_to(aim15)<13.
	fabric.set_shader_parameter("focus15",Vector4(aim15.x,aim15.y+1.12,aim15.z,1.) if show15 else Vector4.ZERO)
	for mat in receivers:mat.set_shader_parameter("wind12",motion)
	var rain:float=game.v16_climate.climate.y
	var near:=p.distance_to(Vector3(44,21,66))<152.
	flock12.visible=near and rain<.47 and light.z<.54 and game.started
	if flock12.visible:
		var phase:=t*.363
		var height:=27.1+3.28*sin(phase*2.+.8)
		flock12.position=Vector3(26.+37.*sin(phase),height,66.+8.3*cos(phase))
		flock12.rotation.y=atan2(-37.*cos(phase),8.3*sin(phase))
		flock12.rotation.z=.54*pow(absf(sin(phase)),6.)
		wing12.set_shader_parameter("clock12",t)
		wing12.set_shader_parameter("light12",light)
	for pool in smoke12:
		pool.emitting=near and game.started and not game.weather.simple
		if pool.emitting:
			pool.gravity=wind*.223+Vector3.UP*.135
			pool.color=Color("fff5e8").lerp(Color("897f9d"),light.z)
	for pool in seeds:
		pool.gravity=wind*.213+Vector3.DOWN*.261
		pool.direction=wind.normalized()+Vector3.DOWN*.51
