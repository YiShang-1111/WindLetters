extends "res://r321_west.gd"
## BR04. Reuse the west district's immediate-mode stonework tools only.
## No global clocks, notifications, input handlers, or progress keys.
const HOME:=Vector3(410.,0.,-54.)
const AZ:=18.92
const SKY:=Color("577e83")
const JADE:=Color("255356")
const COP:=Color("af6746")
const WAX:=Color("bc4839")
const PAPER:=Color("ffecd0")
const INDIGO:=Color("364656")
const IVORY:=Color("d9c8a8")
const ROSE:=Color("c58c6e")
const RAIL:=11.59
const RADIUS:=13.65
const SECONDS:=6.8
var deck_y:=0.
var trips:=0
var armed:=true
var direction:=1
var elapsed:=SECONDS
var wind:=0.
var birds:Array[MeshInstance3D]=[]
var flush:=false

func build(g:Node)->void:
	name="R322_WindPost"
	game=g;city=g.v7_wonders
	position=HOME
	rotation.y=deg_to_rad(AZ)
	deck_y=float(g.v7_ground(HOME.x,HOME.z,14.))
	if absf(deck_y-13.65946)>.01:
		set_physics_process(false)
		return
	seedling.seed=322004
	mat=ShaderMaterial.new()
	mat.shader=preload("res://r322_river.gdshader")
	_start()
	_approaches()
	_finish("BR04_Thresholds",225.)
	_art()

# This bridge's two 1.3m stone end-piers stand 0.06H above the road,
# all the way across it. Lay a small, reversible cap over each raised sill.
# The old pier, road, vault, terrain and wall queries are left intact.
func _approaches()->void:
	var faces:=PackedVector3Array()
	for s:float in [-1.,1.]:
		var endp:=to_global(Vector3(s*17.78,0.,0.))
		var endh:float=city.ground(endp.x,endp.z)+.023
		var crest:=deck_y*1.06+.018
		var stops:=[Vector2(9.12,deck_y+.016),Vector2(11.83,crest),Vector2(13.92,crest),Vector2(17.78,endh)]
		for n in 3:
			var a:Vector2=stops[n]
			var b:Vector2=stops[n+1]
			var p:=Vector3(a.x*s,a.y,-RAIL)
			var q:=Vector3(b.x*s,b.y,-RAIL)
			var r:=q+Vector3.BACK*2.*RAIL
			var t:=p+Vector3.BACK*2.*RAIL
			faces.append_array(PackedVector3Array([p,q,r,p,r,t]))
			city._reg_slope(to_global(p),to_global(q),to_global(r))
			city._reg_slope(to_global(p),to_global(r),to_global(t))
			var topa:=Vector3.UP*([.098,.018,.018,.016][n] as float)
			var topb:=Vector3.UP*([.098,.018,.018,.016][n+1] as float)
			var norm:=(r-p).cross(q-p).normalized()*s
			var paving:=Color("bcae9e") if n!=1 else Color("9b9181")
			_q(p+topa,q+topb,r+topb,t+topa,paving,6.,0.,norm)
			for side:float in [-1.,1.]:
				var pa:Vector3=(p if side<0. else t)+topa
				var pb:Vector3=(q if side<0. else r)+topb
				_q(pa,pb,pb-Vector3.UP*1.40,pa-Vector3.UP*1.40,BRICK,1.,0.,Vector3.BACK*side)
				var inw:=Vector3.FORWARD*side
				_q(pa+inw*.035+Vector3.UP*.006,pb+inw*.035+Vector3.UP*.006,pb+inw*.34+Vector3.UP*.006,pa+inw*.34+Vector3.UP*.006,SAND,0.,0.,norm)
	var body:=StaticBody3D.new()
	body.name="BR04_ApproachSupport"
	body.collision_layer=1;body.collision_mask=0
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	var holder:=CollisionShape3D.new()
	holder.shape=shape
	body.add_child(holder)
	add_child(body)

func _process(_dt:float)->void:
	pass

