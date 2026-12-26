extends "res://v9_game.gd"

const CANAL := preload("res://v10_canal.gd")
const WAYS := preload("res://v10_waystations.gd")
var canal: Node3D
var waystations: Node3D
var shore_flock: Node3D
var flyers: Array[Node3D] = []
var flyer_wings: Array = []
var east_qa := false
var east_qa_tick := 0

func _ready() -> void:
	super._ready()
	cam.far = 3230.
	var ext_font := load("res://assets/EastCharacters.otf") as Font
	if ext_font:
		for font_path: String in ["res://assets/TypeSans.otf","res://assets/TypeSerif.otf"]:
			var primary := load(font_path) as Font
			if not primary: continue
			var fallback := primary.fallbacks
			if not fallback.has(ext_font):
				fallback.push_front(ext_font)
				primary.fallbacks=fallback
	canal = CANAL.new()
	add_child(canal)
	waystations = WAYS.new()
	add_child(waystations)
	if "--east-smoke" in OS.get_cmdline_user_args():
		_check_east.call_deferred()
	if "--east-walk" in OS.get_cmdline_user_args():
		east_qa = true
		_begin()
		set_test_position(Vector3(1160.,7.55,173.8),0.)

func _begin() -> void:
	super._begin()
	if OS.get_cmdline_user_args().is_empty():
		_notify("东境开放 · M 查找新地标 · 暮金高原连通岚湾水城")

func v7_special_floor(x:float,z:float,y:float) -> float:
	var old: float = super.v7_special_floor(x,z,y)
	if is_instance_valid(canal) and x >= 1022. and z > 64. and z < 250.:
		old = maxf(old,float(canal.floor_at(x,z,y)))
	if is_instance_valid(waystations) and waystations.has_method("floor_at"):
		old = maxf(old,float(waystations.floor_at(x,z,y)))
	return old

func v7_wall(p:Vector3) -> bool:
	if super.v7_wall(p): return true
	if is_instance_valid(canal) and p.x>=1022. and p.z>64. and p.z<250. and canal.blocked(p.x,p.z,p.y):
		return true
	return is_instance_valid(waystations) and waystations.has_method("blocked") and bool(waystations.blocked(p.x,p.z,p.y))

func _read_letter() -> void:
	if not flying:
		for i in range(16,V7_PLACES.size()):
			var entry:Dictionary=V7_PLACES[i]
			if Vector2(entry.x,entry.z).distance_squared_to(Vector2(pos.x,pos.z))<4.7*4.7:
				_notify(str(entry.name)+" · "+str(entry.desc).split("。")[0])
				_chime()
				return
	super._read_letter()

func _physics_process(dt:float) -> void:
	if east_qa:
		east_qa_tick+=1
		match east_qa_tick:
			5:
				qa_key(KEY_W,true)
				qa_key(KEY_SHIFT,true)
			570:
				qa_key(KEY_W,false)
				qa_key(KEY_SHIFT,false)
			579:
				assert(pos.z<145.,"Must cross canal using ordinary keyboard ground travel")
				assert(pos.y>7. and not flying,"Bridge floor must support the player")
				set_test_position(Vector3(955.,33.06,-747.98),0.)
			585: qa_key(KEY_D,true)
			1240: qa_key(KEY_D,false)
			1249:
				assert(pos.x>973.,"Must be able to walk from west to east through the village gate")
				var stair:=v7_special_floor(1250.2,162.,7.6)
				assert(stair>6.6,"Top of the dock stairs")
				set_test_position(Vector3(1250.2,stair+.035,162.),0.)
			1257:
				qa_key(KEY_D,true)
				qa_key(KEY_SHIFT,true)
			1602:
				qa_key(KEY_D,false)
				qa_key(KEY_SHIFT,false)
			1612:
				assert(pos.x>1271. and pos.y<1.45 and pos.y>.48,"Lower wooden dock is reachable by stairs: %s" % pos)
				print("EAST_V10_WALK_OK: crossed center bridge and twin village gate; walked the lower dock stairs")
				get_tree().quit()
	super._physics_process(dt)
	if not is_instance_valid(shore_flock): return
	shore_flock.visible = Vector2(pos.x,pos.z).distance_squared_to(Vector2(1260.,173.)) < 430.*430.
	if not shore_flock.visible: return
	for i in range(flyers.size()):
		var time := .31*elapsed+.32*i
		var r := 49. + i*4.1
		var center := Vector3(1261.+cos(time)*r,26.+sin(time*1.75+.5*i)*4.3+i*.41,181.+sin(time)*(.57*r))
		var d := Vector3(-sin(time)*r,0.,cos(time)*.57*r)
		flyers[i].position = center
		flyers[i].rotation.y = atan2(-d.x,-d.z)
		var w := .22 + .47*cos(elapsed*7.8+i*.91) * smoothstep(-.35,.77,sin(elapsed*.65+1.43*i))
		flyer_wings[i][0].rotation.z = w
		flyer_wings[i][1].rotation.z = -w

