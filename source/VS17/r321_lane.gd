extends Node3D
## W7 — houses around the bend below the academy. This is a non-colliding
## architectural skin. All dimensions are sampled from the built R3 parcels.
const SURFACE:=preload("res://r321_lane.gdshader")
const UP:=Vector3.UP
const BONE:=Color("f3e1c4")
const GOLD:=Color("d7a15b")
const OAK:=Color("7b503b")
const WALNUT:=Color("513a38")
const SHADOW:=Color("38404f")
const SLATE:=Color("657581")
const STEEL:=Color("98a2a2")
const TILES:=[Color("a24d35"),Color("be6841"),Color("677d83"),Color("5d8073"),Color("ad6150")]
const SHUTTER:=[Color("426d6b"),Color("9c5b49"),Color("6e7857"),Color("53627b"),Color("79627a")]
const LIME:=[Color("ecc690"),Color("f6e6cf"),Color("dbbcaa"),Color("efe1bf"),Color("decfc3"),Color("e3d6ba")]
const LEAVES:=[Color("4d7954"),Color("7c985c"),Color("608969"),Color("adc06c")]
const FLOWER:=[Color("f5c6b5"),Color("ea9d96"),Color("d46368"),Color("ffe4bc"),Color("ca9ac8")]
const ROOMS:={425:[2,3],426:[2],427:[2],428:[2,1,0],429:[0],430:[0],431:[0,1],432:[2,3,0],434:[0,3],435:[0],779:[0],859:[2,1],857:[3]}
var game:Node
var city:Node
var mat:=ShaderMaterial.new()
var batch:SurfaceTool
var base:=Vector3.ZERO
var u:=Vector3.RIGHT
var n:=Vector3.BACK
var breeze:=0.
var count:=0
var windows:=0
var vines:=0
var rng:=RandomNumberGenerator.new()

func _v(p:Vector3,normal:Vector3,c:Color,k:float,value:float,uv:Vector2)->void:
	batch.set_normal(normal)
	batch.set_color(c)
	batch.set_uv(Vector2(k,value))
	batch.set_uv2(uv)
	batch.add_vertex(p)

func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,k:=0.,v:=1.,horizontal:=false)->void:
	var norm:=(c-a).cross(b-a).normalized()
	if norm.length_squared()<.5:return
	var ax:=Vector2(a.x,a.z) if horizontal else Vector2.ZERO
	var bx:=Vector2(b.x,b.z) if horizontal else Vector2(0.,b.distance_to(a))
	var cx:=Vector2(c.x,c.z) if horizontal else Vector2(c.distance_to(b),bx.y)
	var dx:=Vector2(d.x,d.z) if horizontal else Vector2(d.distance_to(a),0.)
	_v(a,norm,col,k,v,ax);_v(b,norm,col,k,v,bx);_v(c,norm,col,k,v,cx)
	_v(a,norm,col,k,v,ax);_v(c,norm,col,k,v,cx);_v(d,norm,col,k,v,dx)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,k:=0.)->void:
	var norm:=(c-a).cross(b-a).normalized()
	_v(a,norm,col,k,.1,Vector2.ZERO);_v(b,norm,col,k,1.,Vector2.UP);_v(c,norm,col,k,1.,Vector2.RIGHT)

func _p(x:float,y:float,z:float)->Vector3:return base+u*x+UP*y+n*z

func _panel(x:float,y:float,z:float,dx:float,dy:float,c:Color,k:=0.,weight:=1.)->void:
	var p:=_p(x-dx*.5,y-dy*.5,z)
	_q(p,p+UP*dy,p+UP*dy+u*dx,p+u*dx,c,k,weight)

