extends RefCounted
# Additional draw batches in Robetta coordinates. No world registration.
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const B=Color("473346")
const L=Color("ffe8be")
const G=Color("edb76e")
const P=[Color("336d78"),Color("9d4655"),Color("586794"),Color("447362")]
const F=[Color("de6281"),Color("ffb991"),Color("fff0bb"),Color("a49ce8")]
const V=[Color("284f51"),Color("41805c"),Color("7da74c"),Color("b0c862")]
var rng:=RandomNumberGenerator.new()
var st:=SurfaceTool.new()
var mat:=ShaderMaterial.new()
var u:=X
var n:=Z
var lit:=0.
var mode:=0.
var displays:Array[Vector3]=[]
var lights:Array[Vector3]=[]
func _init():
	rng.seed=7033891
	garden15.seed=1503659
	brush.seed=412734
	mat.shader=preload("res://atelier.gdshader")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

# Leaf sprays use two packed coverage channels. Each panel follows its branch in 3D.
var garden15:=RandomNumberGenerator.new()
func spray15(root:Vector3,axis:Vector3,side:Vector3,dye:Color,normal:Vector3):
	var a:=root-side*.5
	var b:=root+side*.5
	var key:=4.12 if garden15.randf()<.5 else 4.28
	st.set_normal(normal.normalized())
	st.set_color(dye.srgb_to_linear())
	for id in [0,2,1,1,2,3]:
		var x:=float(id%2)
		var y:=float(id/2)
		st.set_uv(Vector2(key+x*.12,y))
		st.add_vertex(a.lerp(b,x)+axis*y)

func fan15(p:Vector3,r:Vector3,dye:Color):
	var count:=19 if wing13 else 15
	var angle:=garden15.randf_range(0.,TAU)
	for j in count:
		var phi:=angle+j*2.39996
		var h:=-.96+1.94*(j+.38)/count
		var radial:=Vector3(cos(phi),0.,sin(phi))
		var arc:=radial.cross(Y)
		var dir:=radial*sqrt(1.-h*h)+Y*h
		var lift:=Y*sqrt(1.-h*h)-radial*h
		var turn:=garden15.randf_range(-.82,.82)
		var side:=arc*cos(turn)+lift*sin(turn)
		var tip:=lift*cos(turn)-arc*sin(turn)
		if j%3!=0:tip=-tip
		var reach:=r.x*garden15.randf_range(.91,1.39)
		var anchor:=p+dir*r*.82-tip*reach*.38
		var ink:=dye.lerp(Color("bbcf6a"),clampf(.069+h*.117+garden15.randf_range(-.11,.11),.0,.37))
		spray15(anchor,(tip+dir*.55)*reach,side*reach*1.18,ink,dir+Y*1.12)
		if wing13 and h<-.26:
			var start:=p+dir*r*.77
			spray15(start,(radial*.36-Y)*reach*.95,arc*reach*1.1,dye.lerp(Color("428367"),.27),radial+Y*.45)

func blade15(p:Vector3,axis:Vector3,side:Vector3,dye:Color):
	var t:=p+axis
	var bend:=p+axis*.49+n*side.length()*.4
	var rib:=bend+n*side.length()*.24
	for sign15:float in [-1.,1.]:
		var color:=dye.lightened(.062) if sign15>0. else dye.darkened(.056)
		var wing:=side*sign15
		face(p,rib,bend+wing,color,p+axis*.22+wing*.53)
		face(rib,t,bend+wing,color)

func blossom15(p:Vector3,size:float,dye:Color,phase:float,count:int,tilt:float):
	var up:=(Y-n*tilt).normalized()
	var look:=(n+Y*tilt).normalized()
	for i in count:
		var phi:=phase+TAU*i/count
		var d:=(u*cos(phi)+up*sin(phi))*size*garden15.randf_range(.91,1.08)
		var width:=(up*cos(phi)-u*sin(phi))*size*(.473 if count==5 else .397)
		var rim:=look*size
		var mid:=p+d*.55+rim*.084
		var end:=p+d*.966+rim*(.18+.083*sin(phase+i*2.))
		var shade:=dye.lerp(Color("a53d57"),.19)
		face(p,mid-width*.86,mid+width*.86,shade)
		face(mid-width*.86,end-width*.61,end+width*.61,dye,mid+width*.86)
		face(end-width*.61,end+d*.113,end+width*.61,dye.lightened(.34))
		face(mid+width*.86,end+width*.61,mid+width*1.084,dye.lightened(.19))
	var eye:=p+look*size*.065
	for i in 7:
		var a:=i*TAU/7.
		var b:=(i+1)*TAU/7.
		var e:=eye+(u*cos(a)+up*sin(a))*size*.235
		var f:=eye+(u*cos(b)+up*sin(b))*size*.235
		face(e,f,eye+look*.113*size,Color("ffef9b") if i<4 else Color("efa73b"))
func branches15():
	# Trunk centres and lowest crown heights sampled from the original MarketRing mesh.
	for row in [[-45.,48.6,18.042],[-41.,44.,18.924],[-32.8,85.5,18.755],[-17.3,23.1,18.397],[17.43,24.1,19.36],[22.74,23.41,18.768],[30.8,83.,18.599],[40.,40.,19.428],[43.5,44.,18.941]]:
		var center:=Vector3(row[0],row[2],row[1])
		var bark:=Color("79574a")
		var scale15:=1.23 if row[0]==-41. or row[0]==17.43 else 1.
		for j in 13:
			mode=0.
			var phi:=j*2.39996+center.z
			var d:=Vector3(cos(phi),0.,sin(phi))
			var x:=d.cross(Y)
			var joint:=center+d*.49+Y*garden15.randf_range(-.06,.18)
			var height:=(.52 if j<5 else 1.21)+garden15.randf_range(-.14,.35)
			var end:=center+d*scale15*(.96 if j<5 else 1.64)+Y*height
			rod(center-Y*minf(.5,row[2]-17.3),joint,.077,.048,bark,6)
			rod(joint,end,.051,.019,bark,5)
			var base15:=Color("265c55").lerp(Color("508054"),garden15.randf_range(.02,.75))
			var size:=garden15.randf_range(.67,.86)
			fan15(end,Vector3(size,.77*size,size),base15)
			for k in 4:
				var side:=x*garden15.randf_range(-.4,.4)
				var foot:=center+d*scale15*(.76 if j<5 else 1.41)+side
				var a:=foot+Y*garden15.randf_range(.16,.61)
				var rise:=d*.31+Y*garden15.randf_range(.97,1.46)
				spray15(a,rise,x*size*1.43,base15,d+Y*.59)
		mode=0.


func face(a:Vector3,b:Vector3,c:Vector3,t:Color,d:=Vector3.INF):
	var norm:=(b-a).cross(c-a).normalized()
	if mode==5.:
		norm=((a+b+c)/3.-canopy).normalized()
		norm=(norm+Y*.68).normalized()
	elif mode==4.:
		norm=((a-canopy).normalized()+Y*.77).normalized()
	st.set_color(t.srgb_to_linear())
	st.set_uv(Vector2(mode,lit))
	st.set_normal(norm)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)
	if d!=Vector3.INF:
		st.add_vertex(a)
		st.add_vertex(d)
		st.add_vertex(c)
func panel(p:Vector3,x:Vector3,y:Vector3,t:Color):
	face(p-x-y,p+x-y,p+x+y,t,p-x+y)
func box(p:Vector3,w:float,h:float,d:float,t:Color):
	var x:=u*(w*.5)
	var y:=Y*(h*.5)
	var z:=n*(d*.5)
	panel(p+z,x,y,t)
	panel(p-z,-x,y,t)
	panel(p+x,-z,y,t.darkened(.06))
	panel(p-x,z,y,t.darkened(.06))
	panel(p+y,x,-z,t.lightened(.075))
	panel(p-y,x,z,t.darkened(.23))
func rod(a:Vector3,b:Vector3,r:float,s:float,t:Color,count:=7):
	var axis:=(b-a).normalized()
	var v:=axis.cross(X if absf(axis.x)<.9 else Y).normalized()
	var w:=axis.cross(v)
	var h:=v
	for i in count:
		var k:=TAU*(i+1)/count
		var j:=w*sin(k)+v*cos(k)
		face(a+h*r,a+j*r,b+j*s,t,b+h*s)
		h=j
func bud(p:Vector3,r:Vector3,t:Color,count:=6):
	var prev:=X*r.x
	for i in count:
		var k:=TAU*(i+1)/count
		var q:=Vector3(cos(k)*r.x,0.,sin(k)*r.z)
		face(p+prev,p+Y*r.y,p+q,t)
		face(p+q,p-Y*r.y,p+prev,t.darkened(.12))
		prev=q
# A single batched mesh. Each tree stays inside its original planter.
var brush:=RandomNumberGenerator.new()
var serial:=0
var canopy:=Vector3.ZERO

func jitter(a:float,b:float)->float:
	return brush.randf_range(a,b)
func leaf(p:Vector3,axis:Vector3,side:Vector3,t:Color):
	var rib:=p+axis*.47
	var end:=p+axis
	face(p,rib+side,end,t)
	face(p,end,rib-side,t.darkened(.08))
func trail(p:Vector3,count:int,dye:Color):
	var sign_x:float=1. if brush.randf()>.5 else -1.
	for j in count:
		var q:=p-Y*.087+u*.034*sin(j*1.55)+n*.009
		rod(p,q,.011,.008,V[1],4)
		var side:=u*sign_x
		var a:=(side*.146-Y*.082+n*.041)*(1.-.042*j)
		leaf(p,a,Y*.061+side*.035,V[1+j%2])
		if j==2 or j==6:bud(p+n*.061,Vector3(.041,.058,.035),dye,5)
		p=q
		sign_x*=-1.
