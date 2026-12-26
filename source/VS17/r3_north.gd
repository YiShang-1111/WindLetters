extends RefCounted

# North court kit R3. Coordinates are metres in the R2 x/z frame, no parent transforms.
# Front crests are notch-cut to leave each 22 m stair free, not hidden underneath it.
const STONE := Color("e7dec8")
const IVORY := Color("fff3d6")
const TRIM := Color("aca99c")
const COOL := Color("a4b0b5")
const BLUE := Color("4e637c")
const SLATE := Color("647d92")
const GLASS := Color("5d7c91")
const GOLD := Color("dfb467")
const GREEN := Color("7a9562")
const LAWN := Color("a9b986")
const QUAY := Color("d7c9ad")
const APEX := 153.0

var m
var stone := preload("res://r314_stone.gd").new()
var origin_y := 16.0
var steps := 0
var towers := 0
var buildings := 0
var stories := 0

func info() -> Dictionary:
	return {"top_y":APEX,"spire_xyz":[0,APEX,-322],"stair_clear_width":22.0,"risers":steps,"towers":towers,"buildings":buildings,"storeys":stories,"t2_courts":3}

func _pt(v) -> Vector2:
	return Vector2(v[0],v[1])

func _box(x: float, y: float, z: float, w: float, h: float, d: float, col: Color, solid:=true) -> void:
	m.box(Vector3(x,y+h*0.5,z),Vector3(w,h,d),col,0.0,solid)

func _cyl(x: float, y: float, z: float, r: float, top: float, h: float, col: Color, n:=12, solid:=true) -> void:
	m.cyl(Vector3(x,y+h*0.5,z),r,top,h,col,n,solid)

func _line(a: Vector2,b: Vector2,y: float,width: float,h: float,col: Color,solid:=false) -> void:
	var p := (a+b)*0.5
	var delta := b-a
	if delta.length() < 0.01:
		return
	m.box(Vector3(p.x,y+h*0.5,p.y),Vector3(delta.length()+0.015,h,width),col,-delta.angle(),solid)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,solid:=true) -> void:
	m.add_tri(a,b,c,col,solid)
	m.add_tri(a,c,d,col,solid)

func _frustum(x:float,y:float,z:float,w:float,d:float,w1:float,d1:float,h:float,col: Color) -> void:
	var pts : Array[Vector2] = [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]
	for i in 4:
		var a := pts[i]
		var b := pts[(i+1)%4]
		_n24_slope(Vector3(x+a.x*w*.5,y,z+a.y*d*.5),Vector3(x+a.x*w1*.5,y+h,z+a.y*d1*.5),Vector3(x+b.x*w1*.5,y+h,z+b.y*d1*.5),Vector3(x+b.x*w*.5,y,z+b.y*d*.5))
	var count:=ceili(h/.42)
	for j in range(1,count+1):
		var t:=float(j)/count
		_n25_fixed(x,z,y,lerpf(w,w1,t),lerpf(d,d1,t),h*t)
	_box(x,y+h-0.09,z,w1,0.1,d1,col)

func _notch(ring: Array, run: Dictionary) -> Array:
	var out := []
	var cut := float(run.clear_width)*.5
	var end := float(run.z_end)
	var front := float(run.z_start)
	var carved := false
	for i in ring.size():
		var a := _pt(ring[i])
		var b := _pt(ring[(i+1)%ring.size()])
		if absf(a.x)>=cut or a.y<end-0.1 or a.y>front+12:
			out.append(a)
		if a.x < -cut and b.x > -cut and absf(a.y-(front+end)*.5)<20.0:
			out.append(Vector2(-cut,lerpf(a.y,b.y,(-cut-a.x)/(b.x-a.x))))
			out.append(Vector2(-cut,end))
			out.append(Vector2(cut,end))
			carved = true
		if a.x < cut and b.x > cut and absf(a.y-(front+end)*.5)<20.0:
			out.append(Vector2(cut,lerpf(a.y,b.y,(cut-a.x)/(b.x-a.x))))
	assert(carved and Geometry2D.triangulate_polygon(PackedVector2Array(out)).size() >= 3)
	return out

func _terrace(level: Dictionary,run: Dictionary,base: float,col: Color) -> void:
	var y := float(level.y)
	var outline := _notch(level.outline,run)
	var start:int=m._verts.size()
	m.polygon_slab(outline,y,y-base,col,true)
	stone.floor_faces(m,start)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i+1)%outline.size()]
		if absf(a.x)<=11.001 and absf(b.x)<=11.001:
			continue
		_line(a,b,y-.67,1.19,.62,IVORY)
		_line(a,b,y-1.03,.76,.32,TRIM)
		var k := maxi(1,ceili((a-b).length()/20.0))
		for j in k:
			var t := a.lerp(b,float(j)/k)
			if absf(t.x)<13.0:
				continue
			_cyl(t.x,base,t.y,1.09,.85,y-base+.08,STONE,8,false)
			_cyl(t.x,y-.45,t.y,1.2,1.2,.55,IVORY,8,false)
			# Real masonry buttresses, without a fictitious extension above the paving.
			var post26:=PackedVector2Array()
			for step26 in 8:
				var yaw26:=step26*TAU/8.
				post26.append(t+Vector2(cos(yaw26),sin(yaw26))*1.014)
			m._reg_poly(post26,base,y+.09,true)

