extends "res://r313_north_art.gd"
## R3.15: reuse R3.14 limestone receivers; retain native walk, clock and basin
## registrations. All new art is a visual batch, with no per-frame scripts.
const UP:=Vector3.UP
const SQUARE:=Vector3(0.,16.255,66.)
const CLOCK:=Vector3(-50.,0.,18.)
const TILE_BLUE:=Color("657d88")
const DIAL:=Color("344e65")
const ZINC:=Color("5e737a")
const SHELL:=Color("dfd2b9")
const SHOP_PIGMENT:=[Color("527779"),Color("995654"),Color("788755"),Color("87728b"),Color("b37a49"),Color("4c6482")]
var arcade:=preload("res://atelier.gd").new()
var fronts13:=preload("res://atelier.gd").new()
var clock_y:=16.
var jets:SurfaceTool
var shop_count:=0
var face_count:=0

func start(world:Node3D)->void:
	m=world
	rng.seed=3150112
	_floor_mesh=SurfaceTool.new()
	_floor_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func receive_plaza(head:int)->void:
	stone.floor_faces(m,head)

func coping(head:int)->void:
	# The 36 old blocks have alternating tangents. Retain their native contacts,
	# then dress their original diameter in a single fitted coping.
	stone.incline(m,head)

func _rad(a:float)->Vector3:
	return Vector3(cos(a),0.,sin(a))

func _band(y:float,inner:float,outer:float,c:Color,n:=112)->void:
	var o:=Vector3(0.,y,66.)
	for j in n:
		var u:=_rad(TAU*j/n)
		var v:=_rad(TAU*(j+1)/n)
		_skin_quad(o+u*inner,o+u*outer,o+v*outer,o+v*inner,c)

func _inlays()->void:
	# Fill the original 3.5m setback to the facing shops. West/east and the
	# north approach keep the old sidewalk elevations at their thresholds.
	for j in 80:
		var a:=_rad(TAU*j/80.)
		var b:=_rad(TAU*(j+1)/80.)
		var u:=SQUARE+a*56.
		var v:=SQUARE+b*56.
		var p:=SQUARE+a*59.77-UP*.158
		var q:=SQUARE+b*59.77-UP*.158
		stone._quad(u,p,q,v,UP,1.,Vector2(.97,.68))
	for spec in [[10.26,.25,BRONZE],[11.14,.43,TILE_BLUE],[19.5,.22,BRONZE],[34.7,.21,PEWTER],[45.2,.22,BRONZE],[54.3,.40,TILE_BLUE]]:
		_band(16.285,spec[0]-.5*spec[1],spec[0]+.5*spec[1],spec[2],160)
	_band(16.281,18.71,18.92,PEWTER)
	for j in 32:
		var a:=TAU*j/32.
		var u:=_rad(a)
		var t:=u.cross(UP)
		var p:=SQUARE+UP*.034
		var r:=18.48 if j%4==0 else (16.88 if j%2==0 else 14.40)
		var base:=p+u*11.45
		var left:=p+u*12.12+t*.74
		var right:=p+u*12.12-t*.74
		_skin_tri(base,p+u*r,left,TILE_BLUE if j%2==0 else BRONZE)
		_skin_tri(base,p+u*r,right,PEWTER if j%2==0 else SHELL)
		if j%2==0:
			var o:=p+u*40.31
			_skin_quad(o-u*1.1,o+t*.51,o+u*1.1,o-t*.51,BRONZE)
			for z in [Vector2(19.75,34.51),Vector2(34.96,39.14),Vector2(41.48,44.98),Vector2(45.40,54.)]:
				_rim(Vector2(u.x*z.x,66.+u.z*z.x),Vector2(u.x*z.y,66.+u.z*z.y),16.285,.12,SHADOWSTONE)
	# Original 20 m NC road, with two broad flanking footways. No objects or
	# new colliders in the corridor. A distinct wind rose marks the side street.
	stone.path(-49.25,21.75,16.081,19.5,26.5,1.05,.69) # clock apron below plaza curb
	# Aged local glazing: the original R314 path was washed out at grazing
	# noon angles here. Keep the paving joints and the same world elevation.
	for course in [[-10.,-8.87,.88],[-8.87,-6.55,.98],[-6.55,6.55,.942],[6.55,8.87,.98],[8.87,10.,.88]]:
		var a:=Vector3(course[0],16.145,10.)
		var b:=Vector3(course[0],16.145,-81.)
		var extent:=Vector3.RIGHT*float(course[1]-course[0])
		stone._quad(a,b,b+extent,a+extent,UP,1.,Vector2(1.37,.88),course[2],course[2])
	for side in [-1.,1.]:
		var x:float=side*10.
		var p:float=side*13.68
		stone._quad(Vector3(x,16.145,10.),Vector3(x,16.145,-81.),Vector3(p,16.102,-81.),Vector3(p,16.102,10.),UP,0.,Vector2(1.08,.67))
		for spec in [[9.74,.34,TILE_BLUE],[8.87,.12,BRONZE],[6.55,.15,SHADOWSTONE]]:
			var sx:float=side*spec[0]
			for sect in [[9.8,-42.],[-54.8,-80.9]]:
				_rim(Vector2(sx,sect[0]),Vector2(sx,sect[1]),16.168,spec[1],spec[2])
		for z in [-9.,-29.,-66.,-76.5]:
			var o:=Vector3(side*8.054,16.169,z)
			_skin_quad(o-Vector3.RIGHT*.38,o+Vector3.BACK*.76,o+Vector3.RIGHT*.38,o-Vector3.BACK*.76,TILE_BLUE)
	_rosette(0.,-48.,16.174,3.84,12,TILE_BLUE,SHADOWSTONE)

