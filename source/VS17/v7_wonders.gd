extends Node3D

const FIELD:=preload("res://v40_coast.gd")
const NORTH_PATH:="res://r3_north.gd"
const EAST_PATH:="res://r3_east.gd"
const NONE:=-1000000.
const STONE:=Color("c7b997")
const PALE:=Color("ebddbe")
const TILE:=Color("aa6b52")
const CAP:=Color("708795")
const GREEN:=Color("739778")
const WOOD:=Color("89694c")
const WATER:=Color("6eb1b4")

var data:Dictionary={}
var land:Node3D
var _stage:String
var _verts:=PackedVector3Array()
var _colors:=PackedColorArray()
var _norms:=PackedVector3Array()
var _tris:=PackedVector3Array()
var _floor:Dictionary={}
var _solid:Dictionary={}
var _material:=StandardMaterial3D.new()
var _r:=RandomNumberGenerator.new()
var stats:Dictionary={}
var stages_finished:Array[String]=[]
var clock_tip_y:=51.

func ground(x:float,z:float)->float:
	return float(land.terrain_height(x,z)) if is_instance_valid(land) else FIELD.height(x,z,0.,0.)

func v2(a:Variant)->Vector2:
	if a is Vector2:return a
	return Vector2(float(a[0]),float(a[1]))

func pos(a:Variant,y:=0.)->Vector3:
	var p:Vector2=v2(a)
	return Vector3(p.x,y,p.y)

func _shade(c:Color,v:float)->Color:
	return Color(c.r*v,c.g*v,c.b*v,1.)

func add_tri(a:Vector3,b:Vector3,c:Vector3,col:Color,solid:=true)->void:
	var n:Vector3=(c-a).cross(b-a).normalized()
	if n.length_squared()<.5:return
	_verts.append_array(PackedVector3Array([a,b,c]))
	_norms.append_array(PackedVector3Array([n,n,n]))
	var C:=col.srgb_to_linear()
	_colors.append_array(PackedColorArray([C,C,C]))
	if solid:_tris.append_array(PackedVector3Array([a,b,c]))

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,solid:=true)->void:
	add_tri(a,b,c,col,solid)
	add_tri(a,c,d,col,solid)

func _cells(lo:Vector2,hi:Vector2,obj:Array,store:Dictionary)->void:
	for x in range(floori(lo.x/14.),floori(hi.x/14.)+1):
		for z in range(floori(lo.y/14.),floori(hi.y/14.)+1):
			var k:=Vector2i(x,z)
			if not store.has(k):store[k]=[]
			store[k].append(obj)

func _reg_poly(outline:PackedVector2Array,bot:float,top:float,blocks:bool)->void:
	var lo:Vector2=outline[0]
	var hi:Vector2=lo
	for p in outline:
		lo=lo.min(p)
		hi=hi.max(p)
	_cells(lo,hi,[0,outline,bot,top],_floor)
	if blocks:_cells(lo-Vector2.ONE*.33,hi+Vector2.ONE*.33,[0,outline,bot,top],_solid)

func _reg_slope(a:Vector3,b:Vector3,c:Vector3)->void:
	var p:=PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])
	var lo:Vector2=p[0].min(p[1]).min(p[2])
	var hi:Vector2=p[0].max(p[1]).max(p[2])
	_cells(lo,hi,[1,p,a.y,b.y,c.y],_floor)

func box(center:Vector3,size:Vector3,col:Color,yaw:=0.,solid:=true)->void:
	if size.x<=.0001 or size.y<=.0001 or size.z<=.0001:return
	var h:=size*.5
	var B:=Basis(Vector3.UP,yaw)
	var pts:Array[Vector3]=[]
	for a in [Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,-h.y,h.z),Vector3(-h.x,-h.y,h.z),
		Vector3(-h.x,h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z)]:
		pts.append(center+B*a)
	_quad(pts[4],pts[5],pts[6],pts[7],_shade(col,1.035),solid)
	_quad(pts[3],pts[2],pts[1],pts[0],_shade(col,.80),solid)
	for j in 4:
		var k:=(j+1)%4
		_quad(pts[j],pts[k],pts[k+4],pts[j+4],_shade(col,.94 if j%2==1 else 1.),solid)
	if solid:
		var poly:=PackedVector2Array()
		for j in 4:poly.append(Vector2(pts[j].x,pts[j].z))
		_reg_poly(poly,center.y-h.y,center.y+h.y,true)

func cyl(center:Vector3,bottom_r:float,top_r:float,height:float,col:Color,sides:=12,solid:=true)->void:
	var bot:=center.y-height*.5
	var top:=center.y+height*.5
	var poly:=PackedVector2Array()
	for i in sides:
		var a:=TAU*i/float(sides)
		var b:=TAU*(i+1)/float(sides)
		var u:=Vector3(cos(a),0.,sin(a))
		var v:=Vector3(cos(b),0.,sin(b))
		var C:=_shade(col,1.-.055*float(i%3)/2.)
		var p0:=Vector3(center.x,bot,center.z)
		var p1:=Vector3(center.x,top,center.z)
		_quad(p0+bottom_r*u,p0+bottom_r*v,p1+top_r*v,p1+top_r*u,C,solid)
		if top_r>.001:add_tri(p1,p1+top_r*u,p1+top_r*v,col,solid)
		if bottom_r>.001:add_tri(p0,p0+bottom_r*v,p0+bottom_r*u,col,solid)
		poly.append(Vector2(center.x+u.x*maxf(bottom_r,top_r),center.z+u.z*maxf(bottom_r,top_r)))
	if solid and poly.size()>=3:_reg_poly(poly,bot,top,true)

func polygon_slab(outline:Array,top_y:float,thickness:float,col:Color,solid:=true)->void:
	if outline.size()<3:return
	var p:=PackedVector2Array()
	for a in outline:p.append(v2(a))
	var tr:=Geometry2D.triangulate_polygon(p)
	if tr.is_empty():return
	var bot:=top_y-thickness
	for i in range(0,tr.size(),3):
		var a:=pos(p[tr[i]],top_y)
		var b:=pos(p[tr[i+1]],top_y)
		var c:=pos(p[tr[i+2]],top_y)
		if (c-a).cross(b-a).y<0.:
			add_tri(a,c,b,col,solid)
			if thickness>.08:add_tri(a-Vector3.UP*thickness,b-Vector3.UP*thickness,c-Vector3.UP*thickness,col,solid)
		else:
			add_tri(a,b,c,col,solid)
			if thickness>.08:add_tri(a-Vector3.UP*thickness,c-Vector3.UP*thickness,b-Vector3.UP*thickness,col,solid)
	if thickness>.025:
		var cw:=Geometry2D.is_polygon_clockwise(p)
		for i in p.size():
			var j:=(i+1)%p.size()
			if cw:_quad(pos(p[j],bot),pos(p[i],bot),pos(p[i],top_y),pos(p[j],top_y),_shade(col,.88),solid)
			else:_quad(pos(p[i],bot),pos(p[j],bot),pos(p[j],top_y),pos(p[i],top_y),_shade(col,.88),solid)
	if solid:_reg_poly(p,bot,top_y,thickness>.44)

