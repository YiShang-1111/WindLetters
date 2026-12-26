extends "res://r315_piazza.gd"
## G1 to the clock plaza: visual-only arrival promenade. Native ramps, movement
## solver, parcels and all original collision triangles are built by v7 first.
const HARBOR:=preload("res://r316_quay.gd")
const SEA:=Color("487474")
const MAHOGANY:=Color("754f40")
const PINE:=Color("515950")
const SAFFRON:=Color("cd9252")
const PARCHMENT:=Color("e4d5b8")
const BURGUNDY:=Color("955052")
const JUNCTIONS:=[Vector2(83.,379.),Vector2(61.,287.),Vector2(48.,238.),Vector2(28.,183.)]
var bridge_mid:Vector3
var bridge_axis:Vector3
var bridge_side:Vector3
var bridge_w:float
var bridge_l:float
var bank_a:Vector2
var bank_b:Vector2
var shops:=0
var gables:=0
var stations:=0

func at_junction(p:Vector2)->bool:
	for v in JUNCTIONS:
		if p.distance_squared_to(v)<99.:return true
	return false

func _ribbon(a:Vector3,b:Vector3,c:Vector3,d:Vector3,shade:float,kind:=1.,block:=Vector2(1.24,.73))->void:
	var n:Vector3=(c-a).cross(b-a).normalized()
	if n.y<0.:n=-n
	stone._quad(a,b,c,d,n,kind,block,shade,shade)

# The original ramps meet the sloped banks at centre height only. Drape
# each apron over the maximum of the existing incline and the actual terrain,
# joining the road at a shared seam perpendicular to the bridge.
func _bank_tile(a:Vector3,b:Vector3,r:Vector3,t:float,x:float)->Vector3:
	var p:=a.lerp(b,t)+r*x
	# A 2.5m terrain cell changes grade abruptly at the shore crease.
	# Include the crest half a sample landward to keep the triangles under
	# the paving between grid samples. Leave the foot path at native grade.
	var inland:=Vector3(r.z,0.,-r.x) * (.186 if a.y>b.y else -.186)
	var probe:=p+inland
	var crest:float=m.ground(probe.x,probe.z)
	p.y=maxf(p.y+.027,maxf(m.ground(p.x,p.z),minf(crest,8.92) if absf(x)>2.4 else -20.)+.105)
	return p

func ramp_skin(head:int,a:Vector3,b:Vector3,w:float)->void:
	stone.incline(m,head)
	var r:=Vector3(a.z-b.z,0.,b.x-a.x).normalized()
	if w>18.:
		for i in 12:
			var t:=i/12.
			var u:=(i+1.)/12.
			for j in 64:
				var left:=w*(j/64.-.5)
				var right:=w*((j+1.)/64.-.5)
				_ribbon(_bank_tile(a,b,r,t,left),_bank_tile(a,b,r,u,left),_bank_tile(a,b,r,u,right),_bank_tile(a,b,r,t,right),.86 if j>=5 and j<59 else .74,1.,Vector2(1.19,.64))
		return
	for pair in [[-.5,-.42,.74],[-.42,.42,.86],[.42,.5,.74]]:
		var left:=r*(w*float(pair[0]))
		var right:=r*(w*float(pair[1]))
		_ribbon(a+left,b+left,b+right,a+right,pair[2],1.,Vector2(1.19,.64))

func bridge_skin(head:int,p:Vector2,f:Vector2,n:Vector2,h:float,len_m:float,w:float,a:Vector2,b:Vector2)->void:
	stone.floor_faces(m,head)
	bridge_mid=Vector3(p.x,h,p.y)
	bridge_axis=Vector3(f.x,0.,f.y)
	bridge_side=Vector3(n.x,0.,n.y)
	bridge_w=w
	bridge_l=len_m
	bank_a=a
	bank_b=b

