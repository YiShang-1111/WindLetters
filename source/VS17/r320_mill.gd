extends RefCounted
## House X is east/back, Z south/right, Y metres over the canal.
## Wheel geometry instead uses the old shaft's centre as its local origin.
const OAK:=Color("a4683d")
const CASK:=Color("bd8652")
const PINE:=Color("80513a")
const MAHOGANY:=Color("784536")
const BARK:=Color("563933")
const INK:=Color("40373b")
const AMBER:=Color("ce8f4d")
const COPPER:=Color("9c663e")
const HONEY:=Color("ecc37a")
const IRON:=Color("47596a")
const PATINA:=Color("457f73")
const DARK:=Color("313d48")
const BONE:=Color("d8c8a5")
const SAND:=Color("b7a388")
const GREY:=Color("7c8077")
const SLATE:=Color("5d706e")
const VINES:=[Color("375f4c"),Color("567c52"),Color("79a467"),Color("9dbd68"),Color("4f8169")]
const LILAC:=[Color("78679f"),Color("9382ba"),Color("b89ad5"),Color("d5bae3"),Color("eed5ee")]
var b:SurfaceTool
var kind:=0.
var mark:=.0
var pivot:=Vector3.ZERO
var rng:=RandomNumberGenerator.new()
func _pt(a:Vector3,c:Color,n:Vector3)->void:
	b.set_normal(n);b.set_uv(Vector2(kind,mark));b.set_color(c);b.add_vertex(a)