func ramp(a:Vector3,b:Vector3,width:float,col:Color,solid:=true)->void:
	var U:=Vector3(b.x-a.x,0.,b.z-a.z)
	if U.length_squared()<.0001:return
	var r:=Vector3(-U.z,0.,U.x).normalized()*width*.5
	var a0:=a+r
	var a1:=a-r
	var b0:=b+r
	var b1:=b-r
	_quad(a0,a1,b1,b0,col,solid)
	if solid:
		_reg_slope(a0,a1,b1)
		_reg_slope(a0,b1,b0)
		_quad(a0-Vector3.UP*.22,a0,b0,b0-Vector3.UP*.22,_shade(col,.80),true)
		_quad(a1,a1-Vector3.UP*.22,b1-Vector3.UP*.22,b1,_shade(col,.80),true)

func floor_at(x:float,z:float,y:float)->float:
	var key:=Vector2i(floori(x/14.),floori(z/14.))
	var out:=NONE
	var P:=Vector2(x,z)
	for b in _floor.get(key,[]):
		var poly:PackedVector2Array=b[1]
		if b[0]==0:
			var H:float=b[3]
			if H<y+.37 and H>out and Geometry2D.is_point_in_polygon(P,poly):out=H
		else:
			var d:float=(poly[1]-poly[0]).cross(poly[2]-poly[0])
			if absf(d)<.000001:continue
			var j:float=(P-poly[0]).cross(poly[2]-poly[0])/d
			var k:float=(poly[1]-poly[0]).cross(P-poly[0])/d
			if minf(j,k)>=-.002 and j+k<=1.002:
				var H:float=float(b[2])*(1.-j-k)+float(b[3])*j+float(b[4])*k
				if H<y+.37 and H>out:out=H
	return out

func blocked(x:float,z:float,y:float)->bool:
	var key:=Vector2i(floori(x/14.),floori(z/14.))
	var P:=Vector2(x,z)
	for b in _solid.get(key,[]):
		if y>=float(b[3])-.25 or y+1.54<=float(b[2]):continue
		var poly:PackedVector2Array=b[1]
		if b[0]==2:
			# Exact local top of the roof plane. Test body clearance at
			# this point, including a return from below the eave.
			if Geometry2D.is_point_in_polygon(P,poly):
				var plane:Vector3=b[4]
				if y<plane.dot(Vector3(x,1.,z))-.25:return true
			continue
		if Geometry2D.is_point_in_polygon(P,poly):return true
		if poly.size()<=4:
			for i in poly.size():
				if Geometry2D.get_closest_point_to_segment(P,poly[i],poly[(i+1)%poly.size()]).distance_squared_to(P)<.055:return true
	return false

func _emit(label:String)->void:
	if _verts.is_empty():return
	# Cull the physical city's previously global batches per spatial cell.
	# Cell zero retains the named parent. The original collision stream follows.
	var mi:MeshInstance3D=preload("res://r324_cells.gd").publish(self,label,_verts,_norms,_colors,_material)
	if not _tris.is_empty():
		var sb:=StaticBody3D.new()
		sb.name="R3Physics"
		sb.collision_layer=1
		sb.collision_mask=0
		var co:=CollisionShape3D.new()
		var c:=ConcavePolygonShape3D.new()
		c.backface_collision=true
		c.set_faces(_tris)
		co.shape=c
		sb.add_child(co)
		mi.add_child(sb)
	stats[label]={"triangles":_verts.size()/3,"collision_triangles":_tris.size()/3}
	stages_finished.append(label)
	_verts=PackedVector3Array()
	_norms=PackedVector3Array()
	_colors=PackedColorArray()
	_tris=PackedVector3Array()

var r39_room:=preload("res://r39_atlas_room.gd").new()
var _south316:=preload("res://r316_south.gd").new()
var _centre315:=preload("res://r315_piazza.gd").new()
var _r33:=preload("res://r33_westwall.gd").new()

func build(L:Node3D)->void:
	land=L
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://r3_layout.json"))
	if not raw is Dictionary:
		push_error("R3 coordinates unavailable")
		return
	data=raw
	_r.seed=390195
	_material.vertex_color_use_as_albedo=true
	_material.roughness=.98
	_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	_r33.bind(self)
	_defences()
	_r33.links()
	_emit("R3_01_Defences")
	_centre315.start(self)
	_south316.start(self)
	_roads(["axis","trade","ring","local"])
	_emit("R3_01_Roads")
	_water_bridges()
	_emit("R3_01_WaterBridges")
	if ResourceLoader.exists(NORTH_PATH):load(NORTH_PATH).new().build(self,data)
	_emit("R3_02_North")
	preload("res://r313_north_art.gd").new().dress(self)
	_emit("R313_NorthCourts")
	_square()
	wall_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	_urban(["plaza_row"],"Centre")
	_emit("R3_03_Piazza")
	_centre315.finish(data)
	_emit("R315_PiazzaArt")
	_urban(["east_row","east_secondary"],"East")
	_install_plaster()
	if ResourceLoader.exists(EAST_PATH):load(EAST_PATH).new().build(self,data)
	preload("res://r31_facades.gd").new().build(self,data)
	_emit("R3_04_East")
	preload("res://r38_east_guilds.gd").new().build(self,data)
	_emit("R37_EastArt")
	r39_room.build(self,data)
	_emit("R39_AtlasWorkshop")
	_herb=preload("res://t04_houses.gd").new()
	add_child(_herb)
	_herb.start(self)
	_urban(["west_row"],"West")
	_herb.finish()
	_emit("R3_05_West")
	preload("res://r311_canal_scene.gd").new().build(self,data)
	_emit("R310_WestQuay")
	var quay:=preload("res://t07_banks.gd").new()
	add_child(quay)
	quay.place(self)
	_urban(["port_row"],"Port")
	_urban(["infill","mixed"],"Other")
	_ports()
	_emit("R3_06_Port")
	_south316.complete(data)
	_emit("R316_SouthernPassage")
	_landing()
	_emit("R3_07_Landing")
	preload("res://r32_arcades.gd").new().build(self)
	_emit("R3_08_Upper_Arcades")
	stats["counts"]={"plots":data.parcels.size(),"bridges":data.bridges.size(),"pads":data.landings.size()}

