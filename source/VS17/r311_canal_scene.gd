extends "res://r310_westcanal.gd"
## R325: local pier guards; water mesh, terrain, route and South skiffs unchanged.
## Dress the shore along the surveyed height contours rather than flattening it.
const LIMESTONE:=[Color("ad9e89"),Color("b6aa94"),Color("c3b69e"),Color("a79c8e"),Color("bcb099")]
const MOSS:=Color("657761")
const FERNS:=[Color("446a52"),Color("6f8a5d"),Color("789c6a"),Color("86a475")]
const BRIGHTLEAF:=[Color("8b9c65"),Color("a5b481"),Color("6a8e5a"),Color("738f5e")]
const FLOWERS:=[Color("c3a7ac"),Color("dfc095"),Color("a5a7ca"),Color("e5d4b5")]
const TAR:=Color("45494b")
const REDWOOD:=Color("98624d")
const SHADEWOOD:=Color("654d42")
const DYE:=Color("59746d")
var skiffs:Node3D
var _stat_banks:=0
var _plant_quads:=0

func _channel(z:float)->float:
	if z<=8.:return -395.+(z-8.)*(-2.)/(-90.)
	if z<=69.:return -395.+(z-8.)*24./61.
	return -371.+(z-69.)*14./46.

func _shore(z:float,h:float,side:float)->Vector3:
	var x:=_channel(z)
	var lo:=7.20
	var hi:=23.25
	var last:=lo
	for j in range(1,35):
		var s:=lerpf(lo,hi,j/34.)
		if m.ground(x+side*s,z)>=h:
			for k in 7:
				var p:float=(last+s)*.5
				if m.ground(x+side*p,z)>=h:s=p
				else:last=p
			return Vector3(x+side*maxf(last-.09,7.20),h,z)
		last=s
	return Vector3(x+side*hi,h,z)

func _coursed(a:float,b:float,side:float)->void:
	var y_levels:=[-.36,.30,.82,1.29,1.73,2.13,2.59,2.98,3.45,3.94,4.51,5.04,5.63,6.20]
	var width:=b-a
	for j in range(y_levels.size()-1):
		var y:float=y_levels[j]
		var y1:float=y_levels[j+1]
		var L:=_shore(a,y,side)
		var U:=_shore(a,y1,side)
		var step:=maxi(3,ceili(width/1.25))
		for k in step:
			var z:=lerpf(a,b,(k+1.)/step)
			var A:=_shore(z,y,side)
			var B:=_shore(z,y1,side)
			_q(L,A,B,U,MOSS.darkened(.22) if y<.36 else SHADOW)
			L=A
			U=B
		for k in range(step+1):
			var l:=clampf((k-(j%2)*.50)/step,0.,1.)
			var r:=clampf((k+1.-(j%2)*.50)/step,0.,1.)
			if r-l<.02:continue
			var z0:=a+width*l+.029
			var z1:=a+width*r-.029
			var A:=_shore(z0,y+.021,side)
			var B:=_shore(z1,y+.023,side)
			var C:=_shore(z1,y1-.026,side)
			var D:=_shore(z0,y1-.021,side)
			var offset:=Vector3(-side*.078,0.,0.)
			var color:Color=LIMESTONE[(k+2*j)%LIMESTONE.size()].lightened(rng.randf_range(0.,.065))
			var wet:=.58*(1.-smoothstep(.08,2.3,y))
			color=color.lightened(.289).lerp(Color("7fa1a0"),wet)
			var mil:=offset*1.9
			var dir:=(B-A).normalized()
			var q:=.055+float(k%3)*.015
			var da:=A.lerp(D,.073)+dir*q+mil
			var db:=B.lerp(C,.087)-dir*q+mil
			var dc:=C.lerp(B,.086)-dir*q+mil
			var dd:=D.lerp(A,.078)+dir*q+mil
			_q(A+offset,B+offset,db,da,color.darkened(.13))
			_q(da,db,dc,dd,color)
			_q(dd,dc,C+offset,D+offset,color.lightened(.105))
			if j%4==1 and (k+j)%7==0:
				_lichen(A.lerp(D,.38)+offset*2.12,B.lerp(C,.39)+offset*2.12,side)
	# Continuous cap, split into physical-looking hewn slabs rather than a straight strip.
	var n:=maxi(2,ceili(width/.96))
	for i in range(n):
		var z0:=lerpf(a,b,(i+.04)/n)
		var z1:=lerpf(a,b,(i+.96)/n)
		var p:=_shore(z0,6.21,side)-Vector3.RIGHT*(side*.14)
		var q:=_shore(z1,6.21,side)-Vector3.RIGHT*(side*.14)
		var r:=q+Vector3.RIGHT*(side*.38)+Vector3.UP*.13
		var s:=p+Vector3.RIGHT*(side*.38)+Vector3.UP*.13
		_q(p,q,r,s,IVORY.darkened(.08+float(i%3)*.017))
		_q(p-Vector3.UP*.095,q-Vector3.UP*.095,q,p,HONEY)
	_stat_banks+=1

