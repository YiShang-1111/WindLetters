extends RefCounted
## R3.10 West-canal slice. The W3 route and BR17/BR18 collision are unchanged.
## The added quay is on the east side of F3, outside its protected volume.
const IVORY:=Color("ebddbf")
const HONEY:=Color("a18d72")
const ROCK:=Color("b4a68e")
const SHADOW:=Color("8d8879")
const STUCCO:=Color("e0c9a5")
const TIMBER:=Color("75594b")
const OAK:=Color("977459")
const WALNUT:=Color("593f39")
const IRON:=Color("5c5f65")
const GOLD:=Color("c1a16b")
const JADE:=Color("607d72")
const SAGE:=Color("8a9b73")
const GLASS:=Color("5c7680")
const GARDEN:=[Color("769268"),Color("799966"),Color("90a877"),Color("9db27a")]
const HOUSES:=["B0345","B0346","B0347","B0348","B0349","B0342","B0341","B0138","B0143"]
const WALK_XZ:=[Vector2(-359.85,50.3),Vector2(-362.75,42.0),Vector2(-369.65,41.21),Vector2(-371.65,37.60),Vector2(-373.17,32.73)]
const DECK_A:=Vector2(-373.17,32.73)
const DECK_B:=Vector2(-377.68,22.12)
const DECK_Y:=1.28
const WHEEL:=Vector3(-372.31,2.84,25.75)
var m:Node3D
var o:=Vector3.ZERO
var u:=Vector3.RIGHT
var v:=Vector3.BACK
var yaw:=0.
var rng:=RandomNumberGenerator.new()

func _frame(a:Vector3,t:Vector3)->void:
	o=a
	u=Vector3(t.x,0.,t.z).normalized()
	v=Vector3(-u.z,0.,u.x)
	yaw=-atan2(u.z,u.x)

func _p(x:float,y:float,z:float)->Vector3:
	return o+u*x+Vector3.UP*y+v*z

func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	m.add_tri(a,b,c,color,false)
	m.add_tri(a,c,d,color,false)

func _box(x:float,y:float,z:float,a:float,b:float,c:float,color:Color,solid:=false)->void:
	m.box(_p(x,y,z),Vector3(a,b,c),color,yaw,solid)

func _panel(x:float,y:float,z:float,a:float,b:float,color:Color)->void:
	var q:=_p(x-a*.5,y,z)
	_q(q,q+u*a,q+u*a+Vector3.UP*b,q+Vector3.UP*b,color)

func _stroke(a:Vector3,b:Vector3,r:float,c:Color)->void:
	var d:Vector3=b-a
	if d.length_squared()<.00001:return
	var f:Vector3=d.normalized().cross(Vector3.UP)
	if f.length_squared()<.001:f=u
	f=f.normalized()*r
	var g:=d.normalized().cross(f)
	_q(a-f-g,b-f-g,b+f-g,a+f-g,c)
	_q(a-f+g,a+f+g,b+f+g,b-f+g,c.lightened(.08))
	_q(a-f-g,a-f+g,b-f+g,b-f-g,c.darkened(.08))
	_q(a+f-g,b+f-g,b+f+g,a+f+g,c)

func _world(xz:Vector2,y:float)->Vector3:return Vector3(xz.x,y,xz.y)