func _physics_process(dt:float)->void:
	if not game.started or not game.is_physics_processing() or not game._can_walk() or game.inspection:return
	var p:Vector3=to_local(game.pos)
	var dy:=p.y-deck_y
	var outside:=absf(p.x)>24. or absf(p.z)>17. or dy< -4.5 or dy>13.
	if outside:armed=true
	if p.distance_squared_to(Vector3.UP*deck_y)>14400.:
		if not flush:
			elapsed=SECONDS
			for bird in birds:bird.hide()
			flush=true
		return
	flush=false
	var auto_trip:bool=game.f4_trip.active or game.roof_trip.active
	if not auto_trip and armed and absf(p.x)<=18.5 and absf(p.z)<=11.9 and dy>=-3.3 and dy<=9.5:
		var vx:float=game.planar.dot(global_basis.x)
		direction=(1 if p.x<0. else -1) if absf(vx)<.1 else (1 if vx>0. else -1)
		armed=false;trips+=1;elapsed=0.
	elapsed=minf(SECONDS,elapsed+dt)
	wind=fmod(wind+dt,628.31853)
	mat.set_shader_parameter("street_air",game.air_field.wave)
	mat.set_shader_parameter("phase",Vector2(wind,clampf(float(game.night_mix)+.51*float(game.dusk_mix),0.,1.)))
	mat.set_shader_parameter("age",elapsed)
	_flock()

# Paper flight: four pairs, with a soft stagger from each turnstile. A
# feeding arc over the parapet, then a loop over the open canal and home.
func _paper_route(a:float,i:int)->Vector3:
	var s:=1. if i%2 else -1.
	var pair:=float(i/2)
	var open:=sin(PI*a)
	var f:=TAU*a
	# Keep the river-side return inside the gap before the east corner house.
	var u:=sin(f)*float(direction)*(9.3+pair*1.31-4.8*smoothstep(.39,.61,a))+(pair-1.5)*open*1.17
	var h:=deck_y+2.045+open*(4.45+.8*pair)+sin(f*2.+pair)*open*.69
	var v:=s*(12.03-sin(f)*8.03+(pair-1.)*.619*open-2.72*open*open)
	return Vector3(u,h,v)
func _flock()->void:
	for i in birds.size():
		var b:=birds[i]
		var a:float=(elapsed-.169*float(i))/5.59
		if a<=0. or a>=1.:
			if b.visible:b.hide()
			continue
		var fold:=smoothstep(0.,.086,a)*(1.-smoothstep(.903,1.,a))
		var p:=_paper_route(a,i)
		var forward:=p.direction_to(_paper_route(a+.001,i))
		var m:=Basis.looking_at(forward,Vector3.UP)
		var bank:=sin(a*TAU*1.9+float(i)*.47)*.48
		var size:=fold*(.96+.11*float(i%3))
		b.transform=Transform3D(m.rotated(forward,bank).scaled(Vector3.ONE*maxf(.001,size)),p)
		if not b.visible:b.show()

func _paper()->void:
	_axis(Vector3.ZERO,Vector3.BACK)
	for i in 8:
		_start()
		var tooth:=Vector3(0.,.05,-.629)
		var beak:=Vector3(0.,.09,-.758)
		var back:=Vector3(0.,.139,.246)
		var spine:=Vector3(0.,-.085,.36)
		var color:Color=[PAPER,Color("fff2da"),Color("d8ecf1"),Color("fae1be")][i%4]
		var tag:Color=[WAX,SKY,INDIGO,COP][i%4]
		var d:=float(i)/8.
		for s:float in [-1.,1.]:
			var a:=Vector3(s*.127,.022,-.246)
			var b:=Vector3(s*.169,.011,.132)
			var c:=Vector3(s*.808,.019,-.098)
			var e:=Vector3(s*.551,.063,.127)
			var g:=Vector3(s*.344,.096,.669)
			_t(tooth,beak,a,tag,7.,d)
			_q(tooth,a,b,back,color,7.,d)
			_t(back,b,g,color,7.,d)
			_t(spine,b,g,tag,7.,d)
			_t(tooth,b,spine,color.darkened(.25),7.,d)
			_t(a,b,c,color.darkened(.04),7.,d)
			_t(c,b,e,color,7.,d)
			_t(e,c,e.lerp(b,.26),tag,7.,d)
		var paper:=MeshInstance3D.new()
		paper.name="LetterBird_%02d"%(i+1)
		paper.mesh=surf.commit()
		paper.material_override=mat
		paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paper.extra_cull_margin=.8
		paper.hide()
		add_child(paper)
		birds.append(paper)

