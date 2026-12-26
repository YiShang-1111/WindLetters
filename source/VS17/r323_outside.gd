extends Node3D
## Two small patches of littoral vegetation. All plant bases are sampled
## against the original triangles; nothing is registered as a floor or a wall.
const SHADE:=preload("res://r323_outside_breeze.gdshader")
const GRASS:=[Color("739550"),Color("719753"),Color("9faa5e"),Color("87a351"),Color("688748")]
const FLOWER:=[Color("ffe8aa"),Color("fff2d8"),Color("e9d3d4"),Color("ee906e"),Color("cfdbed")]
const SALIX:=[Color("61854f"),Color("70974d"),Color("699552"),Color("709a5a"),Color("96ae56")]
const ALDER:=[Color("3d765a"),Color("34755f"),Color("527f54"),Color("528f6b"),Color("63956a")]
const STEM:=Color("674e3b")
var rand:=RandomNumberGenerator.new()
var ground:Node
var game:Node
var mat:ShaderMaterial
var st:SurfaceTool
var work:=0
var wind:=0.
var species:=0
var saplings:=0
var shrubs:=0
var tufts:=0
var site_names:=[]
var geometry:=0
var current:=0
var low:=false

func build(g:Node)->void:
	name="R323_SeaBanks"
	game=g;ground=g.land
	var start:=Time.get_ticks_usec()
	mat=ShaderMaterial.new();mat.shader=SHADE
	rand.seed=32344623
	# The public road is 18 m wide. Keep even leaves outside the roadway.
	# These trees lean away from the approach and leave the twin spires open.
	_begin()
	_tree(73.04,446.58,8.24,-.19,0)
	_tree(71.75,453.43,6.23,-.15,0)
	_tree(101.38,449.52,8.04,.17,1)
	_tree(102.12,463.19,7.37,.23,0)
	_tree(59.14,439.40,6.48,-.28,1)
	_tree(51.64,440.25,7.78,-.16,1)
	_tree(29.63,441.18,5.31,-.21,0)
	_finish("Southern_windbreak",218.,true)
	_begin()
	for patch in [Vector4(73.57,450.1,1.93,5.2),Vector4(74.31,458.7,1.40,2.84),Vector4(100.27,447.2,1.73,4.64),Vector4(101.32,464.47,2.04,5.71),Vector4(60.62,439.21,6.7,1.52),Vector4(47.23,440.49,6.51,1.53),Vector4(30.46,441.59,3.84,1.53)]:
		_hedge(patch,7)
	_finish("Southern_gorse",132.,false)
	_begin()
	for s:float in [-1.,1.]:
		for i in 89:
			var z:=rand.randf_range(443.,478.)
			var distance:=rand.randf_range(10.46,13.57)+.38*sin(z*.53)
			if cos(.92*z+s*1.3)>.506:distance+=1.14
			_tuft(87.+s*distance,z,.77 if i%3 else 1.305,i%5,1 if i%3 else 2)
	for i in 73:
		_tuft(rand.randf_range(23.,66.),rand.randf_range(438.,442.3),1.26,0 if i%4 else 1,0)
	_finish("South_bay_heather",98.,false)
	# A second, cooler palette and a more pronounced shared lean on the
	# exposed spit across the water, leaving the palace skyline untouched.
	rand.seed=32310261
	_begin()
	_tree(-83.62,-435.84,5.76,.23,1)
	_tree(-78.04,-436.57,7.31,.24,1)
	_tree(-71.36,-437.58,4.68,.31,1)
	_tree(-39.85,-440.03,7.61,.32,1)
	_tree(-32.08,-440.95,9.83,.34,1)
	_tree(-26.73,-441.43,5.66,.30,1)
	_tree(10.81,-441.31,5.78,.18,1)
	_finish("Bay_wind_alder",219.,true)
	_begin()
	for patch in [Vector4(-79.7,-436.98,8.25,1.55),Vector4(-62.08,-439.05,4.84,1.21),Vector4(-40.1,-440.87,4.1,1.1),Vector4(-27.11,-441.26,8.9,1.72),Vector4(7.73,-441.94,6.15,1.62)]:
		_hedge(patch,7)
	_finish("North_spit_myrtle",135.,false)
	_begin()
	for i in 123:
		var x:=rand.randf_range(-86.,16.)
		var z:=-441.50+5.4*smoothstep(40.,88.,-x)+rand.randf_range(-3.54,.09)
		_tuft(x,z,rand.randf_range(.73,1.44),4 if i%4==0 else 1,0)
	_finish("Northern_seedheads",97.,false)
	set_meta("sites",{"groves":2,"trees":saplings,"shrubs":shrubs,"tufts":tufts,"triangles":geometry,"parts":site_names,"build_ms":(Time.get_ticks_usec()-start)*.001})
