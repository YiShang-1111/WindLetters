extends Node3D
## R3.21 • Old southwest arcades and the shutter-makers' passage.
## Decorative batches only: no floor/solid registration, no added staircase.
const STONE:=preload("res://r321_bridge_stone.gdshader")
const BONE:=Color("eddfbc")
const CUT:=Color("d4c2a4")
const ROSE:=Color("bd9d7e")
const ASH:=Color("918675")
const INK:=Color("364653")
const TEAL:=Color("45746e")
const LAPIS:=Color("374d79")
const MID:=Color("54728a")
const BRASS:=Color("d29a48")
const GOLD:=Color("f5cf7b")
const WOOD:=Color("78523a")
const IRON:=Color("484454")
const HONEY:=Color("c78a4b")
const RED:=Color("97434b")
const GLASS:=Color("526d82")
const A:=Vector3(-422.108,0.,189.556)
const B:=Vector3(-180.8,0.,83.08)
const CREST:=Vector3(-434.94416,0.,202.16682)
const JOINT:=Vector3(-421.37044,0.,196.65265)
const TOWER:=Vector3(-442.72801283,0.,190.53650054)
const POSTS:=[0.,15.95,35.95,52.45,73.45,115.95]
var xaxis:=Vector3.RIGHT
var zaxis:=Vector3.BACK
var pivot:=Vector3.ZERO
var vtx:=PackedVector3Array()
var nrm:=PackedVector3Array()
var col:=PackedColorArray()
var uv:=PackedVector2Array()
var uv2:=PackedVector2Array()
var mat:ShaderMaterial
var world:Node
var town:Node3D
var wind:=0.
var triangles:=0
var sem:float=0.
func build(game:Node)->void:
	name="R321_SouthwestArcades"
	world=game
	town=game.v7_wonders
	mat=ShaderMaterial.new()
	mat.shader=STONE
	_viaduct()
	_flush("WestFiveBays",415.)
	_crest()
	_flush("WallLanding",310.)
	_lane()
	_flush("ShutterMakers",209.)
	town.stats["r321_bridge"]={"bays":5,"deck_y":42.,"connection":CREST+Vector3.UP*42.,"street":"W9","fronts":10,"triangles":triangles}
func _physics_process(dt:float)->void:
	if not is_instance_valid(world) or not world.is_physics_processing() or not world.started:return
	if not world._can_walk():return
	if Vector2(world.pos.x+384.,world.pos.z-171.).length_squared()>181000.:return
	mat.set_shader_parameter("street_air",world.air_field.wave)
	wind+=dt*1.715
	mat.set_shader_parameter("wind",wind)
	mat.set_shader_parameter("sunset",clampf(world.night_mix+.63*world.dusk_mix,0.,1.))
func _flush(title:String,reach:float)->void:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vtx
	a[Mesh.ARRAY_NORMAL]=nrm
	a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,mat)
	var view:=MeshInstance3D.new()
	view.name=title
	view.mesh=m
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end=reach
	add_child(view)
	triangles+=vtx.size()/3
	vtx=PackedVector3Array();nrm=PackedVector3Array();col=PackedColorArray()
	uv=PackedVector2Array();uv2=PackedVector2Array()
func _frame(o:Vector3,d:Vector3)->void:
	pivot=o
	xaxis=Vector3(d.x,0.,d.z).normalized()
	zaxis=Vector3(-xaxis.z,0.,xaxis.x)
func _p(a:Vector3)->Vector3:return pivot+a.x*xaxis+Vector3.UP*a.y+a.z*zaxis
func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color,k:=0.)->void:
	var n:=(c-a).cross(b-a).normalized()
	if n.length_squared()<.5:return
	var normal:=n.x*xaxis+n.y*Vector3.UP+n.z*zaxis
	for u:Vector3 in [a,b,c]:
		vtx.append(_p(u))
		nrm.append(normal)
		col.append(tint)
		uv.append(Vector2(k,clampf((31.1-u.y)/7.,0.,1.) if k==6. else sem))
		uv2.append(Vector2(u.x,u.z) if absf(n.y)>.65 else Vector2(u.z if absf(n.x)>.71 else u.x,u.y))
func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,k:=0.)->void:
	_tri(a,b,c,tint,k)
	_tri(a,c,d,tint,k)
