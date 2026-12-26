extends RefCounted

const LIMESTONE:=Color("d8ccad")
const IVORY:=Color("e9dbbc")
const MORTAR:=Color("b9a889")
const SHADOW:=Color("a79a82")
const SLATE:=Color("728496")
const TILE:=Color("af7964")
const GOLD:=Color("c9a675")

var m:Node3D
var layout:Array=[]
var checks:Array=[]

func v3(x:Variant)->Vector3:
	return Vector3(float(x[0]),float(x[1]),float(x[2]))

func meshq(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,solid:=true)->void:
	m.add_tri(a,b,c,col,solid)
	m.add_tri(a,c,d,col,solid)

func bx(p:Vector3,s:Vector3,col:Color,dir:Vector3,solid:=true)->void:
	m.box(p,s,col,-atan2(dir.z,dir.x),solid)

func build(b:Node3D)->void:
	m=b
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://r32_arcades.json"))
	if raw is Dictionary:
		layout=raw.bridges
		for d in layout:
			span(d)
	m.stats["arcade_crossings"]=checks

func span(d:Dictionary)->void:
	var A:=v3(d.a)
	var B:=v3(d.b)
	var horizontal:=Vector3(B.x-A.x,0.,B.z-A.z)
	var length:=horizontal.length()
	var w:float=d.width
	var u:=horizontal/length
	var n:=Vector3(-u.z,0.,u.x)
	var check_a:=Vector3(A.x,A.y,A.z)
	var check_b:=Vector3(B.x,B.y,B.z)
	var floor_at:=func(t:float)->Vector3:return A+horizontal*(t/length)+Vector3.UP*((B.y-A.y)*t/length)
	var points:Array=d.supports_m
	var openings:=points.size()-1
	# Flat or gently rising walk surface, with safety parapets on both long edges.
	var steps:=ceili(length/3.3)
	for j in steps:
		var t0:float=length*float(j)/float(steps)
		var t1:float=length*float(j+1)/float(steps)
		var p0:Vector3=floor_at.call(t0)
		var p1:Vector3=floor_at.call(t1)
		var mid:Vector3=(p0+p1)*.5
		m.ramp(p0,p1,w,IVORY.lightened(.025*float(j%3)),true)
		var thick:=.96
		meshq(p0+n*w*.50,p1+n*w*.50,p1+n*w*.50-Vector3.UP*thick,p0+n*w*.50-Vector3.UP*thick,LIMESTONE,true)
		meshq(p1-n*w*.50,p0-n*w*.50,p0-n*w*.50-Vector3.UP*thick,p1-n*w*.50-Vector3.UP*thick,LIMESTONE,true)
		meshq(p0+n*w*.50-Vector3.UP*thick,p1+n*w*.50-Vector3.UP*thick,p1-n*w*.50-Vector3.UP*thick,p0-n*w*.50-Vector3.UP*thick,SHADOW,true)
		for side in [-1.,1.]:
			if t0<3.85 or t1>length-3.85:continue
			bx(mid+n*side*(w*.5-.19)+Vector3.UP*.43,Vector3(p0.distance_to(p1)+.04,.83,.39),LIMESTONE,u)
			bx(mid+n*side*(w*.5-.185)+Vector3.UP*.86,Vector3(p0.distance_to(p1)+.07,.15,.55),IVORY,u)
			bx(mid+n*side*(w*.52)-Vector3.UP*.78,Vector3(p0.distance_to(p1)+.04,.18,.26),IVORY,u,false)
			if j%3==1:
				bx(mid+n*side*(w*.5-.19)+Vector3.UP*1.02,Vector3(.63,.39,.66),IVORY,u)
	# Each pier is positioned by the approved coordinate file in a real gap.
	for j in points.size():
		var row:Array=points[j]
		var t:float=row[0]
		var p:Vector3=floor_at.call(t)
		var W:float=row[1]
		var base:float=m.ground(p.x,p.z)
		for sx in [-1.,1.]:
			for sz in [-1.,1.]:
				var q:Vector3=p+u*sx*(W*.5+.22)+n*sz*(w*.29+.23)
				base=minf(base,m.ground(q.x,q.z))
		_pier(p,base,W,w,u,n,j==0 or j==points.size()-1)
	for j in openings:
		var left:Array=points[j]
		var right:Array=points[j+1]
		var l:float=float(left[0])+float(left[1])*.47
		var r:float=float(right[0])-float(right[1])*.47
		var a:Vector3=floor_at.call(l)
		var b:Vector3=floor_at.call(r)
		var drop:float=float(d.arch_drop)
		var crown:float=minf(a.y,b.y)-1.20
		_vault(a,b,w,drop,crown,u,n)
	# Entrances can be exposed square stair towers or short, aligned terrace landings.
	var marks:Array=[check_a,check_b]
	var sides:Array=d.access
	for j in sides.size():
		var side:Dictionary=sides[j]
		var end:Vector3=A if j==0 else B
		var out:Vector3= -u if j==0 else u
		if side.kind=="spiral":
			var result:Dictionary=_stairs(end,out,side)
			marks[j]=result.base
			side["trace_builtin"]=result.path
		elif side.kind=="wall_join":
			var dst:=v3(side.to)
			marks[j]=dst
			side["trace_builtin"]=[dst,end]
		elif side.kind=="linked_path":
			var path:Array[Vector3]=[end]
			for X in side.points:
				var P:=v3(X)
				if P.y < -110.:P.y=m.ground(P.x,P.z)+.07
				path.append(P)
			for k in path.size()-1:
				var L:Vector3=path[k]
				var R:Vector3=path[k+1]
				_stair_link(L,R,float(side.get("width",3.7)))
			path.reverse()
			side["trace_builtin"]=path
			marks[j]=path[0]
		else:
			var dst:=v3(side.to)
			m.ramp(end,dst,3.6,IVORY)
			marks[j]=dst
	checks.append({"id":d.id,"name":d.name,"span_m":length,"openings":openings,"deck_from":A,"deck_to":B,"approach_a":marks[0],"approach_b":marks[1],"access":sides,"water_trace":d.get("water_trace",[])})