func _bank(data:Dictionary)->Array[Vector3]:
	var path:Array[Vector3]=[]
	# First two stations are footway-height. Lower ones are fixed above the water shelf.
	path.append(_world(WALK_XZ[0],m.ground(WALK_XZ[0].x,WALK_XZ[0].y)+.10))
	var head_land:float=m.ground(WALK_XZ[1].x,WALK_XZ[1].y)
	var head_deck:float=m.floor_at(WALK_XZ[1].x,WALK_XZ[1].y,head_land+1.8)
	path.append(_world(WALK_XZ[1],maxf(head_land+.09,head_deck)))
	path.append(_world(WALK_XZ[2],6.82))
	path.append(_world(WALK_XZ[3],4.17))
	path.append(_world(WALK_XZ[4],DECK_Y))
	for j in range(path.size()-1):
		var a:Vector3=path[j]
		var b:Vector3=path[j+1]
		var d:=Vector3(b.x-a.x,0.,b.z-a.z)
		var step:=maxi(1,ceili(d.length()/.37))
		var side:=Vector3(-d.z,0.,d.x).normalized()
		# A continuous 2.8 m ramp drives walking. Stone nosings are thin, visual-only.
		m.ramp(a,b,2.82,ROCK,true)
		for i in step:
			var p:Vector3=a.lerp(b,(i+.1)/step)
			var e:Vector3=a.lerp(b,(i+.88)/step)
			var c:Color=[ROCK,IVORY.darkened(.11),HONEY.lightened(.19)][(i+j*3)%3]
			_q(p-side*1.38+Vector3.UP*.021,p+side*1.38+Vector3.UP*.021,e+side*1.38+Vector3.UP*.021,e-side*1.38+Vector3.UP*.021,c)
			if j==0:continue
			_stroke(p+Vector3.UP*.022-side*1.39,p+Vector3.UP*.022+side*1.39,.018,HONEY)
			# The railing stays at the bank-side addition, >10m from the low-flight centerline.
			if i%4==0:
				var r:=p-side*1.32
				var q:Vector3=a.lerp(b,minf(1.,(i+4.15)/step))-side*1.32
				_stroke(r+Vector3.UP*.74,q+Vector3.UP*.74,.051,WALNUT)
				_stroke(r+Vector3.UP*.37,q+Vector3.UP*.37,.035,IRON)
				_stroke(r-Vector3.UP*.11,r+Vector3.UP*.82,.066,WALNUT)
				# Short piers beneath the ramp are visible against the stone bank.
				if j>1 and i%8==0:
					var bot:=Vector3(r.x,-.25,r.z)
					_stroke(bot,r,.19,TIMBER)
	return path

func _deck()->void:
	var d:=DECK_B-DECK_A
	var p:=_world(DECK_A.lerp(DECK_B,.5),DECK_Y)
	var a:=_world(DECK_A,DECK_Y)
	_frame(p,Vector3(d.x,0.,d.y).normalized())
	var L:=d.length()+2.08
	_box(0.,-.11,0.,L,.22,3.12,WALNUT,true)
	for j in range(ceili(L/.24)):
		var s:float=-L*.5+(j+.5)*.24
		var c:=OAK.lightened(float(j%5)*.028)
		_box(s,.014,0.,.219,.025,3.11,c)
		if j%7==0:
			for v0 in [-1.24,1.24]:
				_box(s,.035,v0,.062,.022,.063,IRON)
	for j in range(7):
		var x:=-L*.5+j*L/6.
		for side in [-1.,1.]:
			_box(x,-.46,side*1.29,.20,2.07,.22,TIMBER)
			_box(x,.22,side*1.29,.24,.54,.24,WALNUT)
		if j in [1,5]:_box(x,.64,-1.29,.24,1.14,.24,WALNUT)
	_box(0.,.59,-1.41,L,.11,.12,TIMBER)
	_box(0.,.27,-1.41,L,.055,.075,IRON)
	# Top of safety rails follows the quay, and ends are open for approach and exit.
	for j in range(5):
		var x:=-L*.44+j*(L*.88/4.)
		m.cyl(_p(x,.28,1.27),.118,.093,.58,SHADOW,10,false)
		m.cyl(_p(x,.57,1.27),.14,.124,.075,IVORY,10,false)
	for x in [-L*.23,L*.20]:
		var c:=_p(x,0.,1.01)
		_rope_coil(c)
	# Storehouse freight basket and rope at the landward end, outside the walking strip.
	for j in 3:
		var x:float=L*.36+j*.32
		_box(x,.28,1.01,.27,.55,.66,TIMBER)
		_box(x,.46,1.01,.284,.074,.70,WALNUT)
		_box(x,.076,1.01,.282,.073,.69,WALNUT)
	m.stats["r310_quay"]={"start":a,"end":_world(DECK_B,DECK_Y),"width":3.12}