func _block(hub:Vector3,u:Vector3,v:Vector3,t:Vector3,color:Color,k:=0.)->void:
	_q(hub-u-v-t,hub-u-v+t,hub-u+v+t,hub-u+v-t,color,k)
	_q(hub+u-v-t,hub+u+v-t,hub+u+v+t,hub+u-v+t,color,k)
	_q(hub-u-v-t,hub+u-v-t,hub+u-v+t,hub-u-v+t,color.darkened(.14),k)
	_q(hub-u+v-t,hub-u+v+t,hub+u+v+t,hub+u+v-t,color.lightened(.05),k)
	_q(hub-u-v-t,hub-u+v-t,hub+u+v-t,hub+u-v-t,color,k)
	_q(hub-u-v+t,hub+u-v+t,hub+u+v+t,hub-u+v+t,color,k)
func _box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,k:=0.)->void:
	_block(Vector3(x,y,z),Vector3.RIGHT*w*.5,Vector3.UP*h*.5,Vector3.BACK*d*.5,c,k)
func _face(x:float,y:float,z:float,w:float,h:float,c:Color,k:=0.)->void:
	_q(Vector3(x-w*.5,y-h*.5,z),Vector3(x-w*.5,y+h*.5,z),Vector3(x+w*.5,y+h*.5,z),Vector3(x+w*.5,y-h*.5,z),c,k)
func _pave(x:float,z:float,b:float,d:float,y:float,c:Color,k:=2.)->void:
	_q(Vector3(x,y,z),Vector3(x,y,d),Vector3(b,y,d),Vector3(b,y,z),c,k)
func _ray(t:float,flat:bool)->Vector3:return Vector3(cos(t),0.,sin(t)) if flat else Vector3(cos(t),sin(t),0.)
func _rose(h:Vector3,r:float,flat:bool,facing:=1.,kind:=5.)->void:
	var dz:=Vector3.UP if flat else Vector3.BACK*facing
	for i in 32:
		var s:=_ray(TAU*i/32.,flat)*r
		var t:=_ray(TAU*(i+1.)/32.,flat)*r
		_q(h+s,h+t,h+t*.935,h+s*.935,BRASS,kind)
		_q(h+s*.935,h+t*.935,h+t*.85,h+s*.85,CUT,6. if kind==6. else 0.)
		_q(h+s*.85,h+t*.85,h+t*.792,h+s*.792,GOLD,kind)
		_tri(h,h+s*.792,h+t*.792,LAPIS,6. if kind==6. else 0.)
	for i in 8:
		var a:=i*TAU/8.
		var t:=h+dz*.007
		var tip:=t+_ray(a,flat)*r*(.98 if i%2==0 else .613)
		_tri(t,tip,t+_ray(a-.393,flat)*r*.261,HONEY,kind)
		_tri(t,tip,t+_ray(a+.393,flat)*r*.261,GOLD,kind)
func _lamp(x:float,y:float,z:float,h:float)->void:
	_box(x,y+h*.5,z,.114,h,.114,INK)
	_box(x,y+.093,z,.241,.186,.241,BRASS,5.)
	_box(x,y+h-.024,z,.371,.098,.371,IRON)
	_box(x,y+h+.234,z,.287,.437,.287,GOLD,9.)
	for i in [-1.,1.]:
		for j in [-1.,1.]:_box(x+.139*i,y+h+.23,z+.139*j,.033,.469,.033,INK)
	_box(x,y+h+.473,z,.407,.055,.407,BRASS,5.)
	for j in 4:
		var p:=Vector3(x,y+h+.494,z)
		_tri(p+_ray(j*PI*.5+.785,true)*.332,p+_ray((j+1)*PI*.5+.785,true)*.332,p+Vector3.UP*.227,TEAL)
	_box(x,y+h+.754,z,.064,.115,.064,GOLD,5.)