func _begin()->void:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	current=0
func _finish(label:String,range_:float,shadow:bool)->void:
	if current==0:return
	var m:=MeshInstance3D.new()
	m.name=label
	m.mesh=st.commit()
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end=range_
	m.visibility_range_end_margin=7.
	m.extra_cull_margin=.18
	add_child(m)
	geometry+=current
	site_names.append([label,current])
	st=null
func _point(x:float,z:float)->Vector3:
	return Vector3(x,ground.terrain_height(x,z),z)
func _vertex(p:Vector3,c:Color,n:Vector3,w:float)->void:
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(Vector2(w,1. if low else 0.))
	st.add_vertex(p)
func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,w:=0.,normal:=Vector3.UP)->void:
	_vertex(a,col,normal,w)
	_vertex(b,col,normal,w)
	_vertex(c,col,normal,w)
	current+=1
func _stem(start:Vector3,end:Vector3,a:float,b:float,pigment:Color,side_count:int)->void:
	var axis:=start.direction_to(end)
	var normal:=axis.cross(Vector3.BACK).normalized()
	var binorm:=axis.cross(normal).normalized()
	for k in side_count:
		var t:=k*TAU/side_count
		var u:=t+TAU/side_count
		var n:=normal*cos(t)+binorm*sin(t)
		var q:=normal*cos(u)+binorm*sin(u)
		var light:=(n+q+Vector3.UP*.68).normalized()
		var color:=pigment.lerp(Color("957048"),.09+.12*cos(t*2.))
		_tri(start+n*a,end+n*b,end+q*b,color,0.,light)
		_tri(start+n*a,end+q*b,start+q*a,color,0.,light)
func _tree(x:float,z:float,h:float,lean:float,palette:int)->void:
	low=false
	var foot:=_point(x,z)
	if foot.y<.45:return
	var drift:=rand.randf_range(-.16,.17)
	var base:=foot-Vector3.UP*.53
	var c:=foot+Vector3(lean*.05,.243,drift*.229)*h
	var joint:=foot+Vector3(lean*.522,.474,drift*.366)*h
	var crown:=foot+Vector3(lean,.802,drift*.678)*h
	_stem(base,c,h*.041,h*.023,STEM,6)
	_stem(c,joint,h*.023,h*.018,STEM,5)
	_stem(joint,crown,h*.018,h*.007,STEM,5)
	var angle:=rand.randf_range(0.,TAU)
	for i in 8:
		var k:=float(i)/7.
		var t:=angle+i*2.39996
		var ray:=Vector3(cos(t),0.,sin(t))
		var s:=c.lerp(joint,k*2.1) if k<.48 else joint.lerp(crown,(k-.48)*1.923)
		var d:=ray*h*lerpf(.257,.046,k)+Vector3(lean*.579,rand.randf_range(.146,.271),.015)*h
		var elbow:=s+Vector3(d.x*.575,d.y*.241,d.z*.675)
		var tip:=s+d
		_stem(s,elbow,.011*h,.0081*h,STEM,4)
		_stem(elbow,tip,.0083*h,.002*h,STEM,3)
		var size:=h*(.152+.07*sin(PI*k))*rand.randf_range(.842,1.059)
		var hue:Color=ALDER[rand.randi_range(0,4)] if palette else SALIX[rand.randi_range(0,4)]
		hue=hue.lerp(Color("adc45d"),k*.20 if palette==0 else k*.135)
		_leafmass(tip,Vector3(size,size*(.626 if palette else .738),size*.87),hue,1.)
	saplings+=1
func _leafmass(center:Vector3,size:Vector3,col:Color,motion:float)->void:
	var top:=center+Vector3(size.x*.18,size.y,0.)
	var bottom:=center-Vector3.UP*size.y*.87
	var prev:=Vector3.ZERO
	var halo:Array[Vector3]=[]
	var count:=8 if not low else 6
	var alt:=rand.randf_range(-1.,1.)
	var shadow:=col.lerp(Color("244e47"),.62)
	for i in count:
		var a:=TAU*i/count+alt
		halo.append(center+Vector3(cos(a)*rand.randf_range(.832,1.055),rand.randf_range(-.28,.28),sin(a)*rand.randf_range(.786,1.082))*size)
	for i in count:
		var a:=halo[i]
		var b:=halo[(i+1)%count]
		var na:=center.direction_to(a)
		var nb:=center.direction_to(b)
		var n:=(na+nb+Vector3.UP*1.975).normalized()
		var c:=col.lightened(rand.randf_range(.018,.116))
		_vertex(top,c,Vector3.UP,motion)
		_vertex(a,col,n,motion*.57)
		_vertex(b,col,n,motion*.57)
		_vertex(bottom,shadow,Vector3.UP,motion*.18)
		_vertex(b,col,n,motion*.57)
		_vertex(a,col,n,motion*.57)
		current+=2
		# A second, uneven layer of small tapered leaf clusters breaks
		# up the big masses along their silhouettes without alpha cards.
		var len:=size.x*rand.randf_range(.224,.409)
		var axis:=(na+Vector3.UP*rand.randf_range(-.22,.4)).normalized()
		var tang:=axis.cross(Vector3.UP).normalized()
		for j in (2 if low else 4):
			var rot:=.5*PI*j+alt
			var anchor:=a+axis*len*.102
			var d:=(axis*.76+tang*cos(rot)+Vector3.UP*sin(rot))*.787
			var blade:=anchor+d*len
			var w:=d.cross(axis).normalized()*len*.422
			var tint:=col.lightened(rand.randf_range(.045,.242)) if j%2 else col
			_tri(a-axis*len*.62-w*.619,a+axis*len*.09+w,blade,tint,motion,n)
			_tri(a-axis*len*.62-w*.619,blade,a+axis*len*.09-w,tint,motion,n)
