extends "res://r321_bridge.gd"
## The wall walk. Reuse the R321 vertex builder, not the station builder:
## no data or replacement from the completed southwest street passes through here.
const GLAZE:=preload("res://r323_ring.gdshader")
const CREAM:=Color("dfd0af")
const QUARTZ:=Color("e2d2ba")
const MOSS:=Color("658073")
const CLAY:=Color("a75840")
const SEP:=Color("bd9368")
const PEARL:=Color("ecdfca")
const INDIGO:=Color("455975")
const BLUSH:=Color("cfa58d")
const WARM:=Color("b99e85")
const LT:=Color("fcd694")
const AQUA:=Color("6cbcb1")
const BANDS:=[TEAL,RED,INDIGO,Color("747453"),Color("805470")]
var sections:=0
var spires:=0
var ids:=[]
var arcades:={}
var gate_info:=[]
func build(game:Node)->void:
	name="R323_CurtainAndCrossings"
	world=game
	town=game.v7_wonders
	mat=ShaderMaterial.new()
	mat.shader=GLAZE
	var t:=Time.get_ticks_usec()
	_rim()
	_thresholds()
	_portal(1)
	_portal(2)
	_spans()
	_crossings()
	town.stats["r323_ring"]={"sections":sections,"towers":spires,"gates":gate_info,"high":arcades,"low":ids,"batches":get_child_count(),"triangles":triangles,"microseconds":Time.get_ticks_usec()-t}
func _physics_process(dt:float)->void:
	if not world or not world.is_physics_processing() or not world.started or not world._can_walk():return
	mat.set_shader_parameter("street_air",world.air_field.wave)
	wind+=dt*1.8
	mat.set_shader_parameter("wind",wind)
	mat.set_shader_parameter("sunset",clampf(world.night_mix+.60*world.dusk_mix,0.,1.))
func _glyph(x:float,y:float,z:float,r:float,hue:Color,style:int)->void:
	for i in 10:
		var a:=_ray(i*TAU/10.,false)
		var b:=_ray((i+1)*TAU/10.,false)
		var v:=Vector3(x,y,z)
		_q(v+a*r,v+b*r,v+b*r*.856,v+a*r*.856,GOLD if i%2 else BRASS,5.)
		_tri(v,v+a*r*.856,v+b*r*.856,hue)
	var p:=Vector3(x,y,z+signf(z)*.02)
	if style%3==0:
		for i in 4:
			var u:=_ray(PI*i*.5,false)*r
			var v:=_ray(PI*i*.5+.786,false)*r*.27
			_tri(p,p+u*.832,p+v,GOLD,5.)
			_tri(p,p+u*.832,p-v+D(u,v),PEARL,5.)
	elif style%3==1:
		# Paired sails and a low hull for the grain merchants.
		_tri(p+Vector3(-.54,.02,0.)*r,p+Vector3(-.03,.722,0.)*r,p+Vector3(-.03,.02,0.)*r,PEARL)
		_tri(p+Vector3(.52,.02,0.)*r,p+Vector3(.043,.51,0.)*r,p+Vector3(.043,.02,0.)*r,GOLD,5.)
		_q(p+Vector3(-.739,-.079,0.)*r,p+Vector3(.724,-.079,0.)*r,p+Vector3(.354,-.416,0.)*r,p+Vector3(-.441,-.416,0.)*r,BRASS,5.)
	else:
		# Sprig with a longer central leaf.
		for k in 3:
			var a:=_ray(.662+.91*k,false)*r
			var b:=_ray(.662+.91*k+PI*.5,false)*r*.173
			var q:=p-Vector3.UP*.41*r
			_q(q,q+a*.56+b,q+a*(1.071 if k==1 else .84),q+a*.565-b,GOLD if k==1 else PEARL,5.)
func D(u:Vector3,v:Vector3)->Vector3:
	return u.normalized()*u.dot(v)*2.
func _riser(x:float,y:float,z:float,h:float,tint:Color)->void:
	var p:=Vector3(x,y,z)
	var fr:=signf(z)
	_face(x,y,z,.598,h,PEARL)
	_face(x,y,z+fr*.044,.422,h-.12,tint,4.)
	_face(x,y,z+fr*.06,.056,h-.136,INK)
	_face(x,y,z+fr*.062,.455,.064,INK)
	var a:=p+Vector3.UP*h*.5
	_tri(a-Vector3.RIGHT*.30,a+Vector3.UP*.297,a+Vector3.RIGHT*.30,PEARL)
	_face(x,y-.5*h,z+fr*.089,.818,.114,ASH)
func _gas(x:float,y:float,z:float,h:float,tint:Color)->void:
	_box(x,y+h*.5,z,.097,h,.097,IRON)
	_box(x,y+.071,z,.252,.154,.247,BRASS,5.)
	var p:=Vector3(x,y+h,z)
	for j in 4:
		var a:=_ray(.7854+j*PI*.5,true)
		var b:=_ray(.7854+(j+1)*PI*.5,true)
		var q:=p+Vector3.UP*.531
		_q(p+a*.138,p+b*.138,q+b*.264,q+a*.264,LT,9.)
		_q(p+a*.152,p+a*.152+(b-a)*.028,q+a*.286+(b-a)*.028,q+a*.286,INK)
		_q(q+a*.321,q+b*.321,q+b*.321+Vector3.UP*.044,q+a*.321+Vector3.UP*.044,BRASS,5.)
		_tri(q+a*.33+Vector3.UP*.043,q+b*.33+Vector3.UP*.043,q+Vector3.UP*.33,tint)
	_box(x,y+h+.882,z,.092,.171,.092,GOLD,5.)