func _ribbon(x:float,z:float,f:float,tint:Color)->void:
	_box(x,31.14,z-f*.097,2.53,.091,.195,BRASS,5.)
	for j in 12:
		var v:=j/12.
		var a:=31.122-6.11*v
		var b:=a-6.11/12.
		_face(x,(a+b)*.5,z,1.933,a-b,tint,6.)
		for s in [-1.,1.]:
			_face(x+s*.842,(a+b)*.5,z+.019*f,.064,a-b,GOLD,6.)
		if j==11:
			_tri(Vector3(x-.966,b,z),Vector3(x+.966,b,z),Vector3(x,b-1.07,z),tint,6.)
			_tri(Vector3(x-.8,b,z+.021*f),Vector3(x+.8,b,z+.021*f),Vector3(x,b-.88,z+.021*f),GOLD,6.)
			_tri(Vector3(x-.66,b,z+.037*f),Vector3(x+.66,b,z+.037*f),Vector3(x,b-.714,z+.037*f),tint,6.)
	_rose(Vector3(x,29.43,z+f*.056),.656,false,f,6.)
	_face(x,27.21,z+f*.06,.072,2.4,GOLD,6.)
	for y in [26.08,27.57]:
		var p:=Vector3(x,y,z+.087*f)
		_q(p-Vector3.RIGHT*.241,p+Vector3.UP*.356,p+Vector3.RIGHT*.241,p-Vector3.UP*.356,GOLD,6.)
func _vault(l:float,r:float,drop:float,spring:float,fat:float,steps:int)->void:
	# The tessellated spring line follows the pack's sampled ellipse. Nothing
	# is strung across the opening, even at the skew W9 street crossing.
	for j in steps:
		var a:=float(j)/steps
		var b:=float(j+1)/steps
		var p:=Vector3(lerpf(l,r,a),spring+drop*sqrt(maxf(0.,4.*a*(1.-a))),0.)
		var q:=Vector3(lerpf(l,r,b),spring+drop*sqrt(maxf(0.,4.*b*(1.-b))),0.)
		var key:=absf(j+.5-steps*.5)<.74
		var c:=CUT if (j%3==1) else BONE
		var side:=Vector3((p.y-q.y),q.x-p.x,0.).normalized()
		for s in [-1.,1.]:
			var z0:Vector3=Vector3.BACK*s*(fat-.037)
			var z1:Vector3=Vector3.BACK*s*(fat+(.36 if key else .245))
			var pl:=p.lerp(q,.006)
			var pr:=p.lerp(q,.994)
			var h:=minf(1.44,42.13-maxf(p.y,q.y))
			var t0:=pl+side*h*.315+Vector3.UP*h*.665
			var t1:=pr+side*h*.315+Vector3.UP*h*.665
			_q(pl+z0,pr+z0,pr+z1,pl+z1,ASH)
			_q(pl+z1,pr+z1,t1+z1,t0+z1,BRASS if key else c)
			_q(t0+z1,t1+z1,t1+z0,t0+z0,CUT)
			_q(t0+z1,t0+z0,pl+z0,pl+z1,ASH)
			_q(pr+z1,pr+z0,t1+z0,t1+z1,ASH)
			_q(t0+z1,t1+z1,t1+z1+Vector3.UP*.11,t0+z1+Vector3.UP*.11,ROSE)
		var down:=Vector3.DOWN*.028
		var span:=Vector3.BACK*fat
		_q(p-span+down,q-span+down,q+span+down,p+span+down,ASH if j%3 else ROSE)
		for s in [-1.,1.]:
			var o:Vector3=span*s*.695+Vector3.DOWN*.05
			_q(p+o,q+o,q+o+Vector3.BACK*s*.14,p+o+Vector3.BACK*s*.14,BONE)
