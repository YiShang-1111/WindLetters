extends Node3D
## Six local cumulus towers. Their volume is a weathered 3D relief, never a
## billboard or a screen-colour overlay. A shared small tile drives advection.
const CORE := Vector3(390,171,-75)
const SECOND := Vector3(-360,189,-220)
const CENTRES := [CORE,SECOND,Vector3(235,141,-259),Vector3(-197,159,-298),Vector3(-280,146,197),Vector3(254,162,300)]
const NAMES := ["Capital cumulus","Northwest anvil","East reef","North terrace","Western plume","South watch"]
# Each rising column has an individual crown. Mirroring is part of the sample transform.
const CROWN := [Vector2(0.,.12),Vector2(.05,-.20),Vector2(.36,.32),Vector2(.08,-.43),Vector2(.52,-.14),Vector2(.02,.28)]
const SCALE := [Vector3.ONE,Vector3(-.63,.83,-.86),Vector3(-.82,.77,.63),Vector3(.72,.88,-.75),Vector3(.88,.64,-.74),Vector3(-.59,.97,.85)]
const SPAN := Vector3(244.,124.,166.)
const RISE := Vector3(0.,13.,0.)
const NX := 96
const NY := 48
const NZ := 64
const DIM := 48
const NORMAL := 29
const LITE := 15
const SUN := [Vector3(-.60,.73,.38),Vector3(-.82,.35,.44),Vector3(-.52,.48,-.71)]
const WHITE := [Color("fffefa"),Color("ffc68b"),Color("b7d4fb")]
const BLUE := [Color("749fce"),Color("73619a"),Color("2f4068")]
const CLOUD := preload("res://v16_volume.gdshader")
# Broad dark raft underneath, rising chambers, then trailing puffs. Intersecting
# volumes are united softly in the shared density map. Coordinates in metres.
const BILLOWS := [
	[Vector3(-4,-13,0), Vector3(102,16,59)],
	[Vector3(14,-6,2), Vector3(82,23,54)],
	[Vector3(-8,7,-7), Vector3(42,43,43)],
	[Vector3(-21,29,-8), Vector3(28,30,26)],
	[Vector3(-6,42,-14), Vector3(19,18,17)],
	[Vector3(-35,19,3), Vector3(25,25,26)],
	[Vector3(-28,3,27), Vector3(29,29,26)],
	[Vector3(13,0,24), Vector3(34,30,27)],
	[Vector3(24,13,11), Vector3(22,25,30)],
	[Vector3(42,1,-14), Vector3(25,30,27)],
	[Vector3(59,1,-26), Vector3(24,23,19)],
	[Vector3(64,-3,9), Vector3(23,21,27)],
	[Vector3(73,-6,17), Vector3(17,15,13)],
	[Vector3(90,-12,4), Vector3(18,12,18)],
	[Vector3(57,-13,37), Vector3(16,11,18)],
	[Vector3(19,-13,48), Vector3(30,14,17)],
	[Vector3(2,0,-34), Vector3(31,26,19)],
	[Vector3(-35,0,-30), Vector3(30,24,25)],
	[Vector3(-61,-5,-11), Vector3(31,27,33)],
	[Vector3(-58,8,-5), Vector3(17,18,19)],
	[Vector3(-66,-8,23), Vector3(25,16,16)],
	[Vector3(-89,-11,-16), Vector3(19,14,17)],
	[Vector3(-81,-12,-35), Vector3(18,11,14)],
	[Vector3(-8,-14,-51), Vector3(39,12,16)],
	[Vector3(2,-17,10),Vector3(32,18,38)],
	[Vector3(-53,-12,-13),Vector3(26,21,29)],
	[Vector3(-65,-17,19),Vector3(21,16,20)],
	[Vector3(54,-13,-18),Vector3(27,21,34)],
	[Vector3(-28,-15,38),Vector3(23,20,23)],
	[Vector3(36,-12,18),Vector3(21,23,23)],
	[Vector3(-13,49,-8),Vector3(16,15,16)],
	[Vector3(-1,42,3),Vector3(12,15,13)],
	[Vector3(-26,32,14),Vector3(16,18,17)],
	[Vector3(-44,27,-10),Vector3(18,18,21)],
	[Vector3(-46,13,19),Vector3(15,18,14)],
	[Vector3(-68,10,-15),Vector3(14,15,16)],
	[Vector3(40,25,-10),Vector3(13,14,15)],
	[Vector3(24,28,2),Vector3(14,15,13)],
	[Vector3(34,7,29),Vector3(19,20,15)],
	[Vector3(20,4,45),Vector3(14,15,14)],
	[Vector3(-18,6,44),Vector3(16,15,14)],
	[Vector3(-52,-6,42),Vector3(18,13,12)],
	[Vector3(-12,14,-40),Vector3(16,21,19)],
	[Vector3(42,-4,-43),Vector3(23,16,16)],
	[Vector3(71,7,-16),Vector3(15,15,16)]
]