func _block(p:Vector3,a:Vector3,b:Vector3,d:Vector3,c:Color,k:=0.)->void:
	_q(p-a-b+d,p-a+b+d,p+a+b+d,p+a-b+d,c,k)
	_q(p-a+b+d,p-a+b-d,p+a+b-d,p+a+b+d,c.lightened(.074),k)
	_q(p-a-b-d,p-a-b+d,p+a-b+d,p+a-b-d,c.darkened(.22),k)
	_q(p-a-b-d,p-a+b-d,p-a+b+d,p-a-b+d,c.darkened(.11),k)
	_q(p+a-b+d,p+a+b+d,p+a+b-d,p+a-b-d,c.darkened(.092),k)

func _box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,k:=0.)->void:
	_block(_p(x,y,z),u*w*.5,UP*h*.5,n*d*.5,c,k)

func _bar(a:Vector3,b:Vector3,r:float,depth:float,c:Color)->void:
	var h:=(b-a)*.5
	_block(.5*(b+a),h.normalized().cross(n)*r,h,n*depth,c)

func _coin(x:float,y:float,z:float,rx:float,ry:float,c:Color,k:=0.)->void:
	var p:=_p(x,y,z)
	for i in 10:
		var a:=i*TAU*.1
		var b:=(i+1)*TAU*.1
		_tri(p,p+u*rx*sin(a)+UP*ry*cos(a),p+u*rx*sin(b)+UP*ry*cos(b),c,k)

func _arch(x:float,y:float,z:float,w:float,h:float,r:float,c:Color,glass:Color,k:=0.,weight:=1.)->void:
	var p:=_p(x,y,z)
	for i in 10:
		var a:=i*PI*.1
		var b:=(i+1)*PI*.1
		var v:=u*sin(a-PI*.5)*w+UP*cos(a-PI*.5)*h
		var t:=u*sin(b-PI*.5)*w+UP*cos(b-PI*.5)*h
		_tri(p,p+v,p+t,glass,k)
		_bar(p+v+n*.02,p+t+n*.02,r,.035,c)
		if i in [2,5,8]:_bar(p+n*.03,p+v+n*.03,.019,.018,c)
	_panel(x,y,z-.005,2.*w,.025,glass,k,weight)

func _flower(p:Vector3,j:int,rad:float,rose:bool)->void:
	var c:Color=FLOWER[j%5] if rose else LEAVES[j%4]
	var v:=u*cos(j*1.32)+UP*sin(j*1.32)
	var a:=v.cross(n)
	var q:=p+n*rad*.38
	_tri(q,p-v*rad,p+a*rad*.68,c,3.)
	_tri(q,p+a*rad*.68,p+v*rad,c.lightened(.18),3.)
	_tri(q,p+v*rad,p-a*rad*.68,c.lightened(.05),3.)
	_tri(q,p-a*rad*.68,p-v*rad,c.darkened(.08),3.)

func _garden(x:float,y:float,width:float,depth:float,seedling:int)->void:
	_box(x,y,depth*.5,width,.24,depth,OAK,7.)
	_box(x,y+.105,depth*.5,width+.08,.055,depth+.037,WALNUT)
	_box(x,y-.102,depth*.5,width+.046,.048,depth+.02,SHADOW)
	for f in range(ceili(width*11.)):
		var p:=_p(x+width*rng.randf_range(-.49,.49),y+rng.randf_range(.11,.39),depth*rng.randf_range(.62,.97))
		_flower(p,f,rng.randf_range(.108,.22),false)
		if f%2==0:_flower(p+UP*.088+n*.051,seedling+f,.095,true)

func _creeper(x:float,h:float,d:float,seedling:int)->void:
	vines+=1
	var prev:=_p(x,.4,.135)
	for j in 23:
		var t:float=(j+1.)/23.
		var xx:=x+d*(pow(t,2.3)+.062*sin(t*17.))
		var point:=_p(xx,.42+h*(sin(t*1.8)+.05*cos(10.*t)),.185)
		_bar(prev,point,.025,.018,OAK)
		prev=point
		for i in range(2 if j<7 else 5):
			var v:=point+u*rng.randf_range(-.263,.263)+UP*rng.randf_range(-.39,.162)+n*rng.randf_range(.014,.079)
			_flower(v,i+j,rng.randf_range(.115,.232),false)
			if i==1 and j>5:
				for f in 3:_flower(v+UP*(-.1*f)+n*.059,j+f+seedling,.13-f*.018,true)