func blooms(p:Vector3,w:float,k:int):
	mode=2.
	var family:=[["f15e66","ffad81","ffe7a3"],["9776ce","ddd2fa","f5d6a7"],["f7c34a","fff5d1","e18159"],["ef7693","ffb3a0","fff3d0"]]
	var group:=posmod(k+roundi(p.x*.23),4)
	var amount:=int(w*5.45)
	for i in amount:
		var offset:=float(i)/float(amount-1)-.5
		var a:=p+u*(offset*w*.91)+n*jitter(-.061,.074)
		var dye:=Color(family[group][(i/3+int(jitter(0.,1.53)))%3])
		bud(a,Vector3(.197,.129,.158),V[1],5)
		for j in 6:
			var turn:=j*2.4+offset
			var dir:=u*cos(turn)+n*sin(turn)
			blade15(a,dir*.181+Y*jitter(.104,.29),dir.cross(Y)*.069,V[1+j%3])
		var head:=a+Y*jitter(.134,.31)+n*.112
		var up:=(Y-n*jitter(.26,1.24)).normalized()
		rod(a,head,.012,.008,V[1],4)
		var size:=jitter(.085,.142)
		blossom15(head,size,dye,offset+i,6 if group==2 else 5,-up.dot(n)*.7)
		if i%5==2:trail(a+n*.184,brush.randi_range(3,7),dye)
	mode=0.

func tuft(p:Vector3,r:Vector3,dye:Color):
	# A lobed body under loose fans of leaves. Blend normals on the body only.
	canopy=p
	fan15(p,r,dye)
	mode=5.
	var phase:=jitter(0.,TAU)
	var last:=p+X*r.x
	var last_low:=p+X*r.x*.77-Y*r.y*.45
	for i in 8:
		var phi:=(i+1)*TAU/8.
		var radial:=Vector3(cos(phi)*r.x,0.,sin(phi)*r.z)
		var a:=p+radial+Y*r.y*.22*sin(phi*3.)
		var b:=p+.77*radial-Y*r.y*.45
		face(last,p+Y*r.y,a,dye)
		face(last,a,b,dye.darkened(.07),last_low)
		face(last_low,b,p-Y*r.y*.87,dye.darkened(.16))
		last=a
		last_low=b
	mode=4.
	for i in (10 if wing13 else 21):
		var y:=jitter(-.82,1.)
		var phi:=phase+2.4*i
		var d:=Vector3(cos(phi),0.,sin(phi))
		var tangent:=d.cross(Y)
		var ray:=d*sqrt(1.-y*y)+Y*y
		var base:=p+ray*r*.77
		var end:=p+ray*r*jitter(1.22,1.58)
		var t:=dye.lerp(Color("dded7b"),clampf(.105+y*.152+jitter(-.164,.158),.0,.39))
		for j in 3:
			var dir:=(ray*.66+d*.442+tangent*(j-1)*.97+Y*jitter(-.25,.44)).normalized()
			var root:=base.lerp(end,.28 if j!=1 else .65)
			var width:=(dir.cross(Y)+Y*jitter(-.65,.65)).normalized()
			leaf(root,dir*jitter(.213,.372),width*jitter(.078,.132),t)
	mode=0.

func tree(p:Vector3,k:int):
	serial+=1
	var style:=posmod(serial+k,3)
	var enamel:Color=[Color("367372"),Color("9f5144"),Color("3f5e80")][style]
	box(p+Y*.265,1.74,.65,1.02,Color("ae7d60"))
	box(p+Y*.58,1.88,.14,1.14,L)
	box(p+Y*.12,1.87,.16,1.12,B)
	box(p+Y*.681,1.75,.094,1.,V[0])
	for side:float in [-1.,1.]:
		var v:=p+Y*.35+n*side*.514
		panel(v,u*.856,Y*.141,enamel)
		for i in 9:
			var a:=v+u*(i-4)*.189+n*side*.006
			panel(a,(u+Y)*.038,(u-Y)*.038,G.lerp(enamel,.27) if i%2==0 else L.lerp(enamel,.42))
			panel(a+n*side*.002,(u+Y)*.027,(u-Y)*.027,enamel)
		for sign_y:float in [-1.,1.]:panel(v+Y*.127*sign_y+n*side*.009,u*.856,Y*.008,G)
	blooms(p+Y*.74+n*.32,1.53,k)
	blooms(p+Y*.74-n*.235,1.53,k)
	var elbow:=p+Y*2.35+n*.13+u*jitter(-.17,.17)
	var crown:=p+Y*(4.76+k*.24+.35*style)+n*.54
	var trunk:=Color("6c4840")
	rod(p+Y*.6,elbow,.205,.132,trunk,10)
	rod(elbow,crown,.135,.056,trunk,9)
	for j in 7:
		var dir:=u*cos(j*TAU/7.)+n*sin(j*TAU/7.)
		var start:=p+Y*.74+dir*.199
		var mid:=elbow+dir*.135
		rod(start,mid,.016,.011,trunk.lightened(.104),4)
		rod(mid,crown+dir*.056,.011,.003,trunk.lightened(.081),4)
	var green:Color=[Color("599857"),Color("478964"),Color("789f4a")][style]
	for i in 9:
		var phi:=i*2.4+serial
		var dir:=u*cos(phi)+n*.69*sin(phi)
		var end:=crown+dir*jitter(1.01,1.82)+Y*(.32*i-1.14+jitter(-.17,.17))
		var start:=elbow.lerp(crown,float(i)*.091)
		var joint:=start.lerp(end,.59)+dir*.251-Y*.193
		rod(start,joint,.097,.055,trunk,7)
		rod(joint,end,.056,.024,trunk,6)
		for j in 4:
			var turn:=phi+1.57*j
			var ray:=u*cos(turn)+n*sin(turn)*.86
			var tip:=end+ray*jitter(.369,.739)+Y*jitter(-.353,.506)
			rod(joint.lerp(end,.74),tip,.034,.012,trunk,5)
			var h:=clampf((tip.y-crown.y+.99)*.39+jitter(-.24,.18),0.,1.)
			var dye:=Color("275453").lerp(green,minf(1.,h*1.4)).lerp(Color("bfd666"),maxf(0.,h-.65))
			tuft(tip,Vector3(.671,.497,.62)*jitter(.73,1.23),dye)
		if i<5:
			var low:=end+dir*.557-Y*.162
			rod(end,low,.031,.019,trunk,5)
			for b in 3:
				var origin:=low+u*(b-1)*.164
				mode=4.
				canopy=end
				for m in 6:
					var next:=origin+dir*.042-Y*.107+u*.052*sin(b*2.+m)
					rod(origin,next,.01,.006,V[1],4)
					var side:=u*(1. if m%2==0 else -1.)
					leaf(origin,side*.217-Y*.17+n*.102,side*.051+Y*.085,V[1 if m%3==0 else 2])
					leaf(origin,n*.212-Y*.141,u*.075,V[1])
					origin=next
				mode=0.
	tuft(crown+Y*1.69,Vector3(.861,.661,.806),green.lightened(.17))


func flask(q:Vector3,k:int,scale_y:float):
	var tincture:Color=[Color("79b7ba"),Color("c16a78"),Color("9a8ac6"),Color("eba550"),Color("599882")][k%5]
	var h:=scale_y
	var r:=.092 if k%2==0 else .079
	rod(q,q+Y*h*.12,r*.78,r,tincture.darkened(.28),8)
	rod(q+Y*h*.12,q+Y*h*.51,r,r,tincture,8)
	rod(q+Y*h*.51,q+Y*h*.69,r,.035,tincture.lightened(.18),8)
	rod(q+Y*h*.69,q+Y*h*.89,.035,.036,tincture,7)
	rod(q+Y*h*.84,q+Y*h*.93,.045,.045,G,8)
	rod(q+Y*h*.93,q+Y*h,.033,.032,B,7)
	panel(q+n*(r+.002)+Y*.307*h,u*.042,Y*h*.104,L)
	panel(q+n*(r+.004)+Y*.307*h,(u+Y)*.012,(u-Y)*.012,B)

func display(p:Vector3,books:bool,t:Color):
	var wood:=Color("90523e")
	var top:=p+Y*.774+n*.609
	box(top-Y*.121,1.96,.234,.502,t)
	box(top,2.081,.089,.591,wood)
	box(top-Y*.049,2.061,.028,.577,G)
	for s:float in [-1.,1.]:
		var end:=top+u*s*.79
		rod(end-Y*.18,end-Y*.619-n*.315,.047,.048,wood)
		box(end-n*.279-Y*.361,.107,.601,.082,wood)
		panel(end+n*.256-Y*.146,(Y+u)*.057,(Y-u)*.057,G)
	var at:=top+Y*.048
	if books:
		for i in 4:
			var v:=at-u*(.648+.035*sin(i*2.))+Y*(.048+.097*i)
			box(v,.481,.092,.337,P[i])
			box(v+n*.164,.424,.061,.011,L)
		var centre:=at+Y*.201+u*.014
		box(at+n*.202+Y*.03,.79,.061,.041,wood)
		box(at+n*.224+Y*.038,.752,.012,.007,G)
		for sign_x:float in [-1.,1.]:
			var foot:=at+u*.211*sign_x
			rod(foot-n*.201,foot+Y*.266-n*.116,.024,.021,wood,5)
			rod(foot+n*.092,foot+Y*.266-n*.116,.026,.022,wood,5)
		var rise:=Y*.17-n*.189
		for s:float in [-1.,1.]:
			var a:=centre+u*s*.176+Y*.032
			var dir:=u*s*.172+Y*.032
			panel(a-Y*.017,dir*1.11,rise*1.06,B)
			panel(a-Y*.009,dir*1.056,rise*1.035,Color("d5a675"))
			panel(a,dir,rise,L)
			for j in 6:
				panel(a+n*.007+rise*(.68-.26*j),dir*(.64+.12*cos(j*3.61+s)),rise*.018,wood.lightened(.22))
		var jar:=at+u*.658
		rod(jar,jar+Y*.164,.112,.079,B,9)
		rod(jar+Y*.157,jar+Y*.19,.083,.083,G,9)
		var tip:=jar+u*.217+Y*.703
		rod(jar,tip,.014,.006,G,5)
		for j in 12:
			var a:=jar.lerp(tip,.31+.055*j)
			var w:=.111*sin(PI*(j+.5)/12.)
			for s:float in [-1.,1.]:
				var b:=a+(u*s-Y*s*.35)*w+Y*.081
				face(a,b,b+Y*.059,L if s>0. else Color("9dd6de"),a+Y*.055)
	else:
		for j in 4:
			flask(at+u*(.313+j*.181),j,.317+.145*sin(j*.91))
		for i in 3:
			var base:=at-u*(.816-i*.389)
			rod(base,base+Y*.217,.113,.168,wood,9)
			rod(base+Y*.18,base+Y*.234,.178,.178,G,9)
			for j in 12:
				var d:=u*cos(j*2.4)+n*sin(j*2.4)
				var a:=base+Y*.211
				var b:=a+d*jitter(.092,.241)+Y*jitter(.12,.37)
				leaf(a,b-a,d.cross(Y)*.051,V[1+j%3])
				if j%3==1:bud(b,Vector3(.038,.079,.038),F[3-i],5)
