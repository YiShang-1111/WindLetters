extends RefCounted
## R3.1: East / F1. Distances in metres. No speculative door triggers or
## new collision bodies; the original 13.25 m wall closes each recessed shop.
## This file shares one eaves datum between block, shop front and trims.

const IVORY := Color("fff1d1")
const STONE := Color("dccaa9")
const SHADE := Color("a18d79")
const REVEAL := Color("837c78")
const SLATE := Color("667388")
const IRON := Color("39495e")
const GOLD := Color("e2b360")
const TIMBER := Color("69463d")
const INK := Color("333849")
const LIME := [Color("f0debb"),Color("e7d9c8"),Color("f3e7ce")]
const ENAMEL := [Color("426967"),Color("995647"),Color("5d698e"),Color("795471"),Color("5f765f")]
const GLASS := [Color("688595"),Color("607992"),Color("588182"),Color("79778b")]
const DECKS := [36,39,44,47,51,52,54,56,57,59,62,64,68,71,76,79,82]

var _m
var _origin := Vector3.ZERO
var _u := Vector3.RIGHT
var _v := Vector3.BACK
var _yaw := 0.0

static func _axis(d:Dictionary,line:Array) -> Array[Vector3]:
	var key:=String(d.group).split(":")
	var i:=int(key[2])
	var a:=Vector3(line[i][0],0.,line[i][2])
	var t:=(Vector3(line[i+1][0],0.,line[i+1][2])-a).normalized()
	var p:=Vector3(d.centre[0],0.,d.centre[1])
	return [a+t*(p-a).dot(t),t*float(key[1])]

static func _line(data:Dictionary) -> Array:
	for route in data.air_routes:
		if route.id=="F1":return route.centerline_xyz
	return []

static func eaves_y(m,data:Dictionary,d:Dictionary) -> float:
	for pad in data.landings:
		if pad.building==d.id:
			return float(pad.y)-1.0
	var p:Vector3=_axis(d,_line(data))[0]
	var id:=int(String(d.id).substr(1))
	var h:=12.1 if id%3==0 else (15.8 if id%5!=0 else 19.2)
	# Two wider street ends. Neither is a pad, bridge abutment or observatory.
	if id==43:h=19.2
	if id==73:h=22.9
	return float(m.ground(p.x,p.z))+h

# Coordinates: u runs along the front; +v goes INTO the building from street centre.
# The same handedness on both sides ensures all front normals point into the street.
func _frame(pos:Vector3,t:Vector3) -> void:
	_origin=pos
	_u=t
	_v=Vector3(-t.z,0.,t.x)
	_yaw=-atan2(t.z,t.x)

func _at(x:float,y:float,z:float) -> Vector3:
	return _origin+_u*x+Vector3.UP*y+_v*z

func _box(x:float,y:float,z:float,w:float,h:float,depth:float,c:Color) -> void:
	_m.box(_at(x,y,z),Vector3(w,h,depth),c,_yaw,false)

func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_m.add_tri(a,b,c,col,false)
	_m.add_tri(a,c,d,col,false)

func _panel(x:float,bot:float,z:float,w:float,h:float,c:Color) -> void:
	var a:=_at(x-w*.5,bot,z)
	var b:=a+_u*w
	_q(a,b,b+Vector3.UP*h,a+Vector3.UP*h,c)

# Extrude only visible faces of long stone sills. Shadow line below and sloped drip above.
func _sill(x:float,y:float,z:float,w:float,h:float,d:float,col:Color) -> void:
	var a:=_at(x-w*.5,y,z)
	var b:=a+_u*w
	var up:=Vector3.UP*h
	var back:=_v*d
	_q(a,b,b+up,a+up,col)
	_q(a+up,b+up,b+up+back,a+up+back,col.lightened(.08))
	_q(a+back,b+back,b,a,REVEAL)
	_q(a+back,a,a+up,a+up+back,col.darkened(.1))
	_q(b,b+back,b+back+up,b+up,col.darkened(.1))