func _hedge(patch:Vector4,num:int)->void:
	low=true
	var alder:=patch.y<0.
	for i in num:
		var x:=patch.x+rand.randf_range(-patch.z,patch.z)
		var z:=patch.y+rand.randf_range(-patch.w,patch.w)
		var p:=_point(x,z)
		if p.y<.29:continue
		var r:=rand.randf_range(.54,1.108)
		var c:Color=ALDER[i%5] if alder else SALIX[i%5]
		_leafmass(p+Vector3.UP*r*.53,Vector3(r,r*.765,.98*r),c,.34)
		shrubs+=1
func _tuft(x:float,z:float,h:float,palette:int,flower:int)->void:
	low=true
	var p:=_point(x,z)
	if p.y<.16:return
	p.y-=.081
	var col:Color=GRASS[rand.randi_range(0,4)]
	var height:=h*rand.randf_range(.53,.99)
	for j in 6:
		var a:=j*2.39996+x
		var outward:=Vector3(cos(a),0.,sin(a))
		var width:=outward.cross(Vector3.UP)*rand.randf_range(.042,.087)
		var send:=p+outward*rand.randf_range(.243,.601)+Vector3.UP*height*rand.randf_range(.56,1.09)
		var mid:=p.lerp(send,.47)+Vector3.UP*.147
		var tip:=col.lightened(.18)
		_vertex(p-width,col.darkened(.25),Vector3.UP,0.)
		_vertex(mid+width,col,Vector3.UP,.35)
		_vertex(mid-width,col,Vector3.UP,.35)
		_vertex(p-width,col.darkened(.25),Vector3.UP,0.)
		_vertex(p+width,col.darkened(.21),Vector3.UP,0.)
		_vertex(mid+width,col,Vector3.UP,.35)
		_vertex(mid-width,col,Vector3.UP,.35)
		_vertex(mid+width,col,Vector3.UP,.35)
		_vertex(send,tip,Vector3.UP,.92)
		current+=3
	if flower==0:
		for j in 2:
			var lean:=Vector3(rand.randf_range(-.25,.316),height*rand.randf_range(1.03,1.44),rand.randf_range(-.34,.33))
			var head:=p+lean
			_tri(p-Vector3.RIGHT*.012,p+Vector3.RIGHT*.012,head,col,.02)
			var stalk:=lean*.21+Vector3.RIGHT*.093
			for side in [Vector3.RIGHT,Vector3.FORWARD]:
				var band:Vector3=side*.055
				_tri(head-band,head+band,head+stalk,Color("eddfa6"),.32)
				_tri(head-band,head+band,head-stalk*.37,Color("dec897"),.32)
	else:
		var petal:Color=FLOWER[palette]
		var c:=p+Vector3(.097,height*1.092,.081)
		_tri(p-Vector3.RIGHT*.019,p+Vector3.RIGHT*.019,c,col,.024)
		for j in 5:
			var a:=j*TAU/5.+z
			var axis:=Vector3(cos(a),.52,sin(a))
			var side:=axis.cross(Vector3.UP)*.076
			var edge:=c+axis*(.137 if flower==1 else .168)
			_tri(c,edge-side,edge+side,petal,.375)
			_tri(edge-side,edge+side,edge+axis*.041,petal,.375)
		_tri(c+Vector3(-.058,.037,-.042),c+Vector3(.054,.037,-.04),c+Vector3(0.,.076,.065),Color("f0af4e"),.375)
	tufts+=1
func _physics_process(delta:float)->void:
	if not game.is_physics_processing() or not game.started or not game._can_walk():return
	var p:Vector3=game.pos
	if p.distance_squared_to(Vector3(62.,7.,449.))>33306. and p.distance_squared_to(Vector3(-36.,7.,-440.))>33306.:return
	wind=fmod(wind+delta,628.318531)
	mat.set_shader_parameter("wind",wind)
