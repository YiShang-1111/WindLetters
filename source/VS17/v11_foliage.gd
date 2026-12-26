extends Node3D
## Low meadow layer. Four hand-drawn silhouettes are shared by every patch.
## Only a local ring of tiles is sampled. Existing cartography is read-only.
const CELL := 12.0
const SAMPLES := 14
const REACH := 31.0
const MAX_CACHE := 64
const MAX_NEW := 2
const BUDGET_US := 1200
const FADE_START := 9.0
const FADE_END := 28.0
const TUFT := 0
const BLOOM := 1
const FERN := 2
const BROOM := 3
const KINDS := ["grass","flowers","ferns","shrubs"]
const UP := Vector3.UP
const ZERO := Vector3.ZERO

# x,z,r. Whole authored clearings rather than just their collision footprints.
const RESERVED := [
	Vector3(0,635,39),Vector3(-575,360,56),Vector3(-460,-425,23),Vector3(370,230,18),
	Vector3(-271,156,15),Vector3(-207,-226,16),Vector3(309,18,16),
	Vector3(-135,-23,12),Vector3(10,277,12),Vector3(57,-162,12),
	Vector3(-59,69,12),Vector3(202,97,12),Vector3(-119,-326,22),
	Vector3(-279,-108,17),Vector3(246,-225,25),Vector3(-147,262,16),
	Vector3(284,149,12),Vector3(-29,569,4),Vector3(34,670,4),
	Vector3(-561,417,4),Vector3(386,233,4),Vector3(-452,-388,4)
]

# Opaque geometry tapers into the ground rather than drawing transparent
# cards. Loss of contrast + tapered projected area avoids a hard LOD seam.
const PAINT := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, world_vertex_coords;
uniform float cover = 1.;
uniform float reach = 31.;