func _wallpos(a:float)->Vector2:
	return Vector2(500.*cos(a),410.*sin(a))

func _v2yaw(d:Vector2)->float:
	return -atan2(d.y,d.x)

func _defences()->void:
	# R3.1 • retain all R3 gate centres, tangents, tower feet, and causeways.
	# Stop the two shoulders inside the gate towers, not at a whole-bay cut.
	var gates:Array=data.wall.gates
	for i in 245:
		var A:=_wallpos(TAU*i/245.)
		var B:=_wallpos(TAU*(i+1)/245.)
		var omit:=false
		for g in gates:
			var C:=v2(g)
			if ((A+B)*.5).distance_to(C)>32.:continue
			var E:=Vector2(-C.y/410.,C.x/500.).normalized()
			var a:float=(A-C).dot(E)
			var b:float=(B-C).dot(E)
			if b<=-10.6 or a>=10.6:continue
			if a< -10.6:B=A.lerp(B,(-10.6-a)/(b-a))
			elif b>10.6:A=A.lerp(B,(10.6-a)/(b-a))
			else:omit=true
			break
		if omit or A.distance_squared_to(B)<.01:continue
		_wall31_bay(A,B,i)
	for i in 26:
		var P:=_wallpos(TAU*i/26.)
		var close_gate:=false
		for g in gates:
			if P.distance_to(v2(g))<31.:
				close_gate=true
				break
		if close_gate:continue
		_r33.tower(P)
	for i in gates.size():
		_wall31_gate(v2(gates[i]),i)

func _wall31_bay(A:Vector2,B:Vector2,idx:int)->void:
	var P:Vector2=(A+B)*.5
	var y:float=maxf(ground(P.x,P.y),3.5)
	var yaw:=_v2yaw(B-A)
	var L:=A.distance_to(B)
	var E:Vector2=(B-A).normalized()
	var N:=Vector2(-E.y,E.x)
	# Y is the old ground datum. All crowns and wall walks share one
	# absolute height, gates and towers included. Keep the original base cut
	# over the south channel, and extend the masonry to grade on dry land.
	var high:float=_r33.DECK
	var bed:=y-2.50
	if idx not in [48,49,50]:
		for R in [A,B]:
			for sign_n in [-1.,1.]:
				var probe:Vector2=R+N*sign_n*3.91
				bed=minf(bed,ground(probe.x,probe.y)-.22)
	var cap:=high-.65
	box(pos(P,(cap+bed)*.5),Vector3(L+.25,cap-bed,7.90),_shade(STONE,1.+.010*(idx%3)),yaw)
	box(pos(P,high-.33),Vector3(L+.23,.66,8.30),PALE,yaw)
	box(pos(P,high-.84),Vector3(L+.23,.388,8.04),Color("b09f85"),yaw,false)
	var foot:float=maxf(bed,.05)
	box(pos(P,(y+2.94+foot)*.5),Vector3(L+.21,y+2.94-foot,7.99),Color("958672"),yaw,false)
	box(pos(P,y+3.02),Vector3(L+.22,.22,8.24),Color("dfcfaf"),yaw,false)
	box(pos(P+N*.066,y+15.86),Vector3(L+.22,.68,7.998),Color("deceac"),yaw,false)
	_r33.wall_cap(A,B,y,idx)

# Local face, no box backfaces or phantom collision surfaces.
func _wall31_panel(P:Vector2,N:Vector2,Y:float,W:float,H:float,col:Color)->void:
	var D:=Vector2(-N.y,N.x)*(W*.5)
	_quad(pos(P-D,Y-H*.5),pos(P+D,Y-H*.5),pos(P+D,Y+H*.5),pos(P-D,Y+H*.5),col,false)

func _wall31_lancet(P:Vector2,N:Vector2,Y:float,W:float,H:float)->void:
	var E:=Vector2(-N.y,N.x)
	var dark:=Color("485469")
	_wall31_panel(P,N,Y,W+.27,H+.23,PALE)
	_wall31_panel(P+N*.036,N,Y,W,H,dark)
	add_tri(pos(P-E*W*.5+N*.037,Y+H*.5),pos(P+E*W*.5+N*.037,Y+H*.5),pos(P+N*.037,Y+H*.5+W*.46),dark,false)
	_wall31_panel(P+N*.055,N,Y-H*.5-.08,W+.36,.16,Color("9c8b78"))

func _wall31_roof(T:Vector2,Y:float,R:float,H:float,sides:int)->void:
	if T.distance_to(v2(data.wall.gates[0]))<12.:return # G01 has a dedicated crown below.
	# The actual conical shell and stepped game collision agree at 1 m intervals.
	var k:=ceili(H)
	for i in k:
		var lo:=float(i)/k
		var hi:=float(i+1)/k
		var radius:=lerpf(R,.07,lo)
		var outline:=PackedVector2Array()
		for j in sides:outline.append(T+Vector2.from_angle(TAU*j/sides)*radius)
		_cells(T-Vector2.ONE*radius,T+Vector2.ONE*radius,[0,outline,Y+lo*H,Y+hi*H+.25],_solid)
	for i in sides:
		var a:=Vector2.from_angle(TAU*i/sides)
		var b:=Vector2.from_angle(TAU*(i+1)/sides)
		var u:=pos(T+a*R,Y)
		var v:=pos(T+b*R,Y)
		add_tri(u,v,pos(T,Y+H),_shade(TILE,1.-.03*(i%3)))
		add_tri(pos(T,Y),v,u,Color("795749"))
	cyl(pos(T,Y+H-.03),.26,.055,1.05,Color("cfac67"),8,false)

