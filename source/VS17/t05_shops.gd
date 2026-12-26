extends "res://r321_bridge.gd"
# All three storefronts share the original arch axes, footway and balcony.
const JADE:=Color("22685c")
const BLUE:=Color("254d76")
const WINE:=Color("843444")
const CREAM:=Color("ffedc0")
const NIGHT:=Color("222738")
const MINT:=Color("91ffdb")
const TEA:=Color("5c9f7c")
const SPINES:=[WINE,JADE,BLUE,Color("ab6335"),Color("94618c"),Color("b64e42"),TEA,Color("d59c50")]
var lettering:=SystemFont.new()
var fronts:=[]
func start(city:Node3D)->void:
	name="T05_EastStreet"
	town=city
	world=city.get_parent()
	lettering.font_names=PackedStringArray(["KaiTi","Microsoft YaHei","SimSun"])
	mat=ShaderMaterial.new()
	mat.shader=preload("res://t05_paint.gdshader")

func finish()->void:
	_flush("EastShops",205.)
	town.stats["t05_shops"]=[fronts,triangles]
	var courier:=preload("res://t06_mail.gd").new()
	courier.name="EastCourier"
	add_child(courier)
	courier.setup(world)

func _physics_process(_dt:float)->void:
	if is_instance_valid(world) and world.started:
		mat.set_shader_parameter("warm08",world.painted_light)
		mat.set_shader_parameter("evening",clampf(world.night_mix+.65*world.dusk_mix,0.,1.))

func _line3(a:Vector3,b:Vector3,w:float,c:Color,k:=1.)->void:
	var d:=(b-a).normalized()
	var u:=d.cross(Vector3.BACK if absf(d.z)<.93 else Vector3.RIGHT).normalized()
	_block((a+b)*.5,(b-a)*.5,u*w*.5,d.cross(u)*w*.5,c,k)

func _disc(at:Vector3,u:Vector3,v:Vector3,c:Color,k:=1.)->void:
	var segments:=8 if u.length()<.1 else 28
	for j in segments:
		var a:=j*TAU/segments
		var b:=(j+1)*TAU/segments
		_tri(at,at+u*cos(a)+v*sin(a),at+u*cos(b)+v*sin(b),c,k)

func _spark(at:Vector3,u:Vector3,v:Vector3,c:Color)->void:
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			_q(at,at+s*u,at+(s*u+t*v)*.234,at+t*v,c,1.)

func _plaque(x:float,y:float,z:float,w:float,title:String,paint:Color)->void:
	_box(x,y,z,w,.77,.17,WOOD)
	for side:float in [-1.,1.]:
		_box(x+side*w*.4,y+.073,z+.313,.137,.459,.508,WOOD)
	_face(x,y,z-.093,w-.058,.696,BRASS,1.)
	_face(x,y,z-.104,w-.12,.617,paint)
	for side:float in [-1.,1.]:
		_spark(Vector3(x+side*(w*.5-.287),y,z-.12),Vector3.RIGHT*.125,Vector3.UP*.231,GOLD)
		_face(x+side*(w*.25+.383),y,z-.122,w*.5-1.66,.024,GOLD,1.)
	var plaque:=Label3D.new()
	plaque.name="Name_"+title
	plaque.font=lettering
	plaque.font_size=110
	plaque.pixel_size=.0048
	plaque.text=title
	plaque.modulate=Color("ffe4a2")
	plaque.outline_size=6
	plaque.outline_modulate=NIGHT
	plaque.rotation.y=atan2(-zaxis.x,-zaxis.z)
	plaque.position=_p(Vector3(x,y,z-.14))
	plaque.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plaque.visibility_range_end=85.
	add_child(plaque)