func crest(c:Vector3,books:bool):
	var axis:=n
	if books:
		for s:float in [-1.,1.]:
			var a:=c+axis*s*.193
			panel(a,axis*.175+Y*s*.058,Y*.228,G)
			panel(a+u*.006,axis*.15+Y*s*.052,Y*.197,L)
			for j in 3:panel(a+u*.014+Y*(j-1)*.085,axis*.105+Y*s*.036,Y*.014,B)
	else:
		panel(c+Y*.186,axis*.087,Y*.164,L)
		panel(c+Y*.331,axis*.149,Y*.042,G)
		for i in 16:
			var f:=i*TAU/16.
			var a:=c-Y*.084
			face(a,a+(axis*cos(f)+Y*sin(f))*.274,a+(axis*cos(f+TAU/16.)+Y*sin(f+TAU/16.))*.274,L)
		panel(c+u*.009-Y*.104,(axis+Y)*.113,(axis-Y)*.113,Color("b05555"))


func lantern(p:Vector3):
	var q:=p+n*1.85
	rod(p,q,.054,.034,B)
	rod(p-Y*.86,q-n*.38,.04,.028,G)
	rod(q,q-Y*.49,.024,.026,B)
	q-=Y*.7
	rod(q+Y*.17,q+Y*.37,.29,.051,G,12)
	rod(q-Y*.37,q-Y*.18,.081,.29,G,12)
	mode=3.
	for y in 8:
		var a:=PI*y/8.
		var b:=PI*(y+1)/8.
		rod(q-Y*.335*cos(a),q-Y*.335*cos(b),.335*sin(a),.335*sin(b),Color("8deaff"),14)
	mode=0.
	for i in 4:
		var a:=q+(u*cos(i*PI*.5)+n*sin(i*PI*.5))*.234
		rod(a-Y*.22,a+Y*.22,.017,.017,B,5)
	bud(q-Y*.47,Vector3(.07,.145,.07),G)
	lights.append(q)
func signboard(p:Vector3,t:Color,k:int):
	# Twin-sided enamel standard with a compass star and brass ferrules.
	rod(p,p+n*1.82,.048,.048,B)
	var q:=p+n*1.08
	for i:float in [-1.,1.]:
		rod(q+n*.43*i,q+n*.43*i-Y*.35,.019,.019,G)
	rod(q+n*.63,q+n*.63-Y*2.,.023,.023,G)
	for i in 12:
		var x:=i*.09-.54
		var a:=q+n*x-Y*.3
		var b:=a+n*.09
		var c:=b-Y*(1.9-.69*absf(x+.09))
		var d:=a-Y*(1.9-.69*absf(x))
		face(a,b,c,t,d)
		face(c,d,d+Y*.061,G,c+Y*.061)
	for side:float in [-1.,1.]:
		var a:=q+u*.023*side-Y*1.046
		if k in [1,34]:
			crest(a,k==34)
		else:
			for i in 8:
				var axis:=n*cos(i*PI*.25)+Y*sin(i*PI*.25)
				var tangent:=axis.cross(u)
				face(a-tangent*.08,a+axis*(.42 if i%2==0 else .243),a+tangent*.08,L)
		for i in 20:
			var b:=a+(n*cos(i*PI*.1)+Y*sin(i*PI*.1))*(.473 if k in [1,34] else .314)
			var c:=a+(n*cos((i+1)*PI*.1)+Y*sin((i+1)*PI*.1))*(.473 if k in [1,34] else .314)
			rod(b,c,.011,.011,G,4)
func shop(o:Vector3,axis:Vector3,w:float,h:float,idx:int,side:int):
	u=axis
	n=u.cross(Y)
	var t:Color=P[(idx+side)%4]
	if idx in [34,1]:t=Color("2c6562") if idx==34 else Color("714057")
	if w>9.:
		for sign_x:float in [-1.,1.]:
			displays.append(o+u*w*.244*sign_x+Y*1.55+n*1.176)
	elif idx in [1,2,33,34]:displays.append(o+Y*1.65+n*1.035)
	var bays:=maxi(2,roundi(w/3.59))
	var step:=w/bays
	var levels:=maxi(1,floori((h-4.37)/3.07))
	var floor_h:=(h-4.37)/levels
	cornice05(o,w,h,idx,side)
	box(o+Y*4.48+n*.152,w,.165,.288,t)
	box(o+Y*4.59+n*.152,w,.051,.309,G)
	box(o+Y*(h-.66)+n*.088,w,.09,.2,t)
	for i in bays:
		var p:=o+u*((i+.5)*step-w*.5)
		var r:=minf(1.28,step*.367)
		if (idx+i)%3==1:vine(p+u*(step*.5-.195)+n*.23+Y*9.8,3.9)
		if (idx+i)%2==1:vine(p+u*(step*.5-.195)+n*.32+Y*4.38,2.28)
		# Wedge-shaped voussoirs and one raised key above each fanlight.
		var springer:=p+Y*2.357+n*.198
		for j in 13:
			var a:=PI*(j+.052)/13.
			var b:=PI*(j+.948)/13.
			var d:=.248 if j==6 else .162
			var foot:=springer+n*(.034 if j==6 else .0)
			var v1:=foot+u*cos(a)*r+Y*sin(a)*1.016
			var v2:=foot+u*cos(b)*r+Y*sin(b)*1.016
			var v3:=foot+u*cos(b)*(r+d)+Y*sin(b)*(1.016+d)
			var v4:=foot+u*cos(a)*(r+d)+Y*sin(a)*(1.016+d)
			face(v1,v2,v3,L.darkened(.03*(j%3)) if j!=6 else G,v4)
			face(v1,v2,v2-n*.132,Color("b59277"),v1-n*.132)
		var door:=i==idx%bays
		var a:=p+n*.189+Y*.225
		# Blue transom and layered bread/book displays.
		mode=1.
		lit=.65 if not door else .32
		panel(a+Y*1.079,u*(r-.042),Y*1.047,Color("486080") if not door else Color("60454a"))
		mode=0.
		box(a+Y*.168,2.*r,.32,.14,t)
		for sign_x:float in [-1.,1.]:
			box(a+u*sign_x*(r-.031)+Y*1.07,.103,2.17,.124,t)
			box(a+n*.064+u*sign_x*(r-.087)+Y*1.07,.022,2.17,.018,G)
		if not door:
			box(a+n*.213+Y*.32,2.*r,.145,.32,L)
			if side!=0 and ((idx==34 and i==1) or (idx==1 and i==3)):
				display(p,idx==34,t)
				trade12(p,idx==34,t)
			elif (idx+i)%3!=0:blooms(a+n*.376+Y*.43,r*1.88,idx%3)
			for shelf in 3:
				var v:=a+n*.086+Y*(.36+shelf*.53)
				box(v,r*2.,.066,.209,B)
				box(v+n*.102,r*2.,.019,.02,G)
				panel(v-Y*.054-n*.066,u*r*.976,Y*.029,B)
				for j in 9:
					var q:=v+u*((j-4)*r*.191)+n*.015
					var size:=rng.randf_range(.179,.416)
					if idx%2==0:
						var binding:Color=[P[0],P[1],P[2],P[3],Color("c98044"),Color("88618e")][(j+2*i+3*shelf+idx)%6]
						if j in [2,3] and (shelf+i)%2==1:
							if j==3:continue
							for k in 3:
								var stack:=q+u*(.121-.03*k)+Y*(.071+.081*k)
								box(stack,.35-k*.026,.074,.146,P[(i+k)%4])
								panel(stack+n*.078,u*.142,Y*.017,L)
						else:
							box(q+Y*(size*.5+.031),.18,size,.129,binding.lightened(.127))
							panel(q+Y*(size*.69+.031)+n*.069,u*.057,Y*.017,G)
							for z in [.056,size+.01]:
								panel(q+Y*z+n*.07,u*.083,Y*.007,G)
					else:
						flask(q+Y*.034,shelf+j/3+i,.22+size*.48)
			for sign_x:float in [-1.,1.]:
				box(a+u*r*.52*sign_x+n*.206+Y*1.06,.047,2.12,.045,t)
		else:
			for j in 2:
				var v:=a+u*(j-.5)*r
				box(v+Y*.72,r-.077,.85,.082,t)
				box(v+Y*.72+n*.055,r-.23,.643,.048,t.darkened(.22))
				bud(v+n*.14+u*(.5-j)*r*.63+Y*1.06,Vector3.ONE*.071,G)
			box(a+n*.063+Y*1.097,.064,2.2,.048,G)
		box(a+Y*2.115,2.*r,.113,.132,t)
		for j in levels:
			var v:=p+Y*(4.37+floor_h*(j+.488))
			mode=1.
			lit=(.82+.058*((i+j)%4)) if (j*3+idx+2*i)%7 in [0,2,3,6] else .032
			panel(v+n*.151,u*.514,Y*.842,Color("547287") if (idx+i+j)%3 else Color("8da6a9"))
			mode=0.
			for sign_x:float in [-1.,1.]:
				if (i+j+idx)%3!=0 and not (j==1 and i%2==1):
					var q:=v+u*.913*sign_x+n*.11
					box(q,.438,1.91,.088,t)
					for y in 8:
						box(q+n*.054+Y*(y-3.5)*.217,.373,.063,.043,t.lightened(.19))
			upper05(v,i,j,idx,t,levels)
			if idx in [1,34,2,33]:home12(v,i,j,idx,levels,t)
			if j==0 and (idx+i)%2==0:
				box(v-Y*1.17+n*.32,2.44,.18,1.063,L)
				box(v-Y*.318+n*.825,2.4,.058,.058,B)
				for k in 13:
					var q:=v-Y*.71+n*.825+u*(k-6)*.194
					box(q,.032,.799,.032,B)
					bud(q,Vector3(.049,.101,.049),G,4)
				blooms(v-Y*.687+n*.698,2.,idx%4)
	if idx in [1,34] and side!=0:
		festoons(o,w,t)
		line12(o,w,idx)
		var a:=o-u*(w*.5-1.66)*(1. if idx==34 else -1.)+n*1.24
		tree(a,idx%2)
		for k in 2:
			var e:=o+u*(k-.5)*w*.96
			for j in 18:
				box(e+Y*(.66+j*.54),.39 if j%2 else .645,.496,.311,Color("e6d1b0"))
	if w>9.:
		lantern(o+u*w*.216+Y*5.31)
		signboard(o-u*w*.284+Y*7.64,t,idx)
	else:
		lantern(o+Y*5.61)
		if idx%2==0:signboard(o-u*w*.349+Y*7.21,t,idx)
	if (idx==34 or idx==1) and side!=0:
		tree(o+u*(w*.5-1.32)*(1. if idx==34 else -1.)+n*1.21,idx%2)
	if side==0 and idx in [2,33]:
		tree(o+u*1.69+n*1.82,idx%2)