func _viaduct()->void:
	_frame(A,B-A)
	for j in 5:
		var left:float=POSTS[j]+1.0105
		var right:float=POSTS[j+1]-1.0105
		_vault(left,right,7.90,32.9,2.3125,maxi(14,ceili((right-left)/1.1)))
	for j in POSTS.size():
		var x:float=POSTS[j]
		var p:=_p(Vector3(x,0.,0.))
		var foot:float=maxf(-.4,town.ground(p.x,p.z)-.08)
		var depth:=1.5 if j==0 else 1.75
		for s in [-1.,1.]:
			var a:float=depth*s
			_face(x,(foot+32.9)*.5,a+s*.068,2.132,32.9-foot,Color("c8b59b"),1.)
			for e in [-1.,1.]:
				_box(x+e*.918,(foot+32.8)*.5,a+s*.062,.224,32.8-foot,.196,BONE)
			_box(x,32.14,a+s*.136,2.51,.35,.73,ASH)
			_box(x,32.49,a+s*.207,2.69,.36,1.0,ROSE)
			_box(x,32.84,a+s*.266,2.913,.277,1.208,BONE)
			# The thin piers are widened up to the vault face by stone shoulders.
			_box(x,36.945,s*(depth+2.329)*.5,2.10,8.114,2.34-depth,CUT,1.)
			for side in [-1.,1.]:
				_box(x+side*.90,36.78,s*2.35,.193,7.76,.21,BONE)
			_box(x,40.534,s*2.38,2.53,.317,.39,ROSE)
			_box(x,40.783,s*2.407,2.75,.202,.536,BONE)
			_rose(Vector3(x,37.42,s*2.411),.84,false,s)
			for k in 2:
				_box(x,33.84+k*.339,s*2.392,.882-.213*k,.143,.101,ROSE)
			if j in [1,3,4]:_ribbon(x,s*(depth+.31),s,RED if j==3 else LAPIS)
		for side in [-1.,1.]:
			_q(Vector3(x+side*1.093,foot,-depth),Vector3(x+side*1.093,32.396,-depth),Vector3(x+side*1.093,32.396,depth),Vector3(x+side*1.093,foot,depth),CUT,1.)
	# Deck stones are a single receiver over the unchanged Y=42 walk mesh.
	_pave(.012,-3.1,116.,3.1,42.019,Color("dacaaa"))
	for s in [-1.,1.]:
		_box(58.,41.47,s*3.142,116.,.725,.115,Color("c6b392"),1.)
		_box(58.,41.93,s*3.147,116.,.145,.24,BONE)
		_pave(.04,2.253*s,115.93,2.573*s,42.028,MID,0.)
		_pave(.04,2.342*s,115.93,2.422*s,42.032,GOLD,5.)
		_face(59.4,42.395,s*2.723,105.71,.729,CUT,1.)
		_box(59.4,42.692,s*2.71,105.71,.071,.079,BRASS,5.)
		for j in [4,10,16,22,28,34]:
			var p:float=(j+.5)*(B-A).length()/80.
			_box(p,43.167,s*2.935,.46,.232,.456,TEAL)
			_lamp(p,43.25,s*2.935,1.044)
	for x in [8.2,35.95,73.45]:
		_rose(Vector3(x,42.027,0.),1.625,true)
func _rail()->void:
	# Decoration follows the original stair trace, which remains an optional
	# way down, beside (not in place of) the direct wall-height connection.
	var c:=Vector3(-426.682,0.,191.574)
	var points:Array=[]
	for d in town.stats.get("arcade_crossings",[]):
		if d.id=="SW":points=d.access[0].trace_builtin
	for j in range(points.size()-1):
		var a:Vector3=points[j]
		var b:Vector3=points[j+1]
		if Vector2(a.x-b.x,a.z-b.z).length()<5.56 or a.x> -422.:continue
		if absf(a.y-b.y)<.20:continue
		_frame(a,b-a)
		var h:=b.y-a.y
		var mid:=a.lerp(b,.5)-c
		var side:=signf(mid.dot(zaxis))
		var t:=Vector3(2.8,h*.5,0.)
		var r:=Vector3(2.816,h*.5,0.)
		var z:=Vector3.BACK*side
		_block(t+z*1.028-Vector3.UP*.107,r,Vector3.UP*.193,z*.079,WOOD,3.)
		_block(t+z*1.082+Vector3.UP*.04,r,Vector3.UP*.048,z*.066,CUT)
		_block(t+z*1.015+Vector3.UP*.487,r,Vector3.UP*.042,z*.064,BRASS,5.)
		for f in [.11,.29,.45,.616,.78,.94]:
			_box(5.6*f,h*f+.25,side*1.015,.046,.54,.064,INK)
	_frame(c,Vector3(cos(deg_to_rad(-24.)),0.,sin(deg_to_rad(-24.))))
	for a in [-1.,1.]:
		for b in [-1.,1.]:
			for h in [11.,19.,27.,35.,41.875]:
				_box(a*3.408,h,b*3.408,.637,.175,.637,ROSE)
				_box(a*3.408,h+.117,b*3.408,.728,.092,.728,BONE)
	# Small skins on the visible upper wall bays, never above the crest.
	for i in range(96,108):
		var theta:=TAU*i/245.
		var beta:=TAU*(i+1)/245.
		var a:=Vector3(500.*cos(theta),0.,410.*sin(theta))
		var b:=Vector3(500.*cos(beta),0.,410.*sin(beta))
		var p:=a.lerp(b,.5)
		var l:=a.distance_to(b)
		var foot:float=maxf(3.5,town.ground(p.x,p.z))+16.50
		var ha:float=town._r33.top(Vector2(a.x,a.z))-.63
		var hb:float=town._r33.top(Vector2(b.x,b.z))-.63
		if minf(ha,hb)<foot+2.:continue
		_frame(p,b-a)
		var r:=l*.5
		_q(Vector3(-r,foot,4.005),Vector3(-r,ha,4.005),Vector3(r,hb,4.005),Vector3(r,foot,4.005),Color("c6b698"),1.)
		_block(Vector3(0.,(ha+hb)*.5,4.03),Vector3(r,(hb-ha)*.5,0.),Vector3.UP*.139,Vector3.BACK*.101,BONE)
		_box(0.,foot+.316,4.013,l,.244,.259,ASH)
		if minf(ha,hb)>foot+7.:
			for x in [-2.48,0.,2.48]:
				_window(x,foot+3.5,4.052,.72,2.805,ASH,false)
