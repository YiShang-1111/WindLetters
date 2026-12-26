extends RefCounted
## Atelier of the south quay. A single opaque, distance-culled mesh for each
## storefront. Window goods are bas-reliefs, lit in the same scene, not decals.
## Nothing is appended to the original city's walk/collision vertex streams.
const GLAZE:=preload("res://r317_leadglass.gdshader")
const CASES := {
	84:["南门驿站","letter","407575"],
	86:["海风商行","sail","386780"],
	88:["旅图铺","star","4c617c"],
	91:["双帆旅舍","moon","8c5260"],
	93:["潮汐布行","silk","79648a"],
	97:["风信子花店","flower","467460"],
	100:["信笺与墨","pen","435782"],
	103:["钟表工坊","clock","795342"],
	107:["晨钟茶室","tea","647248"],
	110:["观星书局","book","54537d"]
}
const BARK:=Color("4d3434")
const WOOD:=Color("895745")
const HONEY:=Color("bc8556")
const BRASS:=Color("d2a258")
const GOLD:=Color("ffdb89")
const LIGHT:=Color("fff0cd")
const NOTE:=Color("ebcf9d")
const IVY:=Color("477251")
const SAGE:=Color("9bbb71")
const AQUA:=Color("5caaa0")
const INDIGO:=Color("546ca2")
const STORM:=Color("38415d")
const IRON:=Color("3c3742")
const WAX:=Color("c1524c")
const ROSE:=Color("d68283")
const PURPLE:=Color("a78bc0")
const DARK:=Color("272637")
const COLORS:=[WAX,IVY,INDIGO,HONEY,AQUA,ROSE,PURPLE]
var mat:ShaderMaterial
var face:SurfaceTool
var active:=0
var cases:=0
var triangles:=0
var ink:=Color.WHITE
var offset:=Vector3.ZERO
var right:=Vector3.RIGHT
var near:=Vector3.BACK
var sc:=1.
var panel:=0.
var gilded:=0.
var moving:=false

func _point(p:Vector2,d:float)->Vector3:
	return offset+right*p.x*sc+Vector3.UP*p.y+near*d

func _v(p:Vector3)->void:
	face.set_uv2(Vector2(maxf(0.,5.97-p.y) if moving else 0.,0.))
	face.add_vertex(p)

func _paint(c:Color,axis:Vector3)->void:
	face.set_normal(axis)
	face.set_color(c)
	face.set_uv(Vector2(panel,gilded))

func _polygon(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color,axis:Vector3)->void:
	_paint(tone,axis)
	_v(a);_v(b);_v(c);_v(a);_v(c);_v(d)
	triangles+=2

func _tri(a:Vector2,b:Vector2,c:Vector2,d:float,tone:Color)->void:
	_paint(tone,near)
	_v(_point(a,d));_v(_point(b,d));_v(_point(c,d))
	triangles+=1

func _quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,h:float,tone:Color)->void:
	_polygon(_point(a,h),_point(b,h),_point(c,h),_point(d,h),tone,near)

func _rect(x:float,y:float,w:float,h:float,d:float,c:Color,side:=0.)->void:
	var a:=_point(Vector2(x-w*.5,y-h*.5),d)
	var b:=a+Vector3.UP*h
	var z:=b+right*w*sc
	var q:=a+right*w*sc
	_polygon(a,b,z,q,c,near)
	if side<=0.:return
	var back:=near*side
	_polygon(a,a-back,b-back,b,c.darkened(.17),-right)
	_polygon(z,z-back,q-back,q,c.darkened(.11),right)
	_polygon(b,b-back,z-back,z,c.lightened(.117),Vector3.UP)
	_polygon(q,q-back,a-back,a,c.darkened(.26),Vector3.DOWN)

func _stick(a:Vector2,b:Vector2,w:float,d:float,c:Color)->void:
	var k:=(a-b).normalized().orthogonal()*(w*.5)
	_quad(a-k,b-k,b+k,a+k,d,c)

