extends RefCounted
## East mail quay, dyers' stair and the salt berth. Unlike the former dummy docks,
## every deck can be reached on foot from the raised landward bank. The cap is a
## single walk query; its grooved floor and soffit braces never add collision lips.
const QUAYS:=[[110.15, 340.045, 0.177, 7.45, 6.24, 8.695], [47.15, 351.53, 0.177, 8.26, 5.95, 8.481], [-98.11, 331.17, -0.315, 7.31, 6.12, 8.827]]
const DARK:=Color("514344")
const HEART:=Color("865a42")
const OAK:=Color("b2835e")
const IRON:=Color("48555d")
const GILT:=Color("dba965")
const COLORS:=[Color("35766e"),Color("9d4d46"),Color("526685")]
var city:Node3D
var o:Vector3
var u:Vector3
var back:Vector3
var turn:float
func at(x:float,y:float,z:float)->Vector3:
	return o+x*u+y*Vector3.UP+back*z
func box(x:float,y:float,z:float,w:float,h:float,d:float,color:Color,solid:=false)->void:
	city.box(at(x,y,z),Vector3(w,h,d),color,turn,solid)
func face(x:float,y:float,z:float,w:float,h:float,c:Color)->void:
	var a:=at(x-w*.5,y-h*.5,z)
	var b:=a+u*w
	city._quad(a,a+Vector3.UP*h,b+Vector3.UP*h,b,c,false)
func beam(x:float,y:float,z:float,x1:float,y1:float,z1:float,w:float,c:Color)->void:
	var a:=at(x,y,z)
	var b:=at(x1,y1,z1)
	var f:=(b-a).normalized()
	var ax:=u if absf(f.dot(u))<.92 else back
	var l:=f.cross(ax).normalized()*w*.5
	var k:=f.cross(l.normalized())*w*.5
	for l0 in [1.,-1.]:
		city._quad(a+l*l0+k,a+l*l0-k,b+l*l0-k,b+l*l0+k,c,false)
		city._quad(a-l+k*l0,a+l+k*l0,b+l+k*l0,b-l+k*l0,c.darkened(.095),false)
func build(m:Node3D)->void:
	city=m
	for idx in QUAYS.size():
		var p:Array=QUAYS[idx]
		o=Vector3(p[0],p[5],p[1])
		turn=p[2]
		u=Vector3.RIGHT.rotated(Vector3.UP,turn)
		back=Vector3.BACK.rotated(Vector3.UP,turn)
		var w:float=p[3]
		var d:float=p[4]
		var r:=w*.5
		var bow:=-d*.5
		var accent:Color=COLORS[idx]
		var old:int=city._verts.size()
		box(0.,-.173,0.,w,.346,d,DARK,true)
		# Split only the visible top of the box; leave its collision stream intact.
		var cuts:=ceili(d/.273)
		var end:int=city._verts.size()
		for j in 6:
			city._verts[old+j]=city._verts[end-6+j]
			city._norms[old+j]=city._norms[end-6+j]
			city._colors[old+j]=city._colors[end-6+j]
		city._verts.resize(end-6)
		city._norms.resize(end-6)
		city._colors.resize(end-6)
		for i in cuts:
			var t:=bow+i*d/cuts
			var t1:=bow+(i+1.)*d/cuts
			var pl:=OAK.lerp(HEART,.11+.39*sin(.56+2.11*i)*.5)
			var a:=at(-r,.004,t)
			var b:=at(r,.004,t)
			var c:=at(r,.004,t1)
			var e:=at(-r,.004,t1)
			city._quad(a,b,c-back*.011,e-back*.011,pl,false)
			city._quad(e-back*.011,c-back*.011,c,e,DARK,false)
			
		for s in [-1.,1.]:
			var x:float=(r-.283)*s
			box(x,-.413,0.,.325,.26,d+.123,HEART)
			box(x,.024,0.,.236,.049,d,OAK)
			var z:=bow+.264
			var high:=.793
			box(x,(high-o.y-.66)*.5,z,.353,o.y+.66+high,.353,HEART,true)
			for h in [-.65,.166,.702]:
				box(x,h,z,.388,.107,.392,IRON)
			box(x,.849,z,.429,.108,.435,GILT)
			box(x,.929,z,.362,.061,.366,accent)
			box(x,-o.y+.591,z,.408,1.421,.407,DARK)
			box(x,-o.y+1.36,z,.43,.132,.437,IRON)
			beam(x,-4.21,z,x,-.47,z+2.28,.216,OAK)
			beam(x,-3.01,z,x*.17,-.49,z,.243,OAK)
			for j in [1,2]:
				var at_z:float=bow+.25+j*1.408
				beam(x-.071,.055,at_z,x+.071,.055,at_z,.032,IRON)
		box(0.,-.41,bow+.18,w+.22,.238,.312,HEART)
		face(0.,-.154,bow-.011,w-.039,.258,accent)
		face(0.,-.238,bow-.018,w-.057,.023,GILT)
		# Painted tally lozenges, a short working ladder hanging below the deck.
		for j in [-1.,0.,1.]:
			var x:float=j*.497
			var a:=at(x,-.122,bow-.021)
			city._quad(a-u*.124,a+Vector3.UP*.073,a+u*.124,a-Vector3.UP*.073,GILT,false)
		var off:float=r*.685*(-1. if idx%2==0 else 1.)
		for s in [-1.,1.]:
			box(off+s*.382,-o.y*.5,bow-.11,.086,o.y+.009,.102,IRON)
		for j in floori(o.y/.387):
			box(off,-.173-j*.387,bow-.122,.82,.057,.089,OAK if j%3 else GILT)
	city.stats["r325_landings"]={"walkable_decks":QUAYS.size(),"positions":QUAYS}
	city=null