func flush(parent:Node):
	var leaves15:=FileAccess.get_file_as_bytes("res://leaves15.bin")
	assert(leaves15.size()==384*384*4)
	var stamps:=Image.create_from_data(384,384,false,Image.FORMAT_RGBA8,leaves15)
	stamps.generate_mipmaps()
	mat.set_shader_parameter("sprigs15",ImageTexture.create_from_image(stamps))
	roofs05()
	chimney12(Vector3(61,38.29,47.38))
	chimney12(Vector3(71.05,41.31,84.36))
	var mesh:=MeshInstance3D.new()
	mesh.name="LanternWalk"
	st.index()
	mesh.mesh=st.commit()
	mesh.material_override=mat
	mesh.visibility_range_end=205.
	mesh.visibility_range_end_margin=9.
	mesh.set_meta("lanterns",lights)
	mesh.set_meta("displays",displays)
	parent.add_child(mesh)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	spring()
	garlands12()
	commit13(parent,"FountainRim",158.,false)
	gardens13(parent)
	st=null


func vine(origin:Vector3,length:float):
	mode=2.
	for i in 5:
		var d:=origin+u*(i-2)*.114+n*.062
		var last:=d
		var steps:=int(length*5.*rng.randf_range(.34,1.))
		for j in steps:
			var f:=float(j)/steps
			var a:=d-Y*j*.174+u*.11*sin(i*2.6+j*.85)+n*(.05+.043*sin(i+j*1.27))
			rod(last,a,.012,.009,Color("47664c"),4)
			for k in 2:
				var side:=1. if k==0 else -1.
				var axis:=u*(side*garden15.randf_range(.078,.207))-Y*garden15.randf_range(.127,.252)+n*.063
				var w:=(Y*absf(axis.x)+u*side*absf(axis.y)).normalized()
				var ink:=Color("215553").lerp(Color("8fb253"),garden15.randf_range(.01,.86))
				blade15(a,axis*(1.-.26*f),w*.086,ink)
			if (j+3*i)%8==0:
				var t:=a+n*.153
				rod(a,t,.012,.007,V[1],4)
				blossom15(t,.118 if i%2==1 else .096,F[0].lerp(F[1],i*.117),i+j*.69,5,.16)
			last=a
	mode=0.
func festoons(o:Vector3,w:float,t:Color):
	# Span only the projecting cornice. Centre of flight lane remains open.
	var anchor:=o-u*(w*.5-.28)+Y*8.13+n*1.28
	for j in 3:
		var q:=anchor+u*(w-.56)*j*.5
		rod(q-n*1.23,q,.05,.044,B)
		bud(q,Vector3.ONE*.105,G)
	for j in 2:
		var last:=anchor+u*(w-.56)*j*.5
		for i in 18:
			var f:=(i+1.)/18.
			var next:=anchor+u*(w-.56)*(j+f)*.5-Y*(4.9*f*(1.-f))
			rod(last,next,.024,.024,B,5)
			var tip:=(last+next)*.5-Y*(.49+.185*sin(i*.68))
			mode=6.
			drape12(last,next,tip,tip,[G,L,t,Color("ce7861")][i%4],0.,.79)
			lit=.79
			bud(tip,Vector3(.037,.071,.037),G,4)
			mode=0.
			lit=0.
			last=next

func spring():
	# Fit the existing fountain's twelve jet axes, below the old water apex.
	var ctr:=Vector3(0.,0.,66.)
	for spec in [[16.713,9.625,.137],[17.342,9.778,.068],[19.783,4.359,.082],[21.307,2.038,.079]]:
		var at:=ctr+Y*float(spec[0])
		var r:float=spec[1]
		var last:=at+X*r
		for i in 96:
			var a:=TAU*(i+1.)/96.
			var next:=at+Vector3(cos(a),0.,sin(a))*r
			var y:=Y*float(spec[2])
			face(last-y,next-y,next+y,Color("316581"),last+y)
			rod(last+y,next+y,.024,.024,G,5)
			rod(last-y,next-y,.018,.018,G,4)
			last=next
	for i in 36:
		var a:=TAU*(i+.5)/36.
		n=Vector3(cos(a),0.,sin(a))
		u=Y.cross(n)
		var q:=ctr+n*9.75+Y*17.102
		var ink:=Color("315978")
		for side:float in [-1.,1.]:
			var tip:=q+u*.66*side
			var line:=q+u*.317*side
			face(q,line+Y*.135,tip,ink,line-Y*.135)
			rod(line+Y*.141,tip,.018,.011,G,4)
			rod(q,line-Y*.14,.019,.012,G,4)
		if i%3==0:
			mode=3.
			bud(q+Y*.043+n*.107,Vector3(.108,.16,.106),L,8)
			mode=0.
	for i in 12:
		var a:=.11+i*TAU/12.
		n=Vector3(cos(a),0.,sin(a))
		u=Y.cross(n)
		for spec in [[19.64,4.31,.49],[21.23,1.984,.32]]:
			var q:=ctr+n*float(spec[1])+Y*float(spec[0])
			var r:float=spec[2]
			for side:float in [-1.,1.]:
				var tip:=q+u*side*r+Y*.109
				face(q-Y*.32,tip,q+Y*.071,Color("29828a"))
				rod(q-Y*.32,tip,.026,.017,G)
			bud(q+n*.062,Vector3(.117,.19,.121),G)
func endwall(o:Vector3,axis:Vector3,width:float):
	u=axis
	n=u.cross(Y)
	var navy:=Color("305970")
	return05(o,width)
	var at:=o+n*.17
	box(at+Y*.28,width,.61,.33,Color("a29888"))
	box(at+Y*3.98,width,.23,.36,navy)
	box(at+Y*4.135,width,.085,.408,L)
	for i in 3:
		var q:=at+u*(i-1)*width*.294
		for side:float in [-1.,1.]:
			box(q+u*1.38*side+Y*1.92,.29,3.81,.235,L)
			box(q+u*1.38*side+Y*3.57,.48,.18,.39,G)
		box(q+Y*1.96,2.54,2.95,.142,navy)
		mode=1.
		lit=.83
		panel(q+Y*1.96+n*.078,u*1.132,Y*1.308,Color("59768a"))
		mode=0.
		for k in 3:
			box(q+Y*1.94+n*.113+u*(k-1)*.581,.045,2.68,.05,G)
		for k in 2:
			box(q+Y*(1.59+k*.99)+n*.113,2.31,.05,.05,G)
		blooms(q+Y*.76+n*.313,2.32,i)
		box(q+Y*.51+n*.21,2.57,.336,.463,Color("a86751"))
		for j in 9:
			var top:=q+Y*3.65+u*(j-4)*.321+n*.26
			panel(top+n*.53-Y*.26,u*.161,n*.535-Y*.267,navy if j%2==0 else L)
			panel(top+n*1.064-Y*.64,u*.161,Y*.127,navy if j%2==0 else L)
	for side:float in [-1.,1.]:
		var q:=at+u*width*.432*side
		lantern(q+Y*5.4)
		vine(q+Y*8.65+n*.18,4.2)
		signboard(q+Y*10.45,navy,0)

# Details use the existing facade coordinate system, measured in metres.
const stone05:=Color("ebd6b1")
const iron05:=Color("3d4451")
const bronze05:=Color("bc8554")