func _envelope(x:float,y:float,z:float,r:float)->void:
	_panel(x,y,z,1.32*r,.764*r,.021,INDIGO)
	_panel(x,y,z+.014,1.205*r,.671*r,.018,PAPER,8.)
	for s:float in [-1.,1.]:
		_rod(x+s*.588*r,y-.303*r,z+.019,x,y+.152*r,.021*r,SAND)
	_t(_p(x-.605*r,y+.319*r,z+.044),_p(x,y-.108*r,z+.044),_p(x+.605*r,y+.319*r,z+.044),IVORY,8.)
	for s:float in [-1.,1.]:
		_rod(x+s*.57*r,y+.314*r,z+.049,x,y-.084*r,.015*r,COP)
	_circle(x,y-.083*r,z+.071,.122*r,WAX)
	_gem(x,y-.085*r,z+.073,.044*r,.077*r,GOLD,8.)
func _feathers(x:float,y:float,z:float,scale_:float,base:Color)->void:
	for s:float in [-1.,1.]:
		for j in 3:
			var h:=.126-.243*j
			var l:=1.964-.26*j
			var p:=_p(x+.83*s*scale_,y+h*scale_,z)
			var q:=_p(x+1.08*s*scale_,y+(h+.221)*scale_,z)
			var r:=_p(x+l*s*scale_,y+(h+.361)*scale_,z)
			var t:=_p(x+(l-.248)*s*scale_,y+(h+.078)*scale_,z)
			_q(p,q,r,t,base if j!=1 else base.lightened(.18),8.,0.,basis_f)
			_stick(q,r,.018*scale_,GOLD)
func _radial(theta:float,r:float,y:float)->Vector3:
	return Vector3(r*cos(theta),y,r*sin(theta))
func _medallion()->void:
	var y:=deck_y+.111
	_q(Vector3(-9.123,y,-11.918),Vector3(9.123,y,-11.918),Vector3(9.123,y,11.918),Vector3(-9.123,y,11.918),Color("bcae9e"),6.,0.,Vector3.UP)
	# A 16-point wind rose set flush into the paving stone.
	for i in 16:
		var a:=TAU*i/16.
		var r:=3.904 if i%4==0 else (3.137 if i%2==0 else 2.721)
		var p:=_radial(a,1.26,y+.008)
		var t:=_radial(a,r,y+.008)
		var b:=_radial(a-.178,1.886,y+.008)
		var c:=_radial(a+.178,1.886,y+.008)
		_q(p,b,t,t,SKY,0.,0.,Vector3.UP)
		_q(t,c,p,p,Color("9f927b"),0.,0.,Vector3.UP)
		var d:=_radial(a,4.266,y+.01)
		var e:=_radial(a-.04,4.266,y+.01)
		var f:=_radial(a+.04,4.266,y+.01)
		_q(e,_radial(a,4.546,y+.01),f,_radial(a,3.986,y+.01),IVORY,0.,0.,Vector3.UP)
	for i in 36:
		var a:=TAU*i/36.
		var b:=a+TAU/36.
		_q(_radial(a,1.49,y+.018),_radial(b,1.49,y+.018),_radial(b,1.263,y+.018),_radial(a,1.263,y+.018),SAND,0.,0.,Vector3.UP)
		_q(_radial(a,1.266,y+.018),_radial(b,1.266,y+.018),Vector3.UP*(y+.018),Vector3.UP*(y+.018),Color("7d6057"),0.,0.,Vector3.UP)
	var p0:=Vector3(-.391,y+.026,.721)
	var p1:=Vector3(.899,y+.026,0.)
	var p2:=Vector3(-.674,y+.026,-.635)
	var mid:=Vector3(-.205,y+.026,.023)
	_q(p0,p1,mid,mid,IVORY,0.,0.,Vector3.UP)
	_q(mid,p1,p2,p2,PAPER,0.,0.,Vector3.UP)
func _title(text:String,x:float,y:float,z:float,w:float)->void:
	var l:=Label3D.new()
	l.text=text
	l.font=load("res://assets/TypeSans.otf")
	l.pixel_size=w/288.
	l.font_size=86
	l.outline_size=3
	l.modulate=PAPER
	l.outline_modulate=JADE
	l.position=_p(x,y,z)
	l.rotation.y=atan2(basis_f.x,basis_f.z)
	l.double_sided=false
	l.visibility_range_end=60.
	l.visibility_range_end_margin=4.
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)