func _stair_link(A:Vector3,B:Vector3,w:float)->void:
	var D:=Vector3(B.x-A.x,0.,B.z-A.z).normalized()
	var R:=Vector3(-D.z,0.,D.x)
	var N:=maxi(2,ceili(A.distance_to(B)/2.5))
	for i in N:
		var p:=A.lerp(B,float(i)/N)
		var q:=A.lerp(B,float(i+1)/N)
		m.ramp(p,q,w,IVORY,true)
		var c:Vector3=(p+q)*.5
		for s in [-1.,1.]:
			var Q:Vector3=c+R*s*(w*.5-.14)
			if i>0 and i<N-1 and c.distance_to(A)>3.30 and c.distance_to(B)>3.30 and c.y>float(m.ground(c.x,c.z))+1.4:
				bx(Q+Vector3.UP*.33,Vector3(p.distance_to(q)+.05,.65,.28),LIMESTONE,D,true)
		var bars:=maxi(1,ceili(absf(q.y-p.y)/.21))
		for j in bars:
			var l:=p.lerp(q,float(j+.5)/bars)
			bx(l+Vector3.UP*.016,Vector3(.073,.032,w-.25),MORTAR,D,false)

func _pier(p:Vector3,raw:float,wide:float,deck:float,u:Vector3,n:Vector3,end:bool)->void:
	var bottom:=raw-.50
	var h:=p.y-bottom-.96
	if h<.35:return
	var deep:float=deck*.48 if end else minf(deck*.56,3.5)
	bx(Vector3(p.x,bottom+h*.5,p.z),Vector3(wide,h,deep),LIMESTONE,u)
	bx(Vector3(p.x,bottom+minf(.57,h*.17),p.z),Vector3(wide+.54,minf(1.14,h*.34),deep+.46),SHADOW,u)
	bx(Vector3(p.x,bottom+minf(1.21,h*.51),p.z),Vector3(wide+.41,.26,deep+.40),IVORY,u,false)
	bx(p-Vector3.UP*minf(1.73,h*.30),Vector3(wide+.66,.44,deep+.71),IVORY,u)
	for side in [-1.,1.]:
		var cut:int=ceili(h/1.2)
		for k in range(2,cut-1):
			var yy:float=bottom+float(k)*1.2
			bx(Vector3(p.x,yy,p.z)+n*side*(deep*.5+.015),Vector3(wide-.13,.032,.045),MORTAR,u,false)

