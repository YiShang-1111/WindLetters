extends "res://r31_facades.gd"
## Artistic finish, additive visual batch. No new navigation surfaces or collisions.
const PARCHMENT:=Color("e8cf9b")
const BRONZE:=Color("91704b")
const MINT:=Color("8bd1a8")
const WARM:=Color("e7ad72")
const ROOFS:=[Color("a36d58"),Color("b97851"),Color("828e7b"),Color("687d92"),Color("9c7978"),Color("be8b58")]
const HOUSE_PALETTES:=[Color("405b66"),Color("7a4e55"),Color("766247"),Color("4c6858"),Color("685670"),Color("566b86")]
var _rng:=RandomNumberGenerator.new()

func _bead(x:float,y:float,z:float,r:float,c:Color) -> void:
	_m.cyl(_at(x,y,z),r,r*.68,r*1.45,c,8,false)

func _stroke(a:Vector3,b:Vector3,r:float,col:Color) -> void:
	var d:Vector3=b-a
	if d.length_squared()<.000001:return
	var p:Vector3=d.normalized().cross(Vector3.UP)
	if p.length_squared()<.00001:p=Vector3.RIGHT
	p=p.normalized()*r
	var q:Vector3=d.normalized().cross(p)
	_q(a-p-q,b-p-q,b-p+q,a-p+q,col)
	_q(a+p-q,a+p+q,b+p+q,b+p-q,col)
	_q(a-p-q,a+p-q,b+p-q,b-p-q,col.darkened(.12))
	_q(a-p+q,b-p+q,b+p+q,a+p+q,col.lightened(.13))

func _coin(x:float,y:float,z:float,r:float,ry:float,c:Color) -> void:
	for j in 14:
		var a:=TAU*j/14.0
		var b:=TAU*(j+1)/14.0
		_m.add_tri(_at(x,y,z),_at(x+r*cos(a),y+ry*sin(a),z),_at(x+r*cos(b),y+ry*sin(b),z),c,false)

func _emblem(x:float,y:float,z:float,style:int,r:float,col:Color) -> void:
	match style:
		0: # crescent
			_coin(x,y,z,r*.72,r,col)
			_coin(x+.22*r,y+.16*r,z-.013,r*.58,r*.82,INK)
		1: # diamond over filigree
			_q(_at(x-r*.67,y,z),_at(x,y+r,z),_at(x+r*.67,y,z),_at(x,y-r,z),col)
			_coin(x,y,z-.01,r*.22,r*.35,INK)
		2: # star atlas
			for j in 4:
				var a:=TAU*j/4.0
				_stroke(_at(x-r*.80*cos(a),y-r*sin(a),z),_at(x+r*.80*cos(a),y+r*sin(a),z),r*.065,col)
			_coin(x,y,z-.014,r*.36,r*.40,col)
		3: # potion
			_coin(x,y-r*.23,z,r*.71,r*.62,col)
			_panel(x,y-.05*r,z-.011,r*.40,r*.88,col)
			_panel(x,y+r*.67,z-.018,r*.60,r*.21,col)
		_: # reed / wing
			for j in 4:
				var yp:=y+float(j-2)*r*.34
				_stroke(_at(x-r*.59,yp-r*.15,z),_at(x+r*.48,yp+r*.39,z),.045*r,col)

