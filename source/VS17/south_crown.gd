extends RefCounted
# G01 lanterns. All dimensions are world metres, with the bridge and the
# Y=42 gallery left in the original scene. The aperture is open on both sides.
const IVORY:=Color("f7e6c5")
const STONE:=Color("ddc9a6")
const SHADOW:=Color("a48060")
const BLUE:=Color("315477")
const INK:=Color("192d46")
const GLASS:=Color("72c7cc")
const BRASS:=Color("e0a949")
const LIGHT:=Color("ffe7a3")
const ROOF:=Color("bd712e")
const SEGS:=16
var m:Node3D
var center:Vector3
var east:Vector3
var outward:Vector3
var turn:float

func build(city:Node3D,p:Vector2,e:Vector2,n:Vector2,datum:float,start:int)->void:
	m=city
	center=Vector3(p.x,0,p.y)
	east=Vector3(e.x,0,e.y)
	outward=Vector3(n.x,0,n.y)
	turn=-atan2(e.y,e.x)
	# Match the limestone of the lower gate without covering its original
	# inlaid arch. Keep the stone's shading and all dark panes intact.
	for j in range(start,m._verts.size()):
		var c:Color=m._colors[j]
		if c.r>.38 and c.g>.32 and c.b>.18 and c.b<c.g:
			m._colors[j]=c.lerp(Color("fff0d5").srgb_to_linear(),.65)
	for sign_x:float in [-1.,1.]:
		lantern(pt(10.6*sign_x,0,0),datum)
	vault()
	m=null

func pt(x:float,y:float,z:float)->Vector3:
	return center+x*east+y*Vector3.UP+z*outward

func ribbon(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,normal:Vector3,solid:=false)->void:
	if (c-a).cross(b-a).dot(normal)>0.:m._quad(a,b,c,d,color,solid)
	else:m._quad(d,c,b,a,color,solid)

func beam(a:Vector3,b:Vector3,rad:float,color:Color)->void:
	var t:Vector3=(b-a).normalized()
	var r:=t.cross(Vector3.UP if absf(t.y)<.98 else Vector3.RIGHT).normalized()*rad
	var s:=t.cross(r)
	for v:Vector3 in [r,s,-r,-s]:
		var u:=t.cross(v)
		ribbon(a+v-u,b+v-u,b+v+u,a+v+u,color,v)

func band(o:Vector3,y:float,top:float,r1:float,r2:float,color:Color,solid:=false)->void:
	m.cyl(o+Vector3.UP*((y+top)*.5),r1,r2,top-y,color,SEGS,solid)

func radial(j:float)->Vector3:
	return Vector3(cos(j*TAU/SEGS),0.,sin(j*TAU/SEGS))