func upper05(v:Vector3,i:int,j:int,idx:int,t:Color,levels:int):
	var pattern:=posmod(3*i+idx+j*7,5)
	var accent:=Color("516670") if idx%2==0 else Color("994f40")
	var lintel:=v+Y*1.012+n*.147
	var oak:=Color("835343")
	var arch:=j==levels-1 or (j==1 and i%2==1)
	var rail:=j>0 and j<levels-1 and pattern in [1,4]
	var apron:=v-Y*.935+n*.184
	# Reveal and raised glazing bars in front of the existing rectangular aperture.
	for sx:float in [-1.,1.]:
		var jamb:=v+u*.584*sx+n*.147
		box(jamb,.133,1.873,.105,stone05)
		box(jamb+Y*.812,.189,.132,.194,L)
		box(jamb-Y*.827,.181,.167,.172,stone05.darkened(.12))
		if idx not in [1,34,2,33] and pattern in [0,2]:
			var q:=v+n*.201+u*sx*.36
			face(q+Y*.798-u*sx*.156,q+Y*.798+u*sx*.136,q-Y*.139+u*sx*.136,Color("dec6a7").darkened(.16),q-Y*.177+u*sx*.032)
			face(q-Y*.139+u*sx*.136,q-Y*.82+u*sx*.136,q-Y*.82-u*sx*.019,Color("b6a497"),q-Y*.156+u*sx*.032)
	if j==levels-1:
		box(v+n*.203-Y*.292,1.035,.034,.031,L)
	elif pattern==3:
		for sx:float in [-1.,1.]:box(v+n*.201+u*sx*.257,.024,1.672,.024,stone05)
	box(lintel,1.571,.112,.243,stone05)
	box(lintel+Y*.086,1.681,.066,.298,accent)
	box(apron,1.457,.094,.298,stone05.darkened(.164))
	for sx:float in [-1.,1.]:
		box(apron-Y*.261+sx*u*.497-n*.066,.139,.181,.202,stone05)
	if arch:
		var rad:=.774
		var last:=lintel-u*rad+Y*.107
		var peak:=lintel+Y*.107
		for k in 12:
			var a:=PI*(k+1.)/12.
			var q:=peak-u*cos(a)*rad+Y*sin(a)*.325
			face(peak,q,last,t.darkened(.17))
			rod(last+n*.074,q+n*.074,.063,.063,stone05,6)
			last=q
		bud(peak+n*.079+Y*.151,Vector3(.083,.143,.038),G,5)
	elif pattern in [0,2]:
		box(lintel+Y*.17+n*.041,.223,.229,.216,stone05)
	if rail:
		var base:=apron+n*.257
		box(base,1.612,.071,.366,stone05)
		box(base+Y*.514+n*.147,1.603,.052,.052,iron05)
		for sx:float in [-1.,1.]:
			box(base+Y*.514+u*sx*.767,.044,.048,.334,iron05)
		for k in 9:
			var q:=base+u*(k-4)*.192+n*.147
			rod(q,q+Y*.53,.017,.017,iron05,4)
			if k%2==0:bud(q+Y*.281,Vector3(.038,.078,.031),G,4)

func cornice05(o:Vector3,w:float,h:float,idx:int,side:int):
	var mould:=Color("876046") if idx%2==1 else Color("416368")
	var cap:=o+Y*(h-.537)+n*.136
	box(cap,w,.077,.286,mould)
	box(cap+Y*.121,w,.082,.36,stone05)
	var blocks:=maxi(5,roundi(w/.598))
	for k in blocks:
		var q:=cap+u*((k+.5)/blocks-.5)*w
		box(q-Y*.13,.153,.224,.286,stone05)
		box(q-Y*.28-n*.051,.124,.079,.17,mould)
	if side!=0:
		for sx:float in [-1.,1.]:
			var q:=o+u*sx*(w*.5-.403)+n*.241
			rod(q+Y*4.49,q+Y*(h-.36),.063,.063,bronze05,8)
			for j in 5:
				var v:=q+Y*(4.72+(h-5.6)*j/4.)
				rod(v,v+Y*.084,.092,.092,iron05,8)
		gable05(o,w,h,idx)
	# Small ashlar returns frame the plaza, leaving the old walls underneath.
	for sx:float in [-1.,1.]:
		for k in int((h-4.96)/.617):
			var width:=.43 if k%2==0 else .312
			var q:=o+u*sx*(w*.5-width*.5)+n*.122+Y*(4.924+.617*k)
			box(q,width,.572,.116,stone05.darkened(.041*(k%3)))


func gable05(o:Vector3,w:float,h:float,idx:int):
	# Main street gables follow the two existing breaks in the baked roof.
	var north:=idx==34
	var ink:=Color("36515a") if north else Color("71413b")
	var clay:=Color("e7d1a7") if north else Color("efd5b4")
	var root:=o+Y*h+n*.068
	var high:=4.41 if north else 3.61
	var hip:=3.22 if north else 2.64
	var top:=root+Y*high
	box(root,w,.184,.355,ink)
	box(root+Y*.118,w,.069,.361,G)
	for sx:float in [-1.,1.]:
		var foot:=root+u*sx*w*.496
		var turn:=root+u*sx*w*.349+Y*hip
		var low:=root+u*sx*w*.349
		face(foot,low,turn,clay)
		face(low,root,top,clay,turn)
		var edging:=n*.121
		for a in [[foot,turn],[turn,top]]:
			rod(a[0]+edging,a[1]+edging,.17,.17,ink,8)
			rod(a[0]+edging+n*.138,a[1]+edging+n*.138,.042,.042,G,6)
		for k in 3:
			var off:=2.035+2.094*k
			var q:=root+u*sx*off+n*.056
			var y:=lerpf(high,hip,off/(w*.35))
			box(q+Y*y*.5,.132,y,.108,ink)
			if k==2:
				var end:=q-u*sx*2.094+Y*(y-.19)
				rod(q+Y*.235,end,.081,.081,ink,5)
		var target:=root+u*sx*2.+Y*(high-.49)
		rod(root+u*sx*.987+Y*2.117+n*.071,target+n*.071,.079,.079,ink)
		var win:=root+u*sx*3.15+Y*(1.75 if north else 1.51)+n*.134
		box(win,.871,1.24,.108,stone05)
		box(win+n*.072,.719,1.124,.068,ink)
		for k in 7:
			box(win+n*.121+Y*(k-3)*.145,.644,.048,.073,ink.lightened(.237))
		box(win-Y*.658,.983,.106,.302,stone05)
		box(win+Y*.658,.931,.086,.261,ink)
		rod(root+u*sx*3.15+Y*.131+n*.053,win-Y*.621-n*.08,.061,.061,ink,6)
	# Set the existing attic window into a deeper surround.
	var c:=root+Y*1.155+n*.17
	box(c,1.94,1.94,.149,ink)
	box(c+n*.085,1.756,1.754,.093,stone05)
	mode=1.
	lit=.843
	panel(c+n*.142,u*.73,Y*.73,Color("3b6179"))
	mode=0.
	box(c+n*.17,.07,1.487,.05,L)
	box(c+n*.17+Y*.084,1.49,.064,.041,L)
	box(c-Y*.954,2.176,.156,.513,stone05)
	box(c+Y*.957,2.201,.152,.381,ink)
	var peak:=c+Y*(1.812 if north else 1.533)
	for sx:float in [-1.,1.]:
		var edge:=c+Y*.997+u*sx*1.149
		rod(edge,peak,.103,.103,ink)
		rod(edge+n*.09,peak+n*.09,.032,.032,G)
		face(edge,peak,c+Y*.993,ink)
	bud(peak-Y*(.384 if north else .246)+n*.061,Vector3(.161,.209,.083),G,6)

func roofs05():
	# World-space tower centres and dormer fronts sampled from the same VS04 mesh.
	for side:float in [-1.,1.]:
		var north:=side<0.
		var tower:=Vector3(65.517,38.75 if north else 41.143,66.+side*20.416)
		var ink:=Color("304955") if north else Color("744439")
		for spec in [[-.01,1.768,.143],[.481,1.836,.134],[.657,1.89,.085],[2.03,1.265,.061],[3.19,.864,.047]]:
			var q:=tower+Y*float(spec[0])
			var r:float=spec[1]
			rod(q,q+Y*float(spec[2]),r,r,G if spec[0]>.5 else ink,8)
		for j in 8:
			var ray:=X*cos(j*PI*.25)+Z*sin(j*PI*.25)
			rod(tower+Y*.61+ray*1.83,tower+Y*5.47+ray*.131,.045,.027,bronze05,5)
			var corner:=tower+ray*1.69
			rod(corner-Y*1.667,corner,.061,.08,ink,6)
		var fin:=tower+Y*5.84
		rod(fin-Y*.42,fin+Y*1.17,.048,.023,bronze05)
		bud(fin,Vector3(.218,.301,.218),G,9)
		panel(fin+Y*.765,(X+Y)*.135,(X-Y)*.135,G)
		panel(fin+Y*.765,(Z+Y)*.135,(Z-Y)*.135,G)
		for coords in [[57.936,19.68],[58.862,16.71],[73.365,20.295],[72.636,22.635],[71.905,24.975]]:
			var q:=Vector3(coords[0],35.635 if north else 38.45,66.+side*float(coords[1]))
			n=Vector3(-.955,0.,-side*.298)*(1. if q.x<65. else -1.)
			u=Y.cross(n)
			q+=n*.064
			for sx:float in [-1.,1.]:
				box(q+u*sx*.533,.118,1.623,.136,ink)
				box(q+u*sx*.473,.05,1.52,.162,G)
			box(q-Y*.557+n*.129,1.309,.105,.372,stone05)
			box(q+Y*.739,1.334,.125,.361,ink)
			box(q+Y*.679,1.202,.054,.253,G)
			box(q,.047,1.29,.104,stone05)
			box(q+Y*.065,.988,.058,.101,stone05)