func _sign(x:float,width:float,id:int,paint:Color)->void:
	var y:=3.31+float(id%3)*.17
	var w:=minf(width*.35,2.9)
	var z:=11.39 if id%4==1 else 11.62
	_box(x,y+.45,(z+12.08)*.5,.075,.07,12.08-z,IRON)
	var k:=_at(x,y+.45,z)
	_stroke(_at(x,y+.77,12.05),k,.021,BRONZE)
	if id%3==0:
		_box(x,y,z,w,.61,.105,BRONZE)
		_panel(x,y-.243,z-.058,w-.10,.49,paint)
		_emblem(x-w*.34,y,z-.069,id%5,.176,PALE_GOLD)
		for j in 5:
			var t:=x-w*.15+j*w*.105
			_panel(t,y-.054,z-.067,.13*w,.038,PARCHMENT)
			_panel(t,y+.026,z-.068,.078*w,.046,PARCHMENT)
	else:
		_coin(x,y,z-.027,.445,.358,BRONZE)
		_coin(x,y,z+.028,.445,.358,BRONZE)
		_coin(x,y,z-.036,.387,.302,INK)
		_coin(x,y,z+.042,.387,.302,INK)
		_emblem(x,y,z-.045,id%5,.216,PARCHMENT)
		_emblem(x,y,z+.046,id%5,.216,PARCHMENT)
		for d in [-.22,.22]:_stroke(_at(x+d,y+.29,z),_at(x+d,y+.46,z),.021,BRONZE)

const PALE_GOLD:=Color("efce8b")
func _shop_window(x:float,y:float,w:float,h:float,id:int,paint:Color)->void:
	# A layered display in the existing recess: dark back, shelves, display silhouettes, frame.
	var z:=13.047
	_panel(x,y,z+.17,w,h,paint.darkened(.52))
	var k:=3 if w>2.0 else 2
	var span:=w/float(k)
	for j in 2:
		var sy:=y+.09+float(j)*h*.46
		_panel(x,sy-.009,z-.028,w,.068,TIMBER.lightened(.16))
		for i in k:
			var u:=x+(float(i)+.5)*span-w*.5 + _rng.randf_range(-.12,.12)
			var ct:Color=[MINT,PARCHMENT,Color("b788a8"),WARM][(id+j*3+i)%4]
			var v:=float((i+j+id)%3)
			if id%4 in [0,3]:
				var r:=.07+v*.027
				_bead(u,sy+.11,z+.033,r,ct)
				_box(u,sy+.22+.032*v,z+.028,r*.75,.16,.104,ct.darkened(.12))
				_box(u,sy+.31+.032*v,z+.024,r*.99,.044,.116,BRONZE)
			elif id%4==1:
				for t in 3:
					var hh:=.19+_rng.randf()*.20
					_box(u+t*.081-.10,sy+hh*.5+.045,z+.013,.074,hh,.132,ct.darkened(float(t)*.13))
			else:
				_box(u,sy+.10,z+.035,span*.43,.155,.17,ct)
				_box(u-.035,sy+.205,z+.062,span*.38,.085,.12,PARCHMENT)
	for j in range(k+1):
		_box(x-w*.5+j*span,y+h*.5,z-.075,.061,h+.067,.084,paint.lightened(.13))
	_panel(x,y+h,z-.121,w+.126,.105,paint)
	_panel(x,y-.049,z-.124,w+.16,.065,PALE_GOLD)
	for j in k:
		var u:=x+(float(j)+.5)*span-w*.5
		var p:=_at(u-.19,y+h*.63,z-.160)
		var q:=_at(u+.08,y+h*.89,z-.160)
		_q(p,p+_u*.065,q+_u*.065,q,Color("a4b5b4").darkened(.18))

func _awning(x:float,w:float,_id:int,paint:Color)->void:
	# Tucks into the arcade; never extends over the 12m street line by more than 0.65 m.
	var y:=2.47
	var n:=9
	for i in n:
		var a:=x-w*.50+w*i/n
		var b:=x-w*.50+w*(i+1.)/n
		var c:=paint.lightened(.11) if i%2==0 else Color("dacfad")
		_q(_at(a,y+.40,12.99),_at(b,y+.40,12.99),_at(b,y,11.65),_at(a,y,11.65),c)
		var v:=_at((a+b)*.5,y-.155,11.64)
		_m.add_tri(_at(a,y,11.64),_at(b,y,11.64),v,c.darkened(.08),false)
	_stroke(_at(x-w*.5,y,11.65),_at(x+w*.5,y,11.65),.023,IRON)