func _wall31_gate(P:Vector2,kind:int)->void:
	var gate_start:=_verts.size()
	var N:=Vector2(P.x/500.,P.y/410.).normalized()
	var E:=Vector2(-N.y,N.x)
	var Y:float=maxf(ground(P.x,P.y),7.)
	var yaw:=_v2yaw(E)
	var color:Color=[Color("596e99"),Color("487865"),Color("984f4e")][kind]
	var cornice:float=_r33.DECK-Y
	for k in [-1.,1.]:
		var T:Vector2=P+E*k*10.6
		# Keep the lower tower radius inside R3's 5.65 m footprint.
		cyl(pos(T,Y+(cornice-2.9)*.5),5.65,5.65,cornice+1.8,STONE if kind==0 else Color("f5e7ce"),16)
		for j in 16:
			var n:=Vector2.from_angle(TAU*(j+.5)/16.)
			var D:=T+n*5.565
			for h in 5:
				_wall31_panel(D,n,Y-.55+h*.76,2.17,.715,_shade(Color("b4a48a") if kind==0 else Color("e0d5c4"),.96+.027*((h+j)%4)))
			_wall31_lancet(D,n,Y+cornice-2.53,.66,2.02)
			if absf(n.dot(N))>.975:
				if kind!=0:_wall31_banner(D+n*.08,n,Y+15.5,color)
			elif j%2==0 and absf(n.dot(N))>.35:
				_wall31_lancet(D,n,Y+10.8,.42,1.52)
			if absf(n.dot(N))>.51 and (kind!=0 or absf((D-P).dot(E))>7.7):
				_wall31_lancet(D,n,Y+5.23,.44,1.47)
		cyl(pos(T,Y+(25.8 if kind==0 else 23.7)),5.81,5.81,.4,PALE,16,false)
		cyl(pos(T,_r33.DECK-.31),5.95,5.95,.62,PALE,16)
		_r33.watch(T,E,5.65,16,kind)
		box(pos(P+E*k*6.1,Y+5.975),Vector3(2.25,14.55,6.8),STONE,yaw)
		for side in [-1.,1.]:
			var foot:Vector2=P+E*k*5.55+N*side*3.48
			for step in 12:
				box(pos(foot,Y-.56+.743*step),Vector3(1.13,.715,.25),_shade(PALE,.945+.026*(step%3)),yaw,false)
	box(pos(P,Y+15.825),Vector3(19.5,5.15,6.8),STONE,yaw)
	box(pos(P,Y+18.54),Vector3(19.8,.58,7.34),PALE,yaw)
	_r33.gate_span(P,E,N,Y,kind)
	if kind==0:preload("res://south_crown.gd").new().build(self,P,E,N,_r33.crown(0),gate_start)
	if kind==0:
		# G01 has a deeper exterior reveal. Same 9.95 m bore and spring.
		for k:float in [-1.,1.]:
			box(pos(P+E*k*6.10+N*4.30,Y+5.975),Vector3(2.25,14.55,1.80),Color("f9ebd4"),yaw)
		box(pos(P+N*4.30,Y+14.185),Vector3(14.45,1.87,1.80),Color("f9ebd4"),yaw)
	_wall31_arch(P,E,N,Y,1.8 if kind==0 else 0.)
	for side in [-1.,1.]:
		var n:Vector2=N*side
		for j in range(-3,4):
			_wall31_lancet(P+n*3.45+E*j*1.56,n,Y+16.38,.74,1.77)
			box(pos(P+n*3.04+E*j*1.97,Y+19.47),Vector3(1.21,1.35,1.05),STONE,yaw,false)
		box(pos(P+n*3.46,Y+14.97),Vector3(13.4,.20,.32),PALE,yaw,false)
	if kind==0:preload("res://r319_gate.gd").new().mount(self,pos(P,Y),N)

func _wall31_arch(P:Vector2,E:Vector2,N:Vector2,Y:float,extra:float)->void:
	# 9.95 m inner diameter; original +8.05 m clear rectangle is untouched.
	# Exact curved physics mesh + matching narrow cells for the movement solver.
	var spring:=Y+8.05
	var crown:=Y+13.25
	var R:=4.975
	for j in 25:
		var a:=PI*j/25.
		var b:=PI*(j+1)/25.
		var A:=P+E*R*cos(a)
		var B:=P+E*R*cos(b)
		var h0:=spring+R*sin(a)
		var h1:=spring+R*sin(b)
		var d:=N*3.4
		var corners:=PackedVector2Array([A+d+N*extra,B+d+N*extra,B-d,A-d])
		var lo:=corners[0]
		var hi:=lo
		for p in corners:
			lo=lo.min(p)
			hi=hi.max(p)
		_cells(lo-Vector2.ONE*.33,hi+Vector2.ONE*.33,[0,corners,minf(h0,h1),crown+.25],_solid)
		_quad(pos(A+d+N*extra,h0),pos(B+d+N*extra,h1),pos(B-d,h1),pos(A-d,h0),_shade(STONE,.77))
		for side in [-1.,1.]:
			var n:Vector2=N*side
			var front:=3.4+(extra if side>0. else 0.)
			var C:=A+n*front
			var D:=B+n*front
			if side>0.:
				_quad(pos(D,h1),pos(C,h0),pos(C,crown),pos(D,crown),STONE)
			else:
				_quad(pos(C,h0),pos(D,h1),pos(D,crown),pos(C,crown),STONE)
			var R2:=6.22 if j==12 else 5.88
			var F:=P+n*(front+(.28 if j==12 else .17))
			var s0:=pos(F+E*R*cos(a),h0)
			var s1:=pos(F+E*R*cos(b),h1)
			var t0:=pos(F+E*R2*cos(a),spring+R2*sin(a))
			var t1:=pos(F+E*R2*cos(b),spring+R2*sin(b))
			var tint:=_shade(PALE,.90+.045*(j%3)) if j!=12 else Color("efd29a")
			if side>0.:_quad(s1,s0,t0,t1,tint,false)
			else:_quad(s0,s1,t1,t0,tint,false)
			if side>0.:_quad(s0,s1,pos(D,h1),pos(C,h0),_shade(tint,.78),false)
			else:_quad(s1,s0,pos(C,h0),pos(D,h1),_shade(tint,.78),false)
			var ex:=pos(F-P-n*front)
			if side>0.:_quad(t1,t0,t0-ex,t1-ex,tint,false)
			else:_quad(t0,t1,t1-ex,t0-ex,tint,false)

func _wall31_banner(P:Vector2,N:Vector2,Y:float,col:Color)->void:
	var E:=Vector2(-N.y,N.x)
	var gold:=Color("ecd18c")
	box(pos(P,Y+.12),Vector3(2.52,.115,.19),gold,_v2yaw(E),false)
	_wall31_panel(P,N,Y-2.85,1.91,5.7,col)
	add_tri(pos(P-E*.955,Y-5.7),pos(P,Y-6.86),pos(P+E*.955,Y-5.7),col,false)
	for s in [-1.,1.]:
		_wall31_panel(P+N*.028+E*.83*s,N,Y-2.84,.055,5.55,gold)
	var d:=P+N*.052
	_quad(pos(d-E*.69,Y-2.8),pos(d,Y-4.12),pos(d+E*.69,Y-2.8),pos(d,Y-1.48),gold,false)
	var a:=P+N*.078
	_quad(pos(a-E*.35,Y-2.8),pos(a,Y-3.54),pos(a+E*.35,Y-2.8),pos(a,Y-2.06),col,false)