func _entrance(x:float,col:Color,id:int)->void:
	# The old sill protrudes 28cm. Use that depth as a narrow, recessed surround.
	_box(x,1.48,.159,1.93,2.96,.30,BONE)
	_panel(x,1.45,.316,1.615,2.66,WALNUT)
	_panel(x,1.475,.322,1.386,2.58,col,7.)
	for j in 5:_panel(x+(j-2)*.23,1.45,.33,.016,2.46,WALNUT)
	for side in [-1.,1.]:
		_panel(x+side*.321,1.856,.343,.522,1.193,SHADOW)
		_panel(x+side*.321,1.862,.35,.434,1.08,Color("445564"),1.,.53)
		_panel(x+side*.321,1.884,.37,.468,.044,BONE)
		_panel(x+side*.321,.75,.343,.492,.702,WALNUT)
		_panel(x+side*.321,.75,.35,.404,.62,col.lightened(.048))
		_box(x+side*.862,1.47,.269,.172,2.94,.19,Color("d9bda0"))
	_arch(x,2.84,.328,.833,.627,.093,BONE,Color("536678"),1.)
	_box(x,2.826,.209,2.075,.136,.34,BONE)
	_box(x,.202,.18,1.851,.124,.398,SLATE)
	_coin(x+.546,1.2,.365,.077,.079,GOLD)
	_box(x+.548,1.203,.389,.21,.038,.094,GOLD)
	var sign_x:=x+(1.339 if id%2 else -1.34)
	_box(sign_x,2.63,.166,.068,.691,.227,SHADOW)
	_box(sign_x,2.93,.367,.067,.062,.674,SHADOW)
	_box(sign_x,2.66,.569,.233,.395,.218,GOLD,2.)
	for j in [-1.,1.]:
		_box(sign_x,2.652+j*.213,.567,.325,.066,.313,SHADOW)
		_box(sign_x+j*.12,2.66,.677,.033,.393,.033,SHADOW)
	_box(sign_x,2.816,.572,.401,.074,.361,SLATE)
	_box(sign_x,2.416,.567,.1,.09,.096,GOLD)
	_box(sign_x,1.443,.127,.473,.369,.186,col,7.)
	_box(sign_x,1.648,.143,.532,.069,.231,SLATE)
	_panel(sign_x,1.513,.223,.363,.043,GOLD)

func _window(x:float,y:float,col:Color,id:int,floor_id:int)->void:
	windows+=1
	_box(x,y,.127,1.434,1.943,.113,BONE)
	_panel(x,y,.192,1.234,1.793,WALNUT)
	_panel(x,y,.20,1.087,1.672,Color("42556c"),1.,.37+.62*float((id+floor_id)%3)/2.)
	_panel(x,y,.212,.064,1.674,BONE)
	_panel(x,y+.149,.214,1.138,.067,BONE)
	_box(x,y-.939,.177,1.586,.144,.289,Color("e6d0af"))
	if (id+2*floor_id)%3==0:
		_arch(x,y+.914,.203,.646,.388,.069,BONE,Color("47657b"),1.)
	else:_box(x,y+1.006,.158,1.611,.137,.275,BONE)
	if (id+floor_id)%4!=1:
		for side in [-1.,1.]:
			var xx:float=x+side*.946
			_box(xx,y,.12,.394,1.824,.121,col,7.)
			for k in 4:_panel(xx,y-.645+k*.43,.187,.37,.051,col.lightened(.217))
	if (id+floor_id)%3==0:_garden(x,y-.786,1.431,.344 if floor_id==0 else .508,id)
	elif floor_id==1 and id%2==0:
		_box(x,y-.922,.391,1.763,.134,.614,SLATE)
		_box(x,y-.225,.641,1.77,.078,.071,WALNUT)
		for i in 8:_box(x-.778+i*.222,y-.568,.634,.037,.645,.042,SHADOW)
		for side in [-1.,1.]:_box(x+side*.827,y-.224,.389,.059,.061,.564,WALNUT)