func _stair(run: Dictionary) -> void:
	var z0 := float(run.z_start)
	var z1 := float(run.z_end)
	var y0 := float(run.y_start)
	var y1 := float(run.y_end)
	var w := float(run.clear_width)
	var risers := ceili((y1-y0)/.185)
	var dz := (z1-z0)/risers
	var dy := (y1-y0)/risers
	steps += risers
	var start:int=m._verts.size()
	m.ramp(Vector3(0,y0,z0),Vector3(0,y1,z1),w,STONE,true)
	stone.incline(m,start)
	for i in risers:
		var z := z0+dz*(i+.5)
		var top := y0+dy*(i+1)
		# Only the continuous incline is solid, never each individual riser.
		stone.step(w,top,dy,z0+dz*i,z0+dz*(i+1),i)
		for side in [-1.0,1.0]:
			_box(side*(w*.5+.50),y0-.1,z,1.0,top-y0+.53,-dz+.014,QUAY,false)
			# Split rails align with the treads; leave all 22m of continuous incline intact.
			_n25_fixed(side*(w*.5+.50),z,y0-.10,1.0,-dz+.014,top-y0+.53)
			if i%10==0:
				_n25_fixed(side*(w*.5+.55),z,top+.27,1.10,1.1,1.32)
				_n25_fixed(side*(w*.5+.55),z,top+1.59,.836,.836,.65)
				_box(side*(w*.5+.55),top+.27,z,1.10,1.32,1.1,IVORY,false)
				_cyl(side*(w*.5+.55),top+1.59,z,.52,.28,.65,GOLD,8,false)

func _spire(x:float,y:float,z:float,r:float,drum:float,cap:float,sides:=10) -> void:
	towers += 1
	_cyl(x,y,z,r,r,drum,IVORY,sides)
	_cyl(x,y+drum-.96,z,r*1.08,r*1.08,.86,COOL,sides,false)
	_cyl(x,y+drum,z,r*1.11,r*.07,cap-1.5,BLUE,sides)
	_cyl(x,y+drum+cap-1.5,z,maxf(.18,r*.10),.04,1.5,GOLD,8)
	# Lantern sash, fanlights and reveals are fitted to each drum sector in S24_Sills.

func _roofhouse(x:float,z:float,y:float,w:float,d:float,h:float,roof_h:float,plaster:Color,roof:Color,storeys:int) -> void:
	buildings += 1
	stories += storeys
	_box(x,y,z,w,h,d,plaster)
	_box(x,y+.15,z,w+.8,1.05,d+.74,TRIM,false)
	_box(x,y+h-1.05,z,w+.85,.75,d+.81,IVORY,false)
	var attic:int=m._verts.size()
	_frustum(x,y+h,z,w+.62,d+.62,w*.84,d*.63,roof_h*.74,roof)
	_frustum(x,y+h+roof_h*.74,z,w*.84,d*.63,w*.68,d*.11,roof_h*.26,BLUE)
	_box(x,y+h+roof_h,z,w*.68,.31,.46,GOLD,false)
	if y==24.0:_discard_shell(attic)
	# The former flat blue windows poked through the higher-relief dress layer.
	# Seven four-sided libraries are now baked into existing north batches.
	_n25_fixed(x,z+d*.5+.334,y,4.14,.826,4.35)

func _n25_fixed(x:float,z:float,y:float,width:float,depth:float,h:float)->void:
	var a:=Vector2(x-width*.5,z-depth*.5)
	var c:=Vector2(x+width*.5,z+depth*.5)
	m._reg_poly(PackedVector2Array([a,Vector2(c.x,a.y),c,Vector2(a.x,c.y)]),y,y+h,true)