func _water(level:float,r:float,impact:float,phase:float,label:String)->void:
	# All bowls are opaque from the footpath. Keep only the wet surface; do
	# not draw a hidden second lid, bottom or skirt through the stone vessel.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(UP)
	for j in 72:
		surface.add_vertex(UP*.009)
		surface.add_vertex(_rad(TAU*j/72.)*r+UP*.009)
		surface.add_vertex(_rad(TAU*(j+1)/72.)*r+UP*.009)
	var disk:=surface.commit()
	var wet:=ShaderMaterial.new()
	wet.shader=preload("res://r315_spring.gdshader")
	wet.set_shader_parameter("impact",impact)
	wet.set_shader_parameter("phase",phase)
	var obj:=MeshInstance3D.new()
	obj.name=label
	obj.mesh=disk
	obj.material_override=wet
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.position=Vector3(0.,level,66.)
	m.add_child(obj)

func _stream(axis:Vector3,y0:float,r0:float,y1:float,r1:float,arc:float,radius:float)->void:
	var right:=axis.cross(UP)
	var a:=Vector3(0.,y0,66.)+axis*r0
	var b:=Vector3(0.,y1,66.)+axis*r1
	var p:=a
	var prev:=radius*.60
	for k in 16:
		var t:float=(k+1)/16.
		var q:=a.lerp(b,t)+UP*(arc*4.*t*(1.-t))
		var w:=radius*(.6+.43*t+.28*t*t)
		var across:=right if r0>.01 else axis
		for v in [[p-across*prev,0.,k/16.],[p+across*prev,1.,k/16.],[q+across*w,1.,t],[p-across*prev,0.,k/16.],[q+across*w,1.,t],[q-across*w,0.,t]]:
			jets.set_normal(UP)
			jets.set_uv(Vector2(v[1],v[2]))
			jets.add_vertex(v[0])
		p=q
		prev=w