func _mail(at:Vector3,r:float,flat:=false)->void:
	var u:=Vector3.RIGHT*r
	var v:=(Vector3.BACK if flat else Vector3.UP)*r*.629
	var n:=(Vector3.UP if flat else Vector3.FORWARD)*.012
	_q(at-u-v,at+u-v,at+u+v,at-u+v,CREAM,1.)
	_tri(at-u+v+n,at+u+v+n,at-v*.46+n,BRASS,1.)
	_tri(at-u*.92+v+n*2.,at+u*.92+v+n*2.,at-v*.2+n*2.,Color("fff7e0"),1.)
	_disc(at-v*.12+n*3.,u*.174,v*.277,WINE)
	for s:float in [-1.,1.]:
		for j in 3:
			var p:=at+s*u*1.13+v*(.41-j*.526)
			var d:=s*u*(1.2-j*.3)
			_q(p,p+d+v*.48,p+d*.77+v*.01,p-v*.29,GOLD,1.)

func _blade(x:float,book:bool,paint:Color)->void:
	_box(x,4.34,11.066,.11,.095,1.98,NIGHT)
	_line3(Vector3(x,4.87,11.96),Vector3(x,4.34,10.38),.072,BRASS)
	var hub:=Vector3(x,3.46,10.82)
	for s:float in [-1.,1.]:
		_box(x,4.056,10.82+s*.322,.039,.51,.039,BRASS)
		_disc(hub+s*Vector3.RIGHT*.071,Vector3.BACK*.614,Vector3.UP*.6,NIGHT,0.)
		var at:=hub+s*Vector3.RIGHT*.076
		var u:=Vector3.BACK*s
		var v:=Vector3.UP
		var n:=Vector3.RIGHT*s*.009
		_disc(at,u*.574,v*.56,GOLD)
		_disc(at+n,u*.532,v*.522,paint,0.)
		at+=n*2.
		if book:
			for side:float in [-1.,1.]:
				var d:=u*side
				_q(at-v*.236,at+d*.36-v*.141,at+d*.36+v*.17,at+v*.059,CREAM)
				_line3(at-v*.305,at+d*.397-v*.19,.03,GOLD)
				_spark(at+d*.223+v*.266,d*.052,v*.077,GOLD)
			_line3(at+n-v*.239,at+n+v*.056,.018,BRASS)
			_spark(at+v*.24,u*.096,v*.156,GOLD)
		else:
			_disc(at+u*.248-v*.038,u*.123,v*.112,GOLD)
			_disc(at+n+u*.248-v*.038,u*.079,v*.068,paint,0.)
			_disc(at+2.*n-v*.038,u*.24,v*.2,CREAM)
			_q(at-u*.25+3.*n,at+u*.25+3.*n,at+u*.25+v*.19+3.*n,at-u*.25+v*.19+3.*n,paint)
			_line3(at-u*.25+4.*n,at+u*.25+4.*n,.032,GOLD)
			_disc(at-v*.252,u*.31,v*.038,GOLD)
			for t:float in [-.12,0.,.12]:
				var last:=at+u*t+v*.05
				for j in 7:
					var next:=at+u*(t+.028*sin(j*.94))+v*(.085+j*.036)
					_line3(last,next,.021,GOLD)
					last=next
	for j in 28:
		var a:=TAU*j/28.
		var b:=TAU*(j+1)/28.
		var p:=hub+Vector3(0.,.6*sin(a),.614*cos(a))
		var q:=hub+Vector3(0.,.6*sin(b),.614*cos(b))
		_q(p-Vector3.RIGHT*.076,q-Vector3.RIGHT*.076,q+Vector3.RIGHT*.076,p+Vector3.RIGHT*.076,WOOD)

func _lantern(x:float,y:float,z:float,c:Color)->void:
	_box(x,y,z,.256,.373,.256,c,2.)
	for t:float in [-1.,1.]:
		_box(x,y+t*.204,z,.341,.073,.341,BRASS,1.)
		for s:float in [-1.,1.]:
			_box(x+s*.123,y,z+t*.123,.029,.365,.029,NIGHT)
			var p:=Vector3(x+t*.213,y+.235,z+s*.213)
			_tri(p,Vector3(x,y+.436,z),p-Vector3.RIGHT*t*.426,BLUE if s==1. else BRASS)
			_tri(p,Vector3(x,y+.436,z),p-Vector3.BACK*s*.426,BLUE)
	_box(x,y+.453,z,.069,.116,.069,GOLD,1.)