func _lichen(a:Vector3,b:Vector3,side:float)->void:
	var t:=b-a
	var x:=a+t*rng.randf_range(.18,.66)
	var l:=Vector3(0.,.09,-.07)
	var q:=Vector3(0.,-.055,t.length()*.37)
	_q(x,x+l,x+l+q,x+q,MOSS.lightened(.10))
	_q(x+Vector3.UP*.027,x+q+Vector3.UP*.025,x+q*1.22+Vector3.UP*.042,x+q*.35+Vector3.UP*.078,FERNS[1])

func _foliage(p:Vector3,scale_m:float,grow:=false)->void:
	for j in range(7):
		var a:=TAU*j/7.+rng.randf_range(-.17,.26)
		var U:=Vector3(cos(a),0.,sin(a))
		var V:=Vector3(-U.z,0.,U.x)
		var h:=scale_m*(.52+.45*rng.randf())
		var tip:=p+U*h*.71+Vector3.UP*h*(.74 if grow else .51)
		var mid:=p+U*h*.34+Vector3.UP*h*.53
		_stroke(p,mid,maxf(.012,h*.027),FERNS[j%4])
		_stroke(mid,tip,maxf(.009,h*.023),FERNS[j%4])
		for i in range(5):
			var P:=p.lerp(mid,i/3.) if i<3 else mid.lerp(tip,(i-2.)/3.)
			var s:=h*(.29-.036*i)
			for f in [-1.,1.]:
				var E:Vector3=P+V*s*f+U*s*.56+Vector3.UP*s*.06
				_q(P-U*s*.11,P+U*s*.37,E,E-V*s*f*.24,BRIGHTLEAF[(j+i)%4])
				_plant_quads+=1

func _reeds(p:Vector3,scale_m:float)->void:
	for j in 9:
		var a:=TAU*j/9.
		var v1:=Vector3(cos(a),0.,sin(a))
		var v2:=Vector3(-v1.z,0.,v1.x)
		var h:=scale_m*rng.randf_range(.48,1.02)
		var a0:=p+v1*.033
		var b0:=p+v1*(h*.29)+Vector3.UP*h*.72
		var q:=p+v1*(h*.51)+Vector3.UP*h
		var s:=v2*h*.043
		_q(a0+s,a0-s,b0-s,b0+s,FERNS[j%4])
		m.add_tri(b0+s,b0-s,q,BRIGHTLEAF[j%4],false)
		if j in [2,5,8]:
			_stroke(q-Vector3.UP*.116,q+Vector3.UP*.054,.030*h,Color("9b7754"))