func _disk(x:float,y:float,r:float,d:float,c:Color,k:=12,aspect:=1.)->void:
	var mid:=Vector2(x,y)
	var last:=mid+Vector2(r,0.)
	for j in k:
		var theta:=TAU*(j+1.)/k
		var next:=mid+Vector2(cos(theta)*r,sin(theta)*r*aspect)
		_tri(mid,last,next,d,c)
		last=next

func _arc(x:float,y:float,r:float,w:float,theta:float,sweep:float,d:float,c:Color,k:=12,aspect:=1.)->void:
	var m:=Vector2(x,y)
	var last:=Vector2(cos(theta),sin(theta)*aspect)
	for j in k:
		var a:=theta+sweep*(j+1.)/k
		var next:=Vector2(cos(a),sin(a)*aspect)
		_quad(m+last*r,m+next*r,m+next*(r-w),m+last*(r-w),d,c)
		last=next

func _spark(x:float,y:float,r:float,d:float,c:Color)->void:
	for j in 4:
		var u:=Vector2.from_angle(j*PI*.5)
		var p:=u.orthogonal()*r*.22
		_tri(Vector2(x,y)-p,Vector2(x,y)+u*r,Vector2(x,y)+p,d,c)

func _envelope(x:float,y:float,w:float,d:float)->void:
	_rect(x,y,w,w*.648,d,NOTE)
	var a:=Vector2(x-w*.5,y+w*.32)
	var b:=Vector2(x+w*.5,y+w*.32)
	_tri(a,b,Vector2(x,y-w*.17),d+.006,HONEY)
	_tri(a,b,Vector2(x,y-w*.096),d+.012,LIGHT)
	_disk(x,y-w*.092,w*.10,d+.017,WAX,10)
	_disk(x-w*.019,y-w*.068,w*.036,d+.019,ROSE,6)

func _parcel(x:float,y:float,w:float,h:float,d:float,c:Color)->void:
	_rect(x,y+h*.5,w,h,d,c,.035)
	_rect(x-w*.09,y+h*.5,.027,h,d+.004,LIGHT)
	_rect(x,y+h*.60,w,.024,d+.005,LIGHT)
	_disk(x-w*.09,y+h*.60,.037,d+.008,WAX,8)
	_rect(x+w*.209,y+h*.28,w*.222,h*.215,d+.012,NOTE)

func _folio(x:float,y:float,w:float,h:float,d:float,c:Color)->void:
	_rect(x,y+h*.5,w*.95,h,d,c,.021)
	_rect(x-w*.37,y+h*.5,w*.09,h,d+.003,c.lightened(.23))
	for s in [.14,.83]:_rect(x,y+h*float(s),w*.94,.017,d+.006,BRASS)
	_rect(x,y+h*.581,w*.67,h*.22,d+.005,NOTE)

func _glass(x:float,y:float,h:float,w:float,d:float,c:Color)->void:
	var base:=Vector2(x,y)
	_rect(x,y+h*.314,w,h*.63,d,c,.031)
	_quad(base+Vector2(-w*.5,h*.626),base+Vector2(w*.5,h*.626),base+Vector2(w*.18,h*.784),base+Vector2(-w*.18,h*.784),d,c.lightened(.165))
	_rect(x,y+h*.853,w*.38,h*.168,d,c)
	_rect(x,y+h*.966,w*.51,h*.083,d+.004,HONEY)
	_rect(x,y+h*.34,w*.764,h*.256,d+.007,LIGHT)
	_rect(x,y+h*.345,w*.49,h*.047,d+.012,BARK)
	_rect(x-w*.396,y+h*.471,w*.054,h*.25,d+.014,LIGHT)

func _bloom(x:float,y:float,r:float,d:float,c:Color)->void:
	for j in 5:
		var u:=Vector2.from_angle(TAU*j/5.+.18)
		var v:=u.orthogonal()
		var m:=Vector2(x,y)
		_quad(m+u*.08*r,m+(u*.56+v*.36)*r,m+u*r,m+(u*.56-v*.36)*r,d,c.lightened(.065*(j%3)))
	_disk(x,y,r*.259,d+.006,GOLD,7)