func _linen(half:float,height:float)->void:
	# Short drying cord, pinned to the two brackets against this single wall.
	var p:=_p(half-2.457,height,.652)
	for i in [-1.,1.]:
		_box(half+i*2.457,height,.354,.079,.08,.642,WALNUT)
		_box(half+i*2.457,height-.131,.095,.149,.40,.17,OAK)
	for j in 6:
		var t:=(j+1.)/6.
		var q:=_p(half+4.914*(t-.5),height-sin(PI*t)*.23,.652)
		_bar(p,q,.013,.017,SHADOW)
		var size:=.573+.312*float(j%3)
		var tint:Color=[BONE,Color("c98876"),Color("89a3a8"),Color("d3ae8a"),BONE,Color("85819f")][j]
		var a:=p.lerp(q,.095)
		var b:=p.lerp(q,.92)
		var v:=a
		for k in 6:
			var z:=a.lerp(b,(k+1.)/6.)
			var d:=UP*size-n*(.065*cos(k*1.71)+.024)
			var e:=UP*size-n*(.065*cos((k+1)*1.71)+.024)
			var c:=tint.lightened(.085) if k%2 else tint.darkened(.056)
			_q(v-d,v,z,z-e,c,8.,1.)
			_q(v-d+UP*.081+n*.009,v-d+UP*.123+n*.009,z-e+UP*.123+n*.009,z-e+UP*.081+n*.009,BONE if j%3!=0 else SLATE,8.,1.)
			v=z
		for v0 in [a,b]:_block(v0+n*.034,u*.019,UP*.052,n*.009,GOLD)
		p=q

func _plaque(x:float,y:float)->void:
	_box(x,y,.12,.911,1.095,.163,WALNUT)
	_panel(x,y,.205,.862,1.054,GOLD)
	_panel(x,y,.212,.798,.996,Color("2e5868"))
	_coin(x,y,.224,.311,.311,Color("476f82"))
	var p:=_p(x,y,.23)
	for j in 8:
		var v:=UP*cos(TAU*j/8.)+u*sin(TAU*j/8.)
		_tri(p+v.cross(n)*.069,p+v*(.372 if j%2==0 else .223),p-v.cross(n)*.069,BONE if j%2 else GOLD)
	_coin(x,y,.239,.065,.065,BONE)