func _arcade(x:float,z:float,y:float,w:float,d:float,n:int,h:float) -> void:
	var pitch := w/n
	var r := (pitch-1.15)*.5
	var crown := y+h-.84
	var base := crown-r-.45
	for i in n+1:
		var x0 := x-w*.5+i*pitch
		_box(x0,y,z,1.15,base-y+.1,d,STONE)
		_box(x0,base-.31,z,1.56,.37,d+.25,IVORY,false)
	for j in n:
		var mid := x-w*.5+(j+.5)*pitch
		for k in 10:
			var a := PI*k/10.0
			var b := PI*(k+1)/10.0
			var u := mid+r*cos(a)
			var v := mid+r*cos(b)
			var A := base+r*sin(a)
			var B := base+r*sin(b)
			# The arch shell only used to block raycasts. Follow the curved
			# intrados with half-segments while keeping the clear bore open.
			for half in 2:
				var f25:=.25+half*.5
				var soffit:=lerpf(A,B,f25)-.056
				_n25_fixed(lerpf(u,v,f25),z,soffit,absf(u-v)*.5,d,crown-soffit)
			for s in [-1.0,1.0]:
				var f: float = z+d*.5*s
				_face(Vector3(u,A,f),Vector3(v,B,f),Vector3(v,crown,f),Vector3(u,crown,f),IVORY)
			_face(Vector3(u,A,z-d*.5),Vector3(u,A,z+d*.5),Vector3(v,B,z+d*.5),Vector3(v,B,z-d*.5),TRIM)
	_box(x,crown,z,w+1.15,.86,d+.4,STONE)
	_box(x,crown+.86,z,w+1.41,.13,d+.54,IVORY,false)
	_n25_fixed(x,z,crown+.86,w+1.41,d+.54,.162)

func _garden(p: Array,h: float) -> void:
	m.polygon_slab(p,h+.08,.07,LAWN,false)
	for i in p.size():
		_line(_pt(p[i]),_pt(p[(i+1)%p.size()]),h,.64,.68,GREEN,false)

func _foliage_cluster(p:Vector3,rx:float,ry:float,rz:float,hue:Color,phase:float)->void:
	var top:=p+Vector3.UP*ry
	var bot:=p-Vector3.UP*ry*.86
	for j in range(9):
		var a:=TAU*j/9.+phase
		var b:=TAU*(j+1.)/9.+phase
		var w0:=1.+.14*sin(a*3.0+phase)
		var w1:=1.+.14*sin(b*3.0+phase)
		var u:=p+Vector3(cos(a)*rx*w0,-ry*.17,sin(a)*rz*w0)
		var v:=p+Vector3(cos(b)*rx*w1,-ry*.17,sin(b)*rz*w1)
		var U:=p+Vector3(cos(a+.21)*rx*.81,ry*.43,sin(a+.21)*rz*.77)
		var V:=p+Vector3(cos(b+.21)*rx*.81,ry*.44,sin(b+.21)*rz*.77)
		var c:=hue.lightened(.021*(j%4))
		m.add_tri(bot,u,v,c.darkened(.11),false)
		_face(u,U,V,v,c,false)
		m.add_tri(U,top,V,c.lightened(.072),false)

func _tree(x:float,y:float,z:float,h:float) -> void:
	# Keep tree bases and garnish within the original outside-stair footprint.
	# Academy trees spread naturally; higher courts use groomed, rounded forms.
	_n25_fixed(x,z,y,.364,.364,h*.53)
	var seed:=fposmod(absf(x*.637+z*.312),6.283)
	var bark:=Color("896e59")
	var shade1:=Color("688155")
	var light1:=Color("879660")
	_cyl(x,y,z,.224,.155,h*.57,bark,8,false)
	if y<30.:
		for j in range(5):
			var ang:=seed+TAU*j/5.
			var r:=h*(.065+.009*(j%3))
			var u:=x+cos(ang)*r
			var v:=z+sin(ang)*r
			var D:=h*(.54+.076*j/4.)
			_foliage_cluster(Vector3(u,y+D,v),h*.124,h*.168,h*.12,shade1.lerp(light1,j*.14),ang)
		_foliage_cluster(Vector3(x+.11,y+h*.81,z-.095),h*.127,h*.184,h*.13,light1,seed)
	else:
		for j in range(5):
			var t:=float(j)/4.
			var phase:=seed+j*.42
			var r:=h*lerpf(.159,.069,t)
			var p:=Vector3(x+cos(phase)*r*.15,y+h*(.37+.135*j),z+sin(phase)*r*.12)
			_foliage_cluster(p,r,h*lerpf(.198,.109,t),r*.93,shade1.lerp(light1,t),phase)