func _roadpt(p:Vector2,lat:Vector2,offset:float,grade:float)->Vector3:
	var a:=p+lat*offset
	var y:float=m.ground(a.x,a.y)+grade
	for lip in [bank_a,bank_b]:
		var d:=p.distance_squared_to(lip)
		if d<2.25 and absf(offset)<9.65:
			var bank:float=m.ground(lip.x,lip.y)+.102
			y=maxf(y+.01,bank-.52*sqrt(d))
			if absf(offset)>2.4:
				var other:Vector2=(bank_a+bank_b)*.5
				var probe:Vector2=a+(lip-other).normalized()*.197
				y=maxf(y,m.ground(probe.x,probe.y)+grade+.01)
	return Vector3(a.x,y,a.y)

func _path_piece(p:Vector2,q:Vector2,at_p:Vector2,at_q:Vector2)->void:
	var lip:=p.distance_to(bank_b)<.1 or q.distance_to(bank_a)<.1
	var count:=ceili(p.distance_to(q)/(.26 if lip else 1.78))
	var courses:=[[-11.49,-8.93,.80],[-8.93,-6.01,.92],[-6.01,6.01,.84],[6.01,8.93,.92],[8.93,11.49,.80]]
	for k in count:
		var v:=float(k)/count
		var t:=(k+1.)/count
		var a:=p.lerp(q,v)
		var b:=p.lerp(q,t)
		var na:=at_p.lerp(at_q,v)
		var nb:=at_p.lerp(at_q,t)
		# Preserve the live grade on the sloping street, including the camber.
		for spec in courses:
			var left:float=spec[0]
			var right:float=spec[1]
			var cuts:=4 if left<0. and right>0. else 1
			if lip and (a.distance_squared_to(bank_b)<16. or b.distance_squared_to(bank_a)<16.):
				cuts*=12
			for i in cuts:
				var x:=lerpf(left,right,i/float(cuts))
				var y:=lerpf(left,right,(i+1.)/cuts)
				_ribbon(_roadpt(a,na,x,.095),_roadpt(b,nb,x,.095),_roadpt(b,nb,y,.095),_roadpt(a,na,y,.095),spec[2],1.,Vector2(1.06,.59))
		var inset:=true
		for j in JUNCTIONS:
			if ((a+b)*.5).distance_squared_to(j)<33.:inset=false
		if inset:
			for line in [-8.9,-6.,6.,8.9]:
				var w:=.092 if absf(line)>7. else .064
				_skin_quad(_roadpt(a,na,line-w,.113),_roadpt(b,nb,line-w,.113),_roadpt(b,nb,line+w,.113),_roadpt(a,na,line+w,.113),ZINC if absf(line)>7. else BRONZE)

func _street(nodes:Array[Vector2])->void:
	var sides:Array[Vector2]=[]
	for k in nodes.size():
		var a:Vector2=(nodes[maxi(1,k)]-nodes[maxi(0,k-1)]).normalized()
		var b:Vector2=(nodes[mini(nodes.size()-1,k+1)]-nodes[mini(nodes.size()-2,k)]).normalized()
		var u:=(a+b).normalized()
		sides.append(Vector2(-u.y,u.x)/maxf(u.dot(a),.95))
	var local_side:=Vector2(bridge_side.x,bridge_side.z)
	if nodes.back().distance_to(bank_a)<.01:sides[-1]=local_side
	if nodes.front().distance_to(bank_b)<.01:sides[0]=local_side
	for i in nodes.size()-1:_path_piece(nodes[i],nodes[i+1],sides[i],sides[i+1])

