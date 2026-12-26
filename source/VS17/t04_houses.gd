extends "res://r321_bridge.gd"
# Six houses on the herb market, ordered west to east.
const PLASTER:=Color("f4dfbb")
const CREAM:=Color("ffedca")
const OAK:=Color("653e32")
const FIR:=Color("30534e")
const CLAY:=Color("aa533b")
const INDIGO:=Color("394e69")
const JADE:=Color("45716b")
const TILES:=[JADE,CLAY,INDIGO,Color("994c37"),Color("ab5c40"),Color("496578")]
const LIFTS:=[.62,.48,1.22,.32,.62,1.13]
const HEIGHTS:=[4.32,4.94,6.11,3.46,5.04,4.38]
var plots:=[]
var base:=0.
var pitch:=0.
var tile:=CLAY
var lift:=0.
var shop:=0

func start(city:Node3D)->void:
	name="T04_HerbMarket"
	town=city
	world=city.get_parent()
	mat=ShaderMaterial.new()
	mat.shader=preload("res://t04_paint.gdshader")

func finish()->void:
	_flush("Rooflines",1540.)
	get_child(0).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	town.stats["t04_roofs"]=plots

func _physics_process(_dt:float)->void:
	if is_instance_valid(world) and world.is_physics_processing():
		mat.set_shader_parameter("evening",clampf(world.night_mix+.54*world.dusk_mix,0.,1.))

func _beam(a:Vector3,b:Vector3,width:float,depth:float,tint:Color)->void:
	var d:=(b-a)*.5
	var ortho:=Vector3.BACK if absf(d.normalized().z)<.9 else Vector3.RIGHT
	var u:=d.cross(ortho).normalized()
	_block(a+d,d,u*width*.5,d.normalized().cross(u)*depth*.5,tint)

func _solid_box(at:Vector3,size:Vector3,tint:Color)->void:
	_box(at.x,at.y,at.z,size.x,size.y,size.z,tint,1.)
	var u:=Vector3.RIGHT*size.x*.5
	var v:=Vector3.UP*size.y*.5
	var w:=Vector3.BACK*size.z*.5
	var corners:=[at-u-w,at+u-w,at+u+w,at-u+w]
	var edge:=PackedVector2Array()
	for j in 4:
		var a:=_p(corners[j])
		var b:=_p(corners[(j+1)%4])
		edge.append(Vector2(a.x,a.z))
		town._tris.append_array(PackedVector3Array([a-v,b-v,b+v,a-v,b+v,a+v]))
		town._tris.append_array(PackedVector3Array([_p(at+v),a+v,b+v]))
	town._reg_poly(edge,pivot.y+at.y-v.y,pivot.y+at.y+v.y,true)

func _facet(a:Vector3,b:Vector3,c:Vector3,axis:Vector3,tint:Color)->void:
	var norm:=(c-a).cross(b-a).normalized()
	if norm.y<0.:
		var swap:=b
		b=c
		c=swap
		norm=-norm
	if norm.y<.005:return
	_tri(a,b,c,tint,2.)
	var along:=norm.cross(axis).normalized()
	for i in 3:
		var v:Vector3=[a,b,c][i]
		uv2[uv2.size()-3+i]=Vector2(v.dot(axis),v.dot(along))
	var x:=_p(a)
	var y:=_p(b)
	var z:=_p(c)
	town._tris.append_array(PackedVector3Array([x,y,z]))
	town._reg_slope(x,y,z)
	var n:=(z-x).cross(y-x)
	var plane:=Vector3(-n.x,n.dot(x),-n.z)/n.y
	var poly:=PackedVector2Array([Vector2(x.x,x.z),Vector2(y.x,y.z),Vector2(z.x,z.z)])
	var lo:=poly[0].min(poly[1]).min(poly[2])
	var hi:=poly[0].max(poly[1]).max(poly[2])
	town._cells(lo,hi,[2,poly,base-.02,maxf(x.y,maxf(y.y,z.y)),plane],town._solid)