func _stone_wing(u:Vector2,v:Vector2,y:float,i:int)->void:
	var w:=u.distance_to(v)*.5
	var q:=u.lerp(v,.5)
	var lin:=Vector3(q.x,0.,q.y)
	_frame(lin,Vector3(v.x-u.x,0.,v.y-u.y))
	var top:float=town._r33.DECK
	var kind:=int(i/13)%5
	var accent:Color=BANDS[kind]
	var body:Color=[Color("d7c7aa"),Color("d4b99f"),Color("ccc3b3"),Color("cfbf9c")][int(i/24)%4]
	# All walls stop at existing gate cuts. The southwest extension already
	# dresses the upper *inside* face of the curtain on bays 96–107.
	_arcade(w,y,i,q)
	for side in [1.]:
		var z:float=side*3.99
		# Mark only the two curtain faces for the filtered stone finish.
		sem=1.
		_face(0.,y+9.286,z,w*2.-.014,12.116,body,1.)
		sem=0.
		_face(0.,y+14.73,z+side*.035,w*2.-.014,.196,ASH)
		_face(0.,y+14.838,z+side*.044,w*2.-.014,.11,PEARL)
		if not (side>0. and i>=96 and i<108):
			# The old projecting cap is now a deep string course. Its upper
			# gallery has an absolute frieze, tying the varied plinths together.
			var y0:=y+16.28
			var y1:=top-1.037
			var mid:=(y0+y1)*.50
			var height:=y1-y0
			sem=1.
			_face(0.,mid,z,w*2.-.036,height,body,1.)
			sem=0.
			_face(0.,y1-.43,z+side*.077,w*2.-.036,.274,WARM)
			if w>3.32:
				# Edge pilasters cast a narrow drawn shadow onto the interior.
				if side>0.:
					_face(w-.580,mid,z+side*.041,.982,height-.084,CREAM,1.)
					_face(w-1.093,mid,z+side*.045,.127,height-.091,ASH)
				if i%2==1 or side>0. and i%3!=0:
					var v0:=top-4.923
					var hue:=Color("726d68") if side<0. else Color("59646d")
					for x in [-w*.424,w*.424]:
						_face(x,v0,z+side*.065,.941,2.429,PEARL)
						_face(x,v0,z+side*.096,.448,2.134,hue)
						_face(x,v0-1.247,z+side*.139,1.269,.207,ASH)
						_tri(Vector3(x-.491,v0+1.199,z+side*.066),Vector3(x+.491,v0+1.199,z+side*.066),Vector3(x,v0+1.716,z+side*.066),PEARL)
		if w<2.94:continue
		_face(-w+.46,y+9.163,z+side*.054,.801,12.371,CREAM,1.)
		_face(-w+.904,y+9.153,z+side*.062,.10,12.376,ASH)
		if i%4==1 or i%7==0:
			var c:float=z+side*.152
			_face(.0,y+12.141,c,2.192,5.043,accent)
			_tri(Vector3(-1.096,y+9.628,c),Vector3(1.096,y+9.628,c),Vector3(.0,y+8.42,c),accent)
			_face(0.,y+14.68,c+side*.044,2.58,.169,GOLD,5.)
			for s in [-1.,1.]:_face(s*.945,y+12.148,c+side*.025,.088,4.99,BRASS,5.)
			_glyph(.0,y+12.43,c+side*.048,.77,accent,kind)
			if side>0.:_face(0.,y+10.223,c+.052,.096,2.146,GOLD,5.)
		elif i%3!=1:
			sem=.17
			for f in [-2.1,0.,2.1]:_riser(f,y+12.56,z+side*.044,1.93,GLASS)
			sem=0.
	# Butt joints use a common radial normal, so paving closes at both
	# edges of the walk without overlapping a duplicate coplanar tile.
	_frame(Vector3.ZERO,Vector3.RIGHT)
	var norm_a:=Vector3(u.x/500./500.,0.,u.y/410./410.).normalized()*3.374
	var norm_b:=Vector3(v.x/500./500.,0.,v.y/410./410.).normalized()*3.374
	var a:=Vector3(u.x,top+.017,u.y)
	var b:=Vector3(v.x,top+.017,v.y)
	_q(a+norm_a,b+norm_b,b-norm_b,a-norm_a,Color("d8c9ae"),2.)
func _rim()->void:
	for i in 245:
		var u:Vector2=town._wallpos(TAU*i/245.)
		var v:Vector2=town._wallpos(TAU*(i+1)/245.)
		var skip:=false
		for ar in town.data.wall.gates:
			var c:=Vector2(ar[0],ar[1])
			if u.lerp(v,.5).distance_to(c)>32.:continue
			var t:=Vector2(-c.y/410.,c.x/500.).normalized()
			var x:float=(u-c).dot(t)
			var y:float=(v-c).dot(t)
			if y<=-10.60 or x>=10.60:continue
			if not (x< -10.60 or y>10.60):
				skip=true
				break
			if x < -10.60:v=u.lerp(v,(-10.6-x)/(y-x))
			else:u=u.lerp(v,(10.6-x)/(y-x))
			break
		if not skip and u.distance_to(v)>.10:
			var p:=u.lerp(v,.5)
			var y:float=maxf(town.ground(p.x,p.y),3.5)
			_stone_wing(u,v,y,i)
			sections+=1
		if i%17==16 or i==244:
			_flush("Curtain_%03d"%i,970.)
	for i in 26:
		var p:Vector2=town._wallpos(TAU*i/26.)
		var skip:=false
		for a in town.data.wall.gates:
			if p.distance_to(Vector2(a[0],a[1]))<31.:skip=true
		if skip:continue
		var k:int=town._r33.id(p)
		var fortified:bool=k>=0 and p.distance_to(town._r33.anchor(k))<26.
		if k==2 and p.distance_to(town._r33.NE_LOW)<2.:fortified=true
		var center:=Vector3(p.x,0.,p.y)
		if center.distance_to(TOWER)<.15:continue
		if fortified:
			var high:float=town._r33.DECK
			_drum(center,20,7.62,7.62,high-1.,float(town.ground(p.x,p.y)),INDIGO,true)
		else:
			var foot:float=maxf(town.ground(p.x,p.y),3.)
			var hue:Color=[INDIGO,TEAL,RED,Color("7d6756")][i%4]
			_drum(center,12,7.56,7.40,town._r33.DECK-.98,foot+3.39,hue,false)
			_rooflet(center,12,town._r33.crown(-1),8.65,10.4,Color("495d76") if i%3 else Color("466d73"))
		_watch_base(center,fortified,i)
		spires+=1
		if spires%3==0:_flush("Turrets_%02d"%i,970.)
	if not vtx.is_empty():_flush("Turrets_last",970.)
