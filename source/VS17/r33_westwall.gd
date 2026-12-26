extends RefCounted

const NW:=Vector2(-442.728,-190.537)
const SW:=Vector2(-434.94416,202.16682)
const NE:=Vector2(428.71307,-210.98889)
const NE_LOW:=Vector2(374.25537,-271.88029)
const NE_PATH:=[Vector3(414,42.0,-209.65),Vector3(428.71307,42.0,-210.98889)]
const NW_PATH:=[Vector3(-425.5,42.,-192.369),Vector3(-442.728,42.,-190.537)]
const SW_PATH:=[Vector3(-422.108,42.,189.556),Vector3(-421.72488,42.,193.47686),Vector3(-421.37044,42.,196.65265),Vector3(-434.94416,42.,202.16682)]
const SAND:=Color("c7b997")
const CAP:=Color("eadbb8")
const BAND:=Color("b6a689")
const BLUE:=Color("64768b")
var m:Node3D

func bind(root:Node3D)->void:
	m=root

func id(p:Vector2)->int:
	if p.distance_to(NW)<100.:return 0
	if p.distance_to(SW)<100.:return 1
	if p.distance_to(NE)<107.:return 2
	return -1

func anchor(k:int)->Vector2:
	return NW if k==0 else SW if k==1 else NE

const DECK:=42.0
func rise(_k:int)->float:return DECK
func top(_p:Vector2)->float:return DECK

func xyz(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,y,p.y)

func xz(p:Vector3)->Vector2:
	return Vector2(p.x,p.z)

func box(p:Vector3,s:Vector3,col:Color,d:Vector2,solid:=true)->void:
	m.box(p,s,col,-atan2(d.y,d.x),solid)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,solid:=true)->void:
	m.add_tri(a,b,c,col,solid)
	m.add_tri(a,c,d,col,solid)

func _tangent(p:Vector2)->Vector2:
	var t:=atan2(p.y/410.,p.x/500.)
	return Vector2(-500.*sin(t),410.*cos(t)).normalized()

# A walking loop, not a skyline-only silhouette. Broken inner rails are
# registered at the three real abutments only. Exterior rails are continuous.
var bay_count:=0
var towers:=0
var lookouts:=0
var buttresses:=0

func wall_cap(a:Vector2,b:Vector2,y:float,idx:int)->void:
	bay_count+=1
	var e:Vector2=(b-a).normalized()
	var n:=Vector2(-e.y,e.x)
	var l:=a.distance_to(b)
	var p:=a.lerp(b,.5)
	for side in [-1.,1.]:
		var rail:Vector2=p+n*side*3.71
		var left:=-l*.5
		var right:=l*.5
		if side>0.:
			for head in [NW,NE,SW]:
				if p.distance_squared_to(head)>324.:continue
				var u:float=(head-p).dot(e)
				var span:=5.6 if head==SW else 6.45
				if u>=0.:right=minf(right,u-span)
				else:left=maxf(left,u+span)
		var length:=right-left
		if length>.18:
			rail+=e*((left+right)*.5)
			box(xyz(rail,DECK+.30),Vector3(length+.108,.642,.71),SAND,e)
			var count:=maxi(1,roundi(length/4.13))
			for j in count:
				var q:=rail+e*length*((j+.5)/count-.5)
				box(xyz(q,DECK+.946),Vector3(minf(length/count*.509,2.13),.720,.86),CAP,e)
	# The battered projection strengthens the outer face only. Keep the
	# occupied zone inside the old 4.2 m cap on the street side.
	if idx%2 or l<7.0 or p.distance_to(NW)<10. or p.distance_to(SW)<13. or p.distance_to(NE)<13.:return
	for gate in m.data.wall.gates:
		if p.distance_to(m.v2(gate))<18.:return
	for i in 26:
		if p.distance_squared_to(m._wallpos(TAU*i/26.))<81.:return
	buttresses+=1
	_batter(p,e,-n,y)