# The white lip is always seen at a grazing angle. Join only its horizontal
# faces to the existing non-self-shadowing inlay, leaving vertical shading.
func _coping(p:Vector3,yaw:float,stone_color:Color)->void:
	var ring:Array[Vector3]=[]
	var frame:=Basis(UP,yaw)
	for sign_pair in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
		ring.append(p+frame*Vector3(.8235*sign_pair.x,.0925,.489*sign_pair.y))
	_skin_quad(ring[0],ring[1],ring[2],ring[3],m._shade(stone_color,1.035))
	var drop:=UP*.185
	for j in 4:
		var a:=ring[j]
		var b:=ring[(j+1)%4]
		m._quad(a-drop,b-drop,b,a,m._shade(stone_color,.94 if j%2 else 1.),false)
	m._quad(ring[3]-drop,ring[2]-drop,ring[1]-drop,ring[0]-drop,m._shade(stone_color,.8),false)

func _spring()->void:
	# Each fall lands on a shader ripple on the tier below.
	_water(17.094,8.87,7.14,.11,"R315_Basin")
	_water(19.797,3.90,3.07,.37,"R315_Bowl")
	_water(21.356,1.78,1.22,.11,"R315_Crown")
	for spec in [[16.278,9.57,9.58,.177,SHADOWSTONE],[16.46,9.57,9.74,.136,CHALK],[16.637,9.49,9.54,.105,BRONZE],[16.877,9.57,9.5,.101,WARM_SLATE],[17.192,1.92,2.17,.21,CHALK],[17.39,2.1,1.91,.158,BRONZE],[18.92,1.58,2.19,.266,SHADOWSTONE],[19.144,2.24,3.81,.29,SHELL],[19.596,4.16,4.31,.10,BRONZE],[19.71,4.30,4.32,.142,CHALK],[19.8,.94,.71,.19,BRONZE],[20.84,.63,1.62,.28,CHALK],[21.26,1.96,2.,.115,BRONZE],[21.36,.38,.231,.34,BRONZE]]:
		_cyl(0.,spec[0],66.,spec[1],spec[2],spec[3],spec[4],48,false)
	# Radial arched crown, grooved cope and fluted pedestal.
	for j in 36:
		var a:=TAU*(j+.5)/36.
		var u:=_rad(a)
		var p:=Vector3(0.,17.114,66.)+u*9.267
		m.box(p,Vector3(1.60,.426,.886),SHELL,-a-PI*.5,false)
		_coping(p+UP*.256,-a-PI*.5,BONE if j%3 else CHALK)
		if j%3==0:
			var h:=p+u*.456
			_segment(h-UP*.18,h+UP*.19,.108,BRONZE)
			_segment(h+u*.092-UP*.107,h+u*.092+UP*.105,.067,JADE)
		if j%2==0:
			_segment(Vector3(0.,17.5,66.)+u*1.87,Vector3(0.,19.08,66.)+u*1.65,.105,CHALK)
	jets=SurfaceTool.new()
	jets.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		var u:=_rad(.11+TAU*j/12.)
		var v:=_rad(.37+TAU*j/12.)
		_stream(u,19.842,4.175,17.08,7.14,1.019,.157)
		_stream(v,21.392,1.88,19.789,3.07,.59,.109)
		_stream(u,21.647,.12,21.34,1.22,1.75 if j%2 else 2.33,.091)
		var p:=Vector3(0.,19.819,66.)+u*4.247
		_segment(p-u*.24,p+u*.17,.103,BRONZE)
	var obj:=MeshInstance3D.new()
	obj.name="R315_Water_Spills"
	obj.mesh=jets.commit()
	var clear:=ShaderMaterial.new()
	clear.shader=preload("res://r315_spill.gdshader")
	obj.material_override=clear
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(obj)
	jets=null

func _trim_panel(o:Vector3,u:Vector3,w:float,h:float,d:float,c:Color)->void:
	m.box(o,Vector3(w,h,d),c,-atan2(u.z,u.x),false)