func _press(s:float)->void:
	var h:=deck_y
	# Westbound and eastbound faces share one box. Nothing on the road.
	_axis(Vector3(0.,h,s*12.2),Vector3.FORWARD*s)
	_panel(0,1.391,.365,1.783,1.295,.74,JADE)
	_panel(0,1.407,.399,1.577,1.146,.042,GREEN)
	_panel(0,1.42,.408,1.478,1.059,.013,JADE)
	_panel(0,1.075,.418,1.327,.344,.032,BRONZE)
	_panel(0,1.071,.433,1.279,.283,.023,INDIGO)
	_title("风邮桥",0,1.07,.445,.881)
	for d:float in [-1.,1.]:
		_panel(d*.797,1.392,.428,.078,1.176,.108,GOLD,8.)
		for y:float in [1.,1.84]:
			_gem(d*.799,y,.446,.048,.093,PAPER,8.)
	_panel(0,1.746,.454,.964,.167,.065,COP)
	_panel(0,1.763,.469,.832,.093,.015,INK)
	_panel(0,1.856,.508,1.05,.046,.14,GOLD,8.)
	_envelope(0,1.45,.466,.474)
	_panel(0,2.06,.474,2.022,.157,.958,COP)
	_panel(0,2.149,.498,2.204,.034,.994,GOLD)
	for d:float in [-1.,1.]:
		_q(_p(-1.103,2.169,.50*d),_p(-.628,2.562,0.),_p(.628,2.562,0.),_p(1.103,2.169,.50*d),JADE if d>0 else GREEN,0.,0.,Vector3.UP)
		_t(_p(1.103*d,2.169,.50),_p(.628*d,2.562,0.),_p(1.103*d,2.169,-.50),GREEN)
		_stick(_p(1.103*d,2.169,.50),_p(.628*d,2.562,0.),.021,GOLD)
		_stick(_p(1.103*d,2.169,-.50),_p(.628*d,2.562,0.),.021,GOLD)
		_rod(.585*d,2.56,.0,.633*d,2.731,.037,BRONZE)
	_stick(_p(-.712,2.566,0.),_p(.712,2.566,0.),.033,GOLD)
	_rod(0,2.56,.0,0,4.346,.054,INDIGO)
	_rod(0,3.011,.0,0,3.451,.084,COP)
	_lamp(0,4.248,0.)
	_circle(0,3.47,.063,.653,INDIGO,0.,0.,32)
	_circle(0,3.47,.079,.608,GOLD,8.,0.,32)
	_circle(0,3.47,.098,.509,GREEN,0.,0.,28)
	_feathers(0,3.55,.02,.731,GOLD)
	_envelope(0,3.481,.114,.59)
	_rod(-1.652,3.084,0,1.644,3.084,.037,BRONZE)
	_gem(1.681,3.084,.015,.267,.112,GOLD,8.)
	for d:float in [-1.,1.]:
		_rod(-1.446,3.084,0,-1.824,3.08+.179*d,.049,GOLD)
	for i in 3:
		var x:float=1.496*i-1.496
		if i==1:continue
		var c:Color=COP if i==0 else SKY
		_panel(x,1.088,.30,.76,.329,.56,c)
		_panel(x,1.29,.335,.82,.084,.616,BRONZE)
		_flowers(x,1.388,.217,.712,5)