func _crest()->void:
	_rail()
	_frame(JOINT,CREST-JOINT)
	var l:=CREST.distance_to(JOINT)
	_vault(0.,l,5.90,34.85,1.843,28)
	_pave(.067,-2.4,l,2.4,42.021,Color("d4c6a9"))
	for s in [-1.,1.]:
		_pave(.15,1.64*s,l-.09,1.81*s,42.029,MID,0.)
		_pave(.15,1.69*s,l-.09,1.74*s,42.033,GOLD,5.)
		_box(l*.5,41.60,s*2.567,l,.32,.114,CUT,1.)
		_box(l*.5,41.91,s*2.575,l,.114,.183,BONE)
		_lamp(l*.5-2.,42.751,2.225*s,1.05)
		_lamp(1.91,42.751,2.225*s,1.05)
		for i in 2:
			var x:=l*(.045 if i==0 else .955)
			_box(x,34.46,s*1.807,2.12,.61,.39,ROSE)
			_box(x,34.813,s*1.81,2.39,.222,.64,BONE)
			if i==0:
				_face(x,21.1,s*1.873,1.896,26.,CUT,1.)
				_rose(Vector3(x,37.79,s*2.052),.813,false,s)
	_rose(Vector3(l-.946,42.032,.0),1.556,true)
	var v:=Vector3(-421.72488,0.,193.47686)
	_frame(v,JOINT-v)
	_pave(.022,-1.306,v.distance_to(JOINT)-.013,1.306,42.026,CUT)
	_frame(TOWER,B-A)
	_rose(Vector3(0.,42.025,0.),3.552,true)
	# Tangential window bays follow the actual twenty-sided drum.
	for i in 20:
		var r:float=(i+.5)*TAU/20.
		var dir:=Vector3(cos(r),0.,sin(r))
		var p:=TOWER+dir*7.544
		_frame(p,Vector3(dir.z,0.,-dir.x))
		_face(0.,24.2,.101,2.362,34.,CUT,1.)
		_box(0.,40.835,.125,2.46,.34,.385,ASH)
		_box(0.,41.126,.147,2.522,.226,.419,BONE)
		_box(0.,41.361,.16,2.535,.218,.471,ROSE)
		for k in 3:
			var y:=14.64+k*9.7
			_box(0.,y-.94,.141,2.462,.156,.193,ASH)
			_box(0.,y-.78,.153,2.542,.192,.233,BONE)
			_window(0.,y+1.16,.174,.916,3.285,TEAL,false)
		if i%2==0:_rose(Vector3(0.,39.28,.22),.537,false)