func _florist(x:float,y:float,w:float,d:float,idx:int)->void:
	for j in 7:
		var a:=Vector2(x,y+w*.63)
		var tip:=a+Vector2((j-3)*w*.266,w*(1.21-absf(j-3.)*.17+.19*(j%2)))
		_stick(a,tip,w*.046,d,IVY)
		var m:=a.lerp(tip,.45)
		var u:=Vector2(.447*signf(j-2.63),.24)*w
		var v:=u.orthogonal()*.19
		_quad(m,m+u*.5+v,m+u,m+u*.5-v,d+.013,IVY if j%2 else SAGE)
		_bloom(tip.x,tip.y,w*(.241+.049*(j%3)),d+.014+j*.003,[ROSE,LIGHT,PURPLE,Color("e8a24b"),Color("beb6e7")][(j+idx)%5])
	_quad(Vector2(x-w*.348,y),Vector2(x+w*.348,y),Vector2(x+w*.5,y+w*.80),Vector2(x-w*.5,y+w*.80),d+.043,HONEY if idx%2 else AQUA)
	_rect(x,y+w*.771,w*1.1,w*.158,d+.064,NOTE,.036)
	_rect(x,y+w*.258,w*.792,w*.069,d+.045,BRASS)

func _cup(x:float,y:float,r:float,d:float,c:Color)->void:
	_arc(x+r*.86,y+r*.694,r*.443,r*.144,0.,TAU,d,BRASS,12)
	_quad(Vector2(x-r*.92,y+r*1.105),Vector2(x+r*.92,y+r*1.105),Vector2(x+r*.57,y+r*.165),Vector2(x-r*.57,y+r*.165),d+.012,c)
	_rect(x,y+r*.104,r*2.15,r*.131,d+.018,LIGHT)
	_rect(x,y+r*1.107,r*1.9,r*.102,d+.017,BRASS)
	_spark(x,y+r*.691,r*.285,d+.018,ink)

func _dial(x:float,y:float,r:float,d:float,k:int)->void:
	_disk(x,y,r,d,BRASS,18)
	_disk(x,y,r*.86,d+.009,LIGHT,18)
	for j in 12:
		var n:=Vector2.from_angle(TAU*j/12.)
		_stick(Vector2(x,y)+n*r*.657,Vector2(x,y)+n*r*.80,r*.045,d+.013,BARK)
	_stick(Vector2(x,y),Vector2(x,y)+Vector2.from_angle(.43+k*.64)*r*.728,r*.071,d+.016,DARK)
	_stick(Vector2(x,y),Vector2(x,y)+Vector2.from_angle(1.972+k*.313)*r*.556,r*.093,d+.017,DARK)
	_disk(x,y,r*.107,d+.021,WAX,8)

func _sail(x:float,y:float,w:float,d:float)->void:
	var o:=Vector2(x,y)
	_quad(o+Vector2(-.52,.225)*w,o+Vector2(-.318,0.)*w,o+Vector2(.34,0.)*w,o+Vector2(.51,.225)*w,d,HONEY)
	_stick(o,o+Vector2(0.,1.)*w,w*.038,d+.008,BRASS)
	_tri(o+Vector2(-.45,.308)*w,o+Vector2(-.042,.308)*w,o+Vector2(-.042,.88)*w,d+.017,LIGHT)
	_tri(o+Vector2(.053,.31)*w,o+Vector2(.437,.31)*w,o+Vector2(.053,.747)*w,d+.016,NOTE)
	_tri(o+Vector2(0.,1.)*w,o+Vector2(.21,.912)*w,o+Vector2(.0,.84)*w,d+.018,WAX)

func _quill(x:float,y:float,w:float,d:float)->void:
	var o:=Vector2(x,y)
	_stick(o,o+Vector2(.58,1.)*w,.037*w,d,GOLD)
	_quad(o+Vector2(.1,.31)*w,o+Vector2(.11,.75)*w,o+Vector2(.65,1.15)*w,o+Vector2(.48,.67)*w,d+.006,LIGHT)
	_stick(o+Vector2(.12,.25)*w,o+Vector2(.566,1.045)*w,.021*w,d+.011,BRASS)
	for j in 3:_stick(o+Vector2(.23+.09*j,.443+.14*j)*w,o+Vector2(.51+.051*j,.60+.13*j)*w,.022*w,d+.009,ink)

