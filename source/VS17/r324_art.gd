extends Node3D
## Coastal light. The clock, input, player camera and all four weather modes
## remain owned by the game. This pass never advances the world on its own.
var _game:Variant
var _phase:= -1.
var _air:=Color.TRANSPARENT
var front:=0.
var canopy09:Array[MultiMeshInstance3D]=[]
var canopy_mode09:=-1
const STRATA:=preload("res://r324_art_ground.gdshader")

func build(game:Node3D)->void:
	name="R324_Bay"
	_game=game
	var ground:ShaderMaterial=game.land._robetta_terrain_paint
	var grain:Texture2D=ground.get_shader_parameter("grain")
	var weather:Texture2D=ground.get_shader_parameter("v16_sky_field")
	var layer:=FileAccess.get_file_as_bytes("res://r324_art_strata.bin")
	if layer.size()==1089*1089*3:
		var relief:=Image.create_from_data(1089,1089,false,Image.FORMAT_RGB8,layer)
		relief.generate_mipmaps()
		ground.shader=STRATA
		ground.set_shader_parameter("grain",grain)
		ground.set_shader_parameter("strata",ImageTexture.create_from_image(relief))
		ground.set_shader_parameter("v16_sky_field",weather)
	# An uncommitted natural cycle starts with dry morning air, not a manual
	# override. Let H, V, T and pre-existing choices continue untouched.
	var c:Variant=game.v16_climate
	if c.manual==-1 and c.weather_time<1.:
		c.weather_time=72.
		c.climate=c.MODES[0]
		c.current=0
		c._update_in=0.
	front=smoothstep(.60,.925,float(c.climate.x))
	game.weather.material.set_shader_parameter("bay_front",front)
	_orchard()
	_headlands()
	_dress_wall(game,grain)
	var heath:=preload("res://r326_heath.gd").new()
	add_child(heath)
	heath.build(game)
	var woods:=preload("res://t03_valley.gd").new()
	add_child(woods)
	woods.build(game,ground,grain)
	# Only the woody batches. Leave grasses, ground cover and distant ridges out.
	for group in [self,heath,woods]:
		for child in group.get_children():
			if not child is MultiMeshInstance3D:continue
			var key:=String(child.name)
			if key.begins_with("Orchard_") or (key.begins_with("Lea_") and key.get_slice("_",1).to_int()<3) or (key.begins_with("Wood_") and key.get_slice("_",1).to_int()<5):
				canopy09.append(child)
	_canopy09()