func lantern(o:Vector3,datum:float)->void:
	band(o,47.66,47.94,5.74,5.93,IVORY)
	band(o,47.94,48.17,5.93,5.9,BLUE)
	band(o,48.17,48.29,5.91,5.71,BRASS)
	band(o,datum,55.15,6.26,5.86,BLUE,true)
	band(o,55.15,62.3,5.32,5.32,STONE,true)
	band(o,55.1,55.43,5.93,5.8,BRASS)
	band(o,55.42,55.96,5.75,5.52,IVORY)
	band(o,61.55,61.9,5.46,5.88,IVORY)
	band(o,61.9,62.31,5.94,6.24,BLUE)
	band(o,62.31,62.6,6.42,6.5,LIGHT,true)
	for j in SEGS:
		var n:=radial(j+.5)
		var u:=n.cross(Vector3.UP)
		var at:=o+n*5.227+Vector3.UP*58.56
		# Carved stone arcade with inset blue panes and a central mullion.
		for layer in 3:
			var w:float=[.831,.69,.55][layer]
			var col:Color=[IVORY,INK,BLUE][layer]
			var base:=at+n*(layer*.038)
			var h:=1.62
			var low:=base-Vector3.UP*(2.27-layer*.143)
			var spring:=base+Vector3.UP*h
			ribbon(low-u*w,low+u*w,spring+u*w,spring-u*w,col,n)
			for k in 6:
				var a:=PI*k/6.
				var b:=PI*(k+1)/6.
				var v:=spring+w*(u*cos(a)+Vector3.UP*sin(a))
				var w2:=spring+w*(u*cos(b)+Vector3.UP*sin(b))
				m.add_tri(spring,v,w2,col,false)
		beam(at-Vector3.UP*2.1+n*.115,at+Vector3.UP*2.16+n*.115,.043,BRASS)
		beam(at-u*.61+n*.1,at+u*.61+n*.1,.044,LIGHT)
		var rib:=o+radial(j)*5.36
		beam(rib+Vector3.UP*55.8,rib+Vector3.UP*61.75,.145,IVORY)
	# Tapered copper roof. Register its actual inclined faces as landable
	# triangles; narrow horizontal slices keep the flight hull close to the roof.
	var profile:=[Vector2(6.56,62.6),Vector2(5.28,63.63),Vector2(4.1,65.71),Vector2(2.81,68.17),Vector2(1.3,69.95),Vector2(1.18,70.53),Vector2(.21,73.65)]
	for k in profile.size()-1:
		var a:Vector2=profile[k]
		var b:Vector2=profile[k+1]
		var count:=ceili(a.distance_to(b)/.32)
		for step in count:
			var lo:=a.lerp(b,float(step)/count)
			var hi:=a.lerp(b,float(step+1)/count)
			var poly:=PackedVector2Array()
			for j in SEGS:
				var q:=o+radial(j)*lo.x
				poly.append(Vector2(q.x,q.z))
			m._cells(Vector2(o.x,o.z)-Vector2.ONE*(lo.x+.35),Vector2(o.x,o.z)+Vector2.ONE*(lo.x+.35),[0,poly,lo.y,hi.y+.25],m._solid)
		for j in SEGS:
			var d:=radial(j)
			var g:=radial(j+1)
			var A:=o+d*a.x+Vector3.UP*a.y
			var B:=o+g*a.x+Vector3.UP*a.y
			var C:=o+g*b.x+Vector3.UP*b.y
			var D:=o+d*b.x+Vector3.UP*b.y
			var paint:Color=[ROOF,Color("d78b37"),Color("cf8038"),Color("d59540")][j%4]
			ribbon(A,B,C,D,paint if k<4 else BLUE,d+Vector3.UP,true)
			m._reg_slope(A,B,C)
			m._reg_slope(A,C,D)
			beam(A+d*.035,D+d*.035,.077,BRASS if k<4 else LIGHT)
			if k in [0,2,4]:beam(A,B,.068,LIGHT)
	band(o,73.56,74.1,.33,.33,BRASS,true)
	band(o,74.1,75.36,.32,.012,LIGHT,true)

func rise(r:float)->float:
	# A slightly elongated inner arch clears the upper flight envelope,
	# while the outer ring remains circular.
	return r+maxf(0.,6.46-r)*.63
func archpoint(a:float,r:float,z:float)->Vector3:
	return pt(r*cos(a),52.3+rise(r)*sin(a),z)