func _arrival()->void:
	_street([Vector2(84.,387.),Vector2(83.,379.),bank_a])
	_street([bank_b,Vector2(61.,287.),Vector2(48.,238.),Vector2(28.,183.),Vector2(14.,120.)])
	# Brass compass points follow the actual curve rather than implying a straight boulevard.
	for i in JUNCTIONS.size():
		var o:Vector2=JUNCTIONS[i]
		var dir:Vector2=(JUNCTIONS[i+1]-o).normalized() if i<3 else (Vector2(14.,120.)-o).normalized()
		var side:=Vector2(-dir.y,dir.x)
		for j in 8:
			var u:=dir.rotated(TAU*j/8.)
			var n:=Vector2(-u.y,u.x)
			var points:=[o-u*.17,o+u*(2.72 if j==0 else (1.86 if j%2==0 else 1.29)),o+u*.50+n*.357,o+u*.50-n*.357]
			var v:Array[Vector3]=[]
			for p in points:v.append(_roadpt(p,side,0.,.129))
			_skin_tri(v[0],v[1],v[2],TILE_BLUE if j%2==0 else BRONZE)
			_skin_tri(v[0],v[1],v[3],SHADOWSTONE if j%2 else SEA)
		for j in 44:
			var a:=dir.rotated(TAU*j/44.)
			var b:=dir.rotated(TAU*(j+1)/44.)
			_skin_quad(_roadpt(o+a*2.91,side,0.,.12),_roadpt(o+b*2.91,side,0.,.12),_roadpt(o+b*3.02,side,0.,.12),_roadpt(o+a*3.02,side,0.,.12),BRONZE)

func _station(p:Vector3,u:Vector3,title:String,tint:Color)->void:
	var n:=u.cross(UP)
	var width:=4.84 if title.length()<=4 else 5.47
	_trim_panel(p,u,width+.157,1.104,.226,BRONZE)
	_trim_panel(p+n*.108,u,width,.948,.086,tint)
	for s in [-1.,1.]:
		_trim_panel(p+u*float(s)*(width*.5-.225)+n*.175,u,.116,.116,.095,PALE_GOLD)
	var label:=Label3D.new()
	label.font=load("res://assets/TypeSans.otf")
	label.name="R316_Waymark_"+str(stations)
	label.text=title
	label.font_size=72
	label.pixel_size=.0091
	label.modulate=BONE
	label.outline_modulate=INK
	label.outline_size=7
	label.position=p+n*.187
	label.rotation.y=-atan2(u.z,u.x)
	label.visibility_range_end=90.
	m.add_child(label)
	stations+=1

func _harbor_light(o:Vector3,scale_m:=1.)->void:
	var s:=scale_m
	for k in [[.0,.27,.222,.262,WALNUT],[.24,.208,.087,.41,BRONZE],[.645,.078,.062,1.079,DIAL],[1.724,.191,.215,.125,BRONZE],[1.848,.161,.28,.43,Color("99c9a4")],[2.271,.316,.130,.207,SEA],[2.462,.111,.019,.163,PALE_GOLD]]:
		_cyl(o.x,o.y+k[0]*s,o.z,k[1]*s,k[2]*s,k[3]*s,k[4],8,false)
	for j in 4:
		var t:=_rad(j*PI*.5+.31)
		_segment(o+UP*1.84*s+t*.168*s,o+UP*2.268*s+t*.274*s,.022*s,BRONZE)