func _planter(x:float,y:float,z:float,w:float,paint:Color)->void:
	_box(x,y,z,w,.259,.396,paint)
	_box(x,y+.111,z,w+.055,.061,.449,BRASS)
	for i in int(w*8.):
		var a:=Vector3(x-w*.49+.075+.124*i,y+.162+.098*sin(i*4.3+x),z-.181)
		for j in 3:
			var e:=a+Vector3(.18*(j-1),.129+.134*sin(j*2.+i),-.12)
			var half:=a.lerp(e,.5)
			_q(a,half+Vector3(.048,.042,0.),e,half-Vector3(.048,.042,0.),TEA if j==1 else JADE,4.)
		var bud:=a+Vector3(0.,.137,-.132)
		var tint:Color=[Color("ef8585"),CREAM,Color("c895e3"),GOLD][(i+int(x+8.))%4]
		for j in 5:
			_disc(bud+.052*_ray(j*TAU/5.,false),Vector3.RIGHT*.041,Vector3.UP*.042,tint,4.)
		_disc(bud+Vector3.FORWARD*.013,Vector3.RIGHT*.034,Vector3.UP*.034,GOLD)

func _canopy(x:float,w:float,y:float,z:float,paint:Color)->void:
	var stride:=w/11.
	for j in 11:
		var a:=Vector3(x-w*.5+j*stride,y,z)
		var u:=Vector3.RIGHT*stride
		var b:=a+Vector3(0.,-.426,-1.12)
		var c:=CREAM if j%2 else paint
		_q(a,a+u,b+u,b,c)
		_q(b,b+u,b+u-Vector3.UP*.138,b-Vector3.UP*.138,c)
		for t in 8:
			var m:=b+u*.5-Vector3.UP*.137
			_tri(m,m+_ray(PI*t/8.,false)*stride*.5*Vector3(1.,-.6,1.),m+_ray(PI*(t+1)/8.,false)*stride*.5*Vector3(1.,-.6,1.),c)
	for s:float in [-1.,1.]:
		var a:=Vector3(x+s*w*.493,y-.43,z)
		_line3(a,a+Vector3.FORWARD*1.12,.046,BRASS)
		_line3(a-Vector3.UP*.47,a+Vector3.FORWARD*1.01,.049,WOOD)

func _parcel(x:float,y:float,z:float,w:float,h:float,tint:Color)->void:
	_box(x,y+h*.5,z,w,h,.294,tint,4.)
	_box(x-.066,y+h*.5,z,.039,h+.01,.304,CREAM)
	_face(x,y+h*.64,z-.159,w,.028,CREAM,1.)
	_face(x+.095,y+h*.37,z-.162,.107,.071,CREAM,1.)

func _shelf(x:float,y:float,z:float,row:int,id:int)->void:
	_box(x,y,z,1.92,.076,.521,WOOD)
	_face(x,y,z-.267,1.9,.024,GOLD,1.)
	if id==45:
		for i in 12:
			var h:=.257+.043*((row*7+i*3)%5)
			var sx:=x-.7975+i*.145
			var tint:Color=SPINES[(row*2+i*5+int(i/3.))%8]
			if row==7 and i in [4,5,6,7,8]:
				if i==4:
					for j in 3:
						_box(x+.063,y+.114+.134*j,z,.642,.115,.311,SPINES[j*3],4.)
						_face(x+.063,y+.114+.134*j,z-.163,.565,.073,CREAM,1.)
				continue
			_box(sx,y+.038+h*.5,z,.134,h,.25,tint,4.)
			_face(sx,y+h-.035,z-.134,.113,.028,GOLD,1.)
			_face(sx,y+.099,z-.134,.113,.017,CREAM,1.)
	else:
		for i in 3:
			var sx:=x+(i-1)*.58
			var tint:Color=SPINES[(i+row*3)%8]
			if id==44:
				_parcel(sx,y+.038,z,.41+.044*i,.267+.04*((i+row)%4),[HONEY,ROSE,CUT][(i+row+int(row/3.))%3])
			else:
				var h:=.207+.052*((i+row)%4)
				_box(sx,y+.038+h*.5,z,.299,h,.302,tint,4.)
				_box(sx,y+h+.044,z,.335,.062,.334,BRASS,1.)
				_box(sx,y+h+.099,z,.082,.053,.079,GOLD)
				_face(sx,y+.038+h*.5,z-.16,.178,.112,CREAM,4.)
				_spark(Vector3(sx,y+.038+h*.5,z-.168),Vector3.RIGHT*.045,Vector3.UP*.051,JADE)