func _canopy09()->void:
	var mode:=int(_game.painted_light and not _game.weather.simple)
	if mode==canopy_mode09:return
	canopy_mode09=mode
	for tree in canopy09:
		tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mode==1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _physics_process(_dt:float)->void:
	var g:Variant=_game
	if not is_instance_valid(g) or not g._written:return
	_canopy09()
	var climate:Variant=g.v16_climate
	if _phase==climate._phase:return
	g.sun.shadow_opacity=1.
	_phase=climate._phase
	var field:Vector3=climate.climate
	# In dry air the old low-lying valley bank has evaporated. The two true
	# traversable cumulus volumes and their CPU/GPU density remain independent.
	var next:=smoothstep(.60,.925,field.x)
	if not is_equal_approx(front,next):
		front=next
		g.weather.material.set_shader_parameter("bay_front",front)
	var e:Environment=g.env
	var hours:Vector3=g.visual_mix
	var air:=e.fog_light_color
	if g.painted_light:
		var body_density:=maxf(float(g.v16_cloud.camera_density),float(g.v16_cloud.player_density))
		var fogged:=maxf(body_density,front*float(g.local_veil))
		var dry:float=(1.-smoothstep(.625,.898,field.x))*(1.-smoothstep(.04,.34,fogged))
		if dry>.0001:
			# Depth fog is kept, but the forecourt stays clear. The
			# far cape is cooler and softer than houses at the same sun angle.
			e.fog_depth_begin=lerpf(e.fog_depth_begin,89.,dry)
			e.fog_depth_end=lerpf(e.fog_depth_end,2920.-634.*hours.y-245.*hours.z,dry)
			e.fog_depth_curve=lerpf(e.fog_depth_curve,1.52-.18*hours.y,dry)
			e.fog_aerial_perspective=lerpf(e.fog_aerial_perspective,(.42*hours.x+.19*hours.y+.18*hours.z),dry)
			air=air.lerp(Color("a7cae6"),hours.x*.92*dry)
			e.fog_light_color=air
		# Keep pale stone within range while letting diffuse blues into shadow.
		var sun:DirectionalLight3D=g.sun
		sun.light_energy*=1.-(.152*hours.x+.038*hours.y)*(1.-.66*field.y)
		e.ambient_light_color=e.ambient_light_color.lerp(Color("b7cdf6"),.22*hours.x)
		e.ambient_light_energy*=1.+.035*hours.x
		e.tonemap_exposure*=1.-.042*hours.x
	if g.painted_light:
		var plaza:float=g.get_meta("light16",0.)*(1.-smoothstep(.13,.63,field.y))
		if plaza>.0001:
			e.fog_depth_begin=lerpf(e.fog_depth_begin,25.,plaza)
			e.fog_depth_end=lerpf(e.fog_depth_end,550.+hours.y*42.+hours.z*135.,plaza)
			e.fog_depth_curve=lerpf(e.fog_depth_curve,1.056+.024*hours.z,plaza)
			e.fog_light_color=e.fog_light_color.lerp(Color("9dcfee"),.85*hours.x*plaza)
			e.ambient_light_color=e.ambient_light_color.lerp(Color("afc5ec"),.89*hours.x*plaza)
			e.ambient_light_energy*=1.+.113*hours.x*plaza
			sun_adjust(g.sun,hours,plaza)
		# Match the far roof silhouettes to the haze without changing local cloud interiors.
		var city17:=1.-smoothstep(351.,601.,Vector2(g.pos.x,g.pos.z-66.).length())
		var lift17:=smoothstep(24.,58.,float(g.pos.y))*(1.-smoothstep(78.,198.,float(g.pos.y)))
		var panorama:float=maxf(g.get_meta("view06",0.),city17*lift17*.81)*(1.-smoothstep(.55,.85,field.x))*(1.-hours.z)
		if panorama>.0001:
			e.fog_depth_begin=lerpf(e.fog_depth_begin,31.,panorama)
			e.fog_depth_end=lerpf(e.fog_depth_end,1190.-hours.y*237.,panorama)
			e.fog_depth_curve=lerpf(e.fog_depth_curve,1.186,panorama)
			e.fog_aerial_perspective=lerpf(e.fog_aerial_perspective,.29-.14*hours.y,panorama)
			e.fog_light_color=e.fog_light_color.lerp(Color("9ccde5").lerp(Color("e6ad9c"),hours.y),panorama*.81)
			air=air.lerp(e.fog_light_color,panorama)
	air.a=1.
	if _air!=air:
		_air=air
		g.sky_mat.set_shader_parameter("bay_air",air)

func _orchard_shape(kind:int)->ArrayMesh:
	# A leaning stem, a shaded bell and an asymmetrical upper crown. Shared
	# indexed geometry and per-instance warmth, rather than textured planes.
	var v:=PackedVector3Array()
	var c:=PackedColorArray()
	var n:=PackedVector3Array()
	var ids:=PackedInt32Array()
	var rng:=RandomNumberGenerator.new()
	rng.seed=8234+kind
	var timber:=Color("665647").srgb_to_linear()
	for j in 2:
		for i in 5:
			var a:=TAU*i/5.
			var radial:=Vector3(cos(a),0.,sin(a))
			v.append(radial*(.078-.038*j)+Vector3(.11*j,-.17+.73*j,-.055*j))
			c.append(timber)
			n.append(radial)
	for i in 5:
		var r:=(i+1)%5
		ids.append_array(PackedInt32Array([i,r,i+5,r,r+5,i+5]))
	var autumn:Color=[Color("4c7e51"),Color("668946"),Color("417454")][kind]
	var upper:Color=[Color("83a956"),Color("99b557"),Color("78a45e")][kind]
	var span:=7
	var start:=v.size()
	for j in 3:
		for i in span:
			var a:=TAU*i/float(span)+.28*j
			var r:float=[.67,1.,.68][j]*rng.randf_range(.75,1.16)
			var h:float=[.285,.549,.835][j]+rng.randf_range(-.067,.058)
			var tip:float=.11*kind*(h-.2)
			var p:=Vector3(r*cos(a)+tip,h,r*sin(a)-tip*.44)
			v.append(p)
			n.append(Vector3(p.x,(h-.46)*2.35,p.z).normalized())
			var tint:Color=autumn.lerp(upper,j*.38+rng.randf_range(0.,.18))*[.62,.92,1.][j]
			tint.a=1.
			c.append(tint.srgb_to_linear())
	var crown:=v.size()
	v.append(Vector3(.09*(kind+1),1.05,-.12))
	n.append(Vector3.UP)
	c.append(upper.srgb_to_linear())
	v.append(Vector3(.04,.246,-.035))
	n.append(Vector3.DOWN)
	c.append(Color("304e38").srgb_to_linear())
	for i in span:
		var a:=start+i
		var b:=start+(i+1)%span
		ids.append_array(PackedInt32Array([b,a,crown+1,a+span*2,b+span*2,crown]))
		for j in 2:
			var f:=a+span*j
			var t:=b+span*j
			ids.append_array(PackedInt32Array([f,t,f+span,t,t+span,f+span]))
	var surf:=[]
	surf.resize(Mesh.ARRAY_MAX)
	surf[Mesh.ARRAY_VERTEX]=v
	surf[Mesh.ARRAY_COLOR]=c
	surf[Mesh.ARRAY_NORMAL]=n
	surf[Mesh.ARRAY_INDEX]=ids
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surf)
	return mesh