func _rope_coil(c:Vector3)->void:
	for i in 47:
		var s:=float(i)/47.
		var t:=float(i+1)/47.
		var a:=TAU*s*2.97
		var b:=TAU*t*2.97
		var p:=c+Vector3(cos(a)*(.065+s*.26),.053,sin(a)*(.065+s*.26))
		var q:=c+Vector3(cos(b)*(.065+t*.26),.053,sin(b)*(.065+t*.26))
		_stroke(p,q,.017,Color("b49c70"))

func _twin_mat(mesh:Mesh,col:Color)->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=col
	mat.roughness=.9
	mesh.surface_set_material(0,mat)

func _wheel()->void:
	preload("res://r310_waterwheel.gd").new().mount(m,WHEEL)

func _millhouse()->void:
	# Shaft-driven wheel on the main canal. The compact overhung chamber sits on
	# its own stone bank-side footing and doesn't replace a neighboring parcel.
	_frame(Vector3(-369.90,0.,25.75),Vector3.BACK)
	for z in [-2.24,2.24]:
		_box(0.,3.82,z,.9,8.6,.83,ROCK,true)
	_box(0.,-.20,0.,6.41,1.00,4.18,ROCK,true)
	_box(0.,4.25,.28,6.13,7.95,3.66,ROCK,true)
	_box(0.,8.40,.25,6.48,.39,4.47,IVORY)
	_box(0.,10.26,.31,5.96,3.38,4.15,STUCCO,true)
	var roof_z:=.31
	var a:=_p(-3.35,11.96,roof_z-2.31)
	var b:=_p(3.35,11.96,roof_z-2.31)
	var c:=_p(3.35,11.96,roof_z+2.31)
	var d:=_p(-3.35,11.96,roof_z+2.31)
	var E:=_p(-3.35,13.71,roof_z)
	var F:=_p(3.35,13.71,roof_z)
	_q(a,b,F,E,JADE)
	_q(E,F,c,d,SAGE.darkened(.11))
	m.add_tri(a,E,d,IVORY,false)
	m.add_tri(b,c,F,IVORY,false)
	for k in range(12):
		var f:=k/12.
		_stroke(a.lerp(E,f)+Vector3.UP*.022,b.lerp(F,f)+Vector3.UP*.022,.041,JADE.darkened(.21))
		_stroke(c.lerp(F,f)+Vector3.UP*.022,d.lerp(E,f)+Vector3.UP*.022,.041,SAGE.darkened(.23))
	# Water-facing wall of the mill and timber trim. Local +Z faces west here.
	for y in [8.82,11.64]:
		_box(0.,y,2.43,6.06,.19,.18,TIMBER)
	for x in [-2.87,0.,2.87]:
		_box(x,10.23,2.43,.19,2.97,.16,TIMBER)
	for x in [-1.48,1.48]:
		_window(x,9.45,1.38,1.70,2.48,JADE)
	for x in [-2.25,2.25]:
		_stroke(_p(x,8.87,2.49),_p(x-signf(x)*.55,9.36,2.49),.083,OAK)
	for y in [1.39,3.24,5.07,6.91]:
		_box(0.,y,2.21,5.8,.095,.065,HONEY)
	_stroke(Vector3(WHEEL.x+.29,WHEEL.y,WHEEL.z),Vector3(-368.06,WHEEL.y,WHEEL.z),.205,IRON)