# Elliptical arch extruded from stone face to a genuine deep reveal.
# The darker rear intrados, alternating voussoirs and vertical keystone are
# geometry. Nothing in this arcade extends further than the 12m plaster line.
func _arch(x:float,bay:float,spring:float,dy:float,id:int) -> void:
	var r:=bay*.5-.135
	var sw:=.122
	var front:=12.07
	var back:=13.19
	var tint:Color=LIME[id%3]
	var root:=_at(x,spring,13.16)
	const N:=9
	for k in N:
		var a:=PI*float(k)/float(N)
		var b:=PI*float(k+1)/float(N)
		var xa:=x-r*cos(a)
		var xb:=x-r*cos(b)
		var ya:=spring+dy*sin(a)
		var yb:=spring+dy*sin(b)
		var p:=_at(xa,ya,front)
		var q:=_at(xb,yb,front)
		_q(p,q,_at(xb,3.84,front),_at(xa,3.84,front),tint)
		_q(q,p,_at(xa,ya,back),_at(xb,yb,back),REVEAL)
		var band:=sw+.056 if k==4 else sw
		var ca:=_at(x-(r+band)*cos(a),ya+band*sin(a),12.024)
		var cb:=_at(x-(r+band)*cos(b),yb+band*sin(b),12.024)
		_q(_at(xa,ya,12.024),_at(xb,yb,12.024),cb,ca,IVORY if k%2==0 else STONE)
		_m.add_tri(root,_at(xb,yb,13.16),_at(xa,ya,13.16),GLASS[(id+2)%4],false)
		if k==2 or k==4 or k==6 or k==8:
			var base:=_at(x,spring,13.125)
			var tip:=_at(xa,ya,13.125)
			_q(base-_u*.024,base+_u*.024,tip+_u*.028,tip-_u*.028,STONE)
	_panel(x,spring-.055,13.10,r*2.,.085,TIMBER)

func _door(x:float,bot:float,h:float,paint:Color,z:float=13.105,w:float=1.70) -> void:
	_panel(x,bot-.08,z+.045,w+.16,h+.12,INK)
	for s in [-1.,1.]:
		var k:float=x+s*w*.25
		_panel(k,bot,z,w*.5-.035,h,paint)
		_panel(k,bot+.14,z-.021,w*.5-.22,.60,paint.darkened(.19))
		_panel(k,bot+.22,z-.044,w*.5-.38,.44,paint.lightened(.05))
		_panel(k,bot+.93,z-.022,w*.5-.22,h-1.13,GOLD)
		_panel(k,bot+.983,z-.048,w*.5-.30,h-1.234,GLASS[1])
		_panel(k,bot+1.02,z-.066,.048,h-1.28,IVORY)
		_panel(k,bot+h-.76,z-.069,w*.5-.28,.058,IVORY)
		_box(x+s*.077,bot+1.03,z-.058,.057,.285,.088,GOLD)
	_panel(x,bot-.065,z-.028,w+.03,.086,GOLD)

func _display(x:float,w:float,h:float,id:int,paint:Color) -> void:
	# Painted shop plinth, inset glazing, transom and alternating narrow stiles.
	_panel(x,-.38,13.175,w+.06,h+.42,paint)
	_panel(x,.38,13.14,w-.16,.35,paint.darkened(.21))
	_panel(x,.45,13.113,w-.31,.21,paint.lightened(.09))
	_panel(x,.84,13.135,w-.19,h-.87,GLASS[id%4].darkened(.13))
	_panel(x,h-.48,13.108,w-.20,.42,GLASS[id%4].lightened(.22))
	_panel(x,h-.52,13.082,w-.12,.081,TIMBER)
	var divisions:=3 if w>2.15 else 2
	for j in range(1,divisions):
		var u:=x+(float(j)/divisions-.5)*w
		_panel(u,.84,13.052,.067,h-.86,STONE)
	_sill(x,.758,12.95,w,.103,.27,IVORY)

func _store(width:float,id:int,paint:Color) -> void:
	# Alternate left, centre and right entries without moving the parcel.
	var entry:=1 if id%5<3 else (0 if id%5==3 else 2)
	var span:=width-.85
	var w:float=(span-2.16)*.5
	var edge:float=-span*.5
	var height:=2.66+.055*float(id%4)
	var spring:=.22+height
	var rise:=3.52-spring
	if id!=47:_panel(0.,-.54,13.215,span+.08,4.38,INK)
	for j in 3:
		var bay:=2.16 if j==entry else w
		var mid:=edge+bay*.5
		if j!=0:
			_box(edge,1.61,12.65,.27,4.44,1.16,STONE)
			_box(edge,spring-.03,12.61,.43,.17,1.20,IVORY)
			_box(edge,.19,12.59,.39,1.02,1.18,SHADE)
		_arch(mid,bay,spring,rise,id)
		if j==entry and id!=47:
			# Actual doorway follows the local footway, including the last sloped stretch.
			var foot:=_at(mid,0.,12.32)
			var y:float=clampf(float(_m.ground(foot.x,foot.z))-_origin.y+.188,-.04,.36)
			var clear_h:=clampf(spring-y-.042,2.60,2.94)
			_door(mid,y,clear_h,paint)
			_box(mid,y-.275,12.684,1.88,.54,.97,STONE)
		elif j!=entry and id not in [43,44,45]:
			_display(mid,bay-.27,spring,id+j,paint)
		edge+=bay
	# Narrow valance under the pre-existing blue belt. Gold inlay ties the
	# shops to the green lamps and brass signage already present in R3.
	_sill(0.,3.64,11.98,width-.59,.155,1.17,paint)
	_panel(0.,3.672,11.96,width-.74,.027,GOLD)
	for s in [-1.,1.]:
		_box(s*(width*.5-.224),.20,12.52,.49,1.13,1.16,SHADE)