func _skin(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color)->void:
	var line:=(b-a).normalized()
	_facet(a,b,c,line,tint)
	_facet(a,c,d,line,tint)

func house(b:Dictionary,idx:int,cap:float)->void:
	shop=idx-436
	var corners:Array=b.polygon
	var a:Vector3=town.pos(corners[0],cap)
	var b1:Vector3=town.pos(corners[1],cap)
	var c:Vector3=town.pos(corners[2],cap)
	var w:=a.distance_to(b1)*.5
	var l:=b1.distance_to(c)*.5
	base=cap
	lift=LIFTS[shop]
	pitch=HEIGHTS[shop]
	tile=TILES[shop]
	_frame((a+c)*.5,b1-a)
	var terrace:=4.65 if shop==3 else 0.
	var length:=l-terrace*.5
	var center:=-terrace*.5
	_solid_box(Vector3(0.,lift*.5,center),Vector3(w*2.,lift,length*2.),PLASTER)
	for s:float in [-1.,1.]:
		var z:=center+s*length
		_box(0.,lift-.094,z,2.*w+.12,.181,.29,OAK)
		_box(0.,lift-.255,z,2.*w+.08,.089,.18,CUT)
		_box(0.,-.041,z,2.*w,.13,.188,WOOD)
		for k in 9:
			var x:float=(k-4)*w*.229
			_box(x,lift-.287,z+.124*s,.143,.337,.235,WOOD)
			if lift>.85:_box(x,.451,z+.021*s,.092,.89,.1,OAK)
		_box(s*w,lift-.13,center,.121,.27,length*2.,OAK)
	var front_gable:=shop in [1,2,5]
	if front_gable:
		_gabled(w,l,shop==2)
	elif shop==3:
		_garden(w,l,length,center)
	else:
		_hipped(w,l,shop==4)
	if shop in [0,1,5]:
		var x:float=w*(.43 if shop==1 else -.52)
		var z:float=l*(.48 if shop==5 else -.25)
		_chimney(x,z,lift+pitch+.71)
	if shop==2:
		_sidework(w,l)
		_finial(lift+pitch)
	plots.append([idx,cap,cap+lift+pitch,_p(Vector3(0.,lift+pitch,center)),w,l])

func _gabled(w:float,l:float,high:bool)->void:
	var ridge:=lift+pitch
	var extension:=.06 if shop!=5 else .10
	for s:float in [-1.,1.]:
		var x:=s*(w+extension)
		var left:=Vector3(x,lift,-l-.37)
		var right:=Vector3(x,lift,l+.37)
		_skin(left,right,Vector3(0,ridge,right.z),Vector3(0,ridge,left.z),tile)
		_box(x,lift-.059,0.,.132,.218,l*2.+.81,OAK)
		var z:=l*s
		var peak:=Vector3(0,ridge,z)
		_tri(Vector3(-w,lift,z),Vector3(w,lift,z),peak,PLASTER,1.)
		_box(0.,lift+.145,z,2.*w,.214,.175,OAK)
		for j:float in [-1.,1.]:
			var low:=Vector3(w*j,lift,z)
			town._tris.append_array(PackedVector3Array([_p(low),_p(peak),_p(Vector3(0.,lift,z))]))
			_beam(low,peak,.274,.236,OAK)
			_beam(Vector3((w+extension)*j,lift,z+s*.336),Vector3(0,ridge,z+s*.336),.196,.184,WOOD)
			_beam(Vector3(w*j,lift+.112,z+s*.37),Vector3(0,ridge+.112,z+s*.37),.073,.125,BRASS)
			_q(low,peak,peak+Vector3.BACK*.34*s,low+Vector3.BACK*.34*s,OAK)
			_beam(Vector3(j*1.39,lift,z+s*.077),Vector3(j*1.39,lift+pitch*.636,z+s*.077),.153,.157,OAK)
			_beam(Vector3(j*1.39,lift+.16,z+s*.076),Vector3(j*2.53,lift+pitch*.35,z+s*.076),.152,.14,WOOD)
		var beam_y:=lift+.62*pitch
		_box(0.,beam_y,z+s*.077,w*.79,.17,.18,OAK)
		_box(0.,beam_y+.176*pitch,z+s*.062,.146,.35*pitch,.17,OAK)
		if high:_rose_window(z,s,lift+pitch*.324)
		else:
			_window(0.,lift+1.44,z+s*.19,s,1.39,1.83)
			_box(0.,lift+.387,z+s*.216,2.23,.149,.5,WOOD)
	_box(0.,ridge+.02,0.,.258,.203,l*2.+.98,tile.lightened(.19))