func _globe(x:float,y:float,z:float)->void:
	_box(x,y-.38,11.66,.16,.42,.12,IRON)
	_stroke(_at(x,y-.45,11.65),_at(x,y-.23,z),.035,IRON)
	_bead(x,y-.14,z,.16,BRONZE)
	_m.cyl(_at(x,y,z),.09,.23,.175,Color("67ad90"),10,false)
	_m.cyl(_at(x,y+.15,z),.23,.177,.156,MINT,10,false)
	_m.cyl(_at(x,y+.255,z),.177,.05,.09,Color("cee6b4"),10,false)
	_bead(x,y+.31,z,.062,BRONZE)

func _facade(width:float,h:float,id:int,paint:Color)->void:
	var bay_width:float=(width-.85-2.16)*.5
	var entry:=1 if id%5<3 else (0 if id%5==3 else 2)
	var edge:float=-(width-.85)*.5
	var first:=true
	for j in 3:
		var bay:=2.16 if j==entry else bay_width
		var mid:=edge+bay*.5
		if j!=entry:
			var marker:int=_m._verts.size()
			_shop_window(mid,.87,bay-.44,1.56,id,paint)
			if id in [43,44,45]:
				_m._verts.resize(marker)
				_m._norms.resize(marker)
				_m._colors.resize(marker)
				continue
			if first and (id%4 in [0,3]) and id not in [56,57]:
				_awning(mid,bay-.28,id,paint)
			first=false
		edge+=bay
	if id not in [43,45,56,57,70,77] and id not in DECKS:
		_sign(width*.26 if id%2==0 else -width*.26,width,id,paint)
		if id%3!=1:_globe(-width*.39,2.69,11.69)
	if id in DECKS and id not in [56,57]:
		# At the two outer piers rather than through a low corbel.
		if id%2==0 and id!=44:
			_globe(-width*.5+.237,2.38,11.68)
		var ly:=4.6 if id%2==0 else 8.1
		if id<=45:
			var eaves:Array=_m.get_meta("eaves12",[])
			eaves.append([_at(0.,ly-.4,8.),-_v])
			_m.set_meta("eaves12",eaves)
		for x in [-2.79,2.79]:
			# Replace the old double row of solid brace bars with enamelled
			# fretwork in the existing east material batch.
			for iz in range(4):
				var z:=8.31+iz*1.12
				_box(x,ly+.47,z,.27,.64,.085,IVORY)

			# Curved corbel trim beneath existing block supports, leaving the landing front open.
			for j in range(7):
				var a:=PI*.5*j/7.0
				var b:=PI*.5*(j+1)/7.0
				_stroke(_at(x,ly-.31-1.62*sin(a),11.99-2.69*cos(a)),_at(x,ly-.31-1.62*sin(b),11.99-2.69*cos(b)),.068,IVORY)
	var n:=clampi(roundi((h-4.)/3.78),2,5)
	var stride:float=(h-4.08)/n
	for j in range(n):
		if id in DECKS and j<=(0 if id%2==0 else 1):continue
		if j==0 and (id%3==0 or id in [65,66]):continue
		for s in [-1,1]:
			var x:float=s*width*(.287 if id%2 else .305)
			if (id+j+s)%3!=0 or (id in [56,57] and j==0):continue
			var y:=4.08+stride*j+.59+.064*j
			var w:=1.12+.09*(id%3)
			var wh:=clampf(stride-.99-.14*j,1.87,2.46)
			for a in [-1.0,1.0]:
				_box(x+a*(w*.5+.21),y+wh*.5,11.788,.34,wh,.075,paint)
				for k in range(6):
					_box(x+a*(w*.5+.21),y+.19+(wh-.36)*k/5.,11.733,.27,.049,.035,paint.lightened(.25))