func _window(x:float,y:float,w:float,h:float,id:int,z:float=12.) -> void:
	# R326. No flat plate across the recessed glass. Extend the drip
	# sill back into the reveal. The central guild hall is independent.
	if is_equal_approx(z,12.):
		_sill(x,y-.136,z-.283,w+.39,.136,.497,IVORY)
		return
	var c:Color=GLASS[id%4]
	_panel(x,y-.09,z-.031,w+.22,h+.22,SLATE)
	_panel(x,y,z-.068,w,h,c)
	_panel(x,y+h*.72,z-.084,w,.27*h,c.lightened(.14))
	_panel(x,y,z-.105,.067,h,IVORY)
	_panel(x,y+h*.68,z-.112,w,.075,IVORY)
	_sill(x,y-.136,z-.283,w+.39,.136,.295,IVORY)

func _upper(width:float,h:float,id:int,paint:Color) -> void:
	var n:=clampi(roundi((h-4.)/3.78),2,5)
	var stride:float=(h-4.08)/float(n)
	var main:=id in [56,57]
	var bay:bool=not (id in DECKS) and (id%3==0 or id in [65,66])
	var deck:=(-1 if not (id in DECKS) else (0 if id%2==0 else 1))
	for j in n:
		var floor_y:=4.08+stride*j
		var wh:=clampf(stride-.99-.14*j,1.87,2.46)
		if j>0:
			if deck==1 and j==1 and not main:
				# Return the string course at the pair of corbels.
				_sill(0.,floor_y-.17,11.844,4.91,.124,.176,STONE)
				for end in [-1.,1.]:
					var gap:=width*.5-3.134
					_sill(end*(3.11+gap*.5),floor_y-.17,11.844,gap,.124,.176,STONE)
			else:
				_sill(0.,floor_y-.17,11.844,width-.048,.124,.176,STONE)
		for a in [-1,0,1]:
			var x:float=a*width*(.287 if id%2 else .305)
			if j==0 and (main or (bay and a==0)):continue
			if j==deck and a==0 and not main:
				_door(x,4.62 if j==0 else 8.12,2.61,paint,11.90,1.57)
				continue
			var window_w:=1.12+.09*(id%3)
			if a!=0:
				# Both the deck and the level BELOW its carved brackets
				# require an uninterrupted 2.46 m trim band either side.
				if deck>=0 and j<=deck and not main:
					x=a*1.642;window_w=1.102
				elif j==0 and bay:
					# The bay itself is already 3.56 m wide.
					x=a*(width*.25+.77);window_w=1.064
			_window(x,floor_y+.59+.064*j,window_w,wh,id+j)
	_sill(0.,h-.44,11.79,width-.03,.26,.32,SLATE)
	_sill(0.,h-.18,11.65,width,.18,.43,IVORY)
	for s in [-1.,1.]:
		_box(s*(width*.5-.17),(h+3.68)*.5,11.97,.26,h-4.55,.14,STONE)