func return05(o:Vector3,width:float):
	# B0035's short end is the last visible face at the bend.
	# Mirror r31_facades._ends' five columns and four upper floors.
	var h:=19.2
	var stride:=(h-4.08)/4.
	var wh:=minf(2.16,stride-1.15)
	var paint:=Color("48666c")
	for layer in 4:
		for col in 5:
			var x:=width*((col+.5)/5.-.5)
			var v:=o+u*x+Y*(4.72+layer*stride+.5*wh)+n*.112
			for side:float in [-1.,1.]:
				box(v+u*side*.679,.117,wh+.127,.167,stone05)
				if (layer+col*2)%4==1:
					var leaf:=v+u*side*.999
					box(leaf,.45,wh,.118,paint)
					for j in 7:box(leaf+n*.073+Y*(j-3)*.263,.406,.042,.063,paint.lightened(.188))
			box(v+Y*(wh*.5+.052),1.583,.168,.249,stone05)
			box(v+Y*(wh*.5+.154),1.669,.071,.31,paint)
			box(v-Y*(wh*.5+.102),1.721,.163,.341,stone05)
			if layer==1 or layer==3:box(v-Y*.31+n*.015,1.31,.035,.031,L)
	for sx:float in [-1.,1.]:
		rod(o+u*sx*(width*.5-.338)+n*.185+Y*4.23,o+u*sx*(width*.5-.338)+n*.185+Y*(h-.4),.061,.061,bronze05)
	box(o+Y*(h-.28)+n*.175,width,.123,.263,stone05)
# Keep fixtures in the same batched mesh and inherit the shop's local axes.
func canvas12(o:Vector3,width:float,t:Color):
	var w:=width-.62
	var count:=maxi(9,roundi(w/.48))
	var dx:=u*w/count
	var start:=o+Y*4.18+n*.179-u*w*.5
	var bar:=start+n*1.51-Y*.84
	rod(bar-u*.06,bar+u*w+u*.06,.043,.043,B)
	for i in count:
		var c:=t if i%2==0 else Color("fff1cc")
		for j in 5:
			var f:=float(j)*.2
			var a:=start+n*1.51*f-Y*(.84*f+.145*sin(f*PI))+dx*i
			var b:=start+n*1.51*(f+.2)-Y*(.84*(f+.2)+.145*sin((f+.2)*PI))+dx*i
			face(a,a+dx,b+dx,c.lightened(.042*(4-j)),b)
			if i%2==0:rod(a+Y*.008,b+Y*.008,.011,.011,L,4)
		var edge:=bar+dx*i+n*.042
		mode=6.
		for j in 6:
			var a:=edge+dx*(j/6.)
			var b:=edge+dx*((j+1.)/6.)
			var e:=a-Y*(.186+.159*sin(j*PI/6.))
			var f:=b-Y*(.186+.159*sin((j+1.)*PI/6.))
			drape12(a,b,f,e,c,.0,.41)
			drape12(e+Y*.028+n*.004,f+Y*.028+n*.004,f+n*.004,e+n*.004,G,.38,.41)
		mode=0.
		lit=0.
	for base:Vector3 in [bar,bar+u*w]:
		rod(base,base-n*1.48-Y*.41,.034,.034,B)
		bud(base,Vector3.ONE*.087,G)
func drape12(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,top:float,bottom:float):
	st.set_normal(n)
	st.set_color(col.srgb_to_linear())
	var points:=[a,c,b] if c==d else [a,c,b,a,d,c]
	for point:Vector3 in points:
		st.set_uv(Vector2(mode,top if point==a or point==b else bottom))
		st.add_vertex(point)
func home12(v:Vector3,i:int,j:int,idx:int,levels:int,t:Color):
	var key:=idx+3*i+7*j
	if key%5 in [0,2,4]:
		mode=7.
		var silk:Color=[Color("ffdebc"),Color("f5e9ce"),Color("d3dfdc")][key%3]
		for sign_x:float in [-1.,1.]:
			for k in 6:
				var f:=k/6.
				var edge:=v+u*.502*sign_x+n*.222
				var a:=edge+Y*.81-u*.399*f*sign_x+n*(.016*cos(k*PI))
				var b:=a-u*.0665*sign_x-n*(.032*cos(k*PI))
				var c:=edge-Y*.15-u*.126*f*sign_x
				var d:=c-u*.021*sign_x
				var e:=edge-Y*.812-u*.259*f*sign_x+n*(.019*cos(k*PI))
				var h:=e-u*.04317*sign_x-n*(.038*cos(k*PI))
				var dye:=silk.darkened(.135 if k%2 else 0.)
				drape12(a,b,d,c,dye,0.,.01)
				drape12(c,d,h,e,dye,.01,.24)
			mode=0.
			box(v+u*.439*sign_x+n*.258-Y*.15,.155,.05,.052,G)
			mode=7.
		mode=0.
	if (j>0 and key%5 in [0,3]) or (j==0 and idx%3==1 and (idx+i)%2==1):
		var p:=v-Y*.879+n*.299
		box(p-Y*.03,1.24,.09,.45,stone05)
		var saved:=brush.state
		for k in 2:
			var a:=p+u*(k-.5)*.505+Y*.012
			var pot:=Color("b4583c") if k==0 else t
			rod(a,a+Y*.284,.139,.195,pot,9)
			rod(a+Y*.251,a+Y*.316,.208,.208,pot.lightened(.22),9)
			rod(a+Y*.181,a+Y*.212,.181,.187,L,9)
			blooms(a+Y*.302,.53,key+k)
		brush.state=saved
func line12(o:Vector3,w:float,idx:int):
	var span:=minf(6.9,w-1.9)
	var start:=o+Y*(10.63 if idx==34 else 11.36)+n*1.174-u*span*.5
	var prev:=start
	for a:Vector3 in [start,start+u*span]:
		rod(a-n*1.1,a,.042,.034,B)
		rod(a-n*1.07-Y*.62,a,.029,.026,B)
		bud(a,Vector3.ONE*.081,G)
	for j in 48:
		var f:=(j+1.)/48.
		var q:=start+u*span*f-Y*(1.67*f*(1.-f))
		rod(prev,q,.018,.018,Color("6d4831"),5)
		prev=q
	for i in 5:
		var dye:Color=[Color("d5eaf2"),Color("ffeecc"),Color("d88972"),Color("f7e7d5"),Color("78a6ac")][i]
		var length:float=[.876,1.54,1.04,1.2,.934][i]
		var width:float=[.152,.21,.127,.163,.126][i]
		var m:float=[.11,.313,.511,.717,.902][i]
		for k in 10:
			var f:=m+(k/10.-.5)*width
			var h:=f+width*.1
			var a:=start+u*span*f-Y*(1.67*f*(1.-f))
			var b:=start+u*span*h-Y*(1.67*h*(1.-h))
			if k in [1,9]:box(a+Y*.016,.042,.149,.065,G)
			mode=6.
			for j in 8:
				var top:=j*.125
				var bottom:=(j+1)*.125
				var r:=n*(.092+.056*sin(2.85*k))-Y*length
				var s:=n*(.092+.056*sin(2.85*(k+1)))-Y*length
				var color:=dye.darkened(.14 if k%3==1 else .0)
				if j==6 and i%2==0:color=L if i!=0 else P[0]
				drape12(a+r*top,b+s*top,b+s*bottom,a+r*bottom,color,top,bottom)
			mode=0.
func trade12(p:Vector3,books:bool,t:Color):
	var wood:=Color("824836")
	var top:=p+Y*2.841+n*.313
	box(top,1.944,.597,.155,wood)
	for s:float in [-1.,1.]:
		box(top+Y*.301*s,2.05,.059,.218,wood.lightened(.14))
		box(top+u*.95*s+n*.102,.051,.587,.057,wood.lightened(.12))
		for k in 2:
			bud(top+u*.941*s+Y*(k-.5)*.479+n*.154,Vector3.ONE*.031,G,6)
	box(top+n*.084,1.825,.513,.036,t.darkened(.32))
	for side:float in [-1.,1.]:
		rod(top+u*.7*side,top+u*.7*side+Y*.55,.022,.022,B)
		box(top+n*.118+Y*.213*side,1.744,.023,.024,G)
		for k in 3:
			var a:=top+n*.128+u*side*(.47+.153*k)
			panel(a,(Y+u)*.044,(Y-u)*.044,G)
	var old:=u
	u=-n
	n=old
	var a:=top-u*.152
	if books:
		for side:float in [-1.,1.]:
			var b:=a+n*.142*side
			panel(b,n*.133+Y*side*.045,Y*.127,L)
			for k in 3:panel(b-u*.011+Y*(k-1)*.055,n*.084+Y*side*.03,Y*.008,B)
	else:
		bud(a-Y*.046,Vector3(.119,.113,.149),Color("b5e4cd"),9)
		panel(a+Y*.086,n*.048,Y*.071,L)
		panel(a+Y*.152,n*.074,Y*.019,G)
	n=-u
	u=old
	for side:float in [-1.,1.]:
		var q:=p+n*.869+u*1.19*side+Y*.055
		box(q+Y*.201,.47,.405,.407,wood.darkened(.26))
		for j in 3:box(q+n*.21+Y*(.085+j*.137),.49,.108,.045,wood.lightened(j*.05))
		for sign_x:float in [-1.,1.]:
			var edge:=q+Y*.211+n*.24+u*.204*sign_x
			box(edge,.047,.413,.039,Color("ad6d43"))
			for j in [-1.,1.]:bud(edge+Y*j*.147+n*.021,Vector3.ONE*.018,G,5)
		panel(q+n*.242+Y*.212,u*.112,Y*.059,L)
		for j in 3:panel(q+n*.246+Y*(.185+j*.022),u*(.068-.014*j),Y*.006,B)
		for k in 4:
			var at:=q+Y*.406+u*(k-1.5)*.101
			if books:
				var tall:=.237+.053*(k%3)
				box(at+Y*tall*.5,.088,tall,.25,P[k])
				box(at+Y*tall*.68+n*.127,.081,.019,.013,G)
			elif k%2==0:flask(at+u*.042,k,.314+.078*k)
func chimney12(at:Vector3):
	var brick:=Color("a6563f")
	u=X
	n=Z
	box(at-Y*2.,.838,4.,.826,brick)
	for j in 7:box(at-Y*j*.274,.86,.034,.853,Color("da9567"))
	box(at-Y*.24,1.032,.112,1.016,B)
	box(at-Y*.132,.984,.102,.964,L)
	box(at,.987,.183,.971,brick)
	rod(at,at+Y*.598,.315,.29,Color("974e37"),10)
	rod(at+Y*.491,at+Y*.622,.349,.349,Color("e9b68c"),10)
	panel(at+Y*.613,X*.219,Z*.218,B)