func _make_gulls() -> void:
	shore_flock=Node3D.new()
	shore_flock.name="Eastern harbour gulls"
	add_child(shore_flock)
	var wings := StandardMaterial3D.new()
	wings.albedo_color=Color("e5dcca")
	wings.cull_mode=BaseMaterial3D.CULL_DISABLED
	wings.roughness=.91
	var body:=SphereMesh.new()
	body.radius=.105
	body.height=.21
	body.radial_segments=6
	body.rings=3
	body.material=wings
	for i in 8:
		var pivot:=Node3D.new()
		shore_flock.add_child(pivot)
		flyers.append(pivot)
		var head:=MeshInstance3D.new()
		head.mesh=body
		head.scale=Vector3(.72,.75,2.1)
		head.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(head)
		var row:Array[Node3D]=[]
		for side:float in [-1.,1.]:
			var wing:=MeshInstance3D.new()
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v:Vector3 in [Vector3(0,0,.12),Vector3(.62*side,.04,-.015),Vector3(.76*side,.035,.136),Vector3(.76*side,.035,.136),Vector3(.42*side,-.04,.212),Vector3(0,0,.12)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
			wing.mesh=st.commit()
			wing.material_override=wings
			wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(wing)
			row.append(wing)
		flyer_wings.append(row)
	shore_flock.hide()

func set_test_position(p:Vector3, bearing:float) -> void:
	pos=p
	avatar.position=p
	avatar.rotation.y=bearing
	yaw=bearing
	pitch=-.12
	planar=Vector3.ZERO
	vertical=0.
	flying=false
	gait.reset()
	_setup_camera(1.,true)

func _check_east() -> void:
	assert(V7_EDGE==1330.,"Expanded player boundary")
	assert(V7_PLACES.size()==23,"Atlas must contain the old and new landmarks")
	assert(float(land.terrain_height(1160.,155.))<-2.4,"Real canal must be submerged")
	assert(absf(float(land.height_at(1160.,188.))-7.50)<.21,"Harbour plaza ground")
	assert(absf(float(land.height_at(972.,-748.))-33.)<.21,"Twin village ground")
	for x:float in [1080.,1160.,1240.]:
		var h:=v7_special_floor(x,155.,7.57)
		assert(h>7.1 and h<8.8,"Reachable bridge floor at x=%s" % x)
		assert(not v7_wall(Vector3(x,h+.04,155.)),"Bridge walk surface must be clear at x=%s" % x)
		assert(v7_special_floor(x,155.,2.0)<2.6,"Bridge floor must not pull a low flyer upward")
		pos=Vector3(x,h+1.79,155.)
		flying=true
		_toggle_flight()
		assert(not flying and absf(pos.y-h)<.10,"Broom can land on the bridge")
		_toggle_flight()
		assert(flying,"Broom can take off from the bridge")
	var dock:=v7_special_floor(1272.,162.,2.70)
	assert(dock>.40 and dock<1.4,"Expected a near-water dock at the east staircase")
	pos=Vector3(1272.,dock+1.65,162.)
	flying=true
	_toggle_flight()
	assert(not flying and absf(pos.y-dock)<.10,"A raised wooden dock is not open water")
	var routes:Array=land.EAST_ROADS
	var samples:=0
	for route:Array in routes:
		for k in range(1,route.size()):
			var a:Vector3=route[k-1]
			var b:Vector3=route[k]
			var count:=ceili(a.distance_to(b)/2.)
			for j in count+1:
				var p:=a.lerp(b,float(j)/count)
				assert(land.terrain_height(p.x,p.z)>=-.29,"No open ocean on routes; got %s" % p)
				samples+=1
	for p: Vector3 in [Vector3(1085.,7.55,172.),Vector3(1153.,7.55,115.),Vector3(1272.,7.55,178.),Vector3(954.,33.05,-748.)]:
		assert(not v7_wall(p),"New resident is not blocked: %s" % p)
	assert(visitors.count()>=16,"New residents must load")
	for j in range(16,23):
		assert(v7_atlas.locations[j].name==V7_PLACES[j].name,"New atlas entry")
	v7_pin=17
	print("EAST_V10_OK: ",samples," dry road samples; three landable bridges, four residents, expanded pin set")
	get_tree().quit()