func _display_case(x:float,id:int,paint:Color,index:int)->void:
	_box(x,1.61,13.079,2.,2.67,.126,NIGHT)
	_box(x,.488,12.733,2.,.714,.762,paint)
	_box(x,.82,12.582,2.,.136,.643,CUT)
	for i in 3:_shelf(x,.931+i*.542,12.764,index*3+i,id)
	for side:float in [-1.,1.]:
		_box(x+side*.927,1.816,12.418,.111,2.14,.232,paint)
		_face(x+side*.919,1.81,12.29,.024,1.896,BRASS)
		_box(x+side*.862,1.81,12.759,.054,1.864,.64,paint)
	_box(x,2.571,12.581,1.889,.106,.597,paint)
	_box(x,2.776,12.764,1.886,.335,.363,GLASS,3.)
	for j in 7:
		_spark(Vector3(x+.261*(j-3),2.775,12.542),Vector3.RIGHT*.088,Vector3.UP*.131,GOLD if j%2==1 else CREAM)
	if id==43:_planter(x,.866,12.105,1.82,JADE)
	if id==44:
		if index==1:_mail(Vector3(x,.513,12.32),.285)
		else:
			_face(x,.52,12.333,1.12,.234,BRASS,1.)
			_face(x,.52,12.319,.996,.141,NIGHT)
			_box(x,.648,12.236,1.203,.055,.228,GOLD)
	if id==45:
		for s:float in [-1.,1.]:
			_face(x+s*.527,.52,12.327,.584,.022,BRASS,1.)
			_spark(Vector3(x+s*.232,.52,12.325),Vector3.RIGHT*.046,Vector3.UP*.069,GOLD)
		_disc(Vector3(x,.51,12.329),Vector3.RIGHT*.175,Vector3.UP*.175,CREAM)
		_disc(Vector3(x-.056,.553,12.311),Vector3.RIGHT*.146,Vector3.UP*.146,paint,0.)