func _bank_gardens()->void:
	for s in [-1.0,1.0]:
		for z in [13.3,17.0,22.6,27.7,32.1,35.6,40.2,45.2,60.1,64.7,69.4,73.9]:
			if s>0. and z>17. and z<46.:continue
			var q:=_shore(z,6.28,s)
			var x:float=q.x+s*.182
			var gy:float=m.ground(x,z)
			_foliage(Vector3(x,gy+.017,z),rng.randf_range(.47,.82),true)
			_foliage(Vector3(x+s*.29,gy+.013,z+.42),rng.randf_range(.47,.70))
			var p:=_shore(z+.58,.04,s)
			if gy>5. and not (s<0. and z>=28. and z<=36.):_reeds(p+Vector3.RIGHT*s*.052,rng.randf_range(.51,.85))
	# Tiny ivy leaves drape over the mill's existing retaining stone, not across stair treads.
	for j in range(6):
		var z:=28.4+j*.71
		var P:=Vector3(-370.1+.33*j,8.29+.19*j,z)
		for k in range(6):
			var a:=P+Vector3(-.11-.022*k,-.155*k,cos(j+k*.85)*.15)
			_foliage(a,.12+rng.randf()*.12)
	_foliage(Vector3(-367.2,9.49,34.3),.56)

