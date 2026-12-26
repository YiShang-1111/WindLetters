extends RefCounted
## R3 / F1: shop elevations, staggered landings, violet observatory, guild viaduct.
## Local metres: longitudinal "u" along the air lane; "v" positive to its right.
const UP := Vector3.UP
const STONE := Color("e6d6b5")
const CHALK := Color("f6edd6")
const TRIM := Color("9c8871")
const DEEP := Color("485268")
const SLATE := Color("64738a")
const GLASS := Color("698a94")
const BRASS := Color("dfb157")
const CLOTH := Color("814970")
const LEAF := Color("60c69b")
const PLASTER := [Color("e9d4b3"),Color("f6e8ce"),Color("e5d7bd"),Color("f1dca8")]
const PALE := [Color("8f654e"),Color("8e6f83"),Color("536e78"),Color("648373")]
const DECKS := [36,39,44,47,51,52,54,56,57,59,62,64,68,71,76,79,82]
const TOWERS := [35,47,59,69,72]
var b
var o := Vector3.ZERO
var t := Vector3.RIGHT
var n := Vector3.BACK
var yaw := 0.0

func _basis(a:Vector3,dir:Vector3) -> void:
	o = a
	t = Vector3(dir.x,0.0,dir.z).normalized()
	n = Vector3(-t.z,0.0,t.x)
	yaw = -atan2(t.z,t.x)

func _at(u:float,y:float,v:float) -> Vector3:
	return o + t*u + UP*y + n*v

func _box(u:float,y:float,v:float,w:float,h:float,d:float,col:Color,solid:=false) -> void:
	b.box(_at(u,y,v),Vector3(w,h,d),col,yaw,solid)

func _post(u:float,y:float,v:float,r:float,r2:float,h:float,col:Color,sides:=10,solid:=false) -> void:
	b.cyl(_at(u,y,v),r,r2,h,col,sides,solid)

func _q(p:Vector3,q:Vector3,r:Vector3,s:Vector3,col:Color,solid:=true) -> void:
	b.add_tri(p,q,r,col,solid)
	b.add_tri(p,r,s,col,solid)

# Solid vertical spandrel with true curved aperture, not a cylinder or opaque wall.
# Nonuniform spring samples explicitly retain the 14 m wide x 10.15 m high central box.
func _vault(c:float,rad:float,spring:float,crown:float,steps:int) -> void:
	var samples:Array[float]=[]
	for j in range(steps+1):
		samples.append(-cos(float(j)*PI/float(steps))*rad)
	if rad>8.0:
		samples.append(-7.0)
		samples.append(7.0)
		samples.sort()
	for j in range(samples.size()-1):
		var a:float=samples[j]
		var d:float=samples[j+1]
		var va:=c+a
		var vd:=c+d
		var ya:=spring+sqrt(maxf(0.0,rad*rad-a*a))
		var yd:=spring+sqrt(maxf(0.0,rad*rad-d*d))
		var shade:Color=STONE if j%3 else Color("ddceb2")
		_q(_at(-2.8,ya,va),_at(2.8,ya,va),_at(2.8,yd,vd),_at(-2.8,yd,vd),TRIM)
		for f in [-1.0,1.0]:
			var u:float=2.8*f
			if f>0:
				_q(_at(u,ya,va),_at(u,yd,vd),_at(u,crown,vd),_at(u,crown,va),STONE)
			else:
				_q(_at(u,ya,va),_at(u,crown,va),_at(u,crown,vd),_at(u,yd,vd),STONE)
			# Ashlar ring. Narrow alternating blocks read in the distance, no low trim in the hole.
			var band:=0.44 if rad>8.0 else 0.22
			var p0:=_at(u+f*0.031,ya,va)
			var p1:=_at(u+f*0.031,yd,vd)
			var p2:=_at(u+f*0.031,yd+(yd-spring)*band/rad,vd+d*band/rad)
			var p3:=_at(u+f*0.031,ya+(ya-spring)*band/rad,va+a*band/rad)
			var rim:Color=CHALK if j%2==0 else shade
			if f>0:
				_q(p0,p1,p2,p3,rim,false)
			else:
				_q(p0,p3,p2,p1,rim,false)