func _archlight(o:Vector3,u:Vector3,r:float,h:float,rise:float,frame:Color,glass:Color,fan:bool)->void:
	var n:=u.cross(UP)
	var head:=o+UP*h
	_trim_panel(o+UP*h*.5,u,r*2.,h,.067,glass)
	for sign_x in [-1.,1.]:
		_trim_panel(o+UP*h*.5+u*(r+.078)*sign_x+n*.057,u,.16,h,.178,frame)
	_trim_panel(o+n*.077,u,2.*r+.52,.134,.33,frame)
	_trim_panel(head+n*.04,u,r*2.+.39,.095,.17,frame)
	_trim_panel(o+UP*(h*.5)+n*.06,u,.057,h,.084,frame)
	var p:=head+u*r
	for k in 10:
		var angle:=PI*(k+1)/10.
		var q:=head+u*(cos(angle)*r)+UP*(sin(angle)*rise)
		m.add_tri(head,p,q,glass,false)
		var a:=p+n*.063
		var b:=q+n*.063
		_face(a,b,head+(q-head)*1.14+n*.063,head+(p-head)*1.14+n*.063,frame,false)
		if fan and k in [2,4,6]:_segment(head+n*.08,b,.035,PALE_GOLD)
		p=q

func _clock()->void:
	var o:=CLOCK+UP*clock_y
	# The original clock's 13.2m footprint and 37.75m crown are unchanged.
	for spec in [[.45,13.62,.82,SHADOWSTONE],[3.52,13.67,.19,CHALK],[13.93,13.74,.28,CHALK],[22.64,13.83,.24,BRONZE],[23.93,14.,.23,CHALK],[28.76,10.89,.33,CHALK],[29.04,11.18,.24,DIAL]]:
		_box(o.x,clock_y+spec[0]-.5*spec[2],o.z,spec[1],spec[2],spec[1],spec[3],false)
	for j in 4:
		var n:=_rad(PI*.5*j)
		var u:=UP.cross(n)
		var face:=o+n*6.71
		for side in [-1.,1.]:
			_trim_panel(face+u*6.02*side+UP*11.94,u,.805,23.84,.45,CHALK)
			_trim_panel(face+u*5.49*side+UP*11.62,u,.184,21.78,.31,BRONZE)
			_archlight(face+u*3.602*side+UP*4.18,u,.678,5.,.94,CHALK,ZINC,true)
			for x in [1.43,3.86]:
				_archlight(face+u*x*side+UP*15.36,u,.9,5.09,1.13,CHALK,DIAL,true)
			for k in 3:
				_trim_panel(face+u*3.602*side+UP*(5.42+k*1.41)+n*.063,u,1.30,.07,.14,CHALK)
		var portal:=face+n*.245
		_archlight(portal+UP*.13,u,1.758,4.28,1.58,SHELL,WALNUT,true)
		for sign_x in [-1.,1.]:
			for k in 4:
				_trim_panel(portal+UP*(.74+k*1.03)+u*.87*sign_x+n*.063,u,1.35,.805,.078,Color("645150"))
		# A tapered hanging cloth carries the same north star as the pavement.
		var base:=face+n*.32+UP*12.81
		_segment(base-u*1.51,base+u*1.51,.092,BRONZE)
		for s in [-1.,1.]:
			_trim_panel(o+n*5.147+u*4.56*s+UP*26.455,u,.555,4.85,.55,CHALK)
		var mid:=o+n*5.79+UP*29.148
		var peak:=o+UP*37.75
		m.add_tri(mid-u*5.79,peak,mid+u*5.79,WARM_SLATE,false)
		_segment(mid-u*5.79,peak,.072,BRONZE)
		for k in [-1.,1.]:_segment(mid+u*k*2.89,peak,.04,TILE_BLUE)
	preload("res://r318_astrarium.gd").new().fit(m,o)
	_cyl(o.x,clock_y+36.48,o.z,.72,.025,1.27,PALE_GOLD,8,false)