const QUAYS:=preload("res://r326_causeways.gd")

func _roads(kinds:Array)->void:
	for row in QUAYS.prepare(self):
		if not row.kind in kinds:continue
		if row.id=="NS":continue # R316 owns the visible road and approach deck
		if row.id=="NC":continue # R315 limestone, no change to collision or road data
		var p:Array=row.centerline_xz
		var w:float=float(row.width)
		var col:=Color("d5cbb4")
		if row.kind=="axis":col=Color("e0cba4")
		elif row.kind=="trade":col=Color("d8c3a5")
		elif row.kind=="ring":col=Color("cbbd9e")
		for j in p.size()-1:
			if row.id=="EE" and j<5:continue # East art owns this visible surface only
			var A:=v2(p[j])
			var B:=v2(p[j+1])
			var n:=maxi(1,ceili(A.distance_to(B)/2.5))
			var dir:=(B-A).normalized()
			var R:=Vector2(-dir.y,dir.x)*w*.5
			if row.id=="NC" and A.y<=-78.:continue
			for k in n:
				var U:=A.lerp(B,float(k)/n)
				var V:=A.lerp(B,float(k+1)/n)
				var u0:=U+R
				var u1:=U-R
				var v0:=V+R
				var v1:=V-R
				var a:=pos(u0,ground(u0.x,u0.y)+.16)
				var b:=pos(u1,ground(u1.x,u1.y)+.16)
				var c:=pos(v1,ground(v1.x,v1.y)+.16)
				var d:=pos(v0,ground(v0.x,v0.y)+.16)
				if minf(minf(a.y,b.y),minf(c.y,d.y))<.22:continue
				if row.id in ["S4","S6","S7","S10","R"] and _south316.at_junction((U+V)*.5):continue
				if row.id in ["W7","E1","A1"] and absf(U.x+V.x)<25. and absf((U.y+V.y)*.5+48.)<12.:continue
				if row.id=="S10" and A==Vector2(115.,371.) and k>=3 and k<=5:
					# At the west slip of BR11 a single 8 m stripe used to bridge
					# a hollow and cut through the player's shins. Drape these
					# three panels to the existing grade, without touching collision.
					var prev:=PackedVector3Array()
					for slice_i in 7:
						var t:=float(slice_i)/6.
						var line:=PackedVector3Array()
						for iy in 17:
							var f:=float(iy)/16.
							var q:=u0.lerp(v0,t).lerp(u1.lerp(v1,t),f)
							var seam:=(k==3 and slice_i==0) or (k==5 and slice_i==6)
							var yq:=lerpf(lerpf(a.y,d.y,t),lerpf(b.y,c.y,t),f) if seam else ground(q.x,q.y)+.086
							line.append(pos(q,yq))
							if slice_i>0 and iy>0:
								_quad(prev[iy-1],prev[iy],line[iy],line[iy-1],_shade(col,.94+.025*float((k+j)%4)),false)
						prev=line
					continue
				_quad(a,b,c,d,_shade(col,.94+.025*float((k+j)%4)),false)
		for j in range(1,p.size()-1):
			if row.id=="EE" and j<=5:continue
			var Q:=v2(p[j])
			var y:float=ground(Q.x,Q.y)
			if row.id in ["S4","S6","S7","S10","R"] and _south316.at_junction(Q):continue
			if absf(Q.x)<.1 and absf(Q.y+48.)<.1:continue # R315 inlaid crossing
			if y>.2 and row.id!="NC" and row.kind!="ring":
				cyl(pos(Q,y+.075),w*.36,w*.36,.13,col,9,false)

func _water_bridges()->void:
	for row in data.bridges:
		if row.id=="G01":
			_south_deck()
			continue
		if row.id in ["G02","G03"]:
			preload("res://r323_ring_gate.gd").apply(self,row)
			continue
		var P:=Vector2(float(row.x),float(row.z))
		var a:=deg_to_rad(float(row.angle_deg))
		var F:=Vector2(cos(a),sin(a))
		var N:=Vector2(-F.y,F.x)
		var leng:float=float(row.span)
		var wid:float=float(row.deck_width)
		var A:=P-F*(leng*.5+2.5)
		var B:=P+F*(leng*.5+2.5)
		var H:=maxf(maxf(ground(A.x,A.y),ground(B.x,B.y))+.35,7.4 if row.waters.has("moat") else 7.3)
		if row.clear_height_water!=null:H=maxf(H,float(row.clear_height_water)+.95)
		var Al:=P-F*leng*.5
		var Bl:=P+F*leng*.5
		if row.has("landing"):
			H=float(row.top)-.107
			QUAYS.body(self,row,P,F,N)
		else:
			var bridge_head:=_verts.size()
			ramp(pos(A,ground(A.x,A.y)+.075),pos(Al,H),wid,PALE)
			ramp(pos(Bl,H),pos(B,ground(B.x,B.y)+.075),wid,PALE)
			if row.id=="BR01":
				_south316.ramp_skin(bridge_head,pos(A,ground(A.x,A.y)+.075),pos(Al,H),wid)
				_south316.ramp_skin(_verts.size(),pos(Bl,H),pos(B,ground(B.x,B.y)+.075),wid)
			bridge_head=_verts.size()
			box(pos(P,H-.40),Vector3(leng,.80,wid),STONE,-a,true)
			if row.id=="BR01":
				_south316.bridge_skin(bridge_head,P,F,N,H,leng,wid,A,B)
			else:box(pos(P,H+.045),Vector3(leng,.10,wid+.13),PALE,-a,false)
		if not row.waters.has("moat"):_bridge_vault(P,F,N,leng,wid,H,row.clear_height_water!=null and float(row.clear_height_water)>=5.8)
		for side in [-1.,1.]:
			box(pos(P+N*side*(wid*.5-.30),H+.43),Vector3(leng,.84,.61),PALE,-a,true)
			for j in 3:
				var t:float=signf(float(j)-1.)*leng*.43 if j!=1 else 0.
				box(pos(P+N*side*(wid*.5-.30)+F*t,H+.53),Vector3(.46,1.06,.83),STONE,-a,false)
		if row.has("landing"):continue
		# BR04 has its own fitted covers. All remaining piers land below the road.
		for side in [-1.,1.]:
			var Q:Vector2=P+F*side*(leng*.5-.78)
			if ground(Q.x,Q.y)>1.6:
				if row.id=="BR04":
					box(pos(Q,H*.57),Vector3(1.3,maxf(H*.98,1.),wid+.25),STONE,-a,true)
				else:
					box(pos(Q,(H-1.32)*.5),Vector3(1.3,H-.40,wid+.25),STONE,-a,true)