func garlands12():
	mode=2.
	for i in 12:
		var phi:=.11+i*TAU/12.
		var last:=Vector3.ZERO
		for j in 32:
			var f:=j/32.
			var a:=phi+TAU*f/12.
			n=Vector3(cos(a),0.,sin(a))
			u=Y.cross(n)
			var p:=Vector3(0.,17.45,66.)+n*9.86-Y*(.584*sin(f*PI))
			if j>0:rod(last,p,.031,.027,V[0],5)
			if j==31:rod(p,Vector3(0.,17.45,66.)+Vector3(cos(phi+TAU/12.),0.,sin(phi+TAU/12.))*9.86,.031,.027,V[0],5)
			last=p
			for side:float in [-1.,1.]:
				var dx:=.185+.068*sin(i*4.7+j*2.6+side)
				blade15(p,u*dx+Y*.163*side+n*.128,Y*.083-u*.063*side,V[1+(i+j)%3])
			if j%4==0:
				var v:=p+n*.185+Y*.041*sin(2.54*j+i)+u*.042*cos(j*.82+i)
				rod(p,v,.019,.013,V[1],4)
				blossom15(v,.192+.028*cos(2.35*i+j*.74),F[(i+j/4)%3],j*.624+i,5,.28+.24*cos(j*2.26-i))
				for side:float in [-1.,1.]:
					var at:=v+u*.213*side+Y*.113*side-n*.042
					rod(p,at,.01,.006,V[1],4)
					blossom15(at,.066+.022*sin(j+i*2.18+side),F[(i+j/4+1)%3].lightened(.25),j,5,.45)
	mode=0.

# The ring uses the actual opening centres from the existing arch builder.
var wing13:=false
const chalk13:=Color("fce4bd")
const oak13:=Color("845440")
const brass13:=Color("efb965")
const patina13:=[Color("28676c"),Color("8a4544"),Color("435779"),Color("567056"),Color("86475a"),Color("466985")]
func trim13(q:Vector3,width:float,height:float,paint:Color):
	panel(q,u*width*.5,Y*height*.5,paint)
func sash13(q:Vector3,w:float,h:float,t:Color,key:int,rail:bool):
	var color:Color=[Color("40566c"),Color("728993"),Color("547487"),Color("486178")][key%4]
	mode=1.
	lit=[.07,.9,.47,.084,.76,.93,.08][key%7]
	trim13(q,w,h,color)
	mode=0.
	lit=0.
	var jamb:=q+n*.035
	var lintel:=jamb+Y*(h*.5+.107)
	var sill:=jamb-Y*(h*.5+.076)
	trim13(jamb,w*.058,h,L)
	trim13(jamb+Y*h*.141,w,.053,L)
	box(sill,w+.34,.092,.283,chalk13)
	box(lintel,w+.37,.13,.227,chalk13)
	trim13(lintel+n*.119-Y*.027,w+.37,.047,t)
	if key%4==0:
		var top:=lintel+Y*.334
		face(lintel-u*w*.64,lintel+u*w*.64,top,t)
		for sx:float in [-1.,1.]:
			rod(top+n*.091,lintel+u*w*.713*sx+n*.091,.055,.055,L,4)
	else:
		trim13(lintel+n*.128+Y*.039,.213,.209,brass13)
	for sx:float in [-1.,1.]:
		var edge:=jamb+u*sx*(w*.5+.055)
		trim13(edge,.107,h+.072,chalk13)
		if key%5 in [0,1,3]:
			var shutter:=edge+u*sx*.284-n*.025
			box(shutter,.407,h+.065,.084,t.darkened(.16))
			for k in 6:
				var a:=shutter+Y*((k-2.5)*h*.154)+n*.046
				trim13(a,.342,h*.106,t.lightened(.117))
			for y:float in [-.36,.36]:trim13(shutter+Y*h*y+n*.051,.362,.044,B)
		elif key%5==2:
			var e:=edge-u*.083*sx+n*.018
			face(e+Y*h*.484,e+Y*h*.484-u*.28*sx,e-Y*.175,Color("edcfb4"),e-Y*h*.49)
	if rail:
		var base:=sill+n*.211
		box(base,w+.51,.105,.37,chalk13.darkened(.12))
		box(base+Y*.617+n*.15,w+.54,.061,.062,B)
		for k in 10:
			var q1:=base+u*(k/9.-.5)*(w+.43)+n*.15+Y*.319
			trim13(q1,.036,.574,B)
			if k%3==0:panel(q1+n*.015,(u+Y)*.052,(u-Y)*.052,brass13)
		for s:float in [-1.,1.]:box(base+Y*.617+u*s*(w+.46)*.5-n*.014,.054,.061,.361,B)
	if key%3==1 or (rail and key%2==0):
		planter13(sill+n*(.206 if rail else .113)+Y*.089,w+.11,key)
func planter13(q:Vector3,w:float,key:int):
	box(q,w,.186,.252,oak13)
	trim13(q+n*.131,w*.97,.04,G)
	var dye:Color=[Color("ed7381"),Color("ffc558"),Color("f4eacb"),Color("c79adb")][key%4]
	mode=2.
	for i in 7:
		var a:=q+u*(i-3)*w*.137+Y*(.132+.035*cos(13.69*i))+n*.037
		var direction:=u*(.18*sin(i*2.17))+Y*.208
		blade15(a,direction+n*.083,u*.076,V[1+i%3])
		blade15(a,n*.182-Y*.064,u*.102,V[2])
		var b:=a+direction*.72+n*.109
		blossom15(b,.104+.018*sin(i*1.72),dye.lightened(.075*(i%3)),i,5,.33)
		if i%3==1:
			blade15(a,n*.24-Y*.198,u*.082,V[1])
			blossom15(a+n*.222,.068,Color("ffedc7"),i,5,.5)
	mode=0.
func bay13(q:Vector3,r:float,t:Color,key:int,door:bool):
	var ink:=t.darkened(.32)
	var c:=q+Y*1.314+n*.204
	mode=1.
	lit=.432 if door else .84
	trim13(c,2.*r-.053,2.009,Color("445467") if door else Color("677f89"))
	mode=0.
	lit=0.
	box(c-Y*.922,r*2.,.254,.108,t)
	for sx:float in [-1.,1.]:
		box(c+u*(r-.041)*sx,.095,2.079,.116,t)
		trim13(c+n*.07+u*(r-.081)*sx,.027,2.071,G)
		if door:
			var low:=c+u*sx*r*.492-Y*.398+n*.043
			box(low,r*.891,.891,.059,t)
			trim13(low+n*.044,r*.74,.698,ink)
			trim13(low+n*.054,r*.653,.612,t)
			bud(c+u*.118*sx+n*.119-Y*.033,Vector3.ONE*.059,G,5)
			trim13(c+Y*.526+u*sx*r*.488+n*.036,.033,.869,brass13)
		else:
			trim13(c+u*r*.59*sx+n*.209,.048,1.903,t)
	box(c+n*.054,.061,2.02,.062,oak13 if door else t)
	if door:porch13(q+n*.205,t)
	if not door:
		for j in 3:
			var shelf:=c+Y*(j*.491-.719)+n*.138
			box(shelf,r*1.98,.069,.307,oak13)
			trim13(shelf+n*.159,1.93*r,.018,brass13)
			for i in 9:
				var v:=shelf+u*r*(i-4)*.194+n*.044
				stock13(v,key%4,j,i,key)
		box(c+n*.244-Y*.782,2.*r+.134,.116,.481,chalk13)
		if key%3!=0:planter13(c+n*.389-Y*.656,1.47*r,key)
	box(c+Y*1.052,2.*r+.094,.11,.139,t)
	for j in 9:
		var a:=PI*(j+.036)/9.
		var b:=PI*(j+.964)/9.
		var foot:=q+Y*2.357+n*.164
		var v1:=u*cos(a)*r+Y*sin(a)*1.014
		var v2:=u*cos(b)*r+Y*sin(b)*1.014
		face(foot+v1,foot+v2,foot+v2*1.129,G if j==4 else chalk13,foot+v1*1.129)
func banner13(a:Vector3,t:Color):
	rod(a,a+n*1.59,.045,.043,B,6)
	rod(a-Y*.69,a+n*.96,.036,.031,B,5)
	bud(a+n*1.59,Vector3.ONE*.09,brass13)
	var p:=a+n*.937-Y*.103
	for i in 8:
		var left:=p+n*(i-4)*.139
		var right:=left+n*.139
		var tip:=left-Y*(2.81-.601*absf((i-4)*.25))
		var end:=right-Y*(2.81-.601*absf((i-3)*.25))
		face(left,right,end,t,tip)
		for side:float in [-1.,1.]:
			var d:=u*.011*side
			face(tip+d,end+d,end+d+Y*.09,G,tip+d+Y*.09)
	for side:float in [-1.,1.]:
		var c:=p-Y*1.211+u*.025*side
		for k in 8:
			var axis:=n*cos(k*PI*.25)+Y*sin(k*PI*.25)
			var width:=axis.cross(u)*.102
			face(c-width,c+axis*(.443 if k%2==0 else .23),c+width,L)
		for y:float in [-.74,.74]:panel(c+Y*y,n*.487,Y*.019,G)