func _roof_cover(d:Dictionary,id:int,cap:float)->void:
	var q:Array=d.polygon
	var a:Vector3=_m.pos(q[0],cap+.04)
	var b:Vector3=_m.pos(q[1],cap+.04)
	var c:Vector3=_m.pos(q[2],cap+.04)
	var e:Vector3=_m.pos(q[3],cap+.04)
	var rise:=2.7+float(id%6)*.26
	var m:Vector3=a.lerp(e,.5)+Vector3.UP*rise
	var n:Vector3=b.lerp(c,.5)+Vector3.UP*rise
	var col:Color=ROOFS[(id*3+floori(float(id)/7.))%ROOFS.size()]
	if id%3==0:col=Color("b8775a")
	for side in [0,1]:
		var f:Vector3=a if side==0 else e
		var g:Vector3=b if side==0 else c
		var roof:Color=col if side==0 else col.darkened(.11)
		var rows:=clampi(roundi(f.distance_to(m)/.67),6,14)
		var cols:=clampi(roundi(f.distance_to(g)/.64),7,22)
		for j in rows:
			var v:=float(j)/rows
			var y:=float(j+1)/rows
			var lo:Vector3=f.lerp(m,v)+Vector3.UP*.032
			var hi:Vector3=f.lerp(m,y)+Vector3.UP*.032
			var ro:Vector3=g.lerp(n,v)+Vector3.UP*.032
			var ri:Vector3=g.lerp(n,y)+Vector3.UP*.032
			for i in range(cols+1):
				var u:=clampf((i-float(j%2)*.50)/cols,0.,1.)
				var w:=clampf((i+1.-float(j%2)*.50)/cols,0.,1.)
				if w-u<.001:continue
				var u1:=u+.008/cols
				var w1:=w-.008/cols
				var p0:Vector3=lo.lerp(ro,u1)
				var p1:Vector3=lo.lerp(ro,w1)
				var q0:Vector3=hi.lerp(ri,u1)
				var q1:Vector3=hi.lerp(ri,w1)
				var tone:=_rng.randf_range(-.047,.064)
				var tint:=roof.lightened(tone) if tone>=0. else roof.darkened(-tone)
				_q(p0,p1,p1.lerp(q1,.13)+Vector3.UP*.017,p0.lerp(q0,.13)+Vector3.UP*.017,roof.darkened(.14))
				_q(p0.lerp(q0,.13)+Vector3.UP*.017,p1.lerp(q1,.13)+Vector3.UP*.017,q1,q0,tint)
	_stroke(m+Vector3.UP*.10,n+Vector3.UP*.10,.14,col.darkened(.14))

func _pave(id:int,width:float)->void:
	# Two warm staggered stone courses and blue edging outside the riding strip.
	var start:float=-width*.5+.025
	var stop:float=width*.5-.025
	var cols:=maxi(2,roundi(width/.68))
	for j in range(5):
		var z:=9.30+j*.528
		for i in range(cols+1):
			var x0:=clampf(start+(i-(j%2)*.5)*(stop-start)/cols,start,stop)
			var x1:=clampf(start+(i+1.-(j%2)*.5)*(stop-start)/cols,start,stop)
			if x1-x0<.055:continue
			var a:=_at(x0+.018,0.,z+.018)
			var b:=_at(x1-.018,0.,z+.018)
			var c:=_at(x1-.018,0.,z+.506)
			var d:=_at(x0+.018,0.,z+.506)
			var elev:=.220+_rng.randf_range(-.002,.007)
			a.y=_m.ground(a.x,a.z)+elev
			b.y=_m.ground(b.x,b.z)+elev
			c.y=_m.ground(c.x,c.z)+elev
			d.y=_m.ground(d.x,d.z)+elev
			var color:=Color("a69f95") if j==0 else Color("c9bcaa")
			_q(a,b,c,d,color.lightened(_rng.randf_range(0.,.115)))