func _house(b:Dictionary,id:int,edge:int,y:float,height:float,rise:float)->void:
	var q:Array=b.polygon
	var p:Vector3=city.pos(q[(edge+1)%4],y)
	var end:Vector3=city.pos(q[edge],y)
	var w:=p.distance_to(end)
	u=(end-p).normalized();n=u.cross(UP);base=p
	var col:Color=SHUTTER[(id*3+edge)%5]
	var lime:Color=LIME[(id*5+2)%6]
	var gable:=edge%2!=0
	var half:=w*.5
	_panel(half,height*.5-.035,.061,w-.021,height+.055,lime,4.)
	_box(half,.425,.083,w-.016,.821,.17,Color("aa9d90"))
	_box(half,.831,.146,w-.012,.113,.136,BONE)
	for side in [.144,w-.144]:
		_box(side,height*.5,.095,.246,height,.173,Color("ebd9bd"))
		for j in 4:_box(side,.424+j*.724,.129,.376,.342,.156,BONE)
	for h in range(1,floori(height/3.25)+1):
		if h*3.25>height-.654:continue
		_box(half,h*3.25+.275,.105,w-.03,.143,.193,BONE)
		_box(half,h*3.25+.166,.083,w-.035,.078,.153,col)
	_box(half,height-.187,.134,w,.265,.332,WALNUT)
	_box(half,height-.364,.096,w,.116,.26,BONE)
	if gable:
		_tri(_p(.0,height,.067),_p(half,height+rise,.067),_p(w,height,.067),lime)
		for side in [.0,w]:
			_bar(_p(side,height,.111),_p(half,height+rise,.111),.099,.124,col)
			_bar(_p(half,height-.023,.081),_p(half*.49+side*.51,height+rise*.464,.081),.066,.066,WALNUT)
		_coin(half,height+rise*.393,.117,.751,.743,BONE)
		_coin(half,height+rise*.393,.126,.552,.547,Color("364758"),1.)
		_panel(half,height+rise*.393,.15,.064,1.097,BONE)
		_panel(half,height+rise*.393,.15,1.103,.071,BONE)
	var us:=[.16,.49,.826] if gable else [.32,.70]
	var door:=id%us.size()
	var floorcount:=clampi(floori(height/3.4),2,5)
	if height-floorcount*3.25>3.37:floorcount+=1
	for bay in us.size():
		var x:float=w*us[bay]
		for k in floorcount:
			if 1.95+k*3.25+1.041>=height:continue
			if k==0 and bay==door and (not gable or id in [428,432,434]):_entrance(x,col,id+bay)
			else:_window(x,1.95+3.25*k,col,id+bay,k)
	if gable or id in [426,429,431,779,434,859]:
		var sign_dir:=1. if id%2 else -1.
		_creeper(.546 if sign_dir>0. else w-.55,3.248+3.25*(id%2),sign_dir*(w*.46),id)
	if gable:
		if (id in [428,434]) and edge in [1,3]:_linen(half,7.287)
		if id in [428,432]:_plaque(w*(.331 if id==428 else .679),1.976)
		_garden(half+.33,3.68,w*.435,.369,id)
	count+=1

func _roof(b:Dictionary,id:int,cap:float,rise:float)->void:
	var q:Array=b.polygon
	var a:Vector3=city.pos(q[0],cap+.089)
	var b1:Vector3=city.pos(q[1],cap+.089)
	var c:Vector3=city.pos(q[2],cap+.089)
	var d:Vector3=city.pos(q[3],cap+.089)
	var e:=a.lerp(d,.5)+UP*rise
	var f:=b1.lerp(c,.5)+UP*rise
	var col:Color=TILES[(id*2)%5]
	_q(a,b1,f,e,col,5.)
	_q(c,d,e,f,col.darkened(.135),5.)
	u=(b1-a).normalized();n=u.cross(UP)
	_block(.5*(e+f)+UP*.026,(f-e)*.5,UP*.109,n*.153,col.lightened(.073))
	for i in [0,2]:
		var x:Vector3=city.pos(q[i],cap)
		var z:Vector3=city.pos(q[(i+1)%4],cap)
		var normal:=(x-z).normalized().cross(UP)
		_block(.5*(x+z)+normal*.108,(x-z)*.5,UP*.116,normal*.257,WALNUT)

func _floor(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,city.ground(p.x,p.y)+y,p.y)

func _path(a:Vector2,b:Vector2,r:Vector2,s:Vector2,lift:float)->void:
	var steps:=ceili(a.distance_to(b)/1.8)
	var bands:=[-1.,-.769,-.733,.733,.769,1.]
	for j in steps:
		var t:=float(j)/steps
		var k:=float(j+1)/steps
		var p:=a.lerp(b,t)
		var q:=a.lerp(b,k)
		var v:=r.lerp(s,t)
		var d:=r.lerp(s,k)
		for l in 5:
			var t0:float=bands[l]
			var t1:float=bands[l+1]
			var col:Color=[Color("c4b9a2"),SLATE,Color("ddceb1"),SLATE,Color("c4b9a2")][l]
			_q(_floor(p+v*t0,lift),_floor(q+d*t0,lift),_floor(q+d*t1,lift),_floor(p+v*t1,lift),col,6.,1.,true)