func _drum(center:Vector3,qty:int,r0:float,r1:float,y1:float,y0:float,hue:Color,high:bool)->void:
	var t:=PI/qty
	for j in qty:
		var a:=_ray((j*2.+1.)*t,true)
		_frame(center,Vector3(a.z,0.,-a.x))
		var c0:=cos(t)*r0+.065
		var c1:=cos(t)*r1+.065
		var w0:=sin(t)*r0
		var w1:=sin(t)*r1
		_q(Vector3(-w0,y0,c0),Vector3(w0,y0,c0),Vector3(w1,y1,c1),Vector3(-w1,y1,c1),Color("d3c4a7"),1.)
		_face(0.,y1-3.07,c1+.093,w1*2.02,.328,hue)
		_face(0.,y1-2.793,c1+.12,w1*2.035,.165,BONE)
		sem=.292+.231*(j%2)
		_riser(0.,y1-1.557,c1+.113,1.545,GLASS)
		if high or j%2==0:
			_riser(0.,lerpf(y0,y1,.5),lerpf(c0,c1,.5)+.082,2.141,GLASS)
		if high and j%3==0:
			_glyph(0.,y1-5.6,c1+.173,.863,hue,j)
		sem=0.
func _rooflet(p:Vector3,sides:int,bottom:float,radius:float,h:float,tint:Color)->void:
	_frame(p,Vector3.RIGHT)
	var base:=Vector3.UP*(bottom+.004)
	var tip:=base+Vector3.UP*h
	for i in sides:
		var a:=_ray(i*TAU/sides,true)
		var b:=_ray((i+1)*TAU/sides,true)
		var u:=base+a*(radius+.071)
		var v:=base+b*(radius+.071)
		_tri(u,v,tip,tint.lightened(.025*(i%3)),7.)
		_q(u,v,v+Vector3.UP*.157,u+Vector3.UP*.157,BRASS,5.)
		if i%2==0:_tri(u+a*.062,v.lerp(u,.966)+a*.067,tip,ROSE)