func _bridge()->void:
	var o:=bridge_mid
	var n:=bridge_side
	var f:=bridge_axis
	var l:float=bridge_l*.5
	var w:float=bridge_w*.5
	for s in [-1.,1.]:
		var flank:Vector3=n*s
		var q:=o+flank*(w-.30)
		_trim_panel(q+UP*.896,f,bridge_l,.151,.728,SHELL)
		_trim_panel(q+UP*.152+flank*.25,f,bridge_l,.121,.234,BRONZE)
		_trim_panel(q-UP*.23+flank*.24,f,bridge_l+.06,.28,.423,SHADOWSTONE)
		for d in [-.43,0.,.43]:
			var p:Vector3=q+f*float(d)*bridge_l
			_trim_panel(p+UP*.576,f,.685,1.174,.783,TILE_BLUE)
			_trim_panel(p+UP*1.164,f,.804,.182,.901,CHALK)
			_harbor_light(p+UP*1.236,1.22 if d==0. else .94)
		for j in 20:
			var t:=q+f*((.5+j)/20.-.5)*bridge_l
			_trim_panel(t+UP*.50-flank*.312,f,bridge_l/20.-.096,.472,.081,GRAVEL if j%2 else SHELL)
			_trim_panel(t+UP*.50+flank*.326,f,bridge_l/20.-.085,.48,.089,TILE_BLUE if j%4==1 else SHELL)
		for j in 30:
			var v:=PI*j/30.
			var z:=PI*(j+1)/30.
			var p:=o+flank*(w+.092)-UP*5.89
			var a:=p+f*(l*cos(v))+UP*(5.10*sin(v))
			var b:=p+f*(l*cos(z))+UP*(5.10*sin(z))
			var u:=p+f*((l+.54)*cos(v))+UP*(5.65*sin(v))
			var t:=p+f*((l+.54)*cos(z))+UP*(5.65*sin(z))
			_face(a,b,t,u,CHALK.darkened(.036*(j%4)),false)
			_face(a,b,b-flank*.137,a-flank*.137,SHADOWSTONE,false)
		for band in [6.07,8.47]:
			var p:Vector3=o+flank*float(band)+UP*.028
			_skin_quad(p-f*l-n*.074,p-f*l+n*.074,p+f*l+n*.074,p+f*l-n*.074,TILE_BLUE if band>7. else BRONZE)
		for j in 4:
			var p:=q+f*((j-1.5)*5.31)+UP*.657-flank*.357
			_trim_panel(p,f,1.54,.416,.359,MAHOGANY)
			for k in 8:
				var t:=p+UP*.267+f*(k-.5*7.)*.181
				_trim_panel(t,f,.19,.215,.268,HEDGE[k%3])
				_petal(t.x,t.y+.143,t.z,.147,BLOOM[(j+k)%5])
	# The bridge is identified on the inside of the parapets, not by a
	# floating HUD label. All hardware stays off the centre of the deck.