var corners13:=preload("res://atelier.gd").new()
func _ends(d:Dictionary,shops:Array,id:int,h:float,w:float,paint:Color) -> void:
	# At street bends and the viaduct, the long gable itself faces the camera.
	# Return the window rhythm onto those elevations, never onto a party wall.
	var p:=_origin
	var cp:Vector3=_m.pos(d.centre)
	for j in [1,3]:
		var a:Vector3=_m.pos(d.polygon[j])
		var b:Vector3=_m.pos(d.polygon[(j+1)%4])
		var t:Vector3=(b-a).normalized()
		var n:=Vector3(t.z,0.,-t.x)
		var exposed:=true
		for other in shops:
			if d.group!=other.group or d.id==other.id:continue
			var dp:Vector3=_m.pos(other.centre)-cp
			var step:float=dp.dot(n)
			if step>0. and step<w+.25:
				exposed=false
				break
		if not exposed:continue
		var length:=a.distance_to(b)
		var mid:=a.lerp(b,.5)
		mid.y=p.y
		_frame(mid,t)
		if id in [36,37,38,39,43]:corners13.end13(mid,-t,length,h,id)
		var levels:=clampi(roundi((h-4.)/3.78),2,5)+1
		var cols:=clampi(floori(length/3.28),3,5)
		var pitch:=length/float(cols)
		var stride:float=(h-4.08)/float(levels-1)
		for layer in levels:
			var y:=.96 if layer==0 else (4.72+(layer-1)*stride)
			var wh:=2.20 if layer==0 else minf(2.16,stride-1.15)
			for col in cols:
				var x:float=(col+.5)*pitch-length*.5
				_panel(x,y,-.034,1.42,wh,SLATE)
				_panel(x,y+.085,-.06,1.23,wh-.17,GLASS[(id+layer)%4])
				_panel(x,y+.085,-.083,.075,wh-.17,IVORY)
				_panel(x,y+wh*.64,-.09,1.26,.08,IVORY)
				_panel(x,y-.082,-.125,1.62,.153,IVORY)
		_sill(0.,3.84,-.195,length,.24,.22,SLATE)
		_sill(0.,h-.33,-.26,length,.28,.28,STONE)
		# A tiny oculus over a narrow goudron stripe gives the taller pair
		# distinct ends without a fictitious extra floor or a new obstacle.
		if id in [43,73]:
			_panel(0.,h-.78,-.042,length,.41,paint)
			_panel(0.,h-.80,-.062,length,.062,GOLD)
			for k in 10:
				var a0:=Vector2.from_angle(TAU*k/10.)
				var a1:=Vector2.from_angle(TAU*(k+1)/10.)
				var c:=_at(0.,h+1.16,-.072)
				var e:=_u*a0.x+Vector3.UP*a0.y
				var f:=_u*a1.x+Vector3.UP*a1.y
				_m.add_tri(c,c+e*.49,c+f*.49,SLATE,false)
				_q(c+e*.49,c+e*.595,c+f*.595,c+f*.49,IVORY)

func _guild() -> void:
	# The large central landing's existing dark backing is retained. Two
	# windows and double doors distinguish it from ordinary balcony glazing.
	_door(0.,4.62,2.92,ENAMEL[3],11.754,2.08)
	for s in [-1.,1.]:
		_window(s*3.10,5.04,2.42,2.37,0,11.818)
		_box(s*1.39,6.27,11.75,.14,3.22,.21,GOLD)
	_panel(0.,7.68,11.703,9.74,.085,GOLD)

func build(m,data:Dictionary) -> void:
	_m=m
	var line:=_line(data)
	if line.is_empty():
		push_error("R3.1 East requires F1")
		_m=null
		return
	var shops:Array=[]
	for d in data.parcels:
		if d.kind=="east_row":shops.append(d)
	var east:=preload("res://t05_shops.gd").new()
	m.add_child(east)
	east.start(m)
	for d in shops:
		var id:=int(String(d.id).substr(1))
		var a:=_axis(d,line)
		var p:=a[0]
		p.y=m.ground(p.x,p.z)
		_frame(p,a[1])
		var width:float=m.v2(d.polygon[0]).distance_to(m.v2(d.polygon[1]))
		var h:=eaves_y(m,data,d)-p.y
		var paint:Color=ENAMEL[(id+floori(id/7.))%ENAMEL.size()]
		_store(width,id,paint)
		if id in [43,44,45]:east.shop(p,a[1],width,id)
		_upper(width,h,id,paint)
		_ends(d,shops,id,h,width,paint)
	east.finish()
	corners13.mat=m.get_node("LanternWalk").material_override
	corners13.commit13(m,"HighStreetCorners",163.,true)
	for j in line.size()-1:
		var head:=Vector3(line[j][0],0.,line[j][2])
		var tail:=Vector3(line[j+1][0],0.,line[j+1][2])
		var p:=head.lerp(tail,.5)
		if p.distance_squared_to(Vector3(237.5,0.,35.))<.001:
			p.y=m.ground(p.x,p.z)
			_frame(p,(head-tail).normalized())
			_guild()
			break
	_m=null