# The west gate carries a star and split-leaf traveller's crest. The east gate
# carries the paired sails of the river merchants. No crest projects into a mouth.
func _portal(idx:int)->void:
	var q:Array=town.data.wall.gates[idx]
	var c:=Vector3(q[0],0.,q[1])
	var n:=Vector3(c.x/500.,0.,c.z/410.).normalized()
	var u:=Vector3(n.z,0.,-n.x)
	var y:=maxf(7.,town.ground(c.x,c.z))
	var hue:=TEAL if idx==1 else RED
	var key:=2 if idx==1 else 1
	for hand in [-1.,1.]:
		var t:=c+u*float(hand)*10.6
		_drum(t,16,5.65,5.65,y+22.86,y+3.285,hue,false)
		_rooflet(t,16,town._r33.crown(idx),6.52,10.7,Color("4d706f") if idx==1 else CLAY)
		# Each heraldic shield is placed normal to the actual flat tower face.
		for j in 16:
			var a:=_ray((2.*j+1.)*PI/16.,true)
			if absf(a.dot(n))<.975:continue
			_frame(t+Vector3.UP*y,Vector3(a.z,0.,-a.x))
			_box(0.,15.716,5.83,2.41,.181,.227,BRASS,5.)
			_face(0.,12.71,5.846,1.994,5.87,hue)
			_tri(Vector3(-.997,9.818,5.846),Vector3(.997,9.818,5.846),Vector3(0.,8.421,5.846),hue)
			for s in [-1.,1.]:
				_face(s*.891,12.74,5.86,.063,5.813,GOLD,5.)
				_face(s*.348,14.853,5.87,.029,1.391,GOLD,5.)
			_glyph(0.,12.674,5.903,.783,hue,key)
			_face(0.,10.689,5.872,.098,2.405,GOLD,5.)
			_face(0.,10.33,5.89,.673,.096,GOLD,5.)
			_box(0.,7.453,5.697,1.084,.22,.913,ASH)
			_gas(0.,7.542,6.022,.85,hue)
	_frame(c+Vector3.UP*y,u)
	for f in [-1.,1.]:
		var z:float=f*3.719
		var p:=Vector3(0.,8.05,z)
		for j in 25:
			var a:=_ray(PI*j/25.,false)
			var b:=_ray(PI*(j+1)/25.,false)
			var tip:=6.20 if j==12 else 5.876
			var shade:=CREAM if j%2 else PEARL
			_q(p+a*5.025,p+b*5.025,p+b*tip,p+a*tip,shade)
			var v:=p+Vector3.BACK*.021*float(f)
			_q(v+a*5.088,v+b*5.088,v+b*5.192,v+a*5.192,hue)
			_q(v+a*5.767,v+b*5.767,v+b*tip,v+a*tip,GOLD if j%4==0 else WARM,5.)
			_q(v+a*5.033,v+a*tip,v+(a*.936+b*.064)*tip,v+(a*.936+b*.064)*5.033,ASH)
		_face(0.,14.421,f*3.658,11.131,.815,hue)
		for y1 in [14.022,14.807]:_face(0.,y1,f*3.689,10.992,.065,GOLD,5.)
		_glyph(.0,14.242,f*3.836,1.042,hue,idx-1)
		for x in [-4.85,-3.48,-2.11,2.11,3.48,4.85]:
			var a:=Vector3(x,14.42,f*3.694)
			_q(a+Vector3.UP*.284,a+Vector3.RIGHT*.345,a-Vector3.UP*.284,a-Vector3.RIGHT*.345,GOLD if absf(x)>3. else PEARL,5.)
		for i in range(-3,4):
			sem=.33+.10*((i+3)%3)
			_face(1.56*i,16.38,3.526*f,.723,1.747,GLASS,4.)
			_face(1.56*i,16.38,3.566*f,.069,1.762,BRASS,5.)
			_face(1.56*i,16.49,3.566*f,.744,.062,BONE)
			sem=0.
			_face(i*1.97,19.47,3.596*f,1.162,1.247,CREAM,1.)
			_box(i*1.97,20.117,3.04*f,1.258,.136,1.175,PEARL)
		_face(0.,18.511,3.709*f,12.57,.16,hue)
		for s in [-1.,1.]:
			_glyph(s*4.721,12.848,f*3.849,.681,hue,key)
			_face(s*5.556,4.636,3.68*f,.148,6.512,hue)
			_box(s*5.436,8.205,3.622*f,1.223,.22,.293,BONE)
			_box(s*5.699,10.046,3.917*f,.328,.239,1.046,BRASS,5.)
			_gas(s*5.699,10.108,4.286*f,.626,hue)
	gate_info.append({"id":"G0%d"%(idx+1),"datum":y,"axis":n})
	_flush("PilgrimsGate" if idx==1 else "SailmakersGate",515.)
# Bands follow the actual polygonal vault chord by chord. Offsets project
# outward only: intrados and the west low-water envelope are untouched.
func _wedges(left:float,right:float,depth:float,crown:float,drop:float,n:int,hue:Color,limit:float=-999.)->void:
	for i in n:
		var a:=float(i)/n
		var b:=float(i+1)/n
		var x:=lerpf(left,right,a)
		var b2:=lerpf(left,right,b)
		var y0:=crown-drop+drop*sqrt(maxf(0.,4.*a*(1.-a)))
		var y1:=crown-drop+drop*sqrt(maxf(0.,4.*b*(1.-b)))
		if minf(absf(x),absf(b2))<maxf(4.8,(right-left)*.16):
			y0=maxf(y0,limit)
			y1=maxf(y1,limit)
		for s in [-1.,1.]:
			var z:float=depth*s
			var p:=Vector3(x,y0+.023,z)
			var q:=Vector3(b2,y1+.023,z)
			var h:=.717 if crown< -1. else .568
			var top:=Vector3.UP*h
			var lip:=Vector3.BACK*.018*float(s)
			var tint:Color=[QUARTZ,CREAM,PEARL,WARM,QUARTZ][(i+1)%5]
			_q(p,q,q+top,p+top,tint)
			_q(p+lip+top*.837,q+lip+top*.837,q+lip+top,p+lip+top,hue)
			var t:=p.lerp(q,minf(.123,.058/maxf(.21,b2-x)))
			_q(p+lip,t+lip,t+lip+top,p+lip+top,ASH)
			if i%4==1:_q(p+lip+top*.088,q+lip+top*.088,q+lip+top*.178,p+lip+top*.178,GOLD,5.)