# Two shelf heights and a sill counter, all dimensions relative to one arch.
func _stock(kind:String,k:int)->void:
	# Backing and two shelves. The slot under the lintel is for the cornice.
	var timber:=ink.darkened(.54)
	_rect(0.,1.36,1.995,1.871,.384,timber,.034)
	for j in 8:
		_rect((j-3.5)*.245,1.37,.239,1.815,.388,ink.lerp(BARK,.61).darkened(.22+.044*(j%3)))
	_rect(0.,1.395,1.979,.152,.392,DARK)
	_rect(0.,2.176,1.98,.162,.392,DARK)
	for y0 in [.526,1.351]:
		var y:float=y0
		var row:=int(y>.8)
		_rect(0.,y-.068,2.026,.138,.496,WOOD,.107)
		_rect(0.,y-.021,2.064,.035,.508,HONEY,.026)
		match kind:
			"letter":
				if k%2==row:
					_parcel(-.576,y,.677,.352,.449,HONEY)
					_parcel(-.471,y+.352,.472,.244,.44,ROSE)
					_parcel(.377,y,.777,.506,.441,NOTE)
					_envelope(.443,y+.205,.361,.461)
				else:
					for j in 3:
						_envelope((j-1)*.579,y+.208,.514,.449)
						_envelope((j-1)*.579,y+.554,.44,.429)
						if j<2:_rect((j-.5)*.579,y+.38,.032,.756,.474,WOOD,.063)
			"flower":
				for j in 3:
					_florist((j-1)*.612,y,.335+.023*((j+row)%2),.404,j+row+2)
			"clock","star":
				if row==0:
					_dial(-.514,y+.358,.35,.434,k)
					_dial(.458,y+.287,.28,.434,k+1)
					for j in 2:_rect(j*.959-.51,y+.055,.539,.101,.468,BRASS,.075)
				else:
					for j in 5:
						var t:=(j-2.)*.357
						_rect(t,y+.584,.015,.435,.423,BRASS)
						_spark(t,y+.293+(j%2)*.097,.165,.436,GOLD)
						_arc(t,y+.28,.157,.022,0.,TAU,.43,BRASS)
			"silk":
				for j in 6:
					var t:=(j-2.5)*.297
					_rect(t,y+.302,.271,.522,.446,COLORS[(j+3*row)%7],.042)
					_rect(t,y+.557,.275,.068,.453,NOTE)
					_rect(t,y+.241,.29,.108,.45,GOLD)
					_disk(t,y+.574,.108,.459,BARK,12,.347)
					_rect(t-.096,y+.363,.019,.386,.464,LIGHT)
			"tea","moon":
				if row==0:
					for j in 3:_cup((j-1)*.603,y,.221,.433,[LIGHT,ROSE,NOTE][j])
				else:
					for j in 5:_glass((j-2)*.369,y,.573+(j%2)*.134,.27,.44,COLORS[(j+3+k)%7])
			"sail":
				if row!=k%2:
					_sail(-.46,y,.76,.437)
					_sail(.425,y,.604,.437)
				else:
					_parcel(.49,y,.684,.452,.44,HONEY)
					_dial(-.406,y+.363,.356,.442,k)
			_:
				if row==(1 if k==2 else k%2):
					for j in 9:_folio((j-4)*.204,y,.19,.48+.069*((k+j*2)%4),.43+.005*(j%4),COLORS[(j+k)%7])
				else:
					for j in 4:_glass((j-1.5)*.45,y,.33+.04*(j%3),.302,.441,COLORS[(j+2)%7])
					_quill(-.26,y+.28,.405,.456)
					_quill(.192,y+.299,.368,.452)
		for j in 3:_rect((j-1)*.58,y-.069,.158,.056,.513,NOTE)
	# Integrated brass tracery sits in front of the display, not over the player.
	for j in [-1.,1.]:
		_rect(.983*j,1.361,.070,1.886,.518,ink,.157)
		_rect(.937*j,1.361,.014,1.805,.523,BRASS)
	_rect(0.,2.255,2.078,.086,.503,ink,.123)
	_rect(0.,.466,2.136,.108,.542,ink,.178)
	_rect(0.,.514,2.17,.032,.555,BRASS)
	cases+=1