func _south_deck()->void:
	var path:Array[Vector3]=[Vector3(87.,7.06,453.),Vector3(87.,7.64,437.),Vector3(87.,8.20,415.),Vector3(86.44,8.20,399.),Vector3(84.,maxf(7.2,ground(84.,387.)+.12),387.)]
	for i in path.size()-1:
		var A:Vector3=path[i]
		var B:Vector3=path[i+1]
		var first_face:=_verts.size()
		ramp(A,B,12.4,PALE,true)
		_south316.ramp_skin(first_face,A,B,12.4)
		for side in [-1.,1.]:
			var C:Vector3=(A+B)*.5+Vector3.RIGHT*side*6.0
			box(Vector3(C.x,minf(A.y,B.y)+.26,C.z),Vector3(.50,.76,A.distance_to(B)),STONE,0.,true)

func _bridge_vault(P:Vector2,F:Vector2,N:Vector2,L:float,W:float,H:float,west:bool)->void:
	var radius:float=L*.50
	var high:float=H-.79
	var deep:float=maxf(1.2,minf(H-1.9,5.1))
	var protected:float=maxf(4.8,L*.16) if west else L*.12
	for i in 22:
		var t0:float=lerpf(-radius,radius,float(i)/22.)
		var t1:float=lerpf(-radius,radius,float(i+1)/22.)
		var h0:float=high-deep*(1.-sqrt(maxf(0.,1.-pow(t0/radius,2.))))
		var h1:float=high-deep*(1.-sqrt(maxf(0.,1.-pow(t1/radius,2.))))
		if west and minf(absf(t0),absf(t1))<protected:
			h0=maxf(5.8,h0)
			h1=maxf(5.8,h1)
		var A:Vector2=P+F*t0
		var B:Vector2=P+F*t1
		for flank in [-1.,1.]:
			var a:Vector2=A+N*flank*W*.501
			var b:Vector2=B+N*flank*W*.501
			var tint:=_shade(STONE,.92+float(i%3)*.045)
			_quad(pos(a,h0),pos(b,h1),pos(b,high),pos(a,high),tint,true)
		_quad(pos(A+N*W*.50,h0),pos(A-N*W*.50,h0),pos(B-N*W*.50,h1),pos(B+N*W*.50,h1),_shade(STONE,.81),true)

func _square()->void:
	var C:=Vector3(0.,16.13,66.)
	var plaza_head:=_verts.size()
	cyl(C,56.,56.,.25,Color("dbcca8"),80,true)
	_centre315.receive_plaza(plaza_head)
	cyl(C+Vector3.UP*.43,9.45,9.45,.80,PALE,40)
	var coping_head:=_verts.size()
	for i in 36:
		var a:=TAU*i/36.
		var P:=C+Vector3(cos(a)*9.20,1.06,sin(a)*9.20)
		box(P,Vector3(1.71,.58,.52),PALE,a+PI*.5,true)
	_centre315.coping(coping_head)
	cyl(C+Vector3.UP*2.04,1.9,1.5,2.65,STONE,18)
	cyl(C+Vector3.UP*3.28,3.65,4.25,.55,PALE,22)
	cyl(C+Vector3.UP*4.32,.63,.50,1.35,PALE,14)
	cyl(C+Vector3.UP*5.04,1.72,1.96,.32,PALE,16)
	var X:=-50.
	var Z:=18.
	var Y:float=maxf(16.,ground(X,Z))
	box(Vector3(X,Y+12.,Z),Vector3(13.2,24.,13.2),PALE)
	for h in [3.,13.5,23.5]:
		box(Vector3(X,Y+h,Z),Vector3(13.75,.55,13.75),STONE)
	box(Vector3(X,Y+26.1,Z),Vector3(10.2,5.8,10.2),Color("dbcdaf"))
	_centre315.clock_y=Y
	clock_tip_y=Y+37.75

# Reuse the exact wall triangles and keep all original collision vertices.
var wall_batch:=SurfaceTool.new()
func _pull_plaster(outline:Array,base_y:float,cap:float,plot:int)->void:
	var start:=_verts.size()-6*outline.size()
	var swatch:Color=[Color("eddac0"),Color("f7e9cd"),Color("efcbb1"),Color("c3d5cb"),Color("e7dcc6"),Color("ebd397")][plot%6]
	for j in outline.size():
		var first:=start+j*6
		var origin:=_verts[first]
		var edge:=_verts[first+1]-origin
		var axis:=edge.normalized()
		for k in range(first,first+6):
			var v:=_verts[k]
			wall_batch.set_normal(_norms[k])
			wall_batch.set_uv(Vector2((v-origin).dot(axis),v.y-base_y))
			wall_batch.set_uv2(Vector2(edge.length(),cap-base_y))
			wall_batch.set_color(_colors[k].lerp(swatch.srgb_to_linear(),.51))
			wall_batch.add_vertex(v)
	_verts.resize(start)
	_norms.resize(start)
	_colors.resize(start)
func _install_plaster():
	var node:=MeshInstance3D.new()
	node.name="EastLimewash"
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://limewash.gdshader")
	node.mesh=wall_batch.commit()
	node.material_override=pigment
	add_child(node)
	wall_batch=null