func _orchard()->void:
	var samples:=FileAccess.get_file_as_bytes("res://r324_art_trees.bin").to_float32_array()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1.
	mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var data:={}
	for offset in range(0,samples.size(),7):
		var x:=samples[offset]
		var y:=samples[offset+1]
		var z:=samples[offset+2]
		var scale_r:=samples[offset+3]
		var scale_h:=samples[offset+4]
		var yaw:=samples[offset+5]
		var kind:=mini(2,int(samples[offset+6]*3.))
		var key:=(0 if x<0. else 3)+(0 if z< -330. else (6 if z<70. else 12))+kind
		if not data.has(key):data[key]=PackedFloat32Array()
		var m:=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(scale_r,scale_h,scale_r*(.77+.14*sin(yaw)))),Vector3(x,y,z))
		data[key].append_array(PackedFloat32Array([m.basis.x.x,m.basis.y.x,m.basis.z.x,x,m.basis.x.y,m.basis.y.y,m.basis.z.y,y,m.basis.x.z,m.basis.y.z,m.basis.z.z,z]))
	var trunks:=[_orchard_shape(0),_orchard_shape(1),_orchard_shape(2)]
	for key in data:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=trunks[key%3]
		mm.instance_count=int(data[key].size()/12)
		mm.buffer=data[key]
		var trees:=MultiMeshInstance3D.new()
		trees.name="Orchard_%02d"%key
		trees.multimesh=mm
		trees.material_override=mat
		trees.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trees)

func _dress_wall(game:Variant,grain:Texture2D)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://r324_art_masonry.gdshader")
	mat.set_shader_parameter("brush",grain)
	var paving:ShaderMaterial=mat.duplicate()
	paving.set_shader_parameter("promenade",true)
	for layer in ["R3_01_Defences","R3_01_WaterBridges","R3_08_Upper_Arcades","R3_01_Roads"]:
		var part:=game.v7_wonders.get_node_or_null(layer) as MeshInstance3D
		if not part:continue
		var dye:ShaderMaterial=paving if layer=="R3_01_Roads" else mat
		part.material_override=dye
		for item in part.get_children():
			if item is MeshInstance3D and item.name.begins_with("Sightline_"):item.material_override=dye
	var ring:Variant=game.get_node_or_null("R323_CurtainAndCrossings")
	if is_instance_valid(ring) and is_instance_valid(ring.mat):
		ring.mat.shader=preload("res://r324_art_glaze.gdshader")

func _headlands()->void:
	var raw:=FileAccess.get_file_as_bytes("res://r324_art_headlands.bin")
	var count:=raw.decode_u32(0)
	var pack:=[]
	pack.resize(Mesh.ARRAY_MAX)
	pack[Mesh.ARRAY_VERTEX]=raw.slice(4,4+count*12).to_vector3_array()
	pack[Mesh.ARRAY_NORMAL]=raw.slice(4+count*12,4+count*24).to_vector3_array()
	pack[Mesh.ARRAY_COLOR]=raw.slice(4+count*24,4+count*40).to_color_array()
	pack[Mesh.ARRAY_INDEX]=raw.slice(4+count*40).to_int32_array()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pack)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1.
	mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var item:=MeshInstance3D.new()
	item.name="Headlands"
	item.mesh=mesh
	item.material_override=mat
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)

func sun_adjust(key:DirectionalLight3D,t:Vector3,w:float)->void:
	key.light_energy*=1.+(.157*t.x+.093*t.y)*w
	key.light_color=key.light_color.lerp(Color("ffebc8"),w*.76*t.x)
	key.shadow_opacity=1.