func _batter(p:Vector2,e:Vector2,n:Vector2,y:float)->void:
	# Tapered pale foundation pilasters with a weathered plinth and coping.
	var h:=DECK-4.55
	var toe:=y-1.16
	var a:=p+n*3.89
	var low:=p+n*5.22
	var head:=p+n*4.40
	var c:=Color("f7e7cd")
	var w:=.883
	quad(xyz(low-e*w,toe),xyz(low+e*w,toe),xyz(head+e*.557,h),xyz(head-e*.557,h),c)
	for s in [-1.,1.]:
		quad(xyz(a+e*s*w,toe),xyz(low+e*s*w,toe),xyz(head+e*s*.557,h),xyz(a+e*s*.557,h),Color("e7d7be"))
	quad(xyz(a+e*.557,h),xyz(a-e*.557,h),xyz(head-e*.557,h),xyz(head+e*.557,h),SAND)
	# Updated physical bounds use a three-step envelope, not one tall vertical
	# obstruction reaching beyond the slanted stone near the tower caps.
	for j in 3:
		var t0:=j/3.
		var t1:=(j+1.)/3.
		var outer:=low.lerp(head,t0)
		var side:=e*lerpf(w,.557,t0)
		m._reg_poly(PackedVector2Array([a-side,outer-side,outer+side,a+side]),lerpf(toe,h,t0),lerpf(toe,h,t1),true)
	box(xyz(p+n*4.527,y+2.79),Vector3(2.068,.677,1.451),CAP,e,false)
	box(xyz(p+n*4.187,h+.024),Vector3(1.475,.385,.814),CAP,e,false)

func crown(kind:int)->float:
	return DECK+(9.18 if kind<0 else 12.67 if kind==0 else 10.67)

# Towers keep their circular foundations and slate caps. Their middle floor
# now spans the two semicircular cheeks; it is no longer a plugged cylinder.
func watch(p:Vector2,e:Vector2,r:float,sides:int,kind:int)->void:
	var n:=Vector2(-e.y,e.x)
	var arch:=DECK+5.63
	var roof:=crown(kind)
	var gate:=kind>=0
	var band:=Color("aa967f")
	var radius:=r if gate else r-.2
	var lip:=6.30 if gate else 8.25
	var h:=roof-arch-.765
	var cut:=3.18
	var arc:=acos(cut/radius)
	for s in [-1.,1.]:
		var poly:=[]
		var normal:Vector2=n*s
		for j in 7:
			var v:Vector2=normal.rotated(arc*(float(j)/3.-1.))
			poly.append(p+v*radius)
		m.polygon_slab(poly,arch+.028,5.691,Color("f8ecd5"),true)
		var seal:=p+normal*(cut-.055)
		for f in [-1.,1.]:
			var q:Vector2=seal+e*f*(3.33 if gate else 4.79)
			box(xyz(q,DECK+2.671),Vector3(.556,5.431,.313),CAP,e,true)
			for edge in [.367,5.115]:
				box(xyz(q,DECK+edge),Vector3(.819,.419,.412),BAND,e,false)
		m._wall31_lancet(seal,-normal,DECK+2.864,1.26,2.113)
	m.cyl(xyz(p,arch+h*.5),radius,radius,h,Color("f8ecd5"),sides,true)
	m.cyl(xyz(p,roof-.655),radius,lip-.17,.429,band,sides,true)
	m.cyl(xyz(p,roof-.226),lip,lip-.18,.459,CAP,sides,true)
	for j in sides:
		var normal:=Vector2.from_angle(TAU*(j+.5)/sides)
		var place:=p+normal*(cos(PI/sides)*radius+.022)
		m._wall31_lancet(place,normal,arch+h*.52,.669,1.734 if kind<0 else 2.52)
	m._wall31_roof(p,roof,6.52 if gate else 8.65,10.7 if gate else 10.4,sides)