func _bridge() -> void:
	var Y:float=b.ground(327.5,-13.5)
	_basis(Vector3(327.5,Y,-13.5),Vector3(95,0,-57))
	# 0.5 + 3.5 + 1 + 18 + 1 + 3.5 + 0.5 = 28 metres.
	# The street climbs 5.1 cm under the 5.6 m deck; add 10 cm so that
	# the two ±7 m edges both keep their full 10.15 m above the road.
	_vault(0.0,9.0,4.6,13.9,24)
	for side in [-1.0,1.0]:
		_box(0,6.1,9.5*side,5.6,15.6,1.0,STONE,true)
		_box(0,6.1,13.75*side,5.6,15.6,0.5,STONE,true)
		_vault(11.75*side,1.75,3.1,13.9,10)
		_box(0,0.38,9.51*side,5.83,0.75,1.21,TRIM)
		_box(0,4.4,9.55*side,5.91,0.25,1.30,CHALK)
		# Twin side bays and projecting stone caps.
		for f in [-1.0,1.0]:
			for h in [7.0,10.6]:
				_box(2.835*f,h,11.75*side,0.085,2.35,1.5,SLATE)
				_box(2.90*f,h-1.24,11.75*side,0.24,0.17,1.88,CHALK)
				_box(2.90*f,h,11.75*side,0.07,2.32,0.12,CHALK)
		_box(2.6*side,14.80,0,0.31,0.84,28.0,TRIM,true)
		_box(2.6*side,15.31,0,0.50,0.22,28.0,CHALK)
		for k in range(-4,5):
			_box(2.6*side,14.96,k*3.3,0.55,1.06,0.55,STONE)
			_box(2.6*side,15.56,k*3.3,0.70,0.16,0.70,CHALK)
		for v in [-10.2,10.2]:
			_post(2.6*side,16.19,v,0.12,0.12,1.25,DEEP)
			_post(2.6*side,16.90,v,0.37,0.29,0.56,LEAF)
			_post(2.6*side,17.29,v,0.40,0.03,0.28,BRASS)
	_box(0,14.15,0,5.86,0.50,28.0,CHALK,true)

func _observatory(base:Vector3,h:float) -> void:
	# Octagonal violet dome, lantern and gold finial; entirely within a non-pad lot.
	_basis(base,Vector3.RIGHT)
	_post(0,h+2.6,0,3.22,3.22,9.0,CHALK,8,true)
	_post(0,h+3.4,0,3.46,3.5,0.43,SLATE,8)
	_post(0,h+6.96,0,3.47,3.7,0.54,STONE,8)
	_post(0,h+7.35,0,3.85,3.85,0.29,BRASS,8,true)
	for k in range(8):
		var theta:=TAU*(float(k)+0.5)/8.0
		var pos:Vector3=base+Vector3(3.02*cos(theta),h+5.30,3.02*sin(theta))
		b.box(pos,Vector3(0.17,2.21,1.31),GLASS,-theta,false)
	# Convex cupola profile with narrow drum rather than a conical roof.
	_post(0,h+7.95,0,3.84,3.72,0.93,Color("6f4377"),16,true)
	_post(0,h+9.15,0,3.72,3.11,1.53,Color("825185"),16,true)
	_post(0,h+10.52,0,3.11,1.68,1.24,Color("926596"),16,true)
	_post(0,h+11.42,0,1.68,0.52,0.65,Color("9a749e"),16,true)
	_post(0,h+11.86,0,0.73,0.61,0.36,BRASS,12,true)
	_post(0,h+12.54,0,0.45,0.44,1.1,CHALK,8,true)
	_post(0,h+13.60,0,0.79,0.10,1.13,CLOTH,8,true)
	_post(0,h+14.41,0,0.15,0.09,0.65,BRASS,8,true)

func _landing(w:float,level:float,side:float,main:bool) -> void:
	var deck:=Color("e7cc92") if main else STONE
	_box(0,level-0.20,10*side,w,0.40,4.0,deck,true)
	_box(0,level-0.35,8.10*side,w+0.09,0.23,0.20,BRASS if main else TRIM)
	for f in [-1.0,1.0]:
		var x:float=f*(w*0.5-0.22)
		_box(x,level+0.4,10.03*side,0.18,0.76,3.90,SLATE,true)
		_box(x,level+0.83,10.03*side,0.23,0.14,3.94,CHALK)
		_box(x,level-0.61,10.35*side,0.56,0.48,3.24,TRIM)
		_box(x,level-1.03,10.92*side,0.48,0.54,2.14,STONE)
		_box(x,level-1.41,11.48*side,0.40,0.52,1.22,TRIM)
		if main:
			_post(x,level+1.03,8.31*side,0.10,0.08,2.09,DEEP)
			_post(x,level+2.20,8.31*side,0.25,0.34,0.47,LEAF)
			_post(x,level+2.63,8.31*side,0.38,0.02,0.47,BRASS)
	# Deliberately no front rail, including across the 13m shop approach.
	if main:
		_box(0,level+1.69,11.9*side,w*0.78,3.36,0.16,DEEP)
		_box(0,level+3.92,11.39*side,w+0.69,0.35,1.23,CLOTH)
		for j in range(-4,5):
			_box(j*1.29,level+3.59,10.92*side,0.35,0.57,0.27,BRASS)