func _parapet(s:float)->void:
	var h:=deck_y
	_axis(Vector3(0.,h,12.2*s),Vector3.FORWARD*s)
	_panel(0,.485,.341,27.276,.797,.034,STONE,1.)
	_panel(0,.818,.389,27.32,.171,.762,SAND)
	_panel(0,.940,.406,27.32,.095,.821,IVORY)
	_panel(0,.188,.361,27.306,.115,.104,BRICK)
	for d:float in [-1.,1.]:
		_rod(d*1.22,1.367,0,d*11.729,1.367,.041,INDIGO)
		_rod(d*1.22,1.398,0,d*11.729,1.398,.024,GOLD)
		for i in 10:
			var x:=d*(1.50+i*1.052)
			_rod(x,.989,0.,x,1.366,.026,IRON)
			_gem(x,.526,.355,.117,.17,BRICK)
			_gem(x,.526,.36,.068,.112,IVORY)
			if i<9:
				_rod(x,1.343,0.,x+d*.526,1.,.019,JADE)
				_rod(x+d*.526,1.,0.,x+d*1.052,1.343,.019,JADE)
		var x:=d*11.739
		_panel(x,1.267,.384,.72,.552,.764,STONE,1.)
		_panel(x,1.547,.41,.79,.136,.827,SAND)
		_panel(x,1.655,.374,.707,.11,.751,INDIGO)
		_panel(x,1.978,.219,.435,.60,.451,JADE)
		_panel(x,2.209,.281,.596,.124,.548,BRONZE)
		_rod(x,2.24,0.,x,4.05,.067,IRON)
		_rod(x,2.38,0.,x,2.60,.10,GOLD)
		_rod(x,3.57,0.,x,3.73,.11,COP)
		_rod(x,3.691,0.,x-d*1.227,3.691,.038,INDIGO)
		_rod(x,3.044,0.,x-d*.718,3.691,.026,COP)
		_rod(x-d*1.12,3.691,0.,x-d*1.12,3.431,.033,BRONZE)
		_lamp(x,3.971,0.)
		# Suspended swallow-tail standards. Variable crease, not flat rectangles.
		for j in 6:
			var l:float=x-d*(.741+.126*j)
			var r:=l-d*.126
			var top:=3.444
			var bottom:=2.129
			var y0:=bottom-maxf(0.,.32-absf(float(j-3))*.11)
			var y1:=bottom-maxf(0.,.32-absf(float(j-2))*.11)
			var p:=_p(l,top,.018*sin(2.*j))
			var q:=_p(r,top,.018*sin(2.*(j+1)))
			_q(p,q,_p(r,y1,.059+.038*sin(2.*(j+1))),_p(l,y0,.059+.038*sin(2.*j)),WAX if j%2 else Color("a9463a"),9.,0.,basis_f)
		_gem(x-d*1.119,2.789,.115,.253,.390,GOLD,10.)
		_gem(x-d*1.119,2.789,.121,.214,.338,JADE,9.)
		_gem(x-d*1.119,2.789,.128,.079,.256,PAPER,10.)
		_gem(x-d*1.119,2.789,.133,.183,.073,PAPER,10.)
	_press(s)
func _curve(u:float)->float:
	return deck_y-.79-5.10*(1.-sqrt(maxf(0.,1.-pow(u/RADIUS,2.))))