func gate_span(p:Vector2,e:Vector2,n:Vector2,y:float,kind:int)->void:
	# Leave both lower arch rings and all three street-level openings intact.
	var low:=y+18.70
	var high:=DECK-.68
	box(xyz(p,(high+low)*.5),Vector3(21.23,high-low,6.835),Color("f8ecd5"),e)
	box(xyz(p,DECK-.35),Vector3(21.23,.70,7.36),CAP,e)
	box(xyz(p,DECK-.83),Vector3(15.13,.454,7.067),BAND,e,false)
	var tint:Color=[BLUE,Color("497564"),Color("924f49")][kind]
	for s in [-1.,1.]:
		var v:Vector2=n*s
		box(xyz(p+v*3.273,DECK+.31),Vector3(13.19,.652,.662),Color("f8ecd5"),e)
		for j in range(-3,4):
			box(xyz(p+v*3.273+e*j*1.86,DECK+.921),Vector3(.997,.652,.806),CAP,e)
		var bottom:=low+2.05
		var h:=high-bottom-.912
		for k in range(-2,3):
			var q:=p+v*3.445+e*2.017*k
			var H:=h*.678 if k else h*.788
			m._wall31_lancet(q,v,bottom+h*.439,1.105,H)
			box(xyz(q+v*.112-e*.657,bottom+h*.437),Vector3(.146,H+.844,.231),CAP,e,false)
			box(xyz(q+v*.112+e*.657,bottom+h*.437),Vector3(.146,H+.844,.231),CAP,e,false)
			m._wall31_panel(q+v*.071,v,bottom+h*.439,.091,H,CAP)
			for j in [-1,0,1]:
				m._wall31_panel(q+v*.078,v,bottom+h*.45+H*j*.255,1.166,.124,CAP)
		box(xyz(p+v*3.553,high-1.224),Vector3(12.353,.369,.289),tint,e,false)
		box(xyz(p+v*3.553,high-1.499),Vector3(12.353,.187,.347),CAP,e,false)

func tower(P:Vector2)->void:
	var k:=id(P)
	var fortified:=k>=0 and P.distance_to(anchor(k))<26.
	if k==2 and P.distance_to(NE_LOW)<2.:fortified=true
	var base:float=m.ground(P.x,P.y)-1.96
	var hi:=DECK
	var e:=_tangent(P)
	if not fortified:
		towers+=1
		m.cyl(xyz(P,(base+hi-.62)*.5),7.6,7.4,hi-.62-base,Color("f8ecd5"),12,true)
		m.cyl(xyz(P,hi-.315),7.68,7.87,.63,CAP,12,true)
		m.cyl(xyz(P,base+5.21),7.7,7.68,.484,BAND,12,false)
		m.cyl(xyz(P,base+5.628),7.76,7.71,.362,CAP,12,false)
		m.cyl(xyz(P,lerpf(base,hi,.53)),7.66,7.66,.491,CAP,12,false)
		watch(P,e,7.60,12,-1)
		return
	lookouts+=1
	m.cyl(xyz(P,(base+hi-.55)*.5),7.62,7.62,hi-.55-base,Color("f8ecd5"),20,true)
	m.cyl(xyz(P,hi-.275),8.10,8.10,.55,CAP,24,true)
	for h in range(3,ceili(hi-base)-2,6):
		m.cyl(xyz(P,base+float(h)),7.7,7.7,.171,BAND,18,false)
	var inward:=Vector2(-e.y,e.x)
	for i in 23:
		var a:=TAU*(i+.5)/23.
		var u:=Vector2(cos(a),sin(a))
		if u.dot(inward)>-.45:continue
		var t:=Vector2(-u.y,u.x)
		var Q:=P+u*7.78
		box(xyz(Q,hi+.38),Vector3(2.19,.76,.57),Color("f8ecd5"),t)
		if i%2==0:box(xyz(Q,hi+.99),Vector3(1.07,.55,.74),CAP,t)
	for f in [-1.,1.]:
		var q:Vector2=P-inward*7.74+e*f*1.37
		box(xyz(q,hi-3.1),Vector3(.91,3.15,.05),BLUE,e,false)

func xzy(d:Vector2,s:float)->Vector3:
	return Vector3(d.x*s,0.,d.y*s)