var _herb:Node3D
func _urban(types:Array,zone:String)->void:
	var shades:=[Color("e4d6ba"),Color("e6d8c9"),Color("f0e5cb"),Color("ded2bc"),Color("d7cdbe"),Color("e7d5ab")]
	var roof_col:=[Color("a36d58"),Color("b97851"),Color("828e7b"),Color("687d92"),Color("9c7978"),Color("be8b58")]
	for b in data.parcels:
		if not b.kind in types:continue
		var q:Array=b.polygon
		var P:=v2(b.centre)
		var base:float=ground(P.x,P.y)
		var low:float=base
		for A in q:
			var W0:=v2(A)
			low=minf(low,ground(W0.x,W0.y))
		var idx:=int(String(b.id).substr(1))
		var h:float=float(b.h)
		if b.kind=="east_row":h=preload("res://r31_facades.gd").eaves_y(self,data,b)-base
		elif b.kind=="east_secondary" and idx%7==0:h+=2.3
		var rise:float=2.7+float(idx%6)*.26
		if b.has("total_roof_height_cap_y"):h=minf(h,maxf(6.4,float(b.total_roof_height_cap_y)-base-rise))
		for land_pad in data.landings:
			if land_pad.building==b.id:
				h=float(land_pad.y)-1.0-base
				rise=.2
				break
		var cap:=base+h
		var wall:Color=shades[idx%shades.size()]
		var R:Color=roof_col[(idx*3+floori(float(idx)/7.))%roof_col.size()]
		if zone=="East" and idx%3==0:R=Color("b8775a")
		if zone=="West" and idx%3!=0:R=Color("778875")
		if b.id=="B0047":
			var axis:=preload("res://r31_facades.gd")._axis(b,preload("res://r31_facades.gd")._line(data))
			var p:Vector3=axis[0]
			polygon_slab(q,cap,cap-ground(p.x,p.z)-3.88,wall,true)
		else:
			polygon_slab(q,cap,cap-low+.36,wall,true)
			if idx>=1 and idx<=43:_pull_plaster(q,base,cap,idx)
		if zone=="West" and idx>=436 and idx<=441:
			_herb.house(b,idx,cap)
		elif rise<.25:
			polygon_slab(q,cap+.22,.22,R,true)
		elif preload("res://r324_east_hulls.gd").owns(idx):
			preload("res://r324_east_hulls.gd").apply_roof(self,idx)
		else:
			_roof(q,cap,rise,R)
		if b.kind=="plaza_row":
			_panes(q,base,h,idx,0) # plaza-facing windows now built on the outward side
		elif b.kind=="east_row":
			var side:float=float(String(b.group).split(":")[1])
			_panes(q,base,h,idx,0 if side>0. else 2)
		elif b.id=="B0138":_panes(q,base,h,idx,2) # the finished north frontage owns these windows
		elif idx%3!=2 or zone in ["East","Centre"]:_panes(q,base,h,idx)

func _roof(q:Array,y:float,rise:float,col:Color)->void:
	if q.size()!=4:return
	var a:=pos(q[0],y+.04)
	var b:=pos(q[1],y+.04)
	var c:=pos(q[2],y+.04)
	var d:=pos(q[3],y+.04)
	var E:Vector3=a.lerp(d,.5)+Vector3.UP*rise
	var F:Vector3=b.lerp(c,.5)+Vector3.UP*rise
	_quad(a,b,F,E,col,true)
	_quad(E,F,c,d,_shade(col,.86),true)
	add_tri(a,E,d,_shade(col,.94),true)
	add_tri(b,c,F,_shade(col,.94),true)
	_reg_slope(a,b,F)
	_reg_slope(a,F,E)
	_reg_slope(E,F,c)
	_reg_slope(E,c,d)
	# Conservative custom player obstruction near eaves without filling the sloped roof crown.
	if rise>.45:
		var poly:=PackedVector2Array()
		for p in q:poly.append(v2(p))
		var C:=poly[0].lerp(poly[2],.5)
		for j in poly.size():poly[j]=C.lerp(poly[j],.68)
		_reg_poly(poly,y,y+rise*.53,true)