func _landing_gallery()->void:
	var center:=Vector3(237.5,_m.ground(237.5,35.0),35.0)
	_frame(center,Vector3(-85.,0.,40.).normalized())
	# The 13m landing's current deck and usable front edge stay untouched.
	# A long woven cornice and three inlaid panels set the guild apart.
	_box(0.,8.91,11.78,9.96,.16,.14,IRON)
	_panel(0.,8.00,11.62,7.94,.47,BRONZE)
	_panel(0.,8.046,11.594,7.82,.38,Color("675676"))
	_panel(0.,8.175,11.578,6.24,.045,PALE_GOLD)
	_emblem(0.,8.247,11.552,2,.210,PALE_GOLD)
	for x in [-3.3,3.3]:
		_emblem(x,8.24,11.561,1,.176,PARCHMENT)
		for i in range(4):
			var a:float=x-signf(x)*(.62+.44*i)
			_panel(a,8.298,11.581,.13,.046,PALE_GOLD)
		for j in range(5):
			var u:float=x+float(j-2)*.30
			var a:=_at(u-.14,7.95,11.72)
			var b:=_at(u+.14,7.95,11.72)
			_q(a,b,b-Vector3.UP*.23,_at(u,7.61,11.71),Color("875c7d"))
			_q(a,b,_at(u,7.61,11.71),a-Vector3.UP*.23,Color("875c7d"))
	# Tiny flat brass wayfinding marks on the back half of the deck.
	for x in [-2.8,0.,2.8]:
		var z:=10.17
		var y:=4.617
		_q(_at(x-.24,y,z),_at(x,y,z+.38),_at(x+.24,y,z),_at(x,y,z-.38),BRONZE)
		_q(_at(x-.13,y+.002,z),_at(x,y+.002,z+.23),_at(x+.13,y+.002,z),_at(x,y+.002,z-.23),PARCHMENT)

func _bridge_dress()->void:
	var p:=Vector3(327.5,_m.ground(327.5,-13.5),-13.5)
	_frame(p,Vector3(95.,0.,-57.).normalized())
	# Same analytic aperture and pier limits as the untouched B–B' shell.
	for side in [-1.0,1.0]:
		for j in range(8):
			var y:=.48+.48*j
			for k in 3:
				for s in [-1.0,1.0]:
					var z:float=s*(9.15+.33*k)
					_box(2.805*side,y,z,.031,.432,.289,STONE.lightened(.026*float((k+j)%4)))
		for k in range(29):
			var a:=PI*k/29.0
			var b:=PI*(k+.93)/29.0
			var r:=9.46
			var z0:=r*cos(a)
			var z1:=r*cos(b)
			var h0:=4.6+9.27*sin(a)
			var h1:=4.6+9.27*sin(b)
			var lip:=.18 if k!=14 else .24
			var u:float=side*2.858
			var color:=IVORY if k%3==0 else STONE
			_q(_at(u,h0,z0),_at(u,h1,z1),_at(u,h1+lip*sin(b),z1+lip*cos(b)),_at(u,h0+lip*sin(a),z0+lip*cos(a)),color)
		_box(2.864*side,14.26,0.,.115,.145,27.6,SLATE)
		_box(2.869*side,14.20,0.,.10,.036,27.6,PALE_GOLD)
		for z in [-7.8,7.8]:
			var u:float=side*2.935
			var a:=_at(u,13.13,z-.28)
			var b:=_at(u,13.13,z+.28)
			_q(a,b,b-Vector3.UP*.95,_at(u,11.79,z),Color("775d7b"))
			_q(a,b,_at(u,11.79,z),a-Vector3.UP*.95,Color("775d7b"))
			_stroke(a,b,.037,BRONZE)

func _dome_dress(origin:Vector3,h:float)->void:
	# Ribs follow the silhouette of the original collision dome instead of widening it.
	var levels:=[Vector2(7.50,3.85),Vector2(8.40,3.73),Vector2(9.90,3.14),Vector2(11.12,1.71),Vector2(11.75,.60)]
	for i in 16:
		var a:=TAU*i/16.
		var u:=Vector3(cos(a),0.,sin(a))
		var col:=Color("c2a3b5") if i%2==0 else Color("875f83")
		for j in range(levels.size()-1):
			var l:Vector2=levels[j]
			var k:Vector2=levels[j+1]
			_stroke(origin+u*l.y+Vector3.UP*(h+l.x),origin+u*k.y+Vector3.UP*(h+k.x),.033,col)
	for s in [3.38,7.33]:
		for i in 8:
			var a:=TAU*i/8.
			var b:=TAU*(i+1)/8.
			var r:=3.51 if s<4. else 3.86
			_stroke(origin+Vector3(cos(a)*r,h+s,sin(a)*r),origin+Vector3(cos(b)*r,h+s,sin(b)*r),.057,PALE_GOLD)