func _warehouse(b:Dictionary,idx:int,edge:int,sign_text:String)->void:
	var poly:Array=b.polygon
	var a:Vector3=m.pos(poly[edge])
	var e:Vector3=m.pos(poly[(edge+1)%4])
	var w:=a.distance_to(e)
	var h:=float(b.h)
	var c:Vector3=m.pos(b.centre)
	var base:float=m.ground(c.x,c.z)
	var u:=(e-a).normalized()
	var n:=u.cross(UP)
	if n.dot((a+e)*.5-c)<0.:
		u=-u
		n=-n
	var p:Vector3=(a+e)*.5+UP*base+n*.103
	var rise:=2.7+float(idx%6)*.26
	var top:=p+UP*h
	var peak:=top+UP*(rise+.018)
	var wood:Color=[MAHOGANY,WALNUT,PINE][idx%3]
	var pigment:Color=[SEA,BURGUNDY,DIAL,Color("9e7548")][idx%4]
	# True gable bargeboards and upright half-timber braces are aligned to
	# the original roof ridge; the roof shell and native eave bounds are untouched.
	_face(top-u*w*.5,peak,peak+n*.12,top-u*w*.5+n*.12,wood,false)
	m.add_tri(top-u*w*.5,peak,top+u*w*.5,SHELL,false)
	for dir in [-1.,1.]:
		var end:Vector3=top+u*dir*w*.5
		_segment(end+n*.105,peak+n*.105,.133,wood)
		_segment(end-UP*h+n*.089,end+n*.089,.123,wood)
		for k in range(1,4):
			var r:=k/4.
			_segment(top.lerp(end,r)+n*.094,peak.lerp(end,r)+n*.094,.077,wood)
		_segment(top+n*.094+u*dir*w*.291,peak.lerp(end,.25)+n*.094,.071,wood)
	_segment(peak+n*.13,top+n*.13,.123,wood)
	_trim_panel(top,u,w+.133,.247,.514,wood)
	_trim_panel(p+UP*.315,u,w,.637,.38,SHADOWSTONE)
	var rows:=maxi(1,floori((h-4.7)/2.85))
	var gap:float=(h-4.88)/rows
	var bays:=maxi(3,roundi(w/3.58))
	for j in rows:
		var sill:=p+UP*(4.82+j*gap)
		_trim_panel(sill+n*.045,u,w,.194,.272,wood)
		for k in bays:
			var o:=sill+u*((k+.5)/bays-.5)*w+UP*(gap*.489)
			var half:=minf(1.05,gap*.333)
			_trim_panel(o,u,1.548,half*2.08,.145,wood)
			_trim_panel(o+n*.089,u,1.286,half*1.79,.087,DIAL)
			_trim_panel(o+n*.164,u,.066,half*1.79,.06,CHALK)
			_trim_panel(o+n*.160+UP*.193,u,1.302,.07,.059,CHALK)
			_trim_panel(o-UP*half+n*.181,u,1.74,.144,.455,SHELL)
			for side in [-1.,1.]:
				var r:Vector3=o+u*side*.977
				_trim_panel(r+n*.065,u,.364,half*1.89,.165,pigment)
				for up in [-.55,.55]:_trim_panel(r+n*.150+UP*up*half,u,.383,.087,.09,PALE_GOLD)
			if k>0:
				var post:=sill+u*(float(k)/bays-.5)*w+n*.083
				_segment(post,post+UP*gap,.0815,wood)
	# Recessed double leaves with lower stone threshold and iron strapping.
	var door:=p+n*.188
	_trim_panel(door+UP*1.89,u,3.98,3.80,.199,wood)
	for sign_x in [-1.,1.]:
		var leaf:Vector3=door+u*.927*sign_x+UP*1.777+n*.139
		_trim_panel(leaf,u,1.76,3.439,.143,pigment)
		for y in [-1.361,.023,1.361]:
			_trim_panel(leaf+n*.077+UP*y,u,1.739,.137,.09,wood)
		_segment(leaf+n*.112-u*sign_x*.764-UP*1.294,leaf+n*.112+u*sign_x*.745+UP*1.29,.072,wood)
		_trim_panel(leaf+n*.182-u*sign_x*.616,u,.151,.31,.108,PALE_GOLD)
		for k in range(maxi(1,roundi((w-4.)/6.2))):
			var cnt:=maxi(1,roundi((w-4.)/6.2))
			var o:Vector3=p+u*sign_x*(2.+(k+.5)*(w*.5-2.)/cnt)+UP*.86+n*.121
			_archlight(o,u,minf(1.22,(w*.5-2.)/cnt*.35),1.562,.773,CHALK,DIAL,true)
		_segment(door+u*sign_x*2.18,door+u*sign_x*2.18+UP*4.61,.147,wood)
	_station(door+n*.259+UP*4.182,u,sign_text,pigment)
	gables+=1

func _shipfronts(data:Dictionary)->void:
	var names:={84:"南门驿站",86:"海风商行",88:"钟楼广场  ↑",91:"双帆旅舍",93:"潮汐布行",97:"风信子花店",100:"信笺与墨",103:"钟楼广场  ↑",107:"晨钟茶室",110:"北宫石阶  ↑"}
	for b in data.parcels:
		var idx:=int(String(b.id).substr(1))
		if idx<84 or idx>113:continue
		var side:=2 if String(b.group).contains(":-1:") else 0
		_front(b,side,idx)
		shops+=1
		if names.has(idx):_warehouse(b,idx,3,names[idx])
		if idx in [85,87,90,92,96,99,102,106,109,113]:
			_warehouse(b,idx,1,["风帆作坊","南门码头  ↑","信使之家","晴海商店"][idx%4])

func complete(data:Dictionary)->void:
	rng.seed=316
	_arrival()
	_bridge()
	_shipfronts(data)
	preload("res://r317_shops.gd").new().fit(m,data)
	HARBOR.new().add_south(m)
	stone.finish(m,"R316_SouthStone")
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.96
	mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var metal:=MeshInstance3D.new()
	metal.name="R316_PassageFillets"
	metal.mesh=_floor_mesh.commit()
	metal.material_override=mat
	metal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(metal)
	_floor_mesh=null
	m.stats["r316_south"]={"south_fronts":shops,"harbour_gables":gables,"shop_signs":stations,"bridge_y":bridge_mid.y,"canal_skiffs":2}
	m=null