func _spans()->void:
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://r32_arcades.json"))
	for br in raw.bridges:
		var a:=Vector3(br.a[0],br.a[1],br.a[2])
		var b:=Vector3(br.b[0],br.b[1],br.b[2])
		var w:float=br.width
		var drop:float=br.arch_drop
		var pts:Array=br.supports_m
		var first:=5 if br.id=="SW" else 0
		var advance:float=pts[first][0]
		var l:=a.distance_to(b)
		var style:int={"NW":2,"NE":1,"PW":0,"PE":0,"SW":0}[br.id]
		var tint:Color={"NW":TEAL,"NE":RED,"PW":LAPIS,"PE":INDIGO,"SW":LAPIS}[br.id]
		_frame(a,b-a)
		for j in range(first,pts.size()-1):
			var left:float=pts[j][0]+.47*pts[j][1]
			var right:float=pts[j+1][0]-.47*pts[j+1][1]
			_wedges(left,right,.37*w+.204,-1.2,drop,maxi(14,ceili((right-left)/1.1)),tint)
			for side in [-1.,1.]:
				var center:float=(left+right)*.5
				_face(center,-.509,side*(w*.5+.025),right-left,.66,QUARTZ,1.)
				_face(center,-.146,side*(w*.5+.042),right-left,.144,tint)
				_face(center,-.663,side*(w*.5+.047),right-left,.094,BRASS,5.)
				_glyph(center,-.598,side*(w*.5+.135),.518,tint,style)
		for j in range(first+1,pts.size()-1):
			var x:float=pts[j][0]
			var u:float=pts[j][1]
			var depth:=minf(w*.56,3.5)
			var wp:=_p(Vector3(x,0.,0.))
			var foot:float=town.ground(wp.x,wp.z)-a.y+.91
			var top:float=-1.82-drop
			var rise:=top-foot
			if rise<1.8:continue
			for s in [-1.,1.]:
				var plane:float=(depth*.5+.071)*s
				_face(x,top-rise*.5,plane,u,rise,CUT,1.)
				for edge in [-1.,1.]:
					_face(x+edge*u*.38,top-rise*.5,plane+s*.046,u*.169,rise,QUARTZ,1.)
				_face(x,top-.714,plane+s*.076,u+.01,.37,tint)
				_face(x,top-.995,plane+s*.079,u+.01,.175,BRASS,5.)
				if rise>7.:
					_glyph(x,top-2.185,plane+s*.095,u*.365,tint,style)
					_face(x,top-4.224,plane+s*.086,.126,2.471,BRASS,5.)
				# The cap, not a new post under the clear span.
				_face(x,-drop*.522-.9,(.37*w+.273)*s,u*.901,drop*.908,CREAM,1.)
				_face(x,-drop*.57-.83,(.37*w+.298)*s,u*.502,drop*.754,tint)
				_glyph(x,-drop*.57-.45,(.37*w+.334)*s,u*.348,tint,style)
		_pave(advance,-w*.42,l,w*.42,.018,QUARTZ,2.)
		var count:=ceili(l/3.3)
		for side in [-1.,1.]:
			var edge:float=side*(w*.5-.66)
			_pave(advance,edge-.052,l,edge+.052,.032,tint,0.)
			for j in range(1,count):
				var center:float=(j+.5)*l/count
				if center<advance+1. or j*l/count<3.85 or (j+1.)*l/count>l-3.85:continue
				_face(center,.427,side*(w*.5-.411),l/count,.53,CREAM,1.)
				_face(center,.643,side*(w*.5-.435),l/count,.068,tint)
				if j%9==4:_gas(center,1.206,side*(w*.5-.19),.894,tint)
		arcades[br.id]=pts.size()-1-first
		_flush("Arcade_"+br.id,441.)
func _crossings()->void:
	for b in town.data.bridges:
		if b.id in ["G01","BR01","BR04","BR17","BR18"]:continue
		var p:=Vector3(b.x,0.,b.z)
		var angle:=deg_to_rad(float(b.angle_deg))
		var f:=_ray(angle,true)
		var length:float=b.span
		var width:float=b.deck_width
		var t:=length*.5
		var a:=p-f*(t+2.5)
		var z:=p+f*(t+2.5)
		var gate:bool=b.waters.has("moat")
		if gate and town.stats.has("r323_approaches"):
			_approach_art(b)
			ids.append(b.id)
			_flush("Causeway_"+b.id,395.)
			continue
		var y:=maxf(maxf(town.ground(a.x,a.z),town.ground(z.x,z.z))+.35,7.4 if gate else 7.3)
		if b.clear_height_water!=null:y=maxf(y,b.clear_height_water+.95)
		if b.has("landing"):y=float(b.top)-.107
		var style:=2 if p.x<0. else (1 if p.z>155. else 0)
		var tint:Color=[LAPIS,RED,TEAL][style]
		var ornate:bool=b.id in ["BR02","BR13","BR20","BR25","BR26","BR10","BR09","BR14","G02","G03"]
		var marble:Color=QUARTZ if style==0 else CUT if style==1 else CREAM
		_frame(p+Vector3.UP*y,f)
		if not gate:
			var limit:float=5.8-y if float(b.clear_height_water)>=5.8 else -999.
			_wedges(-t,t,width*.501+.063,-.79,maxf(1.2,minf(y-1.9,5.1)),22,tint,limit)
		_pave(-t+.015,-width*.5+.573,t-.015,width*.5-.573,.107,marble,2.)
		if b.has("_quay_skin"):
			# Retain true running bond right up to the ashlar curb.
			for skin:PackedVector3Array in b._quay_skin:
				for k in range(0,skin.size(),4):
					var q:=PackedVector3Array()
					for j in 4:
						var loc:Vector3=skin[k+j]-pivot
						q.append(Vector3(xaxis.dot(loc),loc.y,zaxis.dot(loc)))
					var trim:=absf((q[0].z+q[1].z+q[2].z+q[3].z)*.25)>width*.5-.51
					_q(q[0],q[1],q[2],q[3],marble.darkened(.075) if trim else marble,2.)
			b.erase("_quay_skin")
		for s in [-1.,1.]:
			var edge:float=s*(width*.5-.30)
			var out:float=edge+s*.384
			var inner:float=edge-s*.347
			_face(0.,-.325,out,length,.607,CREAM,1.)
			_face(0.,.443,out,length,.85,marble,1.)
			_face(0.,.452,inner,length,.779,ROSE,1.)
			_face(0.,.665,inner-s*.019,length,.12,tint)
			_face(0.,.261,out+s*.023,length,.289,tint)
			_face(0.,.432,out+s*.037,length,.044,GOLD,5.)
			_pave(-t,edge-.292,t,edge+.292,.866,CREAM,2.)
			_pave(-t,edge-s*.721,t,edge-s*.887,.124,tint,0.)
			_pave(-t,edge-s*.899,t,edge-s*.951,.124,BRASS,5.)
			var count:=maxi(3,ceili(length/2.34))
			for i in count:
				var x:float=(i+.5)*length/count-t
				_face(x,.44,out+s*.079,.236,.826,PEARL)
				if (i+style)%3==0:
					var m:=Vector3(x,.373,out+s*.098)
					_q(m+Vector3.UP*.243,m+Vector3.RIGHT*.268,m-Vector3.UP*.243,m-Vector3.RIGHT*.268,BRASS,5.)
			for j in [-1.,0.,1.]:
				var x:float=j*length*.43
				_box(x,1.077,edge,.582,.12,.883,marble)
				_face(x,.603,edge-s*.429,.479,.819,tint)
				_glyph(x,.666,edge-s*.464,.196,tint,style)
				if j==0.:
					_glyph(x,.051,out+s*.216,.581,tint,style)
				elif ornate or (j==s and not b.id in ["BR05","BR07","BR08","BR11"]):
					_gas(x,1.121,edge,.716+(style*.155),tint)
			if ornate and length>45.:
				for i in [-.24,.24]:
					_gas(i*length,.872,edge,1.25,tint)
		if ornate:
			_rose(Vector3(.0,.128,.0),minf(width*.185,2.03),true)
		ids.append(b.id)
		_flush("Crossing_"+b.id,276. if not gate else 395.)