var _bodies:Array[MeshInstance3D]=[]
var _materials:Array[ShaderMaterial]=[]
var _profile:=PackedFloat32Array()
var _mist:ImageTexture3D
var _swirl:ImageTexture3D
var _flow_layers:Array[PackedByteArray]=[]
var _built_us:=0
var _time:=0.
var _amount:=1.
var _hour:=-1
var _transport:=Vector3.ZERO
var _drift:=Vector3.ZERO
var camera_density:=0.
var player_density:=0.
var inside:=false
var visible_banks:=0
var shared_steps:=NORMAL

func stats()->Dictionary:
	return {"camera_density":camera_density,"player_density":player_density,
		"inside":inside,"visible_banks":visible_banks,"shared_steps":shared_steps,
		"amount":_amount,"time":_time,"build_us":_built_us}

func build()->void:
	if not _bodies.is_empty(): return
	var start:=Time.get_ticks_usec()
	_mist=_shape_map()
	_swirl=_turbulence()
	for i in CENTRES.size():
		var mat:=ShaderMaterial.new()
		mat.shader=CLOUD
		mat.set_shader_parameter("sculpt",_mist)
		mat.set_shader_parameter("curl",_swirl)
		var center:Vector3=CENTRES[i]+RISE*SCALE[i]
		var extent:Vector3=SPAN*SCALE[i]
		mat.set_shader_parameter("center",center)
		mat.set_shader_parameter("inv_extent",Vector3.ONE/extent)
		mat.set_shader_parameter("half_box",extent.abs()*.5)
		var shell:=BoxMesh.new()
		shell.size=extent.abs()
		var bank:=MeshInstance3D.new()
		bank.mesh=shell
		bank.name=NAMES[i]
		mat.set_shader_parameter("crown",CROWN[i])
		bank.position=center
		bank.material_override=mat
		bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bank)
		_bodies.append(bank)
		_materials.append(mat)
	_built_us=Time.get_ticks_usec()-start

func update_view(camera:Camera3D,pos:Vector3,day:int,amount:float,lightweight:bool,dt:float)->void:
	if not is_instance_valid(camera) or _bodies.is_empty(): return
	_time+=clampf(dt,0.,.20)
	_amount=clampf(amount,0.,1.)
	var hour:=clampi(day,0,2)
	shared_steps=LITE if lightweight else NORMAL
	# Drive metres, not UV offsets. Wisp and swell have different velocities.
	_transport=Vector3(1.42*_time,.34*_time+.64*sin(.35*_time),-.67*_time)
	_drift=_transport*1.28+Vector3(.32*sin(.71*_time),0.,.47*cos(.43*_time))
	var eye:=camera.global_position
	var solar17:=get_parent().get("sun") as DirectionalLight3D
	var ray17:Vector3=solar17.global_basis.z.normalized() if is_instance_valid(solar17) else SUN[hour].normalized()
	# Sort by camera depth, including ties, for inter-bank alpha blending.
	var depths:=PackedFloat32Array()
	for body in _bodies:depths.append((body.position-eye).dot(-camera.global_basis.z))
	visible_banks=0
	for i in _bodies.size():
		var mat:=_materials[i]
		var distance:=eye.distance_to(CENTRES[i])
		var fade:=1.-smoothstep(805.,1105.,distance)
		_bodies[i].visible=_amount>.001 and fade>.002
		mat.set_shader_parameter("sunward",ray17)
		if _hour!=hour:
			mat.set_shader_parameter("lit",WHITE[hour])
			mat.set_shader_parameter("shade",BLUE[hour])
			mat.set_shader_parameter("phase",hour)
		if not _bodies[i].visible: continue
		visible_banks+=1
		var wanted:=24
		for j in depths.size():
			if depths[j]<depths[i] or (depths[j]==depths[i] and j<i):wanted-=1
		if mat.render_priority!=wanted: mat.render_priority=wanted
		mat.set_shader_parameter("transport",_transport)
		mat.set_shader_parameter("drift",_drift)
		mat.set_shader_parameter("amount",_amount)
		mat.set_shader_parameter("fade",fade)
		mat.set_shader_parameter("budget",shared_steps)
	_hour=hour
	camera_density=density_at(eye)
	player_density=density_at(pos)
	inside=camera_density>.12 or player_density>.12