func _window(x:float,y:float,z:float,s:float,w:float,h:float)->void:
	_face(x,y,z,w+.24,h+.26,OAK)
	_face(x,y,z+.02*s,w+.084,h+.1,CREAM)
	_face(x,y,z+.052*s,w,h,INK,3.)
	for j in [-1.,1.]:
		_face(x+j*w*.221,y,z+.068*s,.043,h,CUT)
		_face(x+j*w*.719,y,z+.048*s,w*.26,h+.12,FIR)
		for row in range(-3,4):_face(x+j*w*.719,y+h*row*.136,z+.072*s,w*.255,.045,JADE)
	_face(x,y+h*.12,z+.081*s,w,.047,CREAM)
	_box(x,y-.5*h-.114,z+.08*s,w+.48,.106,.31,CUT)

func _rose_window(z:float,s:float,y:float)->void:
	var loc:=Vector3(0,y,z+s*.19)
	for j in 28:
		var a:=_ray(TAU*j/28.,false)
		var b:=_ray(TAU*(j+1)/28.,false)
		_q(loc+a*1.29,loc+b*1.29,loc+b*1.08,loc+a*1.08,WOOD if j%2 else OAK)
		_q(loc+a*1.08,loc+b*1.08,loc+b*.987,loc+a*.987,GOLD,4.)
		_tri(loc,loc+a*.987,loc+b*.987,TEAL if j%7<4 else INDIGO,3.)
		if j%7==0:
			var v:=loc+Vector3.BACK*.04*s
			_tri(v+a*.934,v+b*.38,v+b*.09,CREAM,4.)
			_tri(v+a*.934,v+_ray(TAU*(j-1)/28.,false)*.38,v,GOLD,4.)
	_box(0.,y-1.416,z+s*.196,2.86,.149,.47,OAK)

func _chimney(x:float,z:float,y:float)->void:
	_solid_box(Vector3(x,(y+lift)*.5,z),Vector3(.843,y-lift,.862),Color("cf9673"))
	_box(x,y-.23,z,1.01,.22,1.02,OAK)
	_box(x,y,z,1.14,.178,1.15,CUT)
	for j:float in [-1.,1.]:
		_box(x+j*.235,y+.19,z,.307,.31,.433,CLAY)
		_box(x+j*.235,y+.36,z,.353,.10,.486,OAK)