func _deck(A:Vector3,B:Vector3,w:float,rails:bool)->void:
	var r:=xz(B-A)
	var d:=r.normalized()
	var n:=Vector2(-d.y,d.x)
	var L:float=r.length()
	if L<.1:return
	var top_y:float=A.y
	m.ramp(A,B,w,CAP,true)
	var center:Vector3=(A+B)*.5
	# Same light stone as the R3.2 arcades; not a free-floating walkway.
	box(center-Vector3.UP*.54,Vector3(L+.07,1.03,w+.25),SAND,d,true)
	for side in [-1.,1.]:
		var n3:=xyz(n*side*(w*.5-.20),0.)
		var ends:=maxf(0.,L-6.2)
		if rails and ends>.4:
			box(center+n3-xzy(d,1.6)+Vector3.UP*.34,Vector3(ends,.68,.39),SAND,d)
			box(center+n3-xzy(d,1.6)+Vector3.UP*.71,Vector3(ends,.12,.53),CAP,d)
		for t in [.25,.55,.83]:
			box(A.lerp(B,t)+n3-Vector3.UP*.82,Vector3(.74,.33,.46),CAP,d,false)

func _join_arch(A:Vector3,B:Vector3,w:float)->void:
	var d:=xz(B-A).normalized()
	var n:=Vector2(-d.y,d.x)
	var back:Vector3=xyz(n*w*.38,0.)
	var L:float=xz(B-A).length()
	if L<7.:return
	var spring:=A.y-7.15
	var rise_v:=5.90
	for j in 28:
		var x0:float=float(j)/28.
		var x1:float=float(j+1)/28.
		var P:Vector3=A.lerp(B,x0)
		var Q:Vector3=A.lerp(B,x1)
		var y0:float=spring+rise_v*sqrt(maxf(0.,1.-pow(x0*2.-1.,2.)))
		var y1:float=spring+rise_v*sqrt(maxf(0.,1.-pow(x1*2.-1.,2.)))
		var p:=Vector3(P.x,y0,P.z)
		var q:=Vector3(Q.x,y1,Q.z)
		quad(p+back,q+back,q-back,p-back,BAND)
		for s in [-1.,1.]:
			var o:Vector3=back*s
			quad(p+o,q+o,Vector3(Q.x,A.y-1.01,Q.z)+o,Vector3(P.x,A.y-1.01,P.z)+o,SAND)
			var edge:=xyz(n*s*.13,0.)
			quad(p+o+edge,q+o+edge,q+o+edge+Vector3.UP*.62,p+o+edge+Vector3.UP*.62,CAP,false)
		var poly:=PackedVector2Array([xz(p+back),xz(q+back),xz(q-back),xz(p-back)])
		var lo:=poly[0]
		var hi:=poly[0]
		for h in poly:lo=lo.min(h);hi=hi.max(h)
		m._cells(lo,hi,[0,poly,minf(y0,y1)-.02,A.y-.98],m._solid)
	for end in [A.lerp(B,.045),A.lerp(B,.955)]:
		var Y:float=m.ground(end.x,end.z)
		var H:float=spring-Y+.30
		box(Vector3(end.x,Y+H*.5-.24,end.z),Vector3(1.9,H,w*.76),SAND,d)

func links()->void:
	var marks:Array=[]
	for k in 3:
		var path:Array=NW_PATH if k==0 else SW_PATH if k==1 else NE_PATH
		var w:float=6.15 if k==0 else 4.85 if k==1 else 6.25
		for i in path.size()-1:
			if k==1 and i==0:continue
			if k==1 and i==1:
				m.ramp(path[i],path[i+1],2.65,CAP,true)
				continue
			_deck(path[i],path[i+1],w,true)
		var last:Vector3=path[-1]
		var start:Vector3=path[-2]
		_join_arch(start,last,w)
		marks.append({"key":"NW" if k==0 else "SW" if k==1 else "NE","y":rise(k),"path":path,"crest_center":last})
	m.stats["r33_west_continuity"]=marks.slice(0,2)
	m.stats["r34_curtain_links"]=marks
	m.stats["r325_rim"]={"walk_y":DECK,"wall_bays":bay_count,"roofed_turrets":towers,"lookouts":lookouts,"open_gates":3,"buttresses":buttresses}