func _shops(data:Dictionary) -> void:
	var line:Array=[]
	for f in data.air_routes:
		if f.id=="F1":
			line=f.centerline_xyz
			break
	for d in data.parcels:
		if d.kind!="east_row":
			continue
		var id:=int(String(d.id).substr(1))
		var fields:=String(d.group).split(":")
		var side:=float(fields[1])
		var idx:=int(fields[2])
		var v0:Array=line[idx]
		var v1:Array=line[idx+1]
		var start:=Vector3(v0[0],0.0,v0[2])
		var dir:=(Vector3(v1[0],0.0,v1[2])-start).normalized()
		var pos:=Vector3(d.centre[0],0.0,d.centre[1])
		var axis:=start+dir*(pos-start).dot(dir)
		var Y:float=b.ground(axis.x,axis.z)
		axis.y=Y
		_basis(axis,dir)
		var p0:Array=d.polygon[0]
		var p1:Array=d.polygon[1]
		var width:=Vector2(p0[0],p0[1]).distance_to(Vector2(p1[0],p1[1]))
		var h:float=preload("res://r31_facades.gd").eaves_y(b,data,d)-Y
		var wall:Color=PLASTER[id%4]
		# Nominal R2 frontage is 13.25 m off the centreline. A 1.25 m reveal
		# brings the plaster face to 12 m, giving a true 24 m facade distance.
		# R326. Keep _tris, _solid and ledges byte-for-byte, recess the
		# backing block visually. The perforated shell at v=12m and jambs
		# are in the district batch. The backstop is 12.29; glass 12.18.
		var first_vertex:int=b._verts.size()
		_box(0,(h+3.98)/2.0,12.655*side,width-0.01,h-3.98,1.31,wall,true)
		for index in range(first_vertex,b._verts.size()):
			var local:Vector3=b._verts[index]-axis
			if absf(local.dot(n)*side-12.)<.001:
				b._verts[index]+=n*(.29*side)
		_box(0,3.95,12.55*side,width,0.36,1.15,SLATE)
		for f in [-1.0,1.0]:
			var j:float=f*(width*0.5-0.22)
			_box(j,1.65,12.58*side,0.43,4.57,1.13,STONE,true)
			_box(j,3.48,12.54*side,0.75,0.38,1.23,CHALK)
		if id in TOWERS and id!=47:
			# Raised corner lanterns mark rare five-storey mixed houses.
			_post(width*0.20,h+1.7,15.16*side,1.66,1.66,5.2,CHALK,8,true)
			_post(width*0.20,h+4.3,15.16*side,1.82,1.98,0.33,TRIM,8)
			_post(width*0.20,h+6.06,15.16*side,2.00,0.12,3.3,SLATE,8,true)
			_post(width*0.20,h+7.88,15.16*side,0.21,0.08,0.5,BRASS,8)
		if id==47:
			_observatory(Vector3(pos.x,Y,pos.z),h)
			_basis(axis,dir)
		if id in [56,57]:
			continue
		if id in DECKS:
			_landing(6.0,4.6 if id%2==0 else 8.1,side,false)
		elif id%3==0 or id in [65,66]:
			# Opposite a landing the bay is limited to 1.20 m total incursion.
			_box(0,6.08,11.4*side,3.56,2.89,1.2,STONE,true)
			_box(0,6.14,10.87*side,2.83,2.2,0.15,GLASS)
		# R325: remove the old unlettered test flags through the windows.
		# The ornamental signs and lamps in the guild pass now own this space.
	var y:float=b.ground(237.5,35.0)
	_basis(Vector3(237.5,y,35.0),Vector3(85,0,-40))
	_landing(13.0,4.6,-1.0,true)

func build(m,data:Dictionary) -> void:
	b=m
	_bridge()
	_shops(data)
	b=null