func _union(c:Vector3,r:Vector3)->void:
	var dims:=Vector3(NX,NY,NZ)
	var centre:=((c-RISE)/SPAN+Vector3.ONE*.5)*dims-Vector3.ONE*.5
	var radius:=r/SPAN*dims
	var low:=(centre-radius).floor().max(Vector3.ZERO)
	var high:=(centre+radius).ceil().min(dims-Vector3.ONE)
	for z in range(int(low.z),int(high.z)+1):
		var zz:=(z-centre.z)/radius.z
		for y in range(int(low.y),int(high.y)+1):
			var yy:=(y-centre.y)/radius.y
			var q:=1.-yy*yy-zz*zz
			if q<=0.: continue
			var j:=NX*(y+NY*z)
			for x in range(int(low.x),int(high.x)+1):
				var xx:=(x-centre.x)/radius.x
				var lump:=q-xx*xx
				if lump<=0.: continue
				var old:=_profile[j+x]
				_profile[j+x]=maxf(lump,old)+.13*minf(lump,old)*(1.-maxf(lump,old))

func _shape_map()->ImageTexture3D:
	_profile.resize(NX*NY*NZ)
	for pair:Array in BILLOWS: _union(pair[0],pair[1])
	# Ambient skylight preintegration from above. The second channel saves
	# another ray march per pixel even at the normal graphics setting.
	var images:Array[Image]=[]
	for z in NZ:
		var slice:=PackedByteArray()
		slice.resize(NX*NY*2)
		for x in NX:
			var accumulated:=0.
			for y in range(NY-1,-1,-1):
				var j:=x+NX*y
				var den:=_profile[j+NX*NY*z]
				if den>0.:
					slice[j*2]=clampi(roundi(den*255.),0,255)
					slice[j*2+1]=roundi(accumulated*255.)
					accumulated+=clampf((den-.11)*.34,0.,.30)*(1.-accumulated)
		images.append(Image.create_from_data(NX,NY,false,Image.FORMAT_RG8,slice))
	var tex:=ImageTexture3D.new()
	var err:=tex.create(Image.FORMAT_RG8,NX,NY,NZ,false,images)
	if err!=OK: push_error("Cloud profile upload failed: "+error_string(err))
	return tex