func _door()->void:
	_rect(0.,.364,2.044,.175,.422,BARK,.087)
	_rect(0.,1.35,2.024,1.966,.409,BARK,.069)
	for k in [-1.,1.]:
		var x:float=k*.477
		_rect(x,1.383,.912,1.854,.438,ink,.028)
		_rect(x,1.752,.725,.868,.445,ink.darkened(.54))
		_rect(x,.913,.726,.565,.446,ink.darkened(.37))
		_rect(x,.913,.641,.489,.452,ink)
		_rect(x,1.731,.026,.841,.467,BRASS)
		_rect(x,1.735,.722,.032,.469,BRASS)
		for j in [-1.,1.]:
			_rect(x+j*.366,1.753,.031,.876,.466,BRASS)
			_rect(x,1.75+j*.433,.747,.027,.466,BRASS)
		_rect(k*.12,1.169,.109,.198,.461,BARK)
		_disk(k*.12,1.175,.046,.483,GOLD,10)
	_rect(0.,2.289,2.06,.106,.465,HONEY,.088)

func _fan()->void:
	var mid:=Vector2(0.,2.374)
	for j in 12:
		var a:=Vector2.from_angle(PI*j/12.)
		var b:=Vector2.from_angle(PI*(j+1)/12.)
		var c:Color=[ink.darkened(.20),ink,ink.lightened(.12)][j%3]
		_tri(mid,mid+a*.929,mid+b*.929,.312,c)
		_quad(mid+a*.724,mid+a*.883,mid+b*.883,mid+b*.724,.323,BRASS if j%3==2 else ink.lightened(.248))
		_stick(mid,mid+a*.94,.026,.335,WOOD)
	_arc(0.,2.374,.956,.061,0.,PI,.361,BRASS,18)
	_rect(0.,2.382,1.96,.064,.38,HONEY)
	_disk(0.,2.625,.246,.392,ink.darkened(.27))
	_spark(0.,2.627,.208,.4,GOLD)

func _crest(kind:String)->void:
	gilded=1.
	_disk(0.,0.,.606,.045,BARK,24)
	_disk(0.,0.,.58,.052,BRASS,24)
	_disk(0.,0.,.521,.064,ink,24)
	_arc(0.,0.,.479,.014,0.,TAU,.069,GOLD,24)
	match kind:
		"letter":_envelope(0.,0.,.682,.081)
		"flower":_bloom(0.,0.,.423,.092,LIGHT)
		"sail":_sail(0.,-.293,.658,.092)
		"star":_spark(0.,0.,.419,.092,GOLD)
		"clock":_dial(0.,0.,.396,.084,4)
		"moon":
			_disk(0.,0.,.36,.089,GOLD)
			_disk(.109,.082,.294,.098,ink)
			_spark(.16,.123,.148,.104,LIGHT)
		"silk":
			for i in [-1.,0.,1.]:
				_stick(Vector2(-.297,-.10+.145*i),Vector2(.297,.10+.145*i),.073,.085,GOLD if i==0. else LIGHT)
		"tea":
			_cup(0.,-.227,.286,.094,LIGHT)
			for j in 2:_arc((j-.53)*.166,.194,.106,.024,1.46,2.66,.087,GOLD,8)
		"book":
			for j in [-1.,1.]:
				_quad(Vector2(0.,-.264),Vector2(j*.321,-.166),Vector2(j*.321,.251),Vector2(0.,.149),.081,LIGHT)
		"pen":_quill(-.188,-.341,.603,.092)
	gilded=0.