func _approach_art(b:Dictionary)->void:
	var d:Dictionary=town.stats.r323_approaches[b.id]
	var style:=0 if b.id=="G02" else 1
	var tint:=TEAL if style==0 else RED
	var wid:float=b.deck_width
	for i in 2:
		var a:Vector3=d.path[i]
		var v:Vector3=d.path[i+1]
		_frame(a,v-a)
		var l:=(v-a).dot(xaxis)
		var rise:=v.y-a.y
		var r:=wid*.50
		var q:=Vector3(l,rise,0.)
		# Wrapped coping, longitudinal mosaics, and a central tactile band
		# shared by walking and flying visitors. All follow the sloped deck.
		_q(Vector3(0.,.026,-r),Vector3(0.,.026,r),q+Vector3(0.,.026,r),q+Vector3(0.,.026,-r),CREAM,2.)
		for side in [-1.,1.]:
			var z:float=side*r
			var o:=Vector3(0.,.039,z-side*1.327)
			_q(o,o+Vector3.BACK*.232,q+o+Vector3.BACK*.232,q+o,tint)
			_q(o-Vector3.BACK*.095,o-Vector3.BACK*.049,q+o-Vector3.BACK*.049,q+o-Vector3.BACK*.095,GOLD,5.)
			var lip:=Vector3(0.,.0,z+side*.045)
			_q(lip,lip-Vector3.UP*.70,q+lip-Vector3.UP*.70,q+lip,CUT,1.)
			lip.z+=side*.035
			_q(lip-Vector3.UP*.15,lip-Vector3.UP*.28,q+lip-Vector3.UP*.28,q+lip-Vector3.UP*.15,tint)
		if i==0:continue
		var center:=q*.48+Vector3.UP*.043
		for k in 36:
			var h:=_ray(k*TAU/36.,true)
			var w:=_ray((k+1)*TAU/36.,true)
			h.y=h.x*rise/l
			w.y=w.x*rise/l
			_tri(center,center+h*1.644,center+w*1.644,tint)
			_q(center+h*1.644,center+w*1.644,center+w*1.756,center+h*1.756,GOLD,5.)
			_q(center+h*1.869,center+w*1.869,center+w*1.972,center+h*1.972,QUARTZ)
		for k in 8:
			var h:=_ray(k*TAU/8.,true)
			var w:=_ray(k*TAU/8.+.3927,true)
			var u:=_ray(k*TAU/8.-.3927,true)
			h.y=h.x*rise/l
			w.y=w.x*rise/l
			u.y=u.x*rise/l
			var p:=center+Vector3.UP*.015
			var m:=p+h*(1.535 if k%2==0 else 1.055)
			_tri(p,m,p+w*.392,GOLD,5.)
			_tri(p,m,p+u*.392,PEARL)
		for pt in d.piers:
			var xx:float=(pt[0]-a).dot(xaxis)
			var yy:float=pt[1]-a.y
			for side in [-1.,1.]:
				_face(xx,yy-pt[2]*.5,side*(r+.083),1.79,pt[2],QUARTZ,1.)
				_face(xx,yy-.923,side*(r+.123),1.788,.231,tint)
		for t in d.walls:
			var p:Vector3=t[0]-a
			var x:=p.dot(xaxis)
			var k:int=t[1]
			var s:float=t[2]
			var z:=p.dot(zaxis)
			var y:=p.y
			var pitch:=l/27.
			for f in [-1.,1.]:
				var face:float=z+f*.317
				_face(x,y+.385,face,pitch,.625,QUARTZ,1.)
				_face(x,y+.443,face+f*.036,pitch,.111,tint)
			_box(x,y+.741,z,pitch+.106,.124,.695,BONE)
			if k in [3,10,17,24]:
				_box(x,y+.927,z,.697,.44,.804,CREAM,1.)
				_face(x,y+.91,z-s*.428,.431,.302,tint)
				_box(x,y+1.145,z,.791,.11,.859,BRASS,5.)
				_gas(x,y+1.189,z,1.155,tint)