func _window(x:float,y:float,w:float,h:float,z:float,sh:Color,invert:=false)->void:
	var f:float=1. if not invert else -1.
	_panel(x,y-.088,z,w+.17,h+.17,TIMBER)
	_panel(x,y,z+f*.034,w,h,GLASS)
	_panel(x,y+h*.69,z+f*.039,w,.27*h,GLASS.lightened(.16))
	for dx in [-.36,0.,.36]:
		_panel(x+dx*w,y,z+f*.053,.051,h,IVORY)
	_panel(x,y+h*.46,z+f*.055,w,.056,IVORY)
	for s in [-1,1]:
		_box(x+s*(w*.5+.146),y+h*.5,z+f*.046,.223,h+.056,.065,sh)
		for j in range(6):
			_box(x+s*(w*.5+.146),y+.13+j*(h-.24)/5.,z+f*.086,.201,.056,.035,sh.lightened(.17))
	_box(x,y-.095,z+f*.089,w+.39,.125,.23,IVORY)

func _front_edge(d:Dictionary,line:Array)->int:
	var best:=INF
	var k0:=0
	for k in 4:
		var p:Vector2=m.v2(d.polygon[k]).lerp(m.v2(d.polygon[(k+1)%4]),.5)
		var z:=INF
		for j in range(line.size()-1):
			var c:=Geometry2D.get_closest_point_to_segment(p,m.v2(line[j]),m.v2(line[j+1]))
			z=minf(z,p.distance_squared_to(c))
		if z<best:
			best=z
			k0=k
	return k0

func _houses(data:Dictionary)->void:
	for row in data.parcels:
		if row.id not in HOUSES:continue
		var group:=String(row.group).split(":")
		var road:Array=[]
		for r in data.roads:
			if r.id==group[0]:
				road=r.centerline_xz
				break
		if road.is_empty():continue
		var id:=int(String(row.id).substr(1))
		var edge:=_front_edge(row,road)
		var a:Vector2=m.v2(row.polygon[edge])
		var b:Vector2=m.v2(row.polygon[(edge+1)%4])
		var C:Vector2=a.lerp(b,.5)
		var d:=Vector3(b.x-a.x,0.,b.y-a.y).normalized()
		var width:=a.distance_to(b)
		var center_y:float=m.ground(row.centre[0],row.centre[1])
		var h:float=float(row.h)
		for pad in data.landings:
			if pad.building==row.id:h=float(pad.y)-1.-center_y
		var y0:float=m.ground(C.x,C.y)
		var inward:Vector3=Vector3(row.centre[0]-C.x,0.,row.centre[1]-C.y).normalized()
		if Vector3(-d.z,0.,d.x).dot(inward)<0.:d=-d
		_frame(_world(C,y0),d)
		var floor_h:=clampf(h+(center_y-y0),5.0,19.0)
		var palette:Color=[JADE,Color("775b57"),Color("697a62"),Color("697583")][id%4]
		_panel(0.,.03,-.021,width-.12,minf(floor_h-.24,10.37),IVORY.darkened(float(id%6)*.028))
		var levels:=clampi(floori(floor_h/3.07),2,4)
		for j in levels:
			var floor_y:=.22+j*3.12
			var top:=minf(floor_h-.21,floor_y+3.09)
			if top-floor_y<2.39:continue
			_box(0.,floor_y+.10,-.083,width,.20,.29,TIMBER)
			_box(0.,top-.05,-.076,width,.21,.274,OAK)
			for s in [-1.,1.]:
				_box(s*(width*.5-.201),(top+floor_y)*.5,-.052,.24,top-floor_y,.194,TIMBER)
				_window(s*width*.272,floor_y+.60,minf(1.32,width*.18),minf(1.91,top-floor_y-.88),-.066,palette,true)
				var fixed:float=s*(width*.5-.35)
				_stroke(_p(fixed,top-.12,-.142),_p(fixed-s*.56,floor_y+.26,-.142),.083,TIMBER)
			if j!=0:_window(0.,floor_y+.62,1.18,minf(1.82,top-floor_y-.9),-.067,palette,true)
			if j==0:
				_box(0.,1.385,-.077,1.68,2.63,.091,WALNUT)
				_panel(0.,.19,-.125,1.49,2.44,palette)
				for s in [-1.,1.]:
					_panel(s*.346,.41,-.151,.53,.63,palette.darkened(.21))
					_panel(s*.346,1.19,-.151,.53,.956,GLASS)
					_panel(s*.346,1.18,-.173,.048,.97,IVORY)
				_box(.143,1.01,-.184,.086,.089,.10,GOLD)
				_box(0.,.073,-.13,1.76,.125,.49,IVORY)
		if row.id=="B0138":_workshop_front(width,floor_h)