func _canopy(o:Vector3,u:Vector3,w:float,c:Color)->void:
	var n:=u.cross(UP)
	var p:=o-u*w*.5
	var pieces:=maxi(9,roundi(w/.46))
	for k in pieces:
		var q:=o+u*w*((k+1.)/pieces-.5)
		var a:=p+n*1.36-UP*.682
		var b:=q+n*1.36-UP*.682
		var cloth:=c if k%2==0 else CHALK
		_face(p,q,b,a,cloth,false)
		_face(a,b,b-UP*.21,a-UP*.21,cloth.darkened(.062),false)
		m.add_tri(a-UP*.21,b-UP*.21,(a+b)*.5-UP*.313,cloth,false)
		p=q
	for sign_x in [-1.,1.]:
		var a:Vector3=o+u*(w*.5-.087)*sign_x
		_segment(a-UP*1.152,a+n*1.30-UP*.71,.041,WALNUT)

func _front(b:Dictionary,j:int,idx:int)->void:
	var poly:Array=b.polygon
	var a:Vector3=m.pos(poly[j])
	var q:Vector3=m.pos(poly[(j+1)%4])
	var w:=a.distance_to(q)
	var centre:Vector2=m.v2(b.centre)
	var base:float=m.ground(centre.x,centre.y)
	var height:=float(b.h)
	if b.kind=="east_secondary" and idx%7==0:height+=2.3
	if b.has("total_roof_height_cap_y"):height=minf(height,maxf(6.4,float(b.total_roof_height_cap_y)-base-2.7-float(idx%6)*.26))
	var u:=(q-a).normalized()
	var n:=u.cross(UP)
	if n.dot((a+q)*.5-Vector3(centre.x,0.,centre.y))<0.:
		u=-u
		n=-n
	var o:Vector3=(a+q)*.5+n*.208+UP*base
	var c:Color=SHOP_PIGMENT[(idx*5+j)%6]
	var frame:Color=[SHELL,CHALK,SHADOWSTONE][idx%3]
	_trim_panel(o+UP*.29,u,w-.097,.525,.269,SHADOWSTONE)
	_trim_panel(o+UP*4.282,u,w-.036,.266,.446,CHALK)
	_trim_panel(o+UP*(height-.332),u,w,.274,.478,SHELL)
	_trim_panel(o+UP*(height-.122),u,w+.03,.153,.50,TILE_BLUE)
	var bays:=maxi(2,roundi(w/3.59))
	var cell_w:=w/bays
	var levels:=maxi(1,floori((height-4.37)/3.07))
	var storey:=(height-4.37)/levels
	for k in bays:
		var point:=o+u*((k+.5)*cell_w-w*.5)
		var lower:=point+UP*.218
		_archlight(lower,u,minf(1.28,cell_w*.367),2.139,1.016,CHALK,WALNUT if k==idx%bays else DIAL,true)
		if k!=idx%bays:
			for h in 3:
				_trim_panel(lower+n*.103+UP*(.53+.495*h),u,minf(2.54,cell_w*.73),.068,.109,BRONZE)
		else:
			_trim_panel(lower+n*.135+UP*.86,u,.114,1.65,.112,PALE_GOLD)
		for row in levels:
			var v:=point+UP*(4.37+storey*(row+.488))
			var glass:=ZINC if (idx+k+row)%4==0 else DIAL
			_trim_panel(v,u,1.344,1.992,.221,frame)
			_trim_panel(v+n*.117,u,1.041,1.705,.057,glass)
			_trim_panel(v+n*.151,u,.065,1.735,.033,SHELL)
			_trim_panel(v+n*.151+UP*.251,u,1.09,.059,.038,SHELL)
			_trim_panel(v+n*.047-UP*1.05,u,1.577,.159,.458,CHALK)
			if row==0 and idx%3!=1:
				_trim_panel(v+n*.254-UP*.883,u,1.227,.257,.349,WALNUT)
				for fl in 6:
					var dotp:=v+n*.29+UP*(-.716+.045*(fl%2))+u*(fl*.205-.505)
					_trim_panel(dotp,u,.192,.19,.179,HEDGE[fl%3])
					_petal(dotp.x,dotp.y+.093,dotp.z,.129,BLOOM[(idx+fl%3)%5])
	if idx in [1,34] and j!=0:
		arcade.u=u
		arcade.n=n
		arcade.canvas12(o,w,Color("32675f") if idx==34 else Color("994457"))
	elif idx%3!=0 or j!=0:
		_canopy(o+n*.08+UP*4.155,u,w-.62,c)
	else:
		_trim_panel(o+n*.168+UP*3.82,u,w-.56,.604,.151,c)
		_trim_panel(o+n*.238+UP*3.82,u,w*.53,.068,.063,PALE_GOLD)
	for sign_x in [-1.,1.]:
		_trim_panel(o+u*(w*.5-.159)*sign_x+UP*2.152,u,.26,4.32,.445,SHELL)
		_trim_panel(o+u*(w*.5-.183)*sign_x+UP*(height*.5+2.16),u,.25,height-4.4,.201,frame)
	# Wall-mounted fixture only; no loose street furniture in flight or walk paths.
	if idx%2==0:
		var hook:=o+u*(w*.5-.46)+n*.20+UP*5.61
		_segment(hook,hook+n*1.00,.052,BRONZE)
		_segment(hook-UP*.54,hook+n*.77,.044,BRONZE)
		var lamp:=hook+n*.903-UP*.515
		_segment(lamp,hook+n*.903,.042,INK)
		_cyl(lamp.x,lamp.y-.213,lamp.z,.145,.264,.368,Color("88b4a0"),8,false)
		_cyl(lamp.x,lamp.y+.147,lamp.z,.297,.06,.195,BRONZE,8,false)
		_cyl(lamp.x,lamp.y-.279,lamp.z,.06,.20,.102,BRONZE,8,false)
	if idx in [1,2,3,32,33,34]:arcade.shop(o,u,w,height,idx,j)
	elif idx>=4 and idx<=31:
		fronts13.ring13(o,u,w,height,idx,j)
	face_count+=1