func _trade_sign(width:float,kind:String)->void:
	# Suspended on the clear side of each awning, away from the original lamp.
	var x:=-width*.5+.521
	offset=Vector3(x,6.002,.14)
	right=Vector3.BACK
	near=Vector3.RIGHT
	_rect(1.106,0.,2.201,.077,.035,IRON,.07)
	_rect(.159,-.325,.167,.943,.079,IRON,.158)
	_arc(.29,-.81,.777,.054,0.,PI*.5,.04,IRON,10)
	_arc(.748,-.331,.262,.041,0.,TAU,.042,BRASS,14)
	_disk(2.24,0.,.086,.044,BRASS,8)
	moving=true
	for j in [-1.,1.]:
		_rect(1.569+.256*j,-.404,.037,.808,.025,BRASS,.05)
	for j in 24:
		var a:=Vector2(1.569,-.981)+Vector2.from_angle(TAU*j/24.)*.605
		var b:=Vector2(1.569,-.981)+Vector2.from_angle(TAU*(j+1)/24.)*.605
		_polygon(_point(a,-.044),_point(a,.044),_point(b,.044),_point(b,-.044),HONEY,Vector3.UP)
	offset+=Vector3(0.,-.981,1.569)
	_crest(kind)
	right=-right
	near=-near
	_crest(kind)
	moving=false

func _assemble(m:Node3D,b:Dictionary,idx:int)->void:
	var label:String=CASES[idx][0]
	var kind:String=CASES[idx][1]
	ink=Color(CASES[idx][2])
	var edge:=2 if String(b.group).contains(":-1:") else 0
	var a:Vector3=m.pos(b.polygon[edge])
	var q:Vector3=m.pos(b.polygon[(edge+1)%4])
	var center:Vector3=m.pos(b.centre)
	var o:Vector3=(a+q)*.5
	o.y=m.ground(center.x,center.z)
	var u:Vector3=(q-a).normalized()
	var n:=u.cross(Vector3.UP)
	if n.dot(o-center)<0.:
		u=-u
		n=-n
	var w:=a.distance_to(q)
	var bays:=maxi(2,roundi(w/3.59))
	var dx:=w/bays
	face=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var node:=MeshInstance3D.new()
	node.name="R317_Case_%04d"%idx
	node.transform=Transform3D(Basis(u,Vector3.UP,n),o)
	right=Vector3.RIGHT
	near=Vector3.BACK
	for j in bays:
		offset=Vector3((j+.5)*dx-w*.5,0.,0.)
		sc=minf(1.28,dx*.367)
		# Keep vertical marks at a constant height under every arch.
		panel=.71
		_fan()
		if j==idx%bays:
			panel=.31
			_door()
		else:
			panel=1.
			_stock(kind,j)
	offset=Vector3.ZERO
	sc=1.
	# Tie the plaque to the hem, not the plaster behind it; even from
	# the pedestrian camera the scalloped awning no longer cuts the type.
	offset=Vector3(0.,0.,1.186)
	panel=.14
	_rect(0.,3.358,minf(w-.34,4.13),.556,.545,WOOD,.219)
	_rect(0.,3.358,4.028,.476,.568,BRASS,.063)
	_rect(0.,3.358,3.932,.418,.581,ink,.047)
	for j in [-1.,1.]:_spark(j*1.644,3.358,.121,.595,GOLD)
	var title:=Label3D.new()
	title.font=load("res://assets/TypeSans.otf")
	title.text=label
	title.font_size=72
	title.pixel_size=.00464
	title.modulate=LIGHT
	title.outline_modulate=IRON
	title.outline_size=4
	title.position=offset+Vector3(0.,3.347,.603)
	title.visibility_range_end=65.
	node.add_child(title)
	_trade_sign(w,kind)
	node.mesh=face.commit()
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=135.
	m.add_child(node)
	active+=1

func fit(world:Node3D,layout:Dictionary)->void:
	mat=ShaderMaterial.new()
	mat.shader=GLAZE
	for b in layout.parcels:
		var idx:=int(String(b.id).substr(1))
		if CASES.has(idx):_assemble(world,b,idx)
	world.stats["r317_shops"]={"fronts":active,"bays":cases,"triangles":triangles}