func _window(x:float,y:float,z:float,w:float,h:float,tint:Color,shutters:bool)->void:
	_face(x,y,z,w+.172,h+.18,BONE)
	_face(x,y,z+.038,w,h,INK)
	sem=.31+.32*absf(sin(y*.96+pivot.z*8.+x))
	_face(x,y,z+.064,w-.168,h-.18,GLASS,4.)
	sem=0.
	var u:=Vector3(x,y+h*.50,z+.005)
	for i in 8:
		var a:=_ray(i*PI/8.,false)
		var b:=_ray((i+1.)*PI/8.,false)
		_tri(u,u+a*w*.456,u+b*w*.456,INK)
		_q(u+a*w*.46,u+b*w*.46,u+b*(w*.5+.086),u+a*(w*.5+.086),BONE)
	_face(x,y,z+.078,.061,h-.043,BONE)
	_face(x,y+h*.154,z+.082,w-.026,.076,BONE)
	_box(x,y-h*.5-.032,z+.018,w+.365,.16,.274,ROSE)
	if shutters:
		for a in [-1.,1.]:
			var p:float=x+a*w*.839
			_box(p,y,z,w*.414,h,.102,tint,3.)
			for s in [-1.,1.]:_face(p,y+s*h*.342,z+.066,w*.414,.089,WOOD)