func _hipped(w:float,l:float,broken:bool)->void:
	var ridge:=lift+pitch
	var run:=l-(2.55 if broken else 3.58)
	var edge:=w+.105
	var end:=l+.32
	var t:=.306 if broken else .54
	var y:=lift+pitch*(.582 if broken else .54)
	var inner:=edge*(1.-t)
	var shoulder:=lerpf(end,run,t)
	for s:float in [-1.,1.]:
		var a:=Vector3(s*edge,lift,-end)
		var b:=Vector3(s*edge,lift,end)
		var c:=Vector3(s*inner,y,shoulder)
		var d:=Vector3(s*inner,y,-shoulder)
		_skin(a,b,c,d,tile)
		_skin(d,c,Vector3(0,ridge,run),Vector3(0,ridge,-run),tile.lightened(.045))
		_box(s*edge,lift-.055,0.,.138,.161,2.*end,OAK)
		_box(0.,lift-.062,s*end,2.*edge+.15,.182,.15,WOOD)
		var e:=Vector3(-edge,lift,s*end)
		var f:=Vector3(edge,lift,s*end)
		var g:=Vector3(inner,y,s*shoulder)
		var h:=Vector3(-inner,y,s*shoulder)
		_skin(e,f,g,h,tile)
		_facet(h,g,Vector3(0,ridge,s*run),Vector3.RIGHT,tile.lightened(.052))
		for j:float in [-1.,1.]:
			var knee:=Vector3(inner*j,y,s*shoulder)
			_beam(Vector3(j*edge,lift,s*end),knee,.152,.146,tile.lightened(.22))
			_beam(knee,Vector3(0,ridge,s*run),.162,.16,tile.lightened(.22))
		if broken:
			_box(0.,y,s*shoulder,2.*inner,.098,.138,BRASS)
			_box(s*inner,y,0.,.124,.091,2.*shoulder,BRASS)
		# A glazed attic centered in the end slope.
		var z:=s*(end-.32)
		var apex:=lift+2.11
		var w0:=1.174
		_solid_box(Vector3(0,lift+.982,z-s*.77),Vector3(2.14,1.965,1.54),PLASTER)
		_window(0.,lift+1.13,z+s*.04,s,1.1,1.10)
		_tri(Vector3(-w0,apex-.16,z),Vector3(w0,apex-.16,z),Vector3(0,apex+.67,z),PLASTER)
		for j:float in [-1.,1.]:
			var u:=Vector3(w0*j,apex-.16,z+.18*s)
			var v:=Vector3(0,apex+.67,z+.18*s)
			var back:=Vector3.BACK*-s*2.31
			_skin(u,u+back,v+back,v,INDIGO)
			_beam(u,v,.131,.16,CREAM)
	_box(0.,ridge,0.,.235,.219,run*2.+.29,tile.lightened(.22))

func _garden(w:float,l:float,span:float,center:float)->void:
	var ridge:=lift+pitch
	var edge:=center+span
	var z0:=center-.77
	for s:float in [-1.,1.]:
		var z:=center+s*(span+.26)
		var a:=Vector3(-w,lift,z)
		var b:=Vector3(w,lift,z)
		var c:=Vector3(w,ridge,z0)
		var d:=Vector3(-w,ridge,z0)
		_skin(a,b,c,d,tile)
		_box(0.,lift-.067,z,2.*w,.158,.214,OAK)
		_tri(Vector3(w*s,lift,-l),Vector3(w*s,lift,edge),Vector3(w*s,ridge,z0),PLASTER)
		_box(s*(w-.115),.49,(l+edge)*.5,.177,.964,l-edge,OAK)
		_box(s*(w-.115),1.02,(l+edge)*.5,.273,.125,l-edge,CUT)
	_box(0.,ridge,z0,2.*w,.174,.251,CLAY)
	_solid_box(Vector3(0.,.088,(edge+l)*.5),Vector3(2.*w,.176,l-edge),Color("bb9771"))
	for i in 17:
		_box((i-8)*w*.116,.652,l-.152,.079,.935,.079,FIR)
	_box(0.,1.132,l-.152,2.*w,.13,.144,WOOD)
	_box(0.,.289,l-.152,2.*w,.17,.21,WOOD)
	# Keep the middle clear. Two planters mark the edge of the herb terrace.
	for s:float in [-1.,1.]:
		var x:=s*(w-.77)
		_solid_box(Vector3(x,.44,l-2.265),Vector3(1.,.52,3.22),WOOD)
		_box(x,.727,l-2.265,1.094,.143,3.38,CUT)
		for j in 7:
			var z:=l-.91-j*.427
			for k in 7:
				var a:=TAU*k/7.
				var u:=Vector3(cos(a),0,sin(a))
				var tip:=Vector3(x,.77,z)+u*.55+Vector3.UP*(.388+.25*sin(j*2.65+k*3.7))
				var center_pos:=Vector3(x,.74,z)
				var t:=u.cross(Vector3.UP)*.149
				_q(center_pos,center_pos.lerp(tip,.57)+t,tip,center_pos.lerp(tip,.57)-t,Color("7d9b50") if (j+k)%2 else FIR)
			if j%2==0:_box(x,1.36,z,.183,.218,.187,Color("ae93ce"))