// V13. Two connected footprints remember the recent sweep, including turns.
// xyz carry positions, w carry pressure and the two drift components.
uniform vec4 wash_head = vec4(0.);
uniform vec4 wash_mid = vec4(0.);
uniform vec4 wash_end = vec4(0.);
vec4 nearest_wash(vec3 root,vec3 a,vec3 b) {
	vec3 leg=b-a;
	float u=clamp(dot(root.xz-a.xz,leg.xz)/max(.0004,dot(leg.xz,leg.xz)),0.,1.);
	return vec4(root-a-leg*u,u);
}
vec3 broom_bend(vec3 root) {
	vec2 travel=vec2(wash_mid.w,wash_end.w);
	vec4 a=nearest_wash(root,wash_head.xyz,wash_mid.xyz);
	vec4 b=nearest_wash(root,wash_mid.xyz,wash_end.xyz);
	b.w+=1.;
	vec4 nearest=dot(a.xz,a.xz)<=dot(b.xz,b.xz)?a:b;
	float radius=2.05+1.49*length(travel);
	float r2=dot(nearest.xz,nearest.xz);
	if (r2>=radius*radius) return vec3(0.);
	float across=1.-smoothstep(.013,1.,r2/(radius*radius));
	float trail=1.-smoothstep(.23,2.08,nearest.w);
	float air=1.-smoothstep(3.3,6.3,abs(nearest.y));
	float force=wash_head.w*across*trail*air;
	// Lateral splay at the edges; a rearward slipstream along the centre.
	vec2 aim=nearest.xz*inversesqrt(.21+r2)-travel*.67;
	aim*=inversesqrt(max(1.,dot(aim,aim)));
	return vec3(aim.x,-.57,aim.y)*force;
}
varying vec3 dye;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 dv = VERTEX-root;
	float d = length(root-CAMERA_POSITION_WORLD);
	float growth = cover * (1. - smoothstep(12.,reach,d));
	float t = max(0.,dv.y);
	float seed = dot(root.xz,vec2(.51,.33));
	float wind = sin(seed+TIME*1.89) + .34*sin(2.31*seed-TIME*2.73);
	float lift = growth * (.75+.25*growth);
	dv.xz += vec2(.096,.048)*wind*t*min(1.,t*3.);
	if (wash_head.w>0. && t>0.) {
		// Fixed roots; small leaves follow more readily than woody stems.
		vec3 gust=broom_bend(root)*UV2.x;
		dv+=gust*t*(.40+.60*smoothstep(.02,.27,t));
	}
	dv.xz *= sqrt(growth);
	dv.y *= lift;
	VERTEX = root + dv;
	vec3 base = INSTANCE_CUSTOM.rgb;
	vec3 col = base*UV.y;
	if (UV.x>.5) {
		float n = INSTANCE_CUSTOM.a;
		vec3 petal = n<.25?vec3(1.,.953,.799):(n<.50?vec3(.762,.701,1.):(n<.75?vec3(1.,.766,.290):vec3(1.,.640,.682)));
		col = UV.x>1.5?vec3(.991,.595,.192):petal*UV.y;
	}
	dye = mix(base,col,smoothstep(.0,.87,growth));
}
void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO = OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2));
	ROUGHNESS = 1.;
}
"""

class Patch:
	var tile: Vector2i
	var stamp: int
	var groups: Array[MultiMeshInstance3D] = []
	var material: ShaderMaterial
	var active := false
	var count := 0
	var age := 0.
	var gain := -1.
	var in_wake := false

var visible_count := 0
var visible_tiles := 0
var cached_tiles := 0
var generated_tiles := 0
var altitude_fade := 0.
var _active_counts := PackedInt32Array([0,0,0,0])
var _last_build_us := 0
var _loaded_this_frame := 0
var _frame := 0
var _land: Node3D
var _grid: PackedFloat32Array
var _road: PackedFloat32Array
var _stride: int
var _ext: float
var _unit: float
var _shader: Shader
var _shapes: Array[Mesh] = []
var _rng := RandomNumberGenerator.new()
var _patches := FastNoiseLite.new()
var _pads := {}
var _cache := {}
var _focus := Vector2(INF,INF)
var _wanted := {}
var _pending: Array[Vector2i] = []

# The simulation feeds one world-space broom sample, never plant transforms.
# Two lagged centres leave a short curved trail; no temporary meshes or marks.
var wash_strength := 0.
var wash_tiles := 0
var wash_length := 0.
var _wash_frame := -1
var _wash_tip := Vector3.ZERO
var _wash_mid := Vector3.ZERO
var _wash_end := Vector3.ZERO
var _wash_flow := Vector2.ZERO
var _wash_bounds := Rect2()
var _legacy_wet := false
var _legacy_mats: Array[ShaderMaterial] = []
const FLEX := [1.0,.79,.55,.31]

func set_broom_wash(origin:Vector3,velocity:Vector3,intensity:float,dt:float) -> void:
	_wash_frame=_frame+1
	var amount:=clampf(intensity,0.,1.)
	if amount<=.001 and wash_strength==0.: return
	if not is_instance_valid(_land): return
	var step:=clampf(dt,0.,.15)
	var flat:=Vector2(velocity.x,velocity.z)
	if amount>.001 and origin.y-float(_land.height_at(origin.x,origin.z))>7.:
		amount=0.
	var jump:=origin.distance_squared_to(_wash_tip)>pow(5.+flat.length()*step,2.)
	if jump or wash_strength==0.:
		_wash_tip=origin
		_wash_mid=origin
		_wash_end=origin
		_wash_flow=flat.limit_length(19.)/19.
		wash_strength=0.
	if amount>.001:
		_wash_tip=origin
		_wash_flow=_wash_flow.lerp(flat.limit_length(19.)/19.,1.-exp(-step*16.))
	# Release at the last flight point rather than dragging the wake on foot.
	_wash_mid=_wash_tip+_wash_tip.direction_to(_wash_mid)*minf(4.,_wash_mid.distance_to(_wash_tip)*exp(-step*8.3))
	_wash_end=_wash_mid+(_wash_end-_wash_mid).limit_length(6.)*exp(-step*5.)
	wash_strength=lerpf(wash_strength,amount,1.-exp(-step*(24. if amount>wash_strength else 11.5)))
	if wash_strength<.002: wash_strength=0.
	wash_length=_wash_tip.distance_to(_wash_mid)+_wash_mid.distance_to(_wash_end) if wash_strength>0. else 0.
	if wash_strength==0.: return
	var region:=Rect2(Vector2(_wash_tip.x,_wash_tip.z),Vector2.ZERO)
	region=region.expand(Vector2(_wash_mid.x,_wash_mid.z))
	region=region.expand(Vector2(_wash_end.x,_wash_end.z))
	_wash_bounds=region.grow(3.62)

func _write_wash(mat:ShaderMaterial,enabled:bool) -> void:
	if not enabled:
		mat.set_shader_parameter("wash_head",Vector4.ZERO)
		return
	mat.set_shader_parameter("wash_head",Vector4(_wash_tip.x,_wash_tip.y,_wash_tip.z,wash_strength))
	mat.set_shader_parameter("wash_mid",Vector4(_wash_mid.x,_wash_mid.y,_wash_mid.z,_wash_flow.x))
	mat.set_shader_parameter("wash_end",Vector4(_wash_end.x,_wash_end.y,_wash_end.z,_wash_flow.y))

func stats() -> Dictionary:
	return {"wash_strength":wash_strength,"wash_tiles":wash_tiles,"wash_length":wash_length,
			"visible_count":visible_count,"visible_tiles":visible_tiles,"cached_tiles":cached_tiles,
			"generated_tiles":generated_tiles,"altitude_fade":altitude_fade,"pending":_pending.size(),
			"last_build_us":_last_build_us,"built_this_frame":_loaded_this_frame,
			"grass":_active_counts[TUFT],"flowers":_active_counts[BLOOM],
			"ferns":_active_counts[FERN],"shrubs":_active_counts[BROOM],"max_cache":MAX_CACHE}

func build(land: Node3D) -> void:
	if _land!=null: return
	_land=land
	for key:String in ["_v11_low_grass","_v11_low_petals"]:
		var legacy:=land.get(key) as ShaderMaterial
		if legacy: _legacy_mats.append(legacy)
	# Packed arrays share the world buffers. Nothing is rewritten or rescanned.
	_grid=land._elev
	_road=land._roads
	_stride=land.N
	_ext=land.EXT
	_unit=land.STEP
	_shader=Shader.new()
	_shader.code=PAINT
	_patches.seed=957013
	_patches.frequency=.159
	_patches.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_patches.fractal_octaves=2
	_make_shapes()
	for pad:Vector3 in RESERVED: _mark(Vector2(pad.x,pad.y),pad.z)
	for i in 10:
		_mark(Vector2(778.,-432.-float(i)*9.1),7.1)
	for i in 10:
		_mark(Vector2(935.,-232.-float(i)*8.9),7.4)
	for v:Vector2 in [Vector2(928.,-272.),Vector2(942.,-272.),Vector2(925.,-303.),Vector2(943.,-303.)]:
		_mark(v,11.8)
	for z:float in [-508.,-518.,-529.]:
		_mark(Vector2(773.,z),10.1)
		_mark(Vector2(785.,z),12.3)
	for i in 18:
		var z:=-590.+float(i)*9.4
		_mark(Vector2(957.,z),5.8)
		if absf(z+509.)<63.:
			_mark(Vector2(947.,z),4.1)
			_mark(Vector2(967.,z),4.1)
	for i in 8:
		var x:=923.+float(i)*9.2
		_mark(Vector2(x,-509.),5.1)
	# No background scatter through the hand-built city. Named trees are
	# modeled in courtyards instead, retaining the normal far-region LOD.
	for rz in 16:
		for rx in 16:
			var v:=Vector2(-253.+rx*34.,-267.+rz*33.)
			if pow(pow(absf(v.x)/275.,4.)+pow(absf(v.y+16.)/288.,4.),.25)<.995:
				_mark(v+Vector2(-942.,118.),25.8)
	for route:Array in land.travel_roads:
		for j in range(1,route.size(),2):
			var a:Vector2=route[j-1]
			var b:Vector2=route[j]
			var wing:=(b-a).normalized().rotated(PI*.5)
			_mark((a+b)*.5+wing*7.15,1.)
			_mark((a+b)*.5+wing*9.45,1.55)

func _mark(at:Vector2,r:float) -> void:
	for iz in range(floori((at.y-r)/CELL),floori((at.y+r)/CELL)+1):
		for ix in range(floori((at.x-r)/CELL),floori((at.x+r)/CELL)+1):
			var key:=Vector2i(ix,iz)
			if not _pads.has(key): _pads[key]=[]
			_pads[key].append(Vector3(at.x,at.y,r*r))

func update_view(camera_pos:Vector3,player_pos:Vector3,flying:bool,dt:float) -> void:
	if not is_instance_valid(_land): return
	_frame+=1
	_last_build_us=0
	_loaded_this_frame=0
	var eye:=Vector2(camera_pos.x,camera_pos.z)
	var clearance:=player_pos.y-float(_land.height_at(player_pos.x,player_pos.z))
	# Grounded on a raised deck should also suppress the undergrowth below.
	altitude_fade=1.-smoothstep(FADE_START if flying else 11.,FADE_END,clearance)
	wash_tiles=0
	if altitude_fade<=.0001 or clearance>=8.:
		wash_strength=0.
		wash_length=0.
	elif wash_strength>0. and _wash_frame!=_frame:
		set_broom_wash(_wash_tip,Vector3.ZERO,0.,dt)
		_wash_frame=_frame
	if _legacy_wet or wash_strength>0.:
		_legacy_wet=wash_strength>0.
		for mat:ShaderMaterial in _legacy_mats: _write_wash(mat,_legacy_wet)
	if altitude_fade<=.0001:
		altitude_fade=0.
		if _focus.is_finite():
			for t:Patch in _cache.values(): _toggle(t,false)
			_focus=Vector2(INF,INF)
			_pending.clear()
			_wanted.clear()
		return
	if eye.distance_squared_to(_focus)>=2.25: _plan(eye)
	if not _pending.is_empty():
		var start:=Time.get_ticks_usec()
		while not _pending.is_empty() and _loaded_this_frame<MAX_NEW:
			var key:Vector2i=_pending.pop_back()
			if _cache.size()>=MAX_CACHE: _retire()
			var patch:=_generate(key)
			_cache[key]=patch
			_toggle(patch,true)
			cached_tiles=_cache.size()
			generated_tiles+=1
			_loaded_this_frame+=1
			_last_build_us=Time.get_ticks_usec()-start
			if _last_build_us>=BUDGET_US: break
	for t:Patch in _cache.values():
		if not t.active: continue
		if wash_strength>0. or t.in_wake:
			var hit:=wash_strength>0. and _wash_bounds.intersects(Rect2(Vector2(t.tile)*CELL,Vector2.ONE*CELL))
			if hit or t.in_wake: _write_wash(t.material,hit)
			t.in_wake=hit
			if hit: wash_tiles+=1
		t.age=minf(1.,t.age+clampf(dt,0.,.10)*3.55)
		var strength:=altitude_fade*smoothstep(0.,1.,t.age)
		if t.gain!=strength:
			t.material.set_shader_parameter("cover",strength)
			t.gain=strength

func _toggle(t:Patch,on:bool) -> void:
	if on: t.stamp=_frame
	if t.active==on or t.count==0: return
	t.active=on
	var signum:=1 if on else -1
	visible_count+=t.count*signum
	visible_tiles+=signum
	for i in t.groups.size():
		var group:=t.groups[i]
		if group==null: continue
		var m:=group.multimesh
		_active_counts[i]+=m.instance_count*signum
		m.visible_instance_count=m.instance_count if on else 0
		group.visible=on

func _plan(eye:Vector2) -> void:
	# Square-to-eye distance keeps the last whole tile beyond the per-plant
	# fade. The small guard band covers the distance between replans.
	_focus=eye
	_wanted.clear()
	_pending.clear()
	var here:=(eye/CELL).floor()
	var offsets:Array[Vector3]=[]
	for dz in range(-3,4):
		for dx in range(-3,4):
			var key:=Vector2i(int(here.x)+dx,int(here.y)+dz)
			var delta:=(Vector2(key)+Vector2(.5,.5))*CELL-eye
			var ax:=maxf(0.,absf(delta.x)-CELL*.5)
			var az:=maxf(0.,absf(delta.y)-CELL*.5)
			if ax*ax+az*az>33.*33.: continue
			_wanted[key]=true
			if not _cache.has(key): offsets.append(Vector3(key.x,key.y,delta.length_squared()))
	for key:Vector2i in _cache:
		_toggle(_cache[key],_wanted.has(key))
	offsets.sort_custom(func(a:Vector3,b:Vector3)->bool: return a.z>b.z)
	for row:Vector3 in offsets: _pending.append(Vector2i(int(row.x),int(row.y)))

func _retire() -> void:
	var oldest:int=_frame+1
	var victim:Patch
	for tile:Patch in _cache.values():
		if not tile.active and not _wanted.has(tile.tile) and tile.stamp<oldest:
			oldest=tile.stamp
			victim=tile
	if victim==null: return
	for group:MultiMeshInstance3D in victim.groups:
		if group!=null: group.queue_free()
	_cache.erase(victim.tile)

func _reserved(x:float,z:float,pads:Array) -> bool:
	if x>=-102. and x<=184. and z>=-157. and z<=54.: return true # capital
	if x>1006. and z>48. and z<264.: return true # water city, canal and docks
	if x>878. and x<1064. and z> -839. and z< -678.: return true # both vineyards
	if absf(x-270.)<4.2 and z>170. and z<229.: return true
	if absf(x+129.)<12. and z>185. and z<246.: return true
	if absf(x+260.)<8. and z> -128. and z< -103.: return true
	if z>461. and z<829. and absf(x+102.)<80. and absf(x-float(_land.alpine_river_x(z)))<6.4: return true
	if z>663. and z<680. and absf(x)<3.35: return true
	for p:Vector3 in pads:
		if (p.x-x)*(p.x-x)+(p.y-z)*(p.y-z)<p.z: return true
	return false

func _generate(key:Vector2i) -> Patch:
	var t:=Patch.new()
	t.tile=key
	t.groups.resize(KINDS.size())
	var poses:=[[],[],[],[]]
	var colors:=[[],[],[],[]]
	_rng.seed=957013 ^ (key.x*73856093) ^ (key.y*19349663)
	var pads:Array=_pads.get(key,[])
	var x0:=key.x*CELL
	var z0:=key.y*CELL
	var spacing:=CELL/SAMPLES
	for iz in SAMPLES:
		for ix in SAMPLES:
			var x:=x0+(ix+.025+.95*_rng.randf())*spacing
			var z:=z0+(iz+.025+.95*_rng.randf())*spacing
			if absf(x)>=_ext-1. or absf(z)>=_ext-1. or _reserved(x,z,pads): continue
			var u:=(x+_ext)/_unit
			var v:=(z+_ext)/_unit
			var i:=int(u)+int(v)*_stride
			u-=floorf(u)
			v-=floorf(v)
			# Exact face of the 2.5 m terrain mesh, including its road paint.
			var du:=1
			var dv:=_stride
			if u+v>1.:
				i+=1+_stride
				u=1.-u
				v=1.-v
				du=-1
				dv=-_stride
			var r:=_road[i]*(1.-u-v)+_road[i+du]*u+_road[i+dv]*v
			if r>.075 or _road[i+(du if u>=.5 else 0)+(dv if v>=.5 else 0)]>.12: continue
			var hx:=_grid[i+du]-_grid[i]
			var hz:=_grid[i+dv]-_grid[i]
			if hx*hx+hz*hz>.355*_unit*_unit: continue
			var height:=_grid[i]+hx*u+hz*v
			if height<1.6 or height>91. or (height>69. and z>402. and absf(x)<545.): continue
			if z< -141. and x<165. and height>42.: continue
			if z< -468. and height>73.: continue
			var patch:=_patches.get_noise_2d(x,z)
			var dry:=x>148. and x<617. and z< -57.
			if _rng.randf()>(.64+patch*.61)*(.25 if dry else 1.): continue
			var at:=Vector3(x,height-.029,z)
			if _land.resolve_solids(at)!=at: continue
			var shade:=_patches.get_noise_2d(x*.40+331.,z*.40-67.)
			var rich:=smoothstep(-.21,.36,shade)
			var forest:=x< -117. and x> -434. and z<123. and z> -201.
			var gold:=x>326. and z>174. and x<790.
			var east:=x>=768.
			var roll:=_rng.randf()
			var type:=TUFT
			var petals:=.095+.12*_rng.randf()
			if roll<.011+rich*.017 and patch>-.13:
				type=BROOM
			elif roll<(.22 if forest else .065) and shade> -.07 and not dry:
				type=FERN
			elif roll<.095+rich*.145 and shade>-.13 and patch>-.25:
				type=BLOOM
				if gold or dry or shade>.34: petals=.66
				elif forest or (shade>.07 and shade<.23): petals=.39
				elif z>121. and z<305. and x<0.: petals=.91
			var tint:=Color("709451").lerp(Color("b6c776"),clampf(.45+.49*patch+.43*_rng.randf()-.21,0.,1.))
			if forest: tint=tint.lerp(Color("4b9c67"),.67)
			if gold or dry: tint=tint.lerp(Color("d5ab55"),.82)
			elif east: tint=tint.lerp(Color("99a275"),.60)
			elif x>123. and z>19.: tint=tint.lerp(Color("79b788"),.59)
			if type==FERN or type==BROOM: tint=tint.lerp(Color("427842") if not gold else Color("877b35"),.63)
			tint.a=petals
			var s:=_rng.randf_range(.65,1.26)*(.96+.25*patch)
			var basis:=Basis(UP,_rng.randf_range(0.,TAU))
			var yaw:=basis.scaled(Vector3(s,s*_rng.randf_range(.84,1.23),s))
			poses[type].append(Transform3D(yaw,at))
			colors[type].append(tint)
			t.count+=1
	if t.count==0: return t
	t.material=ShaderMaterial.new()
	t.material.shader=_shader
	t.material.set_shader_parameter("reach",REACH)
	t.material.set_shader_parameter("cover",0.)
	for j in KINDS.size():
		if poses[j].is_empty(): continue
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_custom_data=true
		m.mesh=_shapes[j]
		m.instance_count=poses[j].size()
		for n in m.instance_count:
			m.set_instance_transform(n,poses[j][n])
			m.set_instance_custom_data(n,colors[j][n])
		var group:=MultiMeshInstance3D.new()
		group.name="Meadow_%s_%d_%d" % [KINDS[j],key.x,key.y]
		group.multimesh=m
		group.material_override=t.material
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.extra_cull_margin=.56
		group.hide()
		t.groups[j]=group
		add_child(group)
	return t

# UV.x: leaf / petal / centre. UV.y: baked shade at each vertex.
var _pen: SurfaceTool

func _begin() -> void:
	_pen=SurfaceTool.new()
	_pen.begin(Mesh.PRIMITIVE_TRIANGLES)

func _end() -> void:
	_pen.index()
	_shapes.append(_pen.commit())
	_pen=null

func _point(v:Vector3,brightness:float,style:=0.) -> void:
	_pen.set_normal((UP+Vector3(v.x,0.,v.z)*.85).normalized())
	_pen.set_uv(Vector2(style,brightness))
	_pen.set_uv2(Vector2(FLEX[_shapes.size()],0.))
	_pen.add_vertex(v)

func _tri(a:Vector3,b:Vector3,c:Vector3,i:float,j:float,k:float,style:=0.) -> void:
	_point(a,i,style)
	_point(b,j,style)
	_point(c,k,style)

func _dir(a:float) -> Vector3:
	return Vector3(cos(a),0.,sin(a))

func _blade(a:Vector3,b:Vector3,c:Vector3,w:Vector3,tone:float) -> void:
	_tri(a-w*.65,a+w*.65,b+w,.57,.61,tone)
	_tri(b+w,b-w,a-w*.65,tone,tone*.97,.57)
	_tri(b+w,b-w,c,tone,tone*.97,1.23*tone)

func _leaf(a:Vector3,b:Vector3,width:Vector3,amount:float) -> void:
	var mid:=a.lerp(b,.51)+UP*width.length()*.47
	_tri(a,mid-width,b,amount*.60,amount*.81,amount*1.13)
	_tri(a,b,mid+width,amount*.71,amount*1.19,amount)

func _make_shapes() -> void:
	_rng.seed=150079
	_begin()
	for j in 11:
		var v:=_dir(j*2.39996)
		var side:=UP.cross(v)
		var a:=v*_rng.randf_range(.01,.135)-UP*.025
		var b:=a+UP*_rng.randf_range(.145,.34)+v*_rng.randf_range(.08,.185)
		var mid:=a.lerp(b,.58)+UP*.043-v*.039
		_blade(a,mid,b,side*_rng.randf_range(.013,.030),_rng.randf_range(.86,1.02))
	_end()
	_begin()
	for j in 3:
		var v:=_dir(j*2.39996)
		var side:=UP.cross(v)
		var a:=v*.036-UP*.044
		var b:=v*(.125+j*.02)+UP*(.49-.083*j)
		var mid:=a.lerp(b,.59)+UP*.019
		_blade(a,mid,b,side*.012,.9)
		_blade(a,mid,b,v*.009,.92)
		_leaf(mid,mid+side*.115+UP*.073,v*.043,1.01)
		_leaf(a.lerp(mid,.76),mid-side*.108+UP*.04,v*.049,.91)
		var out:=(UP+v*.65).normalized()
		var tangent:=side.cross(out)
		for k in 5:
			var angle:=k*TAU/5.+j
			var ray:=tangent*cos(angle)+side*sin(angle)
			var edge:=out.cross(ray)*.029
			var end:=b+ray*.066+out*.017
			_tri(b,end-edge,end+edge,.92,1.06,1.,1.)
			_tri(b+out*.017,b-edge*.73+ray*.018,b+edge*.73+ray*.018,1.,1.,1.,2.)
	_end()
	_begin()
	for j in 5:
		var v:=_dir(j*2.39996)
		var across:=UP.cross(v)
		var prev:=-UP*.032
		var span:=.38+j*.035
		for k in range(1,6):
			var f:=k/5.
			var b:=v*(span*f)+UP*(sin(f*2.30)*(.30+j*.031))
			_tri(prev-across*.016,prev+across*.016,b,.61,.69,1.)
			for signum:float in [-1.,1.]:
				var end:=b+across*signum*(.153-.082*f)+v*.093+UP*.057*(1.-f)
				_leaf(b-v*.02,end,v*(.045-.024*f),.95+.16*f)
			prev=b
		_leaf(prev,prev+v*.115-UP*.019,across*.036,1.11)
	_end()
	_begin()
	for j in 9:
		var v:=_dir(j*2.39996)
		var side:=UP.cross(v)
		var radius:=.14+.27*(j%4)/3.
		var crown:=v*radius+UP*(.65-.71*radius+.09*sin(j*1.43))
		var trunk:=-UP*.061
		_blade(trunk,trunk.lerp(crown,.57),crown,side*.029,.83)
		for k in 3:
			var a:=trunk.lerp(crown,.32+k*.275)
			var blade:=v*.09+UP*(.12+.03*k)
			for signum:float in [-1.,1.]:
				_leaf(a,a+blade+side*signum*.127+v*.06,(v-side*signum*.79)*.092,.85+.12*k)
		_leaf(crown,crown+UP*.13+v*.139,side*.073,1.16)
	_end()