func _workshop_front(w:float,h:float)->void:
	# B0138 shop heraldry at the street. Its rooftop pad and descent volume remain byte-identical.
	var cy:=minf(h*.52,3.49)
	_box(0.,cy,-.192,4.25,.50,.13,WALNUT)
	_panel(0.,cy-.205,-.27,4.12,.41,JADE)
	var sign_node:=Label3D.new()
	sign_node.name="P05_Street_Sign"
	sign_node.text="西渠香草工坊"
	sign_node.font=load("res://assets/TypeSans.otf")
	sign_node.font_size=64
	sign_node.pixel_size=.0044
	sign_node.modulate=Color("f2dda8")
	sign_node.outline_size=7
	sign_node.outline_modulate=WALNUT
	sign_node.basis=Basis(-u,Vector3.UP,-v)
	sign_node.position=_p(0.,cy,-.282)
	m.add_child(sign_node)
	for s in [-1.,1.]:
		_stroke(_p(s*2.01,cy+.12,-.30),_p(s*1.87,cy,-.30),.019,GOLD)
		_stroke(_p(s*1.87,cy,-.30),_p(s*2.01,cy-.12,-.30),.019,GOLD)

func _bridge(data:Dictionary)->void:
	for row in data.bridges:
		if row.id not in ["BR17","BR18"]:continue
		var a:=deg_to_rad(float(row.angle_deg))
		var T:=Vector2(cos(a),sin(a))
		var at:=Vector2(row.x,row.z)
		var L:float=row.span
		var W:float=row.deck_width
		var Q:=at-T*(L*.5+2.5)
		var R:=at+T*(L*.5+2.5)
		var H:=maxf(maxf(m.ground(Q.x,Q.y),m.ground(R.x,R.y))+.35,7.3)
		H=maxf(H,float(row.clear_height_water)+.95)
		if row.has("landing"):H=float(row.top)-.107
		_frame(_world(at,H),Vector3(T.x,0.,T.y))
		for s in [-1.0,1.0]:
			_box(0.,.860,s*(W*.50-.30),L+.10,.11,.69,IVORY)
			_box(0.,-.06,s*(W*.50+.038),L+.03,.088,.085,HONEY)
			for k in range(ceili(L/.61)):
				var x:=k*.61-L*.50+.32
				if x>L*.50-.12:break
				_box(x,.31,s*(W*.50+.017),.045,.56,.029,SHADOW)
				var c:Color=[IVORY.darkened(.08),IVORY.darkened(.19),ROCK][(k+int(s+1.))%3]
				_box(x+.20,.59,s*(W*.50+.030),.395,.37,.031,c)
			var radius:=L*.5
			for j in range(22):
				var t0:=lerpf(-radius,radius,j/22.)
				var t1:=lerpf(-radius,radius,(j+1.)/22.)
				var deep:=maxf(1.2,minf(H-1.9,5.1))
				var y0:float=-.79-deep*(1.-sqrt(maxf(0.,1.-pow(t0/radius,2.))))
				var y1:float=-.79-deep*(1.-sqrt(maxf(0.,1.-pow(t1/radius,2.))))
				if row.id=="BR17" and minf(absf(t0),absf(t1))<maxf(4.8,L*.16):
					y0=maxf(5.8-H,y0)
					y1=maxf(5.8-H,y1)
				var z:float=s*(W*.501+.018)
				_q(_p(t0+.038,y0+.041,z),_p(t1-.038,y1+.041,z),_p(t1-.038,y1+.29,z),_p(t0+.038,y0+.29,z),IVORY if j%2==0 else ROCK)