func _nursery() -> void:
	# The west beds are geometrical but deliberately clipped at the corner of the retaining wall.
	_garden([[-134,-226],[-111,-226],[-111,-209],[-134,-209]],35)
	_garden([[-106,-226],[-81,-226],[-81,-209],[-106,-209]],35)
	_garden([[-134,-205],[-111,-205],[-111,-188],[-124,-188],[-134,-198]],35)
	_garden([[-106,-205],[-81,-205],[-81,-185],[-106,-185]],35)
	_garden([[51,-208],[82,-208],[88,-202],[83,-194],[51,-196]],35)
	_garden([[51,-192],[78,-190],[77,-180],[55,-180],[49,-185]],35)
	# Asymmetrical wedge court west, star-board cloister forecourt and an angled gravel loggia.
	var start:int=m._verts.size()
	m.polygon_slab([[-73,-209],[-42,-211],[-26,-198],[-29,-179],[-55,-171],[-70,-184]],35.052,.047,IVORY,false)
	m.polygon_slab([[20,-221],[47,-218],[43,-187],[28,-169],[20,-175]],35.049,.044,QUAY,false)
	m.polygon_slab([[91,-216],[111,-227],[145,-232],[147,-223],[107,-210],[97,-199]],35.058,.05,IVORY,false)
	stone.floor_faces(m,start,true)
	_cyl(-53,35.05,-190,7.4,7.4,.51,STONE,16,false)
	_cyl(-53,35.57,-190,6.7,6.7,.06,Color("81bbc4"),16,false)
	_cyl(-53,35.6,-190,.62,.42,2.3,IVORY,10,false)
	for q in [[-69,-190],[-29,-185],[-60,-177],[34,-210],[31,-183],[99,-207],[114,-226],[141,-228],[-152,-211],[-162,-215]]:
		_tree(q[0],35,q[1],6.0)
	_arcade(138,-216,35,47,10,6,8.6)
	_spire(158,35,-235,7.4,19,12,12)
	_arcade(-170,-239,35,24,7,3,7.7)
	_tree(-167,35,-224,7.8)

func _discard_shell(first:int)->void:
	# Preserve collision triangles, query tables and the existing landings.
	m._verts.resize(first)
	m._norms.resize(first)
	m._colors.resize(first)