func _q(a:Vector3,r:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	var n:=(c-a).cross(r-a).normalized()
	_pt(a,color,n);_pt(r,color,n);_pt(c,color,n)
	_pt(a,color,n);_pt(c,color,n);_pt(d,color,n)
func _tri(a:Vector3,r:Vector3,c:Vector3,color:Color)->void:
	var n:=(c-a).cross(r-a).normalized()
	_pt(a,color,n);_pt(r,color,n);_pt(c,color,n)
func _rect(p:Vector3,x:Vector3,y:Vector3,z:Vector3,c:Color)->void:
	_q(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,c)
	_q(p+x-y-z,p+x+y-z,p+x+y+z,p+x-y+z,c.darkened(.09))
	_q(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,c.darkened(.26))
	_q(p-x+y-z,p-x+y+z,p+x+y+z,p+x+y-z,c.lightened(.117))
	_q(p-x-y-z,p-x+y-z,p+x+y-z,p+x-y-z,c.darkened(.101))
	_q(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,c.darkened(.061))
func _box(x:float,y:float,z:float,dx:float,dy:float,dz:float,c:Color)->void:
	_rect(Vector3(x,y,z),Vector3.RIGHT*dx*.5,Vector3.UP*dy*.5,Vector3.BACK*dz*.5,c)
func _beam(a:Vector3,d:Vector3,depth:float,w:float,c:Color)->void:
	var delta:=d-a
	_rect((a+d)*.5,Vector3.RIGHT*depth*.5,delta*.5,Vector3(0.,-delta.z,delta.y).normalized()*w*.5,c)
func _r(a:float)->Vector3:return Vector3(0.,cos(a),sin(a))
func _bolt(center:Vector3,r:float,w:float,c:Color,n:=8)->void:
	var f:=center-Vector3.RIGHT*w
	for i in n:
		var a:=_r(TAU*i/n)*r
		var d:=_r(TAU*(i+1.)/n)*r
		_tri(f,f+a,f+d,c)
		_q(f+a,center+a,center+d,f+d,c.darkened(.24))
func _rim(a:float,m:float,x:float,r0:float,r1:float,d:float,c:Color)->void:
	var u:=_r(a)
	var v:=_r(m)
	var s:=Vector3.RIGHT*x+pivot
	var e:=s+Vector3.RIGHT*d
	_q(s+u*r0,s+u*r1,s+v*r1,s+v*r0,c)
	_q(e+u*r0,e+v*r0,e+v*r1,e+u*r1,c.darkened(.26))
	_q(s+u*r1,e+u*r1,e+v*r1,s+v*r1,c.lightened(.091))
	_q(e+u*r0,s+u*r0,s+v*r0,e+v*r0,c.darkened(.21))
func wheel()->ArrayMesh:
	b=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 14:
		var a:=TAU*j/14.
		var u:=_r(a)
		var t:=_r(a+PI*.5)
		var left:=Vector3.RIGHT
		kind=1.
		for front in [-.621,-.352]:
			_rect(u*1.623+left*float(front),left*.073,u*1.301,t*.118,PINE if j%2 else OAK)
			_beam(u*2.131+left*float(front),(u*2.696+t*.372)+left*float(front),.118,.103,MAHOGANY)
			_beam(u*2.131+left*float(front),(u*2.696-t*.372)+left*float(front),.118,.103,MAHOGANY)
		# Scoop face, base strip and small lip. The rim never exceeds 3.08 m.
		_rect(left*(-.516)+u*2.782+t*.011,left*.223,(u+t*.19)*.254,(t-u*.19)*.043,CASK)
		_rect(left*(-.516)+u*2.545+t*.113,left*.222,(u+t*.11)*.049,(t-u*.11)*.156,PINE)
		_rect(left*(-.516)+u*3.008+t*.113,left*.219,u*.034,t*.112,AMBER)
		for k in 4:
			var f:=a+(k-2)*TAU/56.
			var end:=f+TAU/56.
			kind=1.
			_rim(f+.0008,end-.0008,-.712,2.726,3.04,.17,OAK if j%2 else CASK)
			_rim(f,end,-.386,2.744,3.04,.117,PINE)
			kind=2.
			_rim(f,end,-.727,2.998,3.075,.175,IRON)
			_rim(f,end,-.726,2.699,2.768,.118,DARK)
			_rim(f,end,-.65,1.251,1.343,.084,BRONZE())
		kind=2.
		_rect(left*(-.725)+u*2.829,left*.022,u*.208,t*.109,IRON)
		_rect(left*(-.697)+u*1.309,left*.023,u*.139,t*.132,DARK)
		_bolt(left*(-.746)+u*2.87,.064,.025,HONEY)
		_bolt(left*(-.718)+u*1.311,.052,.023,AMBER)
		_bolt(left*(-.703)+u*.692,.043,.019,COPPER)
		_beam(left*(-.694)+u*.903,left*(-.694)+u*2.355,.008,.039,CASK)
	kind=1.
	_bolt(Vector3(.13,0.,0.),.476,.866,PINE,28)
	kind=2.
	_bolt(Vector3(-.731,0.,0.),.574,.049,DARK,28)
	_bolt(Vector3(-.774,0.,0.),.521,.033,AMBER,28)
	_bolt(Vector3(-.8,0.,0.),.465,.034,PATINA,28)
	_bolt(Vector3(-.826,0.,0.),.335,.041,IRON,16)
	_bolt(Vector3(-.866,0.,0.),.264,.055,COPPER,8)
	_bolt(Vector3(-.907,0.,0.),.183,.057,HONEY,8)
	for j in 10:_bolt(Vector3(-.827,0.,0.)+_r(j*TAU/10.)*.411,.029,.036,HONEY,6)
	return b.commit()

func BRONZE()->Color:return Color("a47544")

func _leaf(p:Vector3,sz:float,a:float,col:Color)->void:
	var u:=_r(a)*sz
	var t:=_r(a+PI*.5)*sz*.37
	var tip:=p+u-Vector3.RIGHT*sz*.34
	var knee:=p+u*.52-Vector3.RIGHT*sz*.325
	_tri(p,knee+t,tip,col)
	_tri(p,tip,knee-t,col.lightened(.086))

func _truss(p:Vector3,h:float)->void:
	var lean:=rng.randf_range(-.182,.174)
	kind=4.
	for i in 8:
		var v:float=i/7.
		mark=v
		var at:=p+Vector3(-.139,-h*v,lean*v+.053*sin(v*4.44))
		var r:float=(1.-.73*v)*clampf(h*.114,.087,.163)
		for j in 3:
			var a:=j*TAU/3.+v*7.
			var c:Color=LILAC[clampi(int(v*3.)+rng.randi_range(0,1),0,4)]
			var q:=at+Vector3(cos(a)*r*.773,0.,sin(a)*r*.792)
			var root:=q+Vector3.UP*r*.86
			var foot:=q-Vector3.UP*maxf(h*.064,r)
			var left:=q+Vector3.BACK*r*.84
			var tip:=q-Vector3.BACK*r*.84
			_tri(root,left,foot,c)
			_tri(foot,tip,root,c.lightened(.072))

func _vine(y:float,z:float,x:float,spread:float,count:int)->void:
	kind=1.
	mark=0.
	_box(x+.208,y-.146,z,.348,.221,spread+.122,PINE)
	_box(x+.181,y-.002,z,.407,.083,spread+.15,CASK)
	# Bear on the existing stepped stone bank behind the flowers.
	var anchor:=.46 if absf(z)<3. else (.35 if z<0. else 3.26)
	for side in [-1.,1.]:
		var length:=anchor-(x+.18)
		_box(anchor-length*.5,y-.257,z+side*spread*.358,length,.123,.131,MAHOGANY)
	for j in count:
		var node:=Vector3(x+rng.randf_range(-.077,.18),y+rng.randf_range(-.14,.142),z+spread*((j+.5)/count-.5))
		kind=4.
		mark=.36
		for k in 14:_leaf(node,rng.randf_range(.211,.526),k*2.398+j*.32,VINES[rng.randi_range(0,4)])
		if j%3!=1:_truss(node,rng.randf_range(.589,1.447))
		if j%4==0:_truss(node+Vector3(-.19,.06,.157),rng.randf_range(.355,.819))
	mark=0.
	kind=0.

func _window(z:float)->void:
	kind=5.
	for j in 4:
		for k in 2:
			mark=.636+.067*j+.049*k
			_box(-.149,9.84+.849*k,z+[-.593,-.249,.249,.593][j],.017,.742 if k==0 else .83,.157 if j==0 or j==3 else .431,Color("618298"))
	kind=1.
	mark=0.
	_box(-.221,9.199,z,.345,.371,1.98,MAHOGANY)
	_box(-.237,9.373,z,.411,.069,2.065,CASK)
	for s in [-1.,1.]:_box(-.412,9.234,z+s*.773,.042,.314,.053,AMBER)
	for j in 13:
		kind=4.
		var a:=Vector3(-.376,9.404,z+.136*(j-6))
		for k in 5:_leaf(a,rng.randf_range(.13,.24),k*1.422,VINES[(j+k)%5])
		_bolt(a+Vector3(0.,rng.randf_range(.061,.191),0.),rng.randf_range(.059,.11),.109,[Color("dd7769"),Color("ffb573"),Color("f2b2ba")][j%3],6)

func house()->ArrayMesh:
	b=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=3200517
	# Dress the existing flat backing behind the shaft; no change to the quay.
	kind=0.
	for i in 17:
		for k in 7:
			var z:=k*.987-2.961+(.418 if i%2 else 0.)
			var lo:=maxf(-3.05,z-.479)
			var hi:=minf(3.05,z+.479)
			if hi<=lo:continue
			var col:=SAND.lightened(rng.randf_range(.0,.132))
			if i<5:col=col.lerp(SLATE,.81-.124*i)
			_box(.143,.245+.471*i,(lo+hi)*.5,.094,.454,hi-lo,col)
	kind=1.
	for s in [-1.,1.]:
		_box(-.028,4.023,s*2.923,.30,8.104,.272,BARK)
		_box(-.261,7.798,s*1.46,.234,.239,3.033,MAHOGANY)
		_beam(Vector3(-.228,6.45,s*2.982),Vector3(-.228,7.78,s*1.74),.177,.203,OAK)
		_box(-.257,4.001,s*.328,.036,8.,.074,OAK)
		kind=0.
		pivot=Vector3.UP*2.84
		for j in (17 if s<0. else 0):
			var start:float=(j-8.5)*.126
			_rim(start+.003,start+.123,-.261,3.166,3.622,.493, BONE if j%2 else SAND)
		kind=1.
		_box(-.238,6.977,s*1.662,.177,.092,2.46,PINE)
		_box(-.237,6.553,s*2.132,.211,.091,1.485,PINE)
		_window(s*1.48)
	# Four wall trellises and a lintel garden. Reproducible local RNG only.
	_vine(7.773,-4.037,-.819,1.906,11)
	_vine(6.961,-5.813,-1.299,1.499,8)
	_vine(8.203,4.191,.847,2.519,13)
	_vine(7.18,5.778,1.236,1.907,9)
	_vine(7.875,-1.631,-.564,2.57,12)
	_vine(7.904,1.86,-.573,2.109,11)
	return b.commit()