func vault()->void:
	# Keep the underside just inside the projecting cornice of the towers.
	const R:=4.66
	const OUT:=9.54
	const DEPTH:=2.64
	const N:=48
	for k in N:
		var a:=PI*k/N
		var b:=PI*(k+1)/N
		var n:=east*cos((a+b)*.5)+Vector3.UP*sin((a+b)*.5)
		for r:float in [R,OUT]:
			var A:=archpoint(a,r,-DEPTH)
			var B:=archpoint(b,r,-DEPTH)
			var C:=archpoint(b,r,DEPTH)
			var D:=archpoint(a,r,DEPTH)
			ribbon(A,B,C,D,STONE if r==R else BRASS,n if r==OUT else -n,true)
			if r==OUT:
				m._reg_slope(A,B,C)
				m._reg_slope(A,C,D)
			else:
				for z:float in [-2.56,-1.92,1.92,2.56]:
					beam(archpoint(a,R,z),archpoint(b,R,z),.061,BRASS)
				if k%3==0:
					beam(A,D,.032,SHADOW)
		for s:float in [-1.,1.]:
			var z:=DEPTH*s
			ribbon(archpoint(a,R,z),archpoint(b,R,z),archpoint(b,OUT,z),archpoint(a,OUT,z),STONE,outward*s,true)
			for row in [[R,4.94,.12,LIGHT],[4.94,5.23,.16,BLUE],[5.23,5.92,.16,IVORY],[5.92,6.13,.22,SHADOW],[6.13,6.46,.23,BRASS],[6.46,8.36,.15,BLUE],[8.36,8.62,.21,BRASS],[8.62,9.29,.16,IVORY],[9.29,OUT,.19,BRASS]]:
				var r:float=row[0]
				var f:float=row[1]
				var q:=z+s*float(row[2])
				var color:Color=row[3]
				if color==IVORY and k%3==0:color=STONE
				ribbon(archpoint(a,r,q),archpoint(b,r,q),archpoint(b,f,q),archpoint(a,f,q),color,outward*s)
				ribbon(archpoint(a,r,q),archpoint(b,r,q),archpoint(b,r,z),archpoint(a,r,z),color,-n)
				ribbon(archpoint(a,f,q),archpoint(b,f,q),archpoint(b,f,z),archpoint(a,f,z),color,n)
			if k%2==0:
				var q:=z+s*.255
				beam(archpoint(a,6.5,q),archpoint(a,8.31,q),.044,BRASS)
			if k%4==2:
				var jewel:=archpoint(a,7.39,z+s*.277)
				var tangent:=n.cross(outward)
				ribbon(jewel+n*.55,jewel+tangent*.27,jewel-n*.55,jewel-tangent*.27,LIGHT,outward*s)
	# Register only the masonry, never a solid box across the opening.
	for j in 96:
		var x:=lerpf(-OUT,OUT,float(j)/96.)
		var x1:=x+OUT/48.
		var bottom:=52.3+rise(R)*sqrt(maxf(0.,1.-maxf(x*x,x1*x1)/(R*R)))
		var top:=52.3+sqrt(maxf(0.,OUT*OUT-minf(x*x,x1*x1)))
		var poly:=PackedVector2Array()
		var lo:=Vector2.INF
		var hi:=-Vector2.INF
		for u in [Vector2(x,-DEPTH),Vector2(x1,-DEPTH),Vector2(x1,DEPTH),Vector2(x,DEPTH)]:
			var p:=pt(u.x,0.,u.y)
			var v:=Vector2(p.x,p.z)
			poly.append(v)
			lo=lo.min(v)
			hi=hi.max(v)
		m._cells(lo-Vector2.ONE*.34,hi+Vector2.ONE*.34,[0,poly,bottom,top+.25],m._solid)
	for s:float in [-1.,1.]:
		m.box(pt(s*5.45,49.99,0.),Vector3(1.5,4.62,5.28),IVORY,turn,true)
		m.box(pt(s*5.49,52.08,0.),Vector3(1.78,.44,5.69),BRASS,turn,true)
		for edge:float in [-1.,1.]:
			var x:=edge*5.32
			m.box(pt(x,47.28,s*2.79),Vector3(.94,10.06,.77),IVORY,turn,true)
			m.box(pt(x,51.98,s*2.8),Vector3(1.59,.66,1.13),BRASS,turn,true)
			m.box(pt(x,43.5,s*2.79),Vector3(1.12,1.18,.89),BLUE,turn,true)
			m.box(pt(x,47.78,s*3.21),Vector3(.34,7.34,.14),BRASS,turn,false)
		crest(s)

func crest(s:float)->void:
	var o:=pt(0.,59.69,s*3.01)
	for j in 24:
		var a:=TAU*j/24.
		var b:=TAU*(j+1)/24.
		var u:=east*cos(a)+Vector3.UP*sin(a)
		var v:=east*cos(b)+Vector3.UP*sin(b)
		ribbon(o+u*1.25,o+v*1.25,o+v*1.53,o+u*1.53,BRASS,outward*s)
		var Q:=o+outward*s*.21
		m.add_tri(Q,o+u*1.25,o+v*1.25,INK,false)
	for j in 16:
		var a:=TAU*j/16.
		var b:=TAU*(j+1)/16.
		var u:=(east*cos(a)+Vector3.UP*sin(a))*(2.07 if j%4==0 else .52 if j%2 else 1.18)
		var v:=(east*cos(b)+Vector3.UP*sin(b))*(2.07 if (j+1)%4==0 else .52 if (j+1)%2 else 1.18)
		m.add_tri(o+outward*s*.56,o+u+outward*s*.14,o+v+outward*s*.14,LIGHT if j%2 else BRASS,false)
	var q:=o+outward*s*.57
	ribbon(q+east*.35,q+Vector3.UP*.52,q-east*.35,q-Vector3.UP*.52,GLASS,outward*s)