func _n24_slope(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	_face(a,b,c,d,IVORY)
	m._reg_slope(a,b,c)
	m._reg_slope(a,c,d)
func _n24_roof(x:float,z:float,y:float,W:float,D:float,W1:float,D1:float,H:float)->void:
	var A:=[Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]
	for i in 4:
		var a:Vector2=A[i]
		var b:Vector2=A[(i+1)%4]
		_n24_slope(Vector3(x+a.x*W*.5,y,z+a.y*D*.5),Vector3(x+a.x*W1*.5,y+H,z+a.y*D1*.5),Vector3(x+b.x*W1*.5,y+H,z+b.y*D1*.5),Vector3(x+b.x*W*.5,y,z+b.y*D*.5))
	# Ray geometry and analytic floor use real roof pitch. Stepped side blocking is sub-metre.
	var strips:=maxi(2,ceili(H/.5))
	for i in strips:
		var t:=float(i+1)/strips
		var e:=lerpf(W,W1,t)*.5
		var z1:=lerpf(D,D1,t)*.5
		m._reg_poly(PackedVector2Array([Vector2(x-e,z-z1),Vector2(x+e,z-z1),Vector2(x+e,z+z1),Vector2(x-e,z+z1)]),y,y+H*t,true)
	_box(x,y+H-.11,z,W1,.11,D1,BLUE)

func _n24_wings()->void:
	# T2 and T1 elevated links have full floor and beam collision; ground paths continue underneath.
	for a in [["Hall", 0, -322, 46.0, 82, 54, 54, 12], ["West", -68, -323, 46.0, 51, 39, 39.5, 10], ["East", 69, -324, 46.0, 54, 40, 39.5, 10], ["Scriptorium", -108, -306, 46.0, 23, 26, 30.8, 9], ["Musica", 113, -301, 46.0, 28, 28, 31.7, 9.3], ["Cedar", -170, -281.5, 35.0, 23.0, 46.0, 38.5, 8.61], ["Sea", 177.2, -275, 35.0, 18.6, 38.0, 38.63, 9.23], ["Observatory", -211, -264, 24.0, 30, 32.0, 34.8, 8.3], ["Orrery", 222, -272, 24.0, 30, 30.0, 36.8, 8.1]]:
		var x:float=a[1]
		var z:float=a[2]
		var y:float=a[3]
		var W:float=a[4]
		var D:float=a[5]
		var H:float=a[6]
		var R:float=a[7]
		buildings+=1
		stories+=ceili(H/6.75)
		_box(x,y,z,W,H,D,IVORY)
		_n24_roof(x,z,y+H,W+.62,D+.62,(W+.62)*.814,(D+.62)*.637,R*.76)
		_n24_roof(x,z,y+H+R*.76,(W+.62)*.814,(D+.62)*.637,(W+.62)*.642,(D+.62)*.098,R*.24)
		if y==35. or y==24.:
			if x<0.:
				_cyl(x,y+H+R*.69,z,W*.252,1.56,R*.625,IVORY)
				_cyl(x,y+H+R*1.239,z,1.54,.035,5.38,IVORY)
			else:
				_cyl(x,y+H+R*.827,z,2.75,2.75,3.422,IVORY)
				_cyl(x,y+H+R*.827+3.422,z,2.92,.088,5.105,IVORY)
	for v in [["WestHigh", -158.5, -119.5, -299.2, 62.7, 73, 5.9], ["EastHigh", 127, 167.9, -290.4, 62.7, 73, 5.6], ["WestLow", -196, -181.5, -268, 49, 58.3, 4.91], ["EastLow", 186.5, 207, -268, 49.4, 59.33, 4.91]]:
		_box((v[1]+v[2])*.5,v[4],v[3],v[2]-v[1],v[5]-v[4],v[6],IVORY)
	# Lower portal stays where it was; upper nave is a new stage.
	_box(0,46,-295.5,28,61,5.8,IVORY)
	for i in 20:
		var dx:float=1.361*(i-9.5)
		var rise:float=9.328*sqrt(maxf(0.,1.-dx*dx/185.23))
		_box(dx,106.75,-297.19,1.361,rise,10.512,IVORY)
	_n24_roof(0,-306.29,106.99,26.66,20.19,16.85,17.01,5.238)
	_cyl(0,108.01,-311.75,11.17,.7,6.7,SLATE)
	_cyl(0,98,-322,10.43,10.43,20.436,IVORY)
	_cyl(0,118.436,-322,10.82,7.84,3.674,IVORY)
	_cyl(0,122.11,-322,7.548,7.548,10.027,IVORY)
	_cyl(0,132.137,-322,7.888,5.321,1.25,IVORY)
	_cyl(0,133.37,-322,5.321,5.321,7.801,IVORY)
	_cyl(0,141.171,-322,5.91,.371,9.882,IVORY)
	_cyl(0,151.053,-322,.342,.032,1.947,GOLD)
	towers+=1
	for v in [[-15.5, -294.5, 3.5, 66.1, 13.72, 10], [-33.5, -298.25, 5.1, 58.3, 15.24, 12], [-86.5, -306.15, 4.3, 44.211, 14.33, 10], [15.5, -294.5, 3.5, 66.1, 13.72, 10], [33.5, -298.25, 5.1, 58.3, 15.24, 12], [86.5, -306.15, 4.3, 44.211, 14.33, 10]]:_spire(v[0],46,v[1],v[2],v[3],v[4],v[5])

func _crown() -> void:
	var first:int=m._verts.size()
	_n24_wings()
	_n25_lucarnes()
	# T3 and annex window screens with modest projection. Main entrance stays open.
	for bay in [
		[-21.5685,-294.4590,77.4910,4.3031,0.9280,2.4990],
		[21.5685,-294.4590,77.4910,4.3031,0.9280,2.4990],
		[-73.5424,-302.9590,68.9200,4.4231,0.9280,2.4990],
		[-62.4576,-302.9590,68.9200,4.4231,0.9280,2.4990],
		[-51.3727,-302.9590,68.9200,4.4231,0.9280,2.4990],
		[51.3727,-303.4590,68.9200,4.6891,0.9280,2.4990],
		[63.1242,-303.4590,68.9200,4.6891,0.9280,2.4990],
		[74.8758,-303.4590,68.9200,4.6891,0.9280,2.4990],
		[-112.3764,-292.4590,64.3730,3.4925,0.9280,2.4990],
		[-108.0000,-292.4590,64.3730,3.4925,0.9280,2.4990],
		[-103.6236,-292.4590,64.3730,3.4925,0.9280,2.4990],
		[107.6236,-286.4590,64.8230,4.2906,0.9280,2.4990],
		[113.0000,-286.4590,64.8230,4.2906,0.9280,2.4990],
		[118.3764,-286.4590,64.8230,4.2906,0.9280,2.4990],
		[-218.2500,-247.4840,36.4805,4.4201,0.9280,2.4990],
		[-213.4167,-247.4840,36.4805,4.4201,0.9280,2.4990],
		[-208.5833,-247.4840,36.4805,4.4201,0.9280,2.4990],
		[-203.7500,-247.4840,36.4805,4.4201,0.9280,2.4990],
		[214.7500,-256.4840,36.4805,4.4201,0.9280,2.4990],
		[219.5833,-256.4840,36.4805,4.4201,0.9280,2.4990],
		[224.4167,-256.4840,36.4805,4.4201,0.9280,2.4990],
		[229.2500,-256.4840,36.4805,4.4201,0.9280,2.4990],
		[0.0000,-291.7770,75.0500,11.8250,1.5540,3.1140],
		[0.0000,-291.7770,88.5400,11.8250,1.5540,3.1140],
	]:_n25_fixed(bay[0],bay[1],bay[2],bay[3],bay[4],bay[5])
	_n25_fixed(0,-291.747,46.,10.40,1.92,11.6)
	_discard_shell(first)
	for side in [-1,1]:
		_arcade(side*67.5,-294.9,46,49,5.6,6,10.5)
		var wing:int=m._verts.size()
		_box(side*42,46,-270,25,.035,27,QUAY,false)
		stone.floor_faces(m,wing,true)
		for j in 4:
			_tree(side*(31+j*7.5),46,-254,6.8)
		_tree(side*13.5,46,-248,7.4)
	var court:int=m._verts.size()
	_box(0,46,-270,52,.03,26,QUAY,false)
	stone.floor_faces(m,court,true)
	for q in [[-114,-270,26,18],[121,-265,24,22]]:
		var apron:int=m._verts.size()
		_box(q[0],46,q[1],q[2],.06,q[3],IVORY,false)
		stone.floor_faces(m,apron,true)
		var edge:float=q[1]+q[3]*.5
		_box(q[0],46,edge,q[2],.167,.824,STONE,false)
		_box(q[0],46.922,edge,q[2]-.83,.074,.455,IVORY,false)
		_n25_fixed(q[0],edge,46.,q[2],.752,1.132)
		for j in [-1,1]:
			_box(q[0]+j*q[2]*.48,46,q[1]+q[3]*.5,1.44,1.54,1.44,IVORY,false)
			_n25_fixed(q[0]+j*q[2]*.48,edge,46.,1.45,1.45,1.644)

func _academy() -> void:
	_roofhouse(-118,-130,24,46,28,14.4,6.2,STONE,SLATE,3)
	_roofhouse(116,-136,24,40,22,14.9,5.8,IVORY,BLUE,3)
	_roofhouse(-56,-111,24,26,17,11.2,4.6,STONE,Color("9e7158"),2)
	_roofhouse(165,-157,24,37,22,16,6.2,IVORY,SLATE,3)
	_roofhouse(-157,-138,24,26,25,13.2,5.1,IVORY,BLUE,2)
	_spire(-162,24,-130,4.8,17.0,9.6,8)
	_spire(180,24,-154,3.6,17.8,7.5,10)
	_arcade(54,-126,24,42,6.2,5,7.7)
	_arcade(-151,-166,24,45,7,5,8.1)
	# Narrow highland college cottages, offset from the ceremonial avenue.
	_roofhouse(-205,-220,24,24,33,12.1,5.1,IVORY,BLUE,2)
	_roofhouse(223,-232,24,30,26,13.2,6.1,STONE,SLATE,3)
	_spire(211,24,-176,5.1,20.1,9.45,8)
	_garden([[-90,-149],[-25,-150],[-25,-131],[-43,-126],[-89,-131]],24)
	_garden([[88,-107],[96,-120],[130,-120],[113,-108]],24)
	for q in [[-193,-127],[-183,-132],[-109,-103],[-120,-105],[-77,-114],[-38,-126],[34,-112],[49,-108],[61,-109],[80,-119],[108,-111],[140,-137],[197,-172],[217,-204],[-221,-180]]:
		_tree(q[0],24,q[1],6.3)

func build(builder, data: Dictionary) -> void:
	m = builder
	steps = 0
	buildings = 0
	stories = 0
	towers = 0
	var levels: Array = data.north_terraces
	var runs: Array = data.north_stair_runs
	for k in 3:
		var floor_y := 1.0 if k==0 else float(levels[k-1].y)-.1
		_terrace(levels[k],runs[k],floor_y,[Color("d5c4a6"),Color("e6d8b9"),Color("e7dec3")][k])
		_stair(runs[k])
	_academy()
	_nursery()
	_crown()
	stone.finish(m,"R314_North_Limestone")
	m = null


# Actual baked wall/roof dimensions, in the same order as the north mesh.
# Width shrinks towards the peak. Each cheek ends exactly at the hip.
func _n25_lucarnes()->void:
	for v in [
		[-135.7867,38.4000,-144.4210,-1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-126.8933,38.4000,-144.4210,-1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-118.0000,38.4000,-144.4210,-1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-109.1067,38.4000,-144.4210,-1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-100.2133,38.4000,-144.4210,-1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-135.7867,38.4000,-115.5790,1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-126.8933,38.4000,-115.5790,1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-118.0000,38.4000,-115.5790,1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-109.1067,38.4000,-115.5790,1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[-100.2133,38.4000,-115.5790,1.0000,1.2150,1.8970,2.7767,1.2004,0.0940],
		[100.7750,38.9000,-147.4210,-1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[109.4750,38.9000,-147.4210,-1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[118.1750,38.9000,-147.4210,-1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[126.8750,38.9000,-147.4210,-1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[100.7750,38.9000,-124.5790,1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[109.4750,38.9000,-124.5790,1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[118.1750,38.9000,-124.5790,1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[126.8750,38.9000,-124.5790,1.0000,1.2150,1.8970,2.7767,1.0246,0.0940],
		[-64.5384,35.2000,-119.9210,-1.0000,1.2150,1.8970,2.7767,1.0201,0.0940],
		[-56.0000,35.2000,-119.9210,-1.0000,1.2150,1.8970,2.7767,1.0201,0.0940],
		[-47.4616,35.2000,-119.9210,-1.0000,1.2150,1.8970,2.7767,1.0201,0.0940],
		[-64.5384,35.2000,-102.0790,1.0000,1.2150,1.8970,2.7767,1.0201,0.0940],
		[-56.0000,35.2000,-102.0790,1.0000,1.2150,1.8970,2.7767,1.0201,0.0940],
		[-47.4616,35.2000,-102.0790,1.0000,1.2150,1.8970,2.7767,1.0201,0.0940],
		[151.9813,40.0000,-168.4210,-1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[160.6604,40.0000,-168.4210,-1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[169.3396,40.0000,-168.4210,-1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[178.0187,40.0000,-168.4210,-1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[151.9813,40.0000,-145.5790,1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[160.6604,40.0000,-145.5790,1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[169.3396,40.0000,-145.5790,1.0000,1.2150,1.8970,2.7767,0.9585,0.0940],
		[-165.5384,37.2000,-150.9210,-1.0000,1.2150,1.8970,2.7767,1.3123,0.0940],
		[-157.0000,37.2000,-150.9210,-1.0000,1.2150,1.8970,2.7767,1.3123,0.0940],
		[-148.4616,37.2000,-150.9210,-1.0000,1.2150,1.8970,2.7767,1.3123,0.0940],
		[-148.4616,37.2000,-125.0790,1.0000,1.2150,1.8970,2.7767,1.3123,0.0940],
		[-212.8816,36.1000,-236.9210,-1.0000,1.2150,1.8970,2.7767,1.7044,0.0940],
		[-205.0000,36.1000,-236.9210,-1.0000,1.2150,1.8970,2.7767,1.7044,0.0940],
		[-197.1184,36.1000,-236.9210,-1.0000,1.2150,1.8970,2.7767,1.7044,0.0940],
		[-212.8816,36.1000,-203.0790,1.0000,1.2150,1.8970,2.7767,1.7044,0.0940],
		[-205.0000,36.1000,-203.0790,1.0000,1.2150,1.8970,2.7767,1.7044,0.0940],
		[-197.1184,36.1000,-203.0790,1.0000,1.2150,1.8970,2.7767,1.7044,0.0940],
		[212.7375,37.2000,-245.4210,-1.0000,1.2150,1.8970,2.7767,1.1381,0.0940],
		[220.9475,37.2000,-245.4210,-1.0000,1.2150,1.8970,2.7767,1.1381,0.0940],
		[229.1575,37.2000,-245.4210,-1.0000,1.2150,1.8970,2.7767,1.1381,0.0940],
		[212.7375,37.2000,-218.5790,1.0000,1.2150,1.8970,2.7767,1.1381,0.0940],
		[220.9475,37.2000,-218.5790,1.0000,1.2150,1.8970,2.7767,1.1381,0.0940],
		[229.1575,37.2000,-218.5790,1.0000,1.2150,1.8970,2.7767,1.1381,0.0940],
		[32.1149,100.0000,-349.4050,-1.0000,1.9240,4.1020,5.4949,1.0870,0.0950],
		[21.4099,100.0000,-349.4050,-1.0000,1.6129,3.4388,4.6065,1.0870,0.0950],
		[10.7050,100.0000,-349.4050,-1.0000,1.9240,4.1020,5.4949,1.0870,0.0950],
		[-10.7050,100.0000,-349.4050,-1.0000,1.9240,4.1020,5.4949,1.0870,0.0950],
		[-21.4099,100.0000,-349.4050,-1.0000,1.6129,3.4388,4.6065,1.0870,0.0950],
		[-32.1149,100.0000,-349.4050,-1.0000,1.9240,4.1020,5.4949,1.0870,0.0950],
		[-23.9000,100.0000,-294.5950,1.0000,1.6129,3.4388,4.6065,1.0870,0.0950],
		[23.9000,100.0000,-294.5950,1.0000,1.6129,3.4388,4.6065,1.0870,0.0950],
		[-58.9894,85.5000,-342.9050,-1.0000,1.6129,3.4388,4.6065,0.9462,0.0950],
		[-68.0000,85.5000,-342.9050,-1.0000,1.9240,4.1020,5.4949,0.9462,0.0950],
		[-77.0106,85.5000,-342.9050,-1.0000,1.6129,3.4388,4.6065,0.9462,0.0950],
		[78.5406,85.5000,-344.4050,-1.0000,1.6129,3.4388,4.6065,0.9701,0.0950],
		[69.0000,85.5000,-344.4050,-1.0000,1.9240,4.1020,5.4949,0.9701,0.0950],
		[59.4594,85.5000,-344.4050,-1.0000,1.6129,3.4388,4.6065,0.9701,0.0950],
		[-101.7159,76.8000,-319.4050,-1.0000,1.9240,4.1020,5.4949,0.7064,0.0950],
		[-108.0000,76.8000,-319.4050,-1.0000,1.6129,3.4388,4.6065,0.7064,0.0950],
		[-114.2841,76.8000,-319.4050,-1.0000,1.9240,4.1020,5.4949,0.7064,0.0950],
		[-114.2841,76.8000,-292.5950,1.0000,1.9240,4.1020,5.4949,0.7064,0.0950],
		[-108.0000,76.8000,-292.5950,1.0000,1.6129,3.4388,4.6065,0.7064,0.0950],
		[-101.7159,76.8000,-292.5950,1.0000,1.9240,4.1020,5.4949,0.7064,0.0950],
		[120.6503,77.7000,-315.4050,-1.0000,1.9240,4.1020,5.4949,0.7349,0.0950],
		[113.0000,77.7000,-315.4050,-1.0000,1.6129,3.4388,4.6065,0.7349,0.0950],
		[105.3497,77.7000,-315.4050,-1.0000,1.9240,4.1020,5.4949,0.7349,0.0950],
		[105.3497,77.7000,-286.5950,1.0000,1.9240,4.1020,5.4949,0.7349,0.0950],
		[113.0000,77.7000,-286.5950,1.0000,1.6129,3.4388,4.6065,0.7349,0.0950],
		[120.6503,77.7000,-286.5950,1.0000,1.9240,4.1020,5.4949,0.7349,0.0950],
		[-164.3190,73.5000,-304.9050,-1.0000,1.9240,4.0295,5.4225,1.2931,0.0950],
		[-170.0000,73.5000,-304.9050,-1.0000,1.9240,4.0295,5.4225,1.2931,0.0950],
		[-175.6810,73.5000,-304.9050,-1.0000,1.9240,4.0295,5.4225,1.2931,0.0950],
		[-175.6810,73.5000,-258.0950,1.0000,1.9240,4.0295,5.4225,1.2931,0.0950],
		[-170.0000,73.5000,-258.0950,1.0000,1.9240,4.0295,5.4225,1.2931,0.0950],
		[-164.3190,73.5000,-258.0950,1.0000,1.9240,4.0295,5.4225,1.2931,0.0950],
		[181.7942,73.6300,-294.4050,-1.0000,1.9240,4.1020,5.4949,0.9992,0.0950],
		[177.2000,73.6300,-294.4050,-1.0000,1.9240,4.1020,5.4949,0.9992,0.0950],
		[172.6058,73.6300,-294.4050,-1.0000,1.9240,4.1020,5.4949,0.9992,0.0950],
		[172.6058,73.6300,-255.5950,1.0000,1.9240,4.1020,5.4949,0.9992,0.0950],
		[177.2000,73.6300,-255.5950,1.0000,1.9240,4.1020,5.4949,0.9992,0.0950],
		[181.7942,73.6300,-255.5950,1.0000,1.9240,4.1020,5.4949,0.9992,0.0950],
		[-203.5900,58.8000,-280.4050,-1.0000,1.9240,3.8844,5.2774,0.9386,0.0950],
		[-211.0000,58.8000,-280.4050,-1.0000,1.9240,3.8844,5.2774,0.9386,0.0950],
		[-218.4100,58.8000,-280.4050,-1.0000,1.9240,3.8844,5.2774,0.9386,0.0950],
		[-218.4100,58.8000,-247.5950,1.0000,1.9240,3.8844,5.2774,0.9386,0.0950],
		[-211.0000,58.8000,-247.5950,1.0000,1.9240,3.8844,5.2774,0.9386,0.0950],
		[-203.5900,58.8000,-247.5950,1.0000,1.9240,3.8844,5.2774,0.9386,0.0950],
		[229.4100,60.8000,-287.4050,-1.0000,1.9240,3.7908,5.1838,0.9028,0.0950],
		[222.0000,60.8000,-287.4050,-1.0000,1.9240,3.7908,5.1838,0.9028,0.0950],
		[214.5900,60.8000,-287.4050,-1.0000,1.9240,3.7908,5.1838,0.9028,0.0950],
		[214.5900,60.8000,-256.5950,1.0000,1.9240,3.7908,5.1838,0.9028,0.0950],
		[222.0000,60.8000,-256.5950,1.0000,1.9240,3.7908,5.1838,0.9028,0.0950],
		[229.4100,60.8000,-256.5950,1.0000,1.9240,3.7908,5.1838,0.9028,0.0950],
	]:
		var x:float=v[0]
		var y:float=v[1]
		var z:float=v[2]
		var s:float=v[3]
		var r:float=v[4]
		var shoulder:float=v[5]
		var top:float=v[6]
		var sl:float=v[7]
		var face:float=v[8]
		var depth:=sl*top+face
		_n25_fixed(x,z-s*depth*.5,y,r*2.,depth,shoulder)
		for side in [-1.,1.]:
			var a:=Vector3(x,y+top,z)
			var b:=Vector3(x+side*r,y+shoulder,z)
			var c:=Vector3(b.x,b.y,z-s*depth)
			var d:=Vector3(x,a.y,c.z)
			m._reg_slope(a,b,c)
			m._reg_slope(a,c,d)
		for j in 3:
			var t:float=(j+.5)/3.
			_n25_fixed(x,z-s*depth*.5,y+shoulder,r*(2.-t*2.),depth,(top-shoulder)*t)