func _sidework(w:float,l:float)->void:
	# Exposed party walls over the two lower neighbours.
	var old_axis:=xaxis
	var old_depth:=zaxis
	var old_pivot:=pivot
	for s:float in [-1.,1.]:
		_frame(old_pivot+old_axis*w*s,-old_depth*s)
		# The shorter neighbouring houses leave a strip of this wall
		# exposed to the rear court. Keep the painted panels on that strip.
		var exposed:=5.75 if s<0. else 4.0
		var cx:float=-s*(l-exposed*.5-.08)
		_face(cx,-9.66,.029,exposed,11.89,Color("dfc7a8"),1.)
		for j:float in [-1.,1.]:
			_box(cx+j*(exposed*.5-.12),-9.58,.083,.164,11.75,.151,WOOD)
		for level in [-4.05,-7.48,-11.07,-14.97]:
			_box(cx,level,.091,exposed,.177,.19,WOOD)
			_box(cx,level-.123,.095,exposed,.069,.201,CREAM)
		for level in [-5.72,-9.26]:
			if s<0.:
				for j:float in [-1.,1.]:_window(cx+j*1.24,level,.129,1.,1.13,1.97)
			else:_window(cx,level,.129,1.,1.43,2.03)
		_face(cx,-13.43,.087,1.89,3.06,WOOD)
		_face(cx,-13.49,.11,1.6,2.91,FIR)
		for j in range(-3,4):_face(cx+j*.221,-13.49,.129,.026,2.88,TEAL)
		_box(cx,-12.05,.21,2.06,.151,.48,CUT)
		_box(cx+.52,-13.61,.15,.119,.203,.135,GOLD,4.)
		_face(0.,-1.41,.028,l*2.-.09,4.86,PLASTER,1.)
		for y in [-3.75,-.37,.82]:
			_box(0.,y,.094,l*2.,.182,.172,OAK)
		for i in range(-4,5):
			var z:=l*.23*i
			_box(z,-1.44,.062,.153,4.764,.146,WOOD)
			if i<4:
				_beam(Vector3(z,-.37,.115),Vector3(z+l*.23,.83,.115),.114,.103,OAK)
				if i in [-4,-3,2,3]:_window(z+l*.115,-1.97,.135,1.,.91,1.54)
	_frame(old_pivot,old_axis)

func _finial(y:float)->void:
	var z:=.82
	_solid_box(Vector3(0.,y+.376,z),Vector3(.55,.81,.55),FIR)
	_solid_box(Vector3(0.,y+1.55,z),Vector3(.098,1.67,.102),BRASS)
	_box(0.,y+2.48,z,.232,.225,.203,GOLD,4.)
	_box(0.,y+1.74,z,2.5,.094,.078,GOLD,4.)
	_tri(Vector3(1.62,y+1.74,z),Vector3(1.04,y+1.99,z),Vector3(1.04,y+1.49,z),GOLD,4.)
	for k in 3:
		var x:float=-1.54+k*.257
		_q(Vector3(x,y+2.1,z),Vector3(x+.223,y+2.1,z),Vector3(x+.516,y+1.74,z),Vector3(x+.293,y+1.74,z),BRASS,4.)
		_q(Vector3(x,y+1.38,z),Vector3(x+.223,y+1.38,z),Vector3(x+.516,y+1.74,z),Vector3(x+.293,y+1.74,z),GOLD,4.)