func _facades(data:Dictionary)->void:
	fronts13.mat=arcade.mat
	for b in data.parcels:
		var idx:=int(String(b.id).substr(1))
		if idx==35:
			var a:Vector3=m.pos(b.polygon[3])
			var c:Vector3=m.pos(b.polygon[0])
			var axis:=(c-a).normalized()
			if axis.cross(UP).x>0.:axis=-axis
			var base:float=m.ground(b.centre[0],b.centre[1])
			arcade.endwall((a+c)*.5+UP*base,axis,a.distance_to(c))
		if b.kind=="plaza_row":
			_front(b,0,idx)
			shop_count+=1
			if idx in [7,19,22,25,34]:_front(b,1,idx)
			if idx in [1,8,20,23,26]:_front(b,3,idx)
			if idx in [10,17,24,31]:fronts13.commit13(m,"ArcadeTrim%02d"%idx,172.,false)
		elif idx in [433,435,518,520,848,857]:
			var nearest:=0
			var minx:=INF
			for j in 4:
				var x:=absf(float(b.polygon[j][0])+float(b.polygon[(j+1)%4][0]))
				if x<minx:
					minx=x
					nearest=j
			_front(b,nearest,idx)
			if idx in [433,435,518,520,848,857]:
				var south:=0
				var maxz:=-INF
				for k in 4:
					var z:=float(b.polygon[k][1])+float(b.polygon[(k+1)%4][1])
					if z>maxz:
						maxz=z
						south=k
				if south!=nearest:_front(b,south,idx)

func finish(data:Dictionary)->void:
	_inlays()
	_clock()
	_spring()
	_facades(data)
	arcade.flush(m)
	stone.finish(m,"R315_PiazzaStone")
	var metal:=StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo=true
	metal.cull_mode=BaseMaterial3D.CULL_DISABLED
	metal.roughness=.96
	metal.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var fillet:=MeshInstance3D.new()
	fillet.name="R315_FloorInlay"
	fillet.mesh=_floor_mesh.commit()
	fillet.material_override=metal
	fillet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(fillet)
	_floor_mesh=null
	m.stats["r315_plaza"]={"plaza_fronts":shop_count,"facade_edges":face_count,"dials":4,"spring_jets":36,"walk_width":20.,"clock_crown":clock_y+37.75}
	m=null