# Blind arcades. Local -Z faces the meadow. Each half of the curve
# passes the next bay at the same height and angle, even on the ellipse.
const MALT:=Color("d9c7a8")
const LINEN:=Color("f5e7cb")
const SHALE:=Color("827a70")
const DOVE:=Color("b6aa98")
const LAPEL:=Color("345476")
const ICE:=Color("87ebdf")
func _arcade(w:float,y:float,i:int,q:Vector2)->void:
	var near_gate:=false
	for g in town.data.wall.gates:
		if q.distance_to(Vector2(g[0],g[1]))<20.:near_gate=true
	var foot:=maxf(y-2.49,.05)
	var sill:=y+3.16
	var body:Color=[Color("d9c5a5"),Color("dbc8a9"),Color("d7c5a8")][i/18%3]
	sem=y+2.
	_face(0.,(foot+sill)*.5,-4.016,2.*w+.05,sill-foot,Color("b2a28b"),1.)
	_face(0.,(sill+41.)*.5,-4.003,2.*w+.055,41.-sill,body,1.)
	sem=0.
	_box(0.,sill-.14,-4.078,2.*w+.055,.49,.32,DOVE,1.)
	_face(0.,sill+.16,-4.21,w*2.+.051,.18,PEARL)
	_face(0.,40.73,-4.106,w*2.+.04,.344,SHALE)
	_box(0.,40.997,-4.081,w*2.+.052,.274,.39,PEARL)
	if w<1.4:return
	# The original structural pier at the centre of each even panel
	# retains its three physical envelopes. New mouldings are shallow.
	var pier:=i%2==0
	var spring:=28.65
	var top:=38.26
	for s:float in [-1.,1.]:
		var u:=0. if pier else .5
		var sign_x:=s if pier else -s
		var edge:=s*2.*w if pier else 0.
		for j in 6:
			var a:=acos(1.-(u+float(j)/12.))
			var b:=acos(1.-(u+float(j+1)/12.))
			var prev_a:=Vector3.ZERO
			var prev_b:=Vector3.ZERO
			# The lowermost strip is the reflected sky in the reveal.
			for layer in 5:
				var r:float=[-1.91,-1.32,-1.14,-.37,0.][layer]
				var depth:float=[4.034,4.058,4.275,4.284,4.048][layer]
				var rise:=top-spring+r
				var x1:=edge-sign_x*(w*2.+r)*cos(a)
				var x2:=edge-sign_x*(w*2.+r)*cos(b)
				# Fix the joint on the boundary, including bevels.
				x1+=sign_x*r*(1.-cos(a))*cos(a)*2.
				x2+=sign_x*r*(1.-cos(b))*cos(b)*2.
				var va:=Vector3(x1,spring+rise*sin(a),-depth)
				var vb:=Vector3(x2,spring+rise*sin(b),-depth)
				var tint:Color=[DOVE,Color("ac9e8a"),SHALE,PEARL if j%2 else MALT,LINEN][layer]
				if layer>0:_q(prev_a,prev_b,vb,va,tint)
				prev_a=va
				prev_b=vb
		if pier:
			var h:=spring-sill
			var mid:=(sill+spring)*.5
			_face(s*1.49,mid,-4.047,.84,h,DOVE,1.)
			_face(s*1.164,mid,-4.076,.29,h,SHALE)
			_face(s*.89,mid,-4.26,.49,h,PEARL,1.)
			_face(s*1.74,spring-.24,-4.132,.67,.35,LINEN)
	if pier:
		# Where the builders omitted the deep batter near a tower,
		# keep a shallow springer in the wall plane.
		_box(0.,(sill+spring)*.5,-4.117,1.58,spring-sill,.37,PEARL,1.)
		_box(0.,spring-.6,-4.262,2.91,.61,.61,MALT)
		_box(0.,spring-.19,-4.305,3.48,.295,.68,LINEN)
		_box(0.,spring-.93,-4.194,2.54,.155,.56,SHALE)
		_box(0.,sill+.59,-4.22,2.55,1.08,.72,CUT,1.)
		_box(0.,sill+1.21,-4.283,2.70,.23,.756,PEARL)
		_box(0.,37.45,-4.177,1.81,.42,.78,PEARL)
		_face(0.,38.74,-4.062,1.03,1.61,CUT)
		_face(0.,38.74,-4.105,.396,1.38,INK)
	else:
		if w<4.3:return
		_box(0.,38.06,-4.237,1.036,1.24,.54,PEARL)
		_face(0.,38.05,-4.52,.47,.62,WARM)
		for x in [-1.91,0.,1.91]:
			sem=.22
			_riser(x,32.023,-4.164,2.66 if x==0. else 2.29,GLASS)
			sem=0.
		if near_gate or i%6==3:return
		var hue:Color=BANDS[int(i/13)%5]
		var c:=-4.26
		_box(0.,26.83,-4.22,3.63,.21,.65,BRASS,5.)
		_face(0.,23.26,c,2.99,6.98,hue)
		_tri(Vector3(-1.495,19.77,c),Vector3(1.495,19.77,c),Vector3(0.,18.12,c),hue)
		for s:float in [-1.,1.]:_face(s*1.308,23.33,c-.042,.096,6.82,GOLD,5.)
		_glyph(0.,23.61,c-.11,1.09,hue,i/13%5)
		_face(0.,21.21,c-.045,.113,2.38,GOLD,5.)