func _court()->void:
	# Paving widths taper under the existing facades. Keep the open prospect
	# between the two townhouses clear of fences, overhead wires and props.
	_path(Vector2(-75.,-54.),Vector2(-40.,-40.),Vector2(-1.83,4.56),Vector2(-.55,5.28),.19)
	_path(Vector2(-40.,-40.),Vector2(-13.57,-45.286),Vector2(-.55,5.28),Vector2(.98,4.904),.19)
	_path(Vector2(-37.8,-44.4),Vector2(-33.83,-61.),Vector2(5.9,0.),Vector2(4.75,0.),.211)
	_path(Vector2(-33.83,-61.),Vector2(-33.,-72.15),Vector2(4.75,0.),Vector2(9.524,0.),.211)
	var o:=Vector2(-34.8,-57.1)
	for i in 48:
		var a:=Vector2.from_angle(TAU*i/48.)
		var b:=Vector2.from_angle(TAU*(i+1)/48.)
		_q(_floor(o+a*1.896,.221),_floor(o+b*1.896,.221),_floor(o+b*2.004,.221),_floor(o+a*2.004,.221),SLATE)
	for i in 8:
		var a:=Vector2.from_angle(TAU*i/8.)
		var b:=a.orthogonal()*.273
		var tip:=_floor(o+a*(1.761 if i%2==0 else 1.26),.232)
		_tri(_floor(o,.232),_floor(o+a*.51+b,.232),tip,Color("9c8972"))
		_tri(_floor(o,.232),tip,_floor(o+a*.51-b,.232),Color("70878a"))

func _begin_batch()->void:
	batch=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)

func _finish_batch(label:String,dist:float)->void:
	var mesh:=MeshInstance3D.new()
	mesh.name=label
	mesh.mesh=batch.commit()
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end=dist
	mesh.visibility_range_end_margin=12.
	add_child(mesh)
	batch=null

func build(host:Node3D)->void:
	game=host
	city=game.v7_wonders
	name="R321_TrellisLane"
	mat.shader=SURFACE
	rng.seed=321121
	_begin_batch()
	_court()
	_finish_batch("W7_Paving",185.)
	_begin_batch()
	for b in city.data.parcels:
		var id:=int(str(b.id).substr(1))
		if not ROOMS.has(id):continue
		var p:Vector2=city.v2(b.centre)
		var y:float=city.ground(p.x,p.y)
		var rise:=2.7+float(id%6)*.26
		var h:=float(b.h)
		if b.has("total_roof_height_cap_y"):h=minf(h,maxf(6.4,float(b.total_roof_height_cap_y)-y-rise))
		for j in ROOMS[id]:_house(b,id,j,y,h,rise)
		_roof(b,id,y+h,rise)
		if id in [427,430]:
			var side:=1 if id==430 else 3
			base=city.pos(b.polygon[(side+1)%4],y+h)
			var v:Vector3=city.pos(b.polygon[side],y+h)-base
			var x:=v.length()*.5
			u=v.normalized()
			n=u.cross(UP)
			_tri(_p(.0,0.,.069),_p(x,rise,.069),_p(x*2.,0.,.069),LIME[(id*5+2)%6])
			_bar(_p(0.,0.,.082),_p(x*2.,0.,.082),.105,.149,SLATE)
			_coin(x,rise*.376,.132,.623,.64,BONE)
			_coin(x,rise*.376,.148,.451,.462,SHADOW,1.)
			_panel(x,rise*.376,.166,.064,.946,BONE)
			_panel(x,rise*.376,.166,.927,.066,BONE)
	_finish_batch("W7_Townhouses",226.)
	city.stats["r321_lane"]={"houses":ROOMS.size(),"facades":count,"windows":windows,"climbers":vines}
	city=null

func _physics_process(dt:float)->void:
	if not is_instance_valid(game) or not game.is_physics_processing() or not game.get("started"):return
	if not game.call("_can_walk"):return
	var p:Vector3=game.pos
	if p.distance_squared_to(Vector3(-43.,23.,-49.))>88209.:return
	breeze=fposmod(breeze+dt,512.)
	mat.set_shader_parameter("breeze",breeze)
	mat.set_shader_parameter("evening",clampf(float(game.night_mix)+.55*float(game.dusk_mix),0.,1.))