func _house(plot:Dictionary,id:int,edge:int,gable:=false)->void:
	var q:Array=plot.polygon
	var a:=Vector3(q[edge][0],0.,q[edge][1])
	var b:=Vector3(q[(edge+1)%4][0],0.,q[(edge+1)%4][1])
	var y:float=town.ground(plot.centre[0],plot.centre[1])
	var h:float=plot.h
	var w:=a.distance_to(b)
	_frame((a+b)*.5+Vector3.UP*y,a-b)
	var hue:Color=[TEAL,RED,LAPIS,WOOD,Color("577782")][id%5]
	var plaster:Color=[Color("e5c89e"),Color("f5dfb4"),Color("d6c6b9"),Color("c6cca9")][id%4]
	var z:=.158 if not gable else .036
	# Front plane just beyond the base window row; the original sill is integrated.
	_face(0.,h*.50,z,w-.04,h+.068,plaster)
	_face(0.,1.41,z+.009,w-.03,3.46,CUT,1.)
	_box(0.,.334,z+.029,w-.014,.36,.155,ASH)
	_box(0.,3.079,z+.031,w,.214,.181,WOOD,3.)
	_box(0.,3.287,z+.042,w,.113,.247,BONE)
	_box(0.,h-.18,z+.039,w,.219,.221,WOOD)
	for k in [-1.,1.]:
		_box(k*(w*.5-.122),h*.5,z+.025,.186,h,.143,WOOD,3.)
	var floors:=mini(4,floori(h/3.4))
	for lvl in range(1,floors):
		var cy:=1.95+lvl*3.25
		if cy+1.115>h:break
		for factor in ([-.265,0.,.282] if gable else [-.18,.20]):
			_window(w*factor,cy,z+.039,1.092,1.44,hue,lvl==1 or id%2==1)
		if lvl>1:_face(0.,cy-1.675,z+.049,w,.111,WOOD if id%2==0 else BONE)
	if gable:
		var t:=Vector3(0.,h+2.737+float(id%6)*.26,z+.016)
		for s in [-1.,1.]:
			var e:=Vector3((w*.5-.023)*s,h,z+.016)
			_tri(Vector3(0.,h,z+.016),t,e,plaster)
			_block((e+t)*.50+Vector3.BACK*.016,(t-e)*.497,Vector3.UP*.133,Vector3.BACK*.097,WOOD)
		_rose(Vector3(0.,h+1.239,z+.041),.842,false)
	else:
		var slope:=2.70+(id%6)*.26
		var ha:float=town.v2(q[3]).distance_to(town.v2(q[0]))*.5
		_q(Vector3(-w*.5,h+.07,-.013),Vector3(-w*.5,h+slope+.071,-ha),Vector3(w*.5,h+slope+.071,-ha),Vector3(w*.5,h+.07,-.013),Color("6e8779") if id%3 else Color("ad684a"),7.)
	var x:float=(1. if id%2==0 else -1.)*w*.243
	_box(x,1.296,z+.044,1.743,2.715,.136,BONE)
	_face(x,1.18,z+.122,1.443,2.587,IRON)
	_face(x,1.11,z+.14,1.261,2.327,hue,3.)
	for i in [-1.,1.]:
		_face(x+i*.294,1.611,z+.15,.488,.676,GLASS,4.)
		_face(x+i*.294,.693,z+.15,.474,.766,hue.lightened(.12))
	_box(x+.457,1.064,z+.181,.103,.133,.091,GOLD,5.)
	_box(x,2.767,z+.095,1.942,.152,.322,ROSE)
	# Rectangular shop glazing terminates under the shop valance, entirely
	# clear of the sill band. Arched residential lights begin upstairs.
	var pane:=2.723 if gable else 2.056
	_box(-x,1.902,z+.053,pane+.185,1.62,.118,BONE)
	_face(-x,1.914,z+.119,pane,1.433,IRON)
	sem=.45+float(id%3)*.112
	for j in 3:
		var cx:float=-x+(j-1)*(pane-.082)/3.
		_face(cx,1.741,z+.145,(pane-.271)/3.,1.00,GLASS,4.)
		_face(cx,2.432,z+.145,(pane-.271)/3.,.245,Color("7093a2"),4.)
	sem=0.
	_box(-x,1.142,z+.065,pane+.268,.109,.249,ROSE)
	# One shallow entrance landing and a band of irregular flagstones.
	var ground_p:=_p(Vector3(x,0.,z+.249))
	var threshold:float=town.ground(ground_p.x,ground_p.z)-y
	_box(x,threshold+.032,z+.103,1.73,.117,.413,Color("b5a38c"),1.)
	# Folded dyed awnings over the two display windows, not across the lane.
	if id%2==0 or gable:
		for j in 9:
			var c:=hue if j%2==0 else BONE
			var p:float=-x+(j-4)*.318
			_block(Vector3(p,2.858,z+.458),Vector3.RIGHT*.159,Vector3(.0,-.134,.402),Vector3.UP*.025,c)
			_face(p,2.626,z+.862,.318,.176,c)
			_tri(Vector3(p-.159,2.549,z+.862),Vector3(p+.159,2.549,z+.862),Vector3(p,2.456,z+.862),c)
	_box(x-.934,2.56,z+.13,.106,.1,.388,IRON)
	_lamp(x-.934,2.482,z+.276,.092)
	# Fresh herbs in wooden boxes.
	for k in [0,1]:
		var cx:float=-x if k==0 else w*.20
		var cy:float=1.18 if k==0 else 4.411
		if k==1 and gable:continue
		_box(cx,cy-.13,z+.156,1.424,.296,.301,WOOD,3.)
		_box(cx,cy-.021,z+.151,1.505,.077,.363,HONEY)
		for j in 15:
			var p:=Vector3(cx+.088*(j-7),cy+.017,z+.305)
			var tip:=p+Vector3(sin(j*4.3)*.192,.191+.20*absf(cos(j*3.73+id)),.093)
			_tri(p-Vector3.RIGHT*.109,p+Vector3.RIGHT*.123,tip,Color("568157") if j%2 else Color("8bac67"))
			if j%3==1:
				_tri(tip-Vector3.UP*.12,tip+Vector3.RIGHT*.131,tip+Vector3.UP*.13,Color("ffad92") if j%2 else Color("ffe5ae"))
func _lane()->void:
	for p in town.data.parcels:
		var i:=int(String(p.id).substr(1))
		if i<462 or i>471:continue
		_house(p,i,2 if i<464 else 0)
		if i in [463,468,469]:_house(p,i,3 if i==469 else 1,true)
	for pair in [[Vector3(-392.,0.,127.),Vector3(-368.,0.,164.)],[Vector3(-368.,0.,164.),Vector3(-343.,0.,177.)]]:
		var a:Vector3=pair[0]
		var b:Vector3=pair[1]
		var n:=ceili(a.distance_to(b)/2.5)
		_frame(a,b-a)
		for j in n:
			var verts:Array[Vector3]=[]
			for k in [Vector2(j,3.47),Vector2(j,-3.47),Vector2(j+1,-3.47),Vector2(j+1,3.47)]:
				var v:=Vector3(a.distance_to(b)*k.x/n,.0,k.y)
				var q:=_p(v)
				v.y=town.ground(q.x,q.z)+.178
				verts.append(v)
			_q(verts[0],verts[1],verts[2],verts[3],Color("c8b79d"),8.)