func _road_skin(line:Array)->void:
	# Continuous miters and dense height sampling avoid the old overlapping join discs.
	# This is a surface skin only; gameplay still queries the original terrain height.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:Array[Vector3]=[]
	var last_s:=0.
	var distance:=0.
	var yoff:=.175
	const SLICES:=24
	for j in range(5):
		var a:=Vector2(line[j][0],line[j][2])
		var b:=Vector2(line[j+1][0],line[j+1][2])
		var heading:Vector2=(b-a).normalized()
		var r:=Vector2(-heading.y,heading.x)
		var prior:=r
		var next:=r
		if j>0:
			var v:Vector2=(a-Vector2(line[j-1][0],line[j-1][2])).normalized()
			prior=(r+Vector2(-v.y,v.x)).normalized()
			prior/=maxf(.85,prior.dot(r))
		if j<4:
			var v:Vector2=(Vector2(line[j+2][0],line[j+2][2])-b).normalized()
			next=(r+Vector2(-v.y,v.x)).normalized()
			next/=maxf(.85,next.dot(r))
		var steps:=ceili(a.distance_to(b)/.92)
		for i in range(steps+1):
			if j>0 and i==0:continue
			var t:=i/float(steps)
			var mid:=a.lerp(b,t)
			var edge:=r if i>0 and i<steps else (prior if i==0 else next)
			var u:=distance+a.distance_to(b)*t
			var row:Array[Vector3]=[]
			for k in range(SLICES+1):
				var f:=k-12.
				var p:=mid+edge*f
				row.append(Vector3(p.x,_m.ground(p.x,p.y)+yoff,p.y))
			if not last.is_empty():
				for k in SLICES:
					var aa:=Vector2(last_s,k-12.)
					var bb:=Vector2(last_s,k-11.)
					var cc:=Vector2(u,k-11.)
					var dd:=Vector2(u,k-12.)
					_road_vertex(st,last[k],aa)
					_road_vertex(st,row[k],dd)
					_road_vertex(st,row[k+1],cc)
					_road_vertex(st,last[k],aa)
					_road_vertex(st,row[k+1],cc)
					_road_vertex(st,last[k+1],bb)
			last=row
			last_s=u
		distance+=a.distance_to(b)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://r37_cobbles.gdshader")
	var mi:=MeshInstance3D.new()
	mi.name="R37_EastCobbles"
	mi.mesh=st.commit()
	mi.material_override=mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.add_child(mi)

func _road_vertex(st:SurfaceTool,p:Vector3,uv:Vector2)->void:
	st.set_normal(Vector3.UP)
	st.set_uv(uv)
	st.add_vertex(p)

func build(m,data:Dictionary)->void:
	_m=m
	_rng.seed=370621
	var line:=_line(data)
	_road_skin(line)
	var count:=0
	for d in data.parcels:
		if d.kind!="east_row":continue
		var id:=int(String(d.id).substr(1))
		# R325: finish the six missing arcade storefronts on the far bank.
		# Their bridge-side pavements and roofs keep their old geometry.
		var a:=_axis(d,line)
		var p:Vector3=a[0]
		p.y=m.ground(p.x,p.z)
		_frame(p,a[1])
		var w:float=m.v2(d.polygon[0]).distance_to(m.v2(d.polygon[1]))
		var cap:=eaves_y(m,data,d)
		var h:=cap-p.y
		_facade(w,h,id,HOUSE_PALETTES[(id+floori(id/7.))%HOUSE_PALETTES.size()])
		if id>77:
			count+=1
			continue
		_pave(id,w)
		if id not in [46,61]:_roof_cover(d,id,cap)
		if id==47:_dome_dress(Vector3(d.centre[0],p.y,d.centre[1]),h)
		count+=1
	_landing_gallery()
	_bridge_dress()
	m.stats["r37_frontages"]=count
	_m=null