func _vault(a:Vector3,b:Vector3,w:float,drop:float,crown:float,u:Vector3,n:Vector3)->void:
	var sx:float=Vector2(a.x-b.x,a.z-b.z).length()
	if sx<1.7:return
	# Elliptical arch intrados, matching both visible sides and native collision.
	var start:=crown-drop
	var n_s:=maxi(14,ceili(sx/1.1))
	for j in n_s:
		var f0:=float(j)/float(n_s)
		var f1:=float(j+1)/float(n_s)
		var p:=a.lerp(b,f0)
		var q:=a.lerp(b,f1)
		var h0:=start+drop*sqrt(maxf(0.,1.-pow(f0*2.-1.,2.)))
		var h1:=start+drop*sqrt(maxf(0.,1.-pow(f1*2.-1.,2.)))
		var y0:=p.y-.95
		var y1:=q.y-.95
		var p0:=Vector3(p.x,h0,p.z)
		var p1:=Vector3(q.x,h1,q.z)
		var V:Vector3=n*(w*.37)
		meshq(p0+V,p1+V,p1-V,p0-V,SHADOW,true)
		for side in [-1.,1.]:
			var o:Vector3=V*side
			meshq(p0+o,p1+o,Vector3(q.x,y1,q.z)+o,Vector3(p.x,y0,p.z)+o,LIMESTONE,true)
			var e:Vector3=n*side*.17
			var band:=.66
			var col:=IVORY.lerp(MORTAR,.15*float(j%3))
			meshq(p0+o+e,p1+o+e,p1+o+e+Vector3.UP*band,p0+o+e+Vector3.UP*band,col,false)
			if j%2==0:
				meshq(p0+o+e,p0+o+e+u*.055,p0+o+e+u*.055+Vector3.UP*band,p0+o+e+Vector3.UP*band,MORTAR,false)
		var poly:=PackedVector2Array([Vector2(p0.x+V.x,p0.z+V.z),Vector2(p1.x+V.x,p1.z+V.z),Vector2(p1.x-V.x,p1.z-V.z),Vector2(p0.x-V.x,p0.z-V.z)])
		var lo:=poly[0]
		var hi:=lo
		for k in poly:
			lo=lo.min(k)
			hi=hi.max(k)
		m._cells(lo,hi,[0,poly,minf(h0,h1)-.04,maxf(y0,y1)],m._solid)