## R324: bits 0/1 mark edges 0/2 with active ALL-DISTANCE replacement windows.
## Do not include frontages present only as a near layer. Geometry, not collision.
const _R324_DRESSED:={
	48:1,49:2,50:2,51:2,52:1,53:1,54:1,55:1,56:1,57:1,58:1,59:1,60:1,61:2,62:2,63:2,64:2,65:2,
	66:2,67:2,68:1,69:1,70:1,71:1,72:1,73:1,74:2,75:2,76:2,77:2,78:1,79:1,80:2,81:1,82:1,83:2,
	114:3,115:3,116:3,117:3,118:3,119:3,120:3,121:3,122:3,123:3,124:3,125:3,126:3,127:3,129:3,130:3,132:3,133:3,
	135:3,136:3,139:3,141:3,142:3,144:3,145:3,147:3,148:3,150:3,151:3,153:3,154:3,156:3,157:3,159:3,160:3,162:3,
	163:3,164:3,165:3,166:3,167:3,168:3,169:3,171:3,172:3,173:3,174:3,175:3,176:3,177:3,178:3,179:3,180:3,181:3,
	182:3,183:3,184:3,185:3,186:3,187:3,188:3,189:3,190:3,191:3,192:3,193:3,194:3,195:3,196:3,197:3,198:3,199:3,
	200:3,201:3,202:3,203:3,204:3,205:3,206:3,207:3,208:3,209:3,210:3,211:3,212:3,213:3,214:3,215:3,216:3,217:3,
	219:3,220:3,222:3,223:3,225:3,226:3,228:3,229:3,231:3,232:3,234:3,235:3,236:3,237:3,238:2,239:3,240:3,241:3,
	242:3,243:3,244:3,245:3,246:3,247:3,248:3,249:3,250:3,251:3,252:3,253:2,254:3,255:3,256:3,257:3,258:3,259:3,
	260:3,261:3,262:3,263:3,264:3,265:3,267:3,268:3,269:3,270:3,271:3,272:3,273:3,274:2,275:3,276:3,277:1,278:3,
	279:3,280:3,281:3,282:3,283:3,284:3,285:3,286:3,287:3,288:3,289:3,290:1,291:3,292:3,293:1,294:3,295:3,296:3,
	297:3,298:3,299:3,300:3,301:3,302:3,303:3,304:3,305:3,306:3,307:3,309:3,310:3,312:3,313:3,314:3,315:3,316:3,
	317:3,318:3,319:3,321:3,322:3,324:3,325:3,327:3,328:3,330:3,331:3,333:3,334:3,335:3,336:3,337:3,339:3,340:3,
	343:3,351:3,352:3,354:3,355:3,357:3,358:3,360:3,361:3,363:3,364:3,366:3,367:3,369:3,370:3,372:3,373:3,375:3,
	376:3,378:3,379:3,381:3,382:3,384:3,385:3,387:3,388:3,390:3,391:3,393:3,394:3,396:3,397:3,399:3,400:3,402:3,
	403:3,405:3,406:3,407:3,408:3,409:3,410:3,411:3,412:1,413:3,414:3,415:3,416:3,417:3,418:3,419:3,420:3,421:3,
	422:3,423:3,424:3,436:3,438:3,439:3,441:3,442:3,444:3,445:3,447:3,448:3,450:3,451:3,453:3,454:3,456:3,457:3,
	459:3,460:3,472:3,474:3,475:3,477:3,478:3,480:3,481:3,483:3,484:3,486:3,487:3,489:3,490:3,492:3,493:3,495:3,
	496:3,498:3,499:3,501:3,502:3,504:3,505:3,507:3,508:3,510:3,511:3,513:3,514:3,516:3,517:3,519:3,521:3,522:1,
	523:3,524:3,525:3,526:3,527:3,528:3,529:3,530:3,531:3,532:3,533:3,534:3,535:3,536:2,537:3,538:3,539:3,540:3,
	541:3,542:3,543:3,544:3,545:3,546:3,547:3,548:3,549:3,550:3,551:3,552:3,553:3,554:3,555:3,556:3,557:3,558:3,
	559:3,560:3,561:3,562:3,563:3,564:3,565:3,566:3,567:3,568:3,569:3,570:3,571:3,572:3,573:3,574:3,575:3,576:3,
	577:3,578:3,579:3,580:3,581:3,582:3,583:3,584:3,585:3,586:3,587:3,588:3,589:3,590:3,591:3,592:3,593:3,594:3,
	595:3,596:3,597:3,598:3,599:3,600:3,601:3,602:3,603:3,604:3,605:3,606:3,607:3,608:3,609:3,610:3,611:3,612:3,
	613:3,614:3,615:3,616:3,617:3,618:3,619:3,620:3,621:3,622:3,623:3,624:3,625:3,626:3,627:3,628:3,629:3,630:3,
	631:3,632:3,633:3,634:3,635:3,636:3,637:3,638:3,639:3,640:3,641:3,642:3,643:3,644:3,645:3,646:3,647:3,648:3,
	649:3,650:3,651:3,652:3,653:3,654:3,655:3,656:3,657:3,658:3,659:3,660:3,661:3,662:3,663:3,664:3,665:3,666:2,
	667:3,668:3,669:3,670:3,671:3,672:3,673:3,674:3,675:3,676:3,677:3,678:3,679:3,680:3,681:3,682:3,683:3,684:3,
	685:3,686:3,687:3,688:3,689:3,690:3,691:3,692:3,693:3,694:3,695:3,696:3,697:3,698:3,699:3,700:3,701:3,702:3,
	703:3,704:3,705:3,706:3,707:3,708:3,709:3,710:3,711:3,712:3,713:3,714:3,715:3,716:3,717:3,718:3,719:3,720:3,
	721:3,722:3,723:3,724:3,725:3,726:3,727:3,728:3,729:3,730:3,731:3,732:3,733:3,734:3,735:3,736:3,737:3,738:3,
	739:3,740:3,741:3,742:3,743:3,744:3,745:3,746:3,747:3,748:3,749:3,750:3,751:3,752:3,753:3,754:3,755:3,756:3,
	757:3,758:3,759:3,760:3,761:3,762:3,763:3,764:3,765:3,766:3,767:3,768:3,769:3,770:3,771:3,772:3,773:3,774:3,
	775:3,776:3,777:3,778:3,780:3,781:3,783:3,784:3,785:3,786:3,787:3,789:3,791:3,792:3,793:3,794:3,795:3,796:3,
	797:3,798:3,799:3,800:3,801:3,802:3,803:3,804:3,805:3,806:3,807:3,808:3,809:1,810:2,811:3,812:3,813:3,814:3,
	815:2,816:3,817:3,818:3,819:3,820:3,821:3,822:3,823:3,825:3,826:3,827:3,828:3,829:3,830:3,831:3,832:3,833:3,
	834:3,835:3,837:3,838:3,840:3,841:3,842:3,843:1,846:1,847:3,849:3,850:3,851:1,852:3,853:3,854:3,855:3,856:3,
	858:3,860:3,861:3,862:3,863:3,864:3,865:3,866:3,867:3,868:3,869:3,870:3,871:3,873:3,874:3,875:3,876:3,877:3,
	878:3,879:3,880:3,882:3,883:3,884:3,885:3,886:3,888:3,889:2,890:3,891:3,892:3,894:3,895:3,897:3,898:3,899:3,
	900:3,901:3,902:3,903:3,904:3,906:3,907:3,908:1,910:3,911:3,912:3,913:3,915:3,916:3,918:2,919:3,920:3,921:3,
	922:3,923:3,924:3,925:3,926:1,928:3,929:3,930:3,931:3,932:3,933:3,934:3,935:3,936:3,937:3,939:3,940:1,942:3,
	943:3,944:3,945:3,946:3,947:3,948:3,949:3,950:3
}
func _panes(q:Array,base:float,h:float,index:int,skip_edge:int=-1)->void:
	# Plaza and arrival rows retain 315/316 public windows and 325 rear panelling.
	# Both painted layers are present at aerial distance. No extra solid or blank wall.
	if (index>=1 and index<=34) or (index>=84 and index<=113):return
	var upgraded:int=_R324_DRESSED.get(index,0)
	if q.size()!=4:return
	var num:=clampi(floori(h/3.4),2,5)
	for j in [0,2]:
		if j==skip_edge:continue
		if (upgraded & (1 if j==0 else 2))!=0:continue
		if index>=84 and index<=113 and j==(2 if index in [84,85,88,89,90,93,94,95,96,100,101,102,107,108,109] else 0):continue # R316 shopfront
		if j==2 and index in [433,435,518,520,848,857]:continue # R315 south shopfront now owns these lintels
		var a:=v2(q[j])
		var b:=v2(q[(j+1)%4])
		var dir:Vector2=(b-a).normalized()
		var outward:=Vector2(dir.y,-dir.x)
		var yaw:float=_v2yaw(dir)
		for k in num:
			var wy:=base+1.95+3.25*k
			if wy+1.1>=base+h:continue
			for x in [.25,.57,.82] if a.distance_to(b)>11. else [.30,.68]:
				var P:=a.lerp(b,x)+outward*.075
				box(pos(P,wy),Vector3(.96,1.43,.14),Color("6d8290"),yaw,false)
				box(pos(P+outward*.045,wy-.75),Vector3(1.20,.14,.32),Color("d7cbb0"),yaw,false)

func _ports()->void:
	preload("res://r325_wharf.gd").new().build(self)
	for p in [[131.,304.],[-311.,167.]]:
		var P:=v2(p)
		var Y:=maxf(ground(P.x,P.y),.35)
		box(pos(P,Y+.17),Vector3(5.2,.48,11.7),WOOD,.15)
		for j in [-1.,1.]:
			box(pos(P+Vector2(j*2.,4.8),Y+.8),Vector3(.34,2.3,.34),WOOD,0.,false)

func _landing()->void:
	for D in data.landings:
		var top:float=float(D.y)
		polygon_slab(D.polygon,top,.54,Color("c4a977"),true)
		var p:Vector2=Vector2(float(D.x),float(D.z))
		box(pos(p,top+.018),Vector3(1.8,.033,1.8),Color("ded4a1"),0.,false)