func _airmail()->void:
	# All marker inlays sit flush with the existing 6 x 4 m solid.
	_pave(-2.56,8.041,2.56,11.936,4.612,Color("345269"))
	for s:float in [-1.,1.]:
		_pave(2.36*s,8.112,2.42*s,11.86,4.626,GOLD)
		for j in 5:
			_pave(s*2.16,8.29+j*.677,s*2.28,8.618+j*.677,4.628,CREAM,1.)
		_box(s*2.78,5.403,8.309,.259,1.583,.258,BLUE)
		_box(s*2.78,6.098,8.309,.332,.083,.332,GOLD)
		_lantern(s*2.78,6.38,8.309,MINT)
		_box(s*2.78,5.519,10.21,.264,.051,3.427,BRASS,1.)
		_spark(Vector3(s*2.54,4.309,7.971),Vector3.RIGHT*.191,Vector3.UP*.199,GOLD)
	for j in 48:
		var a:=j*TAU/48.
		var b:=(j+1)*TAU/48.
		var m:=Vector3(0.,4.631,9.84)
		var u:=_ray(a,true)*Vector3(1.89,1.,1.422)
		var v:=_ray(b,true)*Vector3(1.89,1.,1.422)
		_q(m+u,m+v,m+.962*v,m+.962*u,GOLD,1.)
	_mail(Vector3(0.,4.648,9.84),.727,true)
	_box(0.,5.947,11.806,2.026,2.732,.138,BLUE)
	_box(0.,6.028,11.702,1.773,1.156,.098,NIGHT)
	for j in 3:
		for i in 5:
			var x:float=(i-2)*.322
			var y:float=5.702+j*.327
			_face(x,y,11.626,.302,.293,WOOD,4.)
			_face(x,y+.027,11.611,.24,.125,CREAM if (i+j)%3 else ROSE,4.)
			_disc(Vector3(x,y+.025,11.59),Vector3.RIGHT*.035,Vector3.UP*.035,WINE)
	_box(0.,5.477,11.567,2.182,.138,.624,WOOD)
	_face(0.,5.512,11.243,2.165,.035,GOLD,1.)
	_parcel(-.592,5.551,11.43,.45,.331,HONEY)
	_parcel(.61,5.551,11.432,.534,.254,CUT)
	for j in 9:
		_box((j-4)*.207,5.008,11.716,.144,.674,.084,Color("366089"))
	_box(0.,5.05,11.628,1.418,.244,.119,BRASS,1.)
	_face(0.,5.05,11.555,1.272,.139,NIGHT)
	_box(0.,6.976,11.659,2.147,.654,.297,BLUE)
	_mail(Vector3(0.,6.984,11.479),.387)
	_canopy(0.,2.58,7.716,11.965,BLUE)

func shop(origin:Vector3,tangent:Vector3,width:float,id:int)->void:
	_frame(origin,tangent)
	fronts.append([id,origin])
	var paint:Color=[JADE,BLUE,WINE][id-43]
	var entry:int=[0,2,1][id-43]
	var edge:=-(width-.85)*.5
	for j in 3:
		var w:=2.16 if j==entry else (width-.85-2.16)*.5
		if j!=entry:_display_case(edge+w*.5,id,paint,j)
		edge+=w
	for s:float in [-1.,1.]:
		var x:=s*(width*.5-.224)
		_box(x,2.05,11.958,.252,2.58,.097,paint)
		_face(x,2.05,11.896,.038,2.357,BRASS,1.)
		if id!=44:
			_box(x,3.179,11.749,.076,.07,.5,WOOD)
			_lantern(x,2.689,11.532,Color("ffcf79"))
	match id:
		43:
			_blade(-3.353,false,JADE)
			_plaque(.64,3.984,11.603,4.46,"风铃茶屋",JADE)
			_canopy(1.081,4.53,3.55,12.04,JADE)
			# Hanging wind bell at the recessed entrance.
			_box(-2.278,3.476,12.317,.033,.442,.033,BRASS)
			for i in 5:
				_box(-2.278,3.273-i*.051,12.317,.166+i*.046,.055,.166+i*.046,GOLD,1.)
			_box(-2.278,2.922,12.317,.018,.262,.018,BRASS)
			_box(-2.278,2.675,12.317,.113,.316,.026,Color("cd5d4a"),4.)
			_spark(Vector3(-2.278,2.693,12.295),Vector3.RIGHT*.04,Vector3.UP*.081,CREAM)
			for i in 3:_planter((i-1)*2.17,4.62,11.685,1.54,JADE)
		44:
			_plaque(0.,4.093,8.021,4.292,"云翼邮局",BLUE)
			_airmail()
		45:
			_blade(3.29,true,WINE)
			_plaque(0.,3.909,11.424,4.64,"星月书房",WINE)
			_planter(0.,4.759,10.695,3.22,WINE)
			_box(0.,4.527,11.237,3.701,.164,1.438,WINE)
			_face(0.,4.545,10.509,3.666,.034,GOLD,1.)