func _stairs(end:Vector3,out:Vector3,d:Dictionary)->Dictionary:
	var wide:=float(d.get("width",2.1))
	var c3:=v3(d.center)
	var rise_start:float=m.ground(c3.x,c3.z)
	# Corner nearest the deck; rotating the square lets the stairs fit narrow courtyards.
	var yaw:float=deg_to_rad(float(d.get("yaw",0.)))
	var local_a:=Vector3(cos(yaw),0.,sin(yaw))
	var local_b:=Vector3(-local_a.z,0.,local_a.x)
	var r:float=float(d.get("side",6.4))*.50
	var corners:Array[Vector3]=[]
	for s in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
		corners.append(c3+local_a*s.x*r+local_b*s.y*r)
	var close:=0
	for j in range(1,4):
		if Vector2(corners[j].x-end.x,corners[j].z-end.z).length_squared()<Vector2(corners[close].x-end.x,corners[close].z-end.z).length_squared():close=j
	var ground_corner:Vector3=corners[close]
	ground_corner.y=m.ground(ground_corner.x,ground_corner.z)+.06
	rise_start=ground_corner.y
	for ix in corners.size():
		var p0:Vector3=corners[ix]
		var p1:Vector3=corners[(ix+1)%corners.size()]
		for j in 10:
			var P0:Vector3=p0.lerp(p1,float(j)/10.)
			rise_start=maxf(rise_start,m.ground(P0.x,P0.z)+.25)
	var count:=maxi(4,ceili((end.y-rise_start)/(2.85*r)) *4)
	var trace:Array[Vector3]=[]
	for j in count+1:
		var P:=corners[(close+j)%4]
		P.y=lerpf(rise_start,end.y,float(j)/float(count))
		trace.append(P)
		var pla:Array=[]
		for s in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
			var t:Vector3=P+local_a*s.x*wide*.31+local_b*s.y*wide*.31
			pla.append(Vector2(t.x,t.z))
		m.polygon_slab(pla,P.y,.20,IVORY,true)
	for j in trace.size()-1:
		var P:Vector3=trace[j]
		var Q:Vector3=trace[j+1]
		var D:=Vector3(Q.x-P.x,0.,Q.z-P.z).normalized()
		var N:=Vector3(-D.z,0.,D.x)
		var mid:Vector3=(P+Q)*.5
		m.ramp(P,Q,wide,IVORY,true)
		# Small visual stair nosings atop the smooth gameplay ramp.
		for i in range(1,13):
			var R:=P.lerp(Q,float(i)/13.)
			bx(R+Vector3.UP*.017,Vector3(.083,.034,wide-.12),MORTAR,D,false)
		var bb:=mid-c3
		var sg:=signf(Vector2(bb.x,bb.z).dot(Vector2(N.x,N.z)))
		bx(mid+N*sg*wide*.49+Vector3.UP*.08,Vector3(P.distance_to(Q),.22,.16),LIMESTONE,D,false)
		for t in [.20,.48,.78]:
			var R:=P.lerp(Q,t)+N*sg*wide*.48
			bx(R+Vector3.UP*.4,Vector3(.09,.82,.09),SLATE,D,false)
	for v in corners:
		var R:=v+(v-c3).normalized()*.86
		var f:float=m.ground(R.x,R.z)
		var h:float=maxf(.4,end.y-f)
		m.cyl(Vector3(R.x,f+h*.5,R.z),.28,.26,h,LIMESTONE,8,true)
	var top:Vector3=trace[-1]
	var lip:Vector3=top+Vector3(top.x-c3.x,0.,top.z-c3.z).normalized()*1.35
	m.ramp(top,lip,wide,IVORY,true)
	trace.append(lip)
	m.ramp(lip,end,wide,IVORY,true)
	trace.append(end)
	var start:Vector3=trace[0]
	var next:Vector3=trace[1]
	var dir:Vector3=Vector3(start.x-next.x,0.,start.z-next.z).normalized()
	var pstart:=start+dir*2.5
	pstart.y=m.ground(pstart.x,pstart.z)+.065
	if pstart.y>1. and not m.blocked(pstart.x,pstart.z,pstart.y+.04):
		var extra:Array[Vector3]=[pstart]
		for j in range(1,9):
			var J:=pstart.lerp(start,float(j)/9.)
			J.y=maxf(J.y,m.ground(J.x,J.z)+.105)
			extra.append(J)
		for j in range(extra.size()-1):
			m.ramp(extra[j],extra[j+1],wide,IVORY)
		m.ramp(extra[-1],start,wide,IVORY)
		extra.append_array(trace)
		trace=extra
	return {"base":trace[0],"path":trace}