func _masonry_bank()->void:
	# Paint the dressed canal cut as eight adjoining masonry panels, bank-side of the dock.
	var W:=[Vector3(-374.03,7.95,17.9),Vector3(-373.1,8.43,20.7),Vector3(-371.10,8.55,23.6),Vector3(-370.60,8.70,27.4),Vector3(-369.6,9.04,30.7),Vector3(-369.03,9.23,34.4),Vector3(-368.61,9.27,38.0),Vector3(-366.76,9.38,41.4),Vector3(-366.23,9.44,44.9)]
	for i in range(W.size()-1):
		var A:Vector3=W[i]
		var B:Vector3=W[i+1]
		var botA:=Vector3(A.x,-.27,A.z)
		var botB:=Vector3(B.x,-.27,B.z)
		_q(botA,botB,B,A,SHADOW)
		var cols:=maxi(2,ceili(A.distance_to(B)/.79))
		var rows:=ceili(minf(A.y,B.y)/.43)
		for j in rows:
			var y:float=.17+j*.43
			if y>minf(A.y,B.y)-.27:break
			for k in range(cols+1):
				var lo:=clampf((k-(j%2)*.50)/cols,0.,1.)
				var hi:=clampf((k+1.-(j%2)*.50)/cols,0.,1.)
				if hi-lo<.046:continue
				var a:=A.lerp(B,lo+.012)-Vector3.RIGHT*.038
				var b:=A.lerp(B,hi-.012)-Vector3.RIGHT*.038
				a.y=y
				b.y=y
				var C:Color=ROCK.lightened(rng.randf_range(.012,.14))
				if j<4:C=C.lerp(JADE.darkened(.145),.33-.042*j)
				_q(a,b,b+Vector3.UP*.366,a+Vector3.UP*.366,C)
		_stroke(A,B,.115,IVORY.darkened(.09))

func _pad_detail(data:Dictionary)->void:
	for p in data.landings:
		if p.id!="P05":continue
		# Keep the actual R3.6 floor and center marker. Only overlay shaded boards.
		var world_y:float=float(p.y)+.043
		var a:Vector3=m.pos(p.polygon[0],world_y)
		var b:Vector3=m.pos(p.polygon[1],world_y)
		var c:Vector3=m.pos(p.polygon[2],world_y)
		var d:Vector3=m.pos(p.polygon[3],world_y)
		var S:=SurfaceTool.new()
		S.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx:=19
		var ny:=5
		for i in nx:
			var u0:float=(i+.045)/nx
			var u1:float=(i+.955)/nx
			var A:Vector3=a.lerp(b,u0)
			var B:Vector3=a.lerp(b,u1)
			var D:Vector3=d.lerp(c,u0)
			var C:Vector3=d.lerp(c,u1)
			for j in ny:
				var v0:float=(j+.024)/ny
				var v1:float=(j+.977)/ny
				var pts:=[A.lerp(D,v0),B.lerp(C,v0),B.lerp(C,v1),A.lerp(D,v1)]
				var tint:=OAK.lightened(.04+float((i*7+j*3)%9)*.023)
				for k in [0,1,2,0,2,3]:
					S.set_normal(Vector3.UP)
					S.set_color(tint.srgb_to_linear())
					S.add_vertex(pts[k])
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.98
		var node:=MeshInstance3D.new()
		node.name="R310_P05_DeckFinish"
		node.mesh=S.commit()
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(node)
		m.box(Vector3(p.x,world_y+.005,p.z),Vector3(1.68,.016,1.68),Color("d4c586"),0.,false)

func build(world:Node3D,data:Dictionary)->void:
	m=world
	rng.seed=3101214
	var p:=_bank(data)
	_deck()
	_masonry_bank()
	_millhouse()
	_wheel()
	_houses(data)
	_pad_detail(data)
	_bridge(data)
	m.stats["r310_steps"]=p
	m.stats["r310_houses"]=HOUSES.size()
	m=null