func ring13(o:Vector3,axis:Vector3,w:float,h:float,idx:int,side:int):
	u=axis
	n=u.cross(Y)
	var t:Color=patina13[(idx*5+side+idx/3)%6]
	var levels:=maxi(1,floori((h-4.37)/3.07))
	var bays:=maxi(2,roundi(w/3.59))
	var cell:=w/bays
	var dy:=(h-4.37)/levels
	box(o+Y*4.523+n*.189,w,.124,.339,t)
	box(o+Y*4.409+n*.237,w,.06,.363,G)
	box(o+Y*(h-.581)+n*.192,w,.091,.234,t)
	for i in bays:
		var q:=o+u*((i+.5)*cell-w*.5)
		bay13(q,minf(1.28,cell*.367),t,idx*3+idx/2+i*2,i==idx%bays)
		for j in levels:
			var v:=q+Y*(4.37+dy*(j+.488))+n*.211
			var key:=idx*7+j*3+i*8+idx/3+(i+j)/2
			sash13(v,1.028,1.678,t,key,(j==0 and (idx+i)%2==0) or (j==1 and (i+idx)%3==0))
	for sx:float in [-1.,1.]:
		var curb:=o+u*sx*(w*.5-.166)+n*.26
		for j in 10:
			trim13(curb+Y*(4.71+j*.497),.294 if j%2 else .457,.466,chalk13.darkened(.037*(j%3)))
	if idx%4==1 and side==0:
		var upper:=o+Y*(h-.75)+n*.281
		box(upper,w-.05,.137,.214,t)
		for k in 10:
			var step:=upper+u*((k+.5)/10.-.5)*w
			box(step-Y*.147,.194,.213,.162,chalk13)
	if idx%4 in [0,2] and side==0:
		vine(o+u*(w*.5-.397)+Y*8.229+n*.356,3.421)
	if idx%3==1 or side!=0:banner13(o+n*.19+Y*8.81,t)
func end13(o:Vector3,axis:Vector3,w:float,h:float,idx:int):
	u=axis
	n=u.cross(Y)
	var t:Color=patina13[(idx+1)%6]
	var rows:=clampi(roundi((h-4.)/3.78),2,5)+1
	var cols:=clampi(floori(w/3.28),3,5)
	var pitch:=w/cols
	var dy:=(h-4.08)/(rows-1)
	box(o+n*.245+Y*4.064,w,.121,.314,t)
	box(o+n*.231+Y*3.985,w,.041,.311,G)
	box(o+n*.233+Y*(h-.552),w,.118,.34,t)
	for i in cols:
		var q:=o+u*((i+.5)*pitch-w*.5)
		for j in rows:
			var h1:=2.2 if j==0 else minf(2.16,dy-1.15)
			var y:float=.96 if j==0 else 4.72+(j-1)*dy
			sash13(q+Y*(y+h1*.5)+n*.178,1.21,h1-.17,t,idx+i*2+j*3,j==1 and i%2==0)
		if i%2==0:
			var top:=q+n*.173+Y*3.39
			for k in 9:
				var r:=top+u*(k-4)*.227
				var dye:=t if k%2==0 else L
				panel(r+n*.52-Y*.186,u*.114,n*.52-Y*.19,dye)
				panel(r+n*1.036-Y*.476,u*.114,Y*.115,dye)
	for sx:float in [-1.,1.]:
		var edge:=o+u*sx*(w*.5-.215)+n*.141
		box(edge+Y*h*.5,.297,h,.279,chalk13.darkened(.081))
		for j in 11:
			box(edge+Y*(j*.395+.21),.469 if j%2==0 else .317,.362,.363,chalk13)
	if idx in [37,39]:gable13(o,h,w,idx,t)
	if w>8.:banner13(o+u*pitch*(.5 if cols%2 else .0)+Y*8.47+n*.29,t)


func stock13(v:Vector3,kind:int,j:int,i:int,key:int):
	var dye:Color=[Color("b0484c"),Color("3b8474"),Color("6c6ca2"),Color("d89e4e"),Color("edf0c4")][(key+i/2+j)%5]
	var height:=.253+.122*absf(sin(i*3.87+j*1.5+key))
	if kind==0:
		if i%3==0 and j==1:
			for layer in 3:
				var at:=v+Y*(.082+.091*layer)+u*(.158+sin(layer)*.018)
				box(at,.492,.079,.125,patina13[(i+layer)%6])
				trim13(at+n*.068,.444,.047,L)
		elif j!=1:
			box(v+Y*(height*.5+.034),.174,height,.119,dye)
			for y:float in [.26,.73]:trim13(v+Y*(height*y+.034)+n*.064,.139,.019,G)
	elif kind==1:
		if i%2:return
		var at:=v+Y*.144
		var crust:=Color("c8793c").lightened(.078*((i+j)%4))
		bud(at,Vector3(.211,.107,.109),crust,9)
		bud(at+Y*.04,Vector3(.177,.111,.109),Color("f5bf70"),9)
		for side:float in [-.072,.0,.072]:
			panel(at+Y*.089+u*side+n*.081,u*.01,Y*.043+u*.012,oak13)
		if i%4==0 and j==2:
			bud(at+Y*.188,Vector3(.213,.104,.098),crust,9)
	elif kind==2:
		if i%3:return
		var pot:=v+u*.192+Y*.046
		rod(pot,pot+Y*.155,.098,.149,Color("b0684d"),7)
		rod(pot+Y*.144,pot+Y*.181,.16,.16,brass13,7)
		mode=2.
		for k in 5:
			var dr:=u*sin(k*2.4)*.159+n*.03+Y*(.139+.039*cos(k*1.77))
			var base:=pot+Y*.176
			leaf(base,dr,u*.058,V[k%3+1])
			if k%2==0:bud(base+dr+n*.041,Vector3.ONE*.068,F[(i+j+k)%4],5)
		mode=0.
	else:
		var body:=v+Y*.172
		var width:=.132+.024*sin(i*1.81)
		trim13(body,width,.243,dye)
		trim13(body+Y*.145,.079,.088,dye.lightened(.116))
		trim13(body+Y*.198,.098,.049,brass13)
		trim13(body+n*.012,.093,.072,L)
		trim13(body-u*width*.29+n*.014+Y*.071,.014,.078,L)

func porch13(c:Vector3,t:Color):
	# Amber hanging lamps, no additional omni lights.
	var p:=c+n*.463+Y*2.73
	rod(p-n*.437,p+n*.047,.036,.036,B,5)
	rod(p,p-Y*.183,.019,.019,G,5)
	p-=Y*.34
	rod(p+Y*.107,p+Y*.193,.144,.053,brass13,6)
	rod(p-Y*.171,p-Y*.098,.068,.136,B,6)
	mode=1.
	lit=1.
	rod(p-Y*.108,p+Y*.108,.118,.127,Color("fad584"),6)
	mode=0.
	lit=0.
	for j in 6:
		var dir:Vector3=(u*cos(j*TAU/6.)+n*sin(j*TAU/6.))*.127
		rod(p+dir-Y*.132,p+dir+Y*.125,.013,.013,B,4)
	var centre:=c+Y*1.51+n*.09
	for s:float in [-1.,1.]:
		var d:=centre+u*.502*s
		trim13(d,.664,.031,t)
		panel(d+n*.009,(u+Y)*.095,(u-Y)*.095,brass13)
		panel(d+n*.018,(u+Y)*.069,(u-Y)*.069,t)
func gable13(o:Vector3,h:float,w:float,id:int,t:Color):
	var base:=o+Y*h+n*.109
	var rise:=2.7+float(id%6)*.26
	var ridge:=base+Y*rise
	var hub:=base+Y*(rise*.37)
	for s:float in [-1.,1.]:
		var tip:=base+u*w*.5*s
		rod(tip,ridge,.131,.131,chalk13,6)
		rod(tip-Y*.193,ridge-Y*.193,.046,.046,B,5)
		var end:=base+u*w*.214*s
		rod(end,end+Y*(rise*.572),.068,.068,t,4)
		rod(end+Y*.08,hub+Y*.399,.06,.06,t,4)
	rod(hub+Y*.54,ridge,.08,.08,t,5)
	for i in 16:
		var a:=u*cos(i*PI*.125)+Y*sin(i*PI*.125)
		var b:=u*cos((i+1)*PI*.125)+Y*sin((i+1)*PI*.125)
		face(hub+n*.081,hub+n*.081+a*.542,hub+n*.081+b*.542,B)
		rod(hub+n*.125+a*.55,hub+n*.125+b*.55,.081,.081,L,6)
	for i in 8:
		var d:=u*cos(i*PI*.25)+Y*sin(i*PI*.25)
		var q:=hub+n*.15
		face(q-d.cross(n)*.085,q+d*(.446 if i%2==0 else .249),q+d.cross(n)*.085,G)


func gardens13(parent:Node):
	var source:=FileAccess.get_file_as_bytes("res://square13.bin").to_float32_array()
	if source.size()%5!=0 or source.size()<10:
		push_error("Plaza foliage anchors missing")
		return
	wing13=true
	for i in range(0,source.size(),5):
		var q:=Vector3(source[i],source[i+1],source[i+2])
		var scale:=source[i+3]
		var f:=source[i+4]
		var jade:=Color("345f51").lerp(Color("6ca448"),clampf(f+.14*sin(q.z*1.9+q.x*.63),0.,1.))
		var dye:=jade.lerp(Color("c8da6c"),maxf(.0,f-.74))
		tuft(q,Vector3(1.03,.855,.988)*scale,dye)
		# Shape the lower silhouette against the solid canopy. Anchor each sprig inside a lobe.
		if f<.41:
			mode=4.
			canopy=q+Y*.366
			for k in 9:
				var d:=Vector3(cos(k*2.4),0.,sin(k*2.4))
				var start:=q+d*.677-Y*.221
				var tip:=start+d*jitter(.204,.48)-Y*jitter(.21,.63)
				var c:=jade.lerp(Color("a1b95b"),jitter(.05,.27))
				leaf(start,tip-start,d.cross(Y)*.172,c)
				leaf(start.lerp(tip,.46),d*.141-Y*.279,d.cross(Y)*.124,c.lightened(.034))
			mode=0.
	branches15()
	commit13(parent,"SquareTrees",156.,true)
func commit13(parent:Node,title:String,far_limit:float,shade:bool):
	st.index()
	var node:=MeshInstance3D.new()
	node.name=title
	node.mesh=st.commit()
	node.material_override=mat
	node.visibility_range_end=far_limit
	node.visibility_range_end_margin=11.
	if not shade:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