func _watch_base(center:Vector3,fortified:bool,i:int)->void:
	var sides:=20 if fortified else 12
	var bottom:float=town.ground(center.x,center.z)-1.94
	var accent:Color=INDIGO if i%3 else TEAL
	_frame(center,Vector3.RIGHT)
	for j in sides:
		var a:=_ray(TAU*j/sides,true)
		var b:=_ray(TAU*(j+1)/sides,true)
		var last:=Vector2(7.641,bottom)
		for row in [[7.68,bottom+4.84,DOVE],[7.83,bottom+5.12,MALT],[7.83,bottom+5.52,SHALE],[7.77,bottom+5.86,PEARL],[7.65,bottom+6.22,MALT]]:
			var next:=Vector2(row[0],row[1])
			var lo:=Vector3.UP*last.y
			var hi:=Vector3.UP*next.y
			sem=bottom+4.
			_q(lo+a*last.x,lo+b*last.x,hi+b*next.x,hi+a*next.x,row[2],1.)
			sem=0.
			last=next
		if fortified:continue
		for row in [[39.37,7.53,39.81,7.70,DOVE],[39.81,7.70,40.26,7.70,accent],[40.26,7.70,40.45,7.77,BRASS],[40.45,7.77,41.44,7.84,PEARL],[50.07,7.52,50.72,8.19,accent],[50.72,8.19,50.97,8.35,BRASS]]:
			var lo:Vector3=Vector3.UP*row[0]
			var hi:Vector3=Vector3.UP*row[2]
			_q(lo+a*row[1],lo+b*row[1],hi+b*row[3],hi+a*row[3],row[4])
	if fortified:return
	for j in sides:
		var a:=_ray((j+.5)*TAU/sides,true)
		_frame(center,Vector3(a.z,0.,-a.x))
		_box(0.,39.52,7.369,.73,1.38,.617,CUT,1.)
		_box(0.,40.24,7.433,1.06,.34,.67,PEARL)
		_face(0.,39.52,7.69,.32,.68,accent)
		_face(0.,49.81,7.26,3.86,.21,BRASS,5.)
		var outward:=Vector3(center.x/250000.,0.,center.z/168100.).normalized()
		if absf(a.dot(outward))>.81:
			_riser(0.,44.92,7.48,2.82,INK)
			_face(0.,43.08,7.504,2.48,.168,BRASS,5.)

func _thresholds()->void:
	for idx in 3:
		var g:Array=town.data.wall.gates[idx]
		var c:=Vector3(g[0],0,g[1])
		var n:=Vector3(c.x/500.,0.,c.z/410.).normalized()
		var u:=Vector3(n.z,0.,-n.x)
		var hue:Color=[LAPEL,TEAL,RED][idx]
		var y:=maxf(7.,town.ground(c.x,c.z))
		_frame(c+Vector3.UP*y,u)
		if idx==0:
			_box(0.,15.11,4.39,14.62,.25,2.13,PEARL)
			_box(0.,14.95,5.239,13.93,.168,.25,BRASS,5.)
			for hand:float in [-1.,1.]:
				for x in [5.26,5.89,6.93]:
					_box(hand*x,4.36,5.231,.21,7.34,.156,PEARL,1.)
				_box(hand*6.08,.91,5.31,2.18,1.0,.32,CUT,1.)
				_box(hand*6.08,1.47,5.31,2.19,.22,.42,LINEN)
				_box(hand*6.10,8.03,5.29,2.22,.33,.33,PEARL)
				# The short barrel completes the painted interior.
				_frame(c+Vector3.UP*y+u*hand*4.975,n*hand)
				for h in [1.5,7.68]:
					_box(hand*4.286,h,.048,1.82,.232,.098,LAPEL)
					_face(hand*4.286,h+.132,.114,1.82,.045,GOLD,5.)
				_frame(c+Vector3.UP*y,u)
			for j in 25:
				var a:=_ray(PI*j/25.,false)
				var b:=_ray(PI*(j+1)/25.,false)
				for z:float in [3.56,4.92]:
					var d:=Vector3(0.,8.05,z)
					_q(d+a*4.951,d+b*4.951,d+b*4.951+Vector3.BACK*.174,d+a*4.951+Vector3.BACK*.174,BRASS if j%3==0 else LAPEL)
		_frame(c,u)
		for s:float in [-1.,1.]:
			_box(0.,40.01,s*3.595,12.56,.572,.394,hue)
			for h in [39.64,40.36]:_box(0.,h,s*3.611,12.79,.108,.412,BRASS,5.)
		for hand:float in [-1.,1.]:
			var t:=c+u*hand*10.6
			_frame(t,Vector3.RIGHT)
			for j in 16:
				var a:=_ray(j*TAU/16.,true)
				var b:=_ray((j+1)*TAU/16.,true)
				for row in [[40.67,5.71,41.08,5.86,hue],[41.08,5.86,41.24,5.98,BRASS],[41.24,5.98,41.55,6.04,LINEN],[47.18,5.70,47.64,5.88,hue],[47.64,5.88,47.80,5.92,BRASS]]:
					var lo:Vector3=Vector3.UP*row[0]
					var hi:Vector3=Vector3.UP*row[2]
					_q(lo+a*row[1],lo+b*row[1],hi+b*row[3],hi+a*row[3],row[4])
			if idx!=0:continue
			_frame(t,u)
			for sign_z:float in [-1.,1.]:
				for j in 3:
					var d:=Vector3(0.,37.18,sign_z*(5.738+.055*j))
					var a:Vector3=Vector3.RIGHT*[1.30,1.08,.63][j]
					var b:Vector3=Vector3.UP*[2.16,1.83,1.41][j]
					if j<2:_q(d+a,d+b,d-a,d-b,[BRASS,LAPEL][j],5.)
					else:
						var peak:=d+Vector3.BACK*sign_z*.22
						_tri(d+a,d+b,peak,ICE,10.)
						_tri(d+b,d-a,peak,Color("d0fff6"),10.)
						_tri(d-a,d-b,peak,TEAL,10.)
						_tri(d-b,d+a,peak,Color("408e9d"),10.)
		_flush("GateTrim_%d"%idx,890.)