func _turbulence()->ImageTexture3D:
	var n:=FastNoiseLite.new()
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency=.093
	n.fractal_octaves=3
	n.fractal_gain=.54
	n.seed=16001
	var a:=n.get_seamless_image_3d(DIM,DIM,DIM,false,false,.19)
	n.seed=16049
	var b:=n.get_seamless_image_3d(DIM,DIM,DIM,false,false,.19)
	n.seed=16119
	n.frequency=.072
	n.noise_type=FastNoiseLite.TYPE_CELLULAR
	n.cellular_distance_function=FastNoiseLite.DISTANCE_EUCLIDEAN
	n.cellular_return_type=FastNoiseLite.RETURN_DISTANCE
	n.fractal_type=FastNoiseLite.FRACTAL_NONE
	var c:=n.get_seamless_image_3d(DIM,DIM,DIM,true,false,.21)
	var images:Array[Image]=[]
	for z in DIM:
		var one:=a[z].get_data()
		var two:=b[z].get_data()
		var cells:=c[z].get_data()
		var bytes:=PackedByteArray()
		bytes.resize(DIM*DIM*4)
		for k in DIM*DIM:
			bytes[k*4]=one[k]
			bytes[k*4+1]=two[k]
			bytes[k*4+2]=cells[k]
			bytes[k*4+3]=255
		_flow_layers.append(bytes)
		images.append(Image.create_from_data(DIM,DIM,false,Image.FORMAT_RGBA8,bytes))
	var tex:=ImageTexture3D.new()
	var err:=tex.create(Image.FORMAT_RGBA8,DIM,DIM,DIM,false,images)
	if err!=OK: push_error("Cloud curl upload failed: "+error_string(err))
	return tex

func _noise_at(q:Vector3)->Vector3:
	var p:=q*DIM-Vector3.ONE*.5
	var start:=Vector3i(p.floor())
	var f:=p-p.floor()
	var result:=Vector3.ZERO
	for k in 2:
		var bytes:=_flow_layers[posmod(start.z+k,DIM)]
		var vz:=1.-f.z if k==0 else f.z
		for j in 2:
			var row:=posmod(start.y+j,DIM)*DIM
			var vy:=1.-f.y if j==0 else f.y
			for i in 2:
				var idx:=(row+posmod(start.x+i,DIM))*4
				var weight:=vz*vy*(1.-f.x if i==0 else f.x)/255.
				result+=Vector3(bytes[idx],bytes[idx+1],bytes[idx+2])*weight
	return result

func _sample(q:Vector3)->float:
	var p:=q*Vector3(NX,NY,NZ)-Vector3.ONE*.5
	var a:=Vector3i(p.floor())
	if a.x<0 or a.x>=NX-1 or a.y<0 or a.y>=NY-1 or a.z<0 or a.z>=NZ-1: return 0.
	var f:=p-p.floor()
	var j:=a.x+NX*(a.y+NY*a.z)
	var u:=j+NX*NY
	var l:=lerpf(lerpf(_profile[j],_profile[j+1],f.x),lerpf(_profile[j+NX],_profile[j+NX+1],f.x),f.y)
	var r:=lerpf(lerpf(_profile[u],_profile[u+1],f.x),lerpf(_profile[u+NX],_profile[u+NX+1],f.x),f.y)
	return lerpf(l,r,f.z)

func density_at(point:Vector3)->float:
	if _profile.is_empty() or _amount<.001: return 0.
	for i in CENTRES.size():
		var world:Vector3=point-CENTRES[i]-RISE*SCALE[i]
		var extent:Vector3=SPAN*SCALE[i]
		var rel:Vector3=world/extent
		if absf(rel.x)>.5 or absf(rel.y)>.5 or absf(rel.z)>.5: continue
		var n:=_noise_at((point-_transport)*.0105)
		var w:=_noise_at((point-_drift)*.042) if shared_steps>LITE else Vector3.ONE*.5
		var shift:=(n-Vector3.ONE*.5)*Vector3(13.,9.,13.)+(w-Vector3.ONE*.5)*2.1
		var uv:=Vector3.ONE*.5+rel+shift/extent
		var crown:Vector2=CROWN[i]
		uv.y+=maxf(0.,uv.y-.32)*maxf(0.,crown.x+crown.y*(uv.x-.5)*2.)
		var body:=_sample(uv)
		var fringe:=body-.215+.32*(n.z-.5)+.13*(w.x-.5)-.12*(1.-_amount)
		var veil:=smoothstep(.014,.20,body)*smoothstep(-.147,.31,fringe)
		var mass:=clampf(.79+.50*(n.y-.5)+.48*(w.z-.5),.36,1.)
		var den:=mass*veil
		if den>.001: return den*_amount
	return 0.