func _vault()->void:
	_axis(Vector3.ZERO,Vector3.BACK)
	# Match each of the original 22 straight chords; neither the impost nor
	# the springing changes the usable height in the flight lane.
	for i in 22:
		var x:=lerpf(-RADIUS,RADIUS,float(i)/22.)
		var z:=lerpf(-RADIUS,RADIUS,float(i+1)/22.)
		var a:=Vector3(x,_curve(x)-.019,-12.519)
		var b:=Vector3(z,_curve(z)-.019,-12.519)
		var end:=Vector3.BACK*25.038
		var norm:=(a-b).cross(Vector3.BACK).normalized()
		_q(a,b,b+end,a+end,Color("998b80"),2.,0.,-norm)
		for r:float in [-11.89,-5.409,5.409,11.89]:
			var v:=Vector3.BACK*(r+12.519)-Vector3.UP*.022
			var h:=Vector3.BACK*.36
			_q(a+v,b+v,b+v+h,a+v+h,Color("baac94"),2.,0.,-norm)
			_q(a+v+h,b+v+h,b+v+h*1.34,a+v+h*1.34,JADE,0.,0.,-norm)
	for s:float in [-1.,1.]:
		_axis(Vector3.ZERO,Vector3.BACK*s)
		# End pier masonry continues down to the canal, to visually ground
		# the floating tips of the old bridge shoulders on the water side.
		for d:float in [-1.,1.]:
			var x:=12.878*d
			_panel(x,7.182,12.671,1.412,14.734,.215,STONE,1.)
			_panel(x,.891,12.786,1.631,2.24,.417,BRICK,1.)
			_panel(x,2.175,12.861,1.749,.333,.372,SAND)
			_panel(x,2.497,12.739,1.567,.215,.324,IVORY)
			_panel(x,8.107,12.794,1.679,.442,.346,SAND)
			_panel(x,8.419,12.866,1.821,.184,.398,IVORY)
			_panel(x,12.988,12.77,1.567,2.916,.246,SAND,1.)
			_panel(x,14.528,12.813,1.64,.144,.468,IVORY)
			_panel(x,6.049,12.72,.41,3.067,.12,JADE)
			for i in 9:
				_panel(x-d*.069,4.81+.344*i,12.741,.174 if i%2 else .278,.085,.017,IVORY)
			_panel(x,10.55,12.891,.8,2.83,.121,JADE)
			_panel(x,10.55,12.917,.718,2.68,.027,INDIGO)
			_rod(x,9.605,12.94,x,11.583,.049,COP)
			_lamp(x,10.03,13.079)
			_panel(x,11.657,12.988,1.041,.175,.444,BRONZE)
			_rod(x,11.627,12.969,x,11.191,.022,INDIGO)
			_flowers(x,11.799,12.929,1.13,3,true)
		for i in 22:
			var x:=lerpf(-RADIUS,RADIUS,float(i)/22.)
			var z:=lerpf(-RADIUS,RADIUS,float(i+1)/22.)
			var a:=_p(x,_curve(x),12.552)
			var b:=_p(z,_curve(z),12.552)
			var h:=deck_y+.124
			_q(a,b,_p(z,h,12.552),_p(x,h,12.552),Color("ac9885"),1.,0.,basis_f)
			for j in 2:
				var p:=a.lerp(b,j*.5+.018)+basis_f*.079
				var q:=a.lerp(b,j*.5+.483)+basis_f*.079
				var r:=Vector3.UP*(.524 if i%2 else .557)
				_q(p,p+r,q+r,q,IVORY if (i+j)%3 else STONE,0.,0.,basis_f)
				_stick(p+r,q+r,.047,GOLD)
		_panel(0,deck_y+.164,12.642,24.327,.156,.18,JADE)
		_panel(0,deck_y+.492,12.619,24.428,.501,.179,STONE,1.)
		_panel(0,deck_y+.849,12.671,24.412,.177,.189,BONE)
		_panel(0,deck_y+.721,12.68,24.399,.038,.057,GOLD,8.)
		var h:=deck_y+.087
		_circle(0,h,12.706,1.127,JADE,0.,0.,42)
		_circle(0,h,12.73,1.042,GOLD,8.,0.,42)
		_circle(0,h,12.757,.967,INDIGO,0.,0.,42)
		_circle(0,h,12.768,.881,GREEN,0.,0.,42)
		_envelope(0,h,12.802,1.031)
		_feathers(0,h-.031,12.812,1.274,GOLD)
		for d:float in [-1.,1.]:
			for i in 3:
				var x:=d*(4.75+3.24*i)
				_panel(x,deck_y+.945,12.89,2.251,.327,.422,COP)
				_flowers(x,deck_y+1.183,12.779,2.12,7,true)
	# Inside, low river lamps and tide marks. Side dressing never reaches
	# inside |u|=11.7, clear of both the canal run and follow camera.
	for s:float in [-1.,1.]:
		_axis(Vector3(s*12.173,0.,0.),Vector3.LEFT*s)
		_panel(0,5.524,.019,25.161,11.419,.091,Color("9e927f"),3.)
		_panel(0,.38,.067,25.18,1.017,.122,Color("716d66"),3.)
		_panel(0,1.036,.122,25.2,.221,.261,SAND)
		_panel(0,4.891,.104,25.22,.304,.221,STONE)
		for x:float in [-10.,-3.35,3.35,10.]:
			_panel(x,4.078,.167,.758,1.337,.132,INDIGO)
			_panel(x,4.091,.216,.618,1.186,.103,COP)
			_panel(x,4.114,.228,.418,.957,.079,PAPER,5.,.85)
			_panel(x,4.114,.253,.045,.986,.034,BRONZE)
			_panel(x,4.227,.253,.420,.046,.034,BRONZE)
			_panel(x,4.727,.252,.965,.143,.267,IVORY)
			_panel(x,3.424,.252,.922,.176,.221,SAND)
func _art()->void:
	_start()
	_medallion()
	_vault()
	_finish("Wind_rose_and_river_post",224.)
	_start()
	for s:float in [-1.,1.]:_parapet(s)
	_finish("Mailbox_and_weathercock",220.)
	_paper()