func _set_skiff_face(S:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	var n:Vector3=(c-a).cross(b-a).normalized()
	if n.length_squared()<.00001:return
	for P in [a,b,c,a,c,d]:
		S.set_normal(n)
		S.set_color(col.srgb_to_linear())
		S.add_vertex(P)

func _skiff(at:Vector3,angle:float,wine:bool)->void:
	var S:=SurfaceTool.new()
	S.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hull:=Color("786654") if wine else Color("657675")
	var top:=Color("af8463") if wine else Color("a48765")
	var frame:=Color("995d4f") if wine else Color("546d65")
	var lines:=[Vector2(0.,-2.62),Vector2(.37,-2.11),Vector2(.63,-1.32),Vector2(.76,-.36),Vector2(.74,.55),Vector2(.60,1.42),Vector2(.33,2.14),Vector2(0.,2.55)]
	for j in range(lines.size()-1):
		var a:Vector2=lines[j]
		var b:Vector2=lines[j+1]
		for s in [-1.,1.]:
			var A:=Vector3(s*a.x,.36,a.y)
			var B:=Vector3(s*b.x,.36,b.y)
			var C:=Vector3(s*b.x*.60,-.16,b.y)
			var D:=Vector3(s*a.x*.60,-.16,a.y)
			_set_skiff_face(S,A,B,C,D,hull.lightened((j%4)*.029))
			var p:=A+Vector3(-s*.055,.026,0.)
			var q:=B+Vector3(-s*.055,.026,0.)
			_set_skiff_face(S,A+Vector3(s*.028,.015,0.),B+Vector3(s*.028,.015,0.),q,p,top)
			_set_skiff_face(S,A.lerp(D,.49),B.lerp(C,.49),B.lerp(C,.70),A.lerp(D,.70),frame)
			_set_skiff_face(S,p,q,C+Vector3.UP*.03,D+Vector3.UP*.03,top.darkened(.14))
		_set_skiff_face(S,Vector3(-a.x*.57,.035,a.y),Vector3(a.x*.57,.035,a.y),Vector3(b.x*.57,.035,b.y),Vector3(-b.x*.57,.035,b.y),top.darkened(.24))
	var vessel:=MeshInstance3D.new()
	vessel.mesh=S.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.93
	vessel.material_override=mat
	vessel.position=at
	vessel.rotation.y=angle
	skiffs.add_child(vessel)
	skiffs.vessels.append(vessel)
	skiffs.bases.append(at)
	skiffs.tilt.append(angle)
	var seats:=StandardMaterial3D.new()
	seats.albedo_color=top
	for z in [-1.29,-.05,1.32]:
		var sb:=BoxMesh.new()
		sb.size=Vector3(1.13 if absf(z)<.2 else .84,.067,.29)
		sb.material=seats
		var n:=MeshInstance3D.new()
		n.mesh=sb
		n.position=Vector3(0.,.15,z)
		vessel.add_child(n)
	var cargo:=BoxMesh.new()
	cargo.size=Vector3(.59,.358,.66)
	var canvas:=StandardMaterial3D.new()
	canvas.albedo_color=Color("8f8b73") if wine else Color("768c82")
	cargo.material=canvas
	var pkg:=MeshInstance3D.new()
	pkg.mesh=cargo
	pkg.position=Vector3(-.04,.213,-.68)
	vessel.add_child(pkg)
	# Slight slack in the rope leaves space for the small movement of the skiff.
	var rope_s:float=1.0 if wine else -1.0
	var bed:=at+Vector3(rope_s*1.21,.52,-2.81)
	var bow:Vector3=at+Vector3(0.,.41,-2.27).rotated(Vector3.UP,angle)
	bed.x=bow.x+rope_s*1.51
	var p:=bow
	for j in range(6):
		var t:=float(j+1)/6.
		var q:=bow.lerp(bed,t)-Vector3.UP*(sin(PI*t)*.27)
		_stroke(p,q,.026,ShadeRope())
		p=q
	m.cyl(bed-Vector3.UP*.17,.109,.076,.76,TIMBER,8,false)
	m.cyl(bed+Vector3.UP*.20,.109,.085,.048,GOLD,8,false)

func ShadeRope()->Color:return Color("c0ab84")

func _crate(p:Vector3,rotation_y:float,s:float)->void:
	var dir:=Vector3(cos(rotation_y),0.,sin(rotation_y))
	_frame(p,dir)
	_box(0.,s*.41,0.,s,s*.82,s*.76,OAK)
	for j in range(5):
		var h:=s*(.11+j*.145)
		for t in [-1.0,1.0]:
			_box(0.,h,t*s*.385,s,.035*s,.030*s,WALNUT)
	for t in [-1.0,1.0]:
		for u0 in [-.37,.37]:
			_box(u0*s,s*.435,t*s*.386,.115*s,.79*s,.071*s,TIMBER)
		_stroke(_p(-.40*s,.12*s,t*s*.415),_p(.42*s,.72*s,t*s*.415),.051*s,TIMBER)

func _lantern(p:Vector3)->void:
	var bar:=Vector3.UP
	_stroke(p,p+bar*.42,.041,IRON)
	m.cyl(p+bar*.50,.145,.118,.12,BRASS_TONE(),8,false)
	var mesh:=SphereMesh.new()
	mesh.radius=.136
	mesh.height=.31
	mesh.radial_segments=8
	mesh.rings=5
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("dbb680")
	mat.emission_enabled=true
	mat.emission=Color("f6c484")
	mat.emission_energy_multiplier=.44
	mesh.material=mat
	var globe:=MeshInstance3D.new()
	globe.position=p+bar*.706
	globe.mesh=mesh
	globe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(globe)
	m.cyl(p+bar*.885,.174,.063,.116,TIMBER,8,false)
	var light:=OmniLight3D.new()
	light.position=globe.position
	light.light_color=Color("ffca87")
	light.light_energy=.68
	light.omni_range=3.0
	light.shadow_enabled=false
	m.add_child(light)

func BRASS_TONE()->Color:return Color("9e8663")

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
	var last:=Vector3.ZERO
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
		if j==0:continue
		var first:Vector3=a-side*1.323
		var end:Vector3=b-side*1.323
		if j==1:
			first=first.lerp(end,.26)
			_stroke(first-Vector3.UP*.121,first+Vector3.UP*.968,.078,Color("a47c58"))
			_lantern(first+Vector3.UP*.945)
		else:_handrail(last,first)
		_handrail(first,end)
		last=end
	return path

func _west_skiff(at:Vector3,angle:float,wine:bool,pin:Vector3)->void:
	var bottom:float=minf(-.46,m.ground(pin.x,pin.z)-.16)
	var top:=pin.y+.209
	m.cyl(Vector3(pin.x,(top+bottom)*.5,pin.z),.114,.091,top-bottom,Color("937159"),10,false)
	m.cyl(pin+Vector3.UP*.188,.115,.112,.076,BRASS_TONE(),10,false)
	m.cyl(pin+Vector3.UP*.089,.105,.105,.053,TAR,10,false)
	m.cyl(pin-Vector3.UP*.073,.108,.107,.055,TAR,10,false)
	skiffs.moor(at,angle,wine,pin)

func _guard(a:Vector3,b:Vector3,radius:float,h:float)->void:
	# Short sloping segments with original walkable floor, no fictitious step.
	var f:=Vector2(a.x,a.z)
	var t:=Vector2(b.x,b.z)
	var dx:=(t-f).normalized()*radius
	var dz:=Vector2(-dx.y,dx.x)
	var bounds:=PackedVector2Array([f-dx-dz,t+dx-dz,t+dx+dz,f-dx+dz])
	var pad:=Vector2.ONE*(radius*1.42+.34)
	m._cells(f.min(t)-pad,f.max(t)+pad,[0,bounds,minf(a.y,b.y)-.09,maxf(a.y,b.y)+h],m._solid)
	m.stats["r325_west_guards"]=int(m.stats.get("r325_west_guards",0))+1

func _handrail(a:Vector3,b:Vector3)->void:
	var d:=Vector2(b.x-a.x,b.z-a.z).length()
	if d<.035:return
	var n:=maxi(1,ceili(d/1.53))
	var prev:=a
	var wood:=Color("a47c58")
	var top:=Color("c0986d")
	for j in range(n):
		var p:=a.lerp(b,(j+1.)/n)
		_stroke(prev+Vector3.UP*.88,p+Vector3.UP*.88,.058,wood)
		_stroke(prev+Vector3.UP*.42,p+Vector3.UP*.42,.032,IRON)
		_stroke(prev+Vector3.UP*.916,p+Vector3.UP*.916,.039,top)
		_guard(prev,p,.072,.954)
		_stroke(p-Vector3.UP*.09,p+Vector3.UP*.996,.072,wood)
		m.cyl(p+Vector3.UP*.98,.119,.081,.084,GOLD,8,false)
		m.cyl(p+Vector3.UP*.125,.113,.107,.072,IRON,8,false)
		if p.y<6.75 and j%2==0:
			var bot:=Vector3(p.x,minf(p.y-.45,m.ground(p.x,p.z)-.18),p.z)
			_stroke(bot,p,.138,TIMBER)
		prev=p

func _deck()->void:
	var d:=DECK_B-DECK_A
	var p:=_world(DECK_A.lerp(DECK_B,.5),DECK_Y)
	_frame(p,Vector3(d.x,0.,d.y))
	var L:=d.length()+2.08
	var posts:=L*.5-.164
	var n:=ceili(L/.245)
	var plank:=L/n
	var planks:=[Color("af8464"),Color("bc916c"),Color("bb8966"),Color("c39067"),Color("b68662"),Color("b18063"),Color("b48968")]
	_box(0.,-.11,0.,L,.22,3.12,WALNUT,true)
	for j in n:
		var s:=-L*.5+(j+.5)*plank
		_box(s,.013,0.,plank-.013,.024,3.105,planks[(j*11+j/6)%7])
		if j%2==0:
			for v0 in [-1.135,1.135]:_box(s,.028,v0,.042,.009,.043,TAR)
	for side in [-1.,1.]:
		var z:float=side*1.357
		_box(0.,-.126,side*1.56,L,.178,.079,OAK)
		_box(0.,-.309,z,L,.19,.18,TIMBER)
		for j in range(7):
			var x:float=lerpf(-posts,posts,j/6.)
			var r:=_p(x,0.,z)
			var bot:float=minf(-.45,m.ground(r.x,r.z)-.114)
			var base:=Vector3(r.x,bot,r.z)
			var h:=.996 if side<0. else .52
			_stroke(base,r+Vector3.UP*h,.094,Color("9e7453"))
			m.cyl(r+Vector3.UP*(h-.114),.139,.138,.08,IRON,8,false)
			m.cyl(r+Vector3.UP*h,.146,.118,.071,Color("d7ac74"),8,false)
			if j<6:
				var next_x:float=lerpf(-posts,posts,(j+1.)/6.)
				var end:=_p(next_x,0.,z)
				_stroke(r-Vector3.UP*.89,_p(x+.706,-.37,z),.059,OAK)
				_stroke(end-Vector3.UP*.89,_p(next_x-.706,-.37,z),.059,OAK)
				if side<0.:
					for yy in [.344,.79]:
						var dy:Vector3=Vector3.UP*yy
						_stroke(r+dy,end+dy,.054 if yy>.4 else .026,Color("bf9464") if yy>.4 else IRON)
					_guard(r,end,.093,.97)
				else:
					for q in 6:
						var t:=q/6.
						var e:=(q+1.)/6.
						var A:=r.lerp(end,t)+Vector3.UP*(.43-.124*sin(t*PI))
						var B:=r.lerp(end,e)+Vector3.UP*(.43-.124*sin(e*PI))
						_stroke(A,B,.024,Color("d6b479"))
					_guard(r,end,.081,.562)
	# The end cap is solid, while the entire stair landing stays open.
	var t1:=_p(posts,0.,-1.357)
	var t2:=_p(posts,0.,1.357)
	_stroke(t1+Vector3.UP*.396,t2+Vector3.UP*.396,.044,OAK)
	_guard(t1,t2,.079,.55)
	m.stats["r310_quay"]={"start":_world(DECK_A,DECK_Y),"end":_world(DECK_B,DECK_Y),"width":3.12}

func _dock_set()->void:
	var d:=DECK_B-DECK_A
	_frame(_world(DECK_A.lerp(DECK_B,.5),DECK_Y),Vector3(d.x,0.,d.y))
	var box_pos:=_p(3.372,.025,.988)
	var barrel:=_p(5.459,.025,1.012)
	var coil:=_p(1.042,.0,.944)
	var one:=_p(4.427,1.03,-1.357)
	var two:=_p(-4.427,1.03,-1.357)
	_rope_coil(coil)
	_crate(box_pos,atan2(d.y,d.x),.633)
	_guard(box_pos-u*.085,box_pos+u*.085,.244,.537)
	m.cyl(barrel+Vector3.UP*.294,.23,.23,.588,Color("b38459"),10,false)
	for q in [.077,.255,.497]:m.cyl(barrel+Vector3.UP*q,.239,.239,.042,IRON,10,false)
	m.cyl(barrel+Vector3.UP*.592,.236,.217,.032,HONEY,10,false)
	m.cyl(barrel+Vector3.UP*.616,.197,.196,.021,Color("cea272"),10,false)
	_guard(barrel-u*.023,barrel+u*.023,.232,.65)
	_lantern(one)
	_lantern(two)
	_guard(one-Vector3.UP*.28,one-Vector3.UP*.28+u*.01,.103,1.29)
	_guard(two-Vector3.UP*.28,two-Vector3.UP*.28+u*.01,.103,1.29)
	_frame(Vector3(-368.385,6.44,41.31),Vector3.BACK)
	_box(.18,.98,-.83,.21,1.88,.25,TIMBER)
	_box(.18,1.78,-.72,.81,.34,.125,WALNUT)
	_panel(.18,1.66,-.793,.73,.237,JADE)
	for j in range(3):
		_panel(.18-j*.123,1.761,-.81,.13,.034,IVORY)
	_stroke(_p(-.23,1.76,-.805),_p(-.092,1.823,-.805),.016,GOLD)
	_stroke(_p(-.23,1.76,-.805),_p(-.092,1.694,-.805),.016,GOLD)

func _woven(x:float,z:float)->void:
	for a in [-1.,1.]:
		_box(x+a*.66,1.88,z,.12,.25,.144,WALNUT)
	_box(x,1.95,z,1.55,.154,.37,TIMBER)
	for j in range(5):
		_box(x+(j-2)*.275,1.68,z-.05,.22,.33,.096,DYE.darkened(j*.062))
		_panel(x+(j-2)*.275,1.596,z-.104,.139,.024,IVORY.darkened(.17))

func _workshop_front(w:float,h:float)->void:
	super(w,h)
	# Workroom shutters and merchant herb rack flank the existing sign and doorway.
	for t in [-1.,1.]:
		var x:float=t*w*.271
		_box(x,.678,-.255,1.37,.130,.48,WALNUT)
		_box(x,.75,-.284,1.37,.048,.42,OAK)
		for j in range(4):
			var u0:float=x+(j-1.5)*.297
			var p:=_p(u0,.798,-.27)
			m.cyl(p+Vector3.UP*.091,.100,.142,.19,REDWOOD.lightened(.07*j),8,false)
			var q:=p+Vector3.UP*.17
			_foliage(q,.18+.05*(j%2),true)
			m.cyl(q+Vector3.UP*.14,.038,.052,.041,FLOWERS[j],6,false)
	_woven(-w*.296,-.179)
	_woven(w*.296,-.179)

func _sound()->void:
	var pcm:=FileAccess.get_file_as_bytes("res://r311_mill_flow.pcm")
	if pcm.size()!=352800:return
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	stream.stereo=false
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=176400
	stream.data=pcm
	var audio:=AudioStreamPlayer3D.new()
	audio.name="R311_Waterwheel_Ambience"
	audio.stream=stream
	audio.volume_db=-18.
	audio.unit_size=7.5
	audio.max_distance=31.
	audio.position=WHEEL+Vector3.DOWN*1.67
	audio.autoplay=true
	m.add_child(audio)

func _west_supports()->void:
	# Walkable planes only. Keep the city's original static geometry and all
	# physical launch pads. Add precise local obstruction over measured protrusions.
	var data:=FileAccess.open("res://r325_west_fits.bin",FileAccess.READ)
	var ns:=data.get_32()
	var nb:=data.get_32()
	var triangles:=data.get_buffer(ns*36).to_vector3_array()
	for k in range(0,triangles.size(),3):
		m._reg_slope(triangles[k],triangles[k+1],triangles[k+2])
	for k in nb:
		var P:=data.get_buffer(32).to_vector2_array()
		var lo:=data.get_float()
		var hi:=data.get_float()
		m._reg_poly(P,lo,hi,true)
	m.stats["r325_west_fits"]={"tile_planes":ns,"outlines":nb}
	data.close()

func build(world:Node3D,data:Dictionary)->void:
	super(world,data)
	m=world
	rng.seed=3111215
	for a in [[70.2,80.3]]:
		_coursed(a[0],a[1],-1.)
	for a in [[70.08,79.0]]:
		_coursed(a[0],a[1],1.)
	_bank_gardens()
	skiffs=Node3D.new()
	skiffs.name="R311_MooredSkiffs"
	skiffs.set_script(preload("res://r325_west_tether.gd"))
	m.add_child(skiffs)
	_west_skiff(Vector3(-380.76,.10,22.20),.337,true,Vector3(-379.83,.635,19.39))
	_west_skiff(Vector3(-395.79,.12,32.00),.341,false,Vector3(-397.83,.644,28.87))
	_dock_set()
	_west_supports()
	_sound()
	m.stats["r311_banks"]=_stat_banks
	m.stats["r311_foliage_quads"]=_plant_quads
	m=null
