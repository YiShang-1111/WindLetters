extends RefCounted
## Robetta's blue quarter: the lock, three bridges and the drapers' quay.
## All geometry is in the same coordinates as the other Robetta districts.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CANAL:=-158.0
const QUAY:=9.0
const WATER:=2.80
const NONE:=-1000000.0
const BRIDGES:=[-55.,36.,134.]
const STONE:=1
const PLASTER:=2
const TILE:=3
const TIMBER:=4
const LEAF:=5
const GLASS:=6
const GOLD:=8
const ENSIGN:=9
const SHALE:=Color("838197")
const GRANITE:=Color("a5a4a0")
const HONEY:=Color("d5c5a4")
const CAP:=Color("ece0c2")
const PALE:=Color("e3d6b9")
const DARK:=Color("4a3940")
const BEAM:=Color("795040")
const OAK:=Color("a1754b")
const CUT:=Color("bd9163")
const CORAL:=Color("b85b43")
const COBALT:=Color("57617c")
const SAGE:=Color("5f816c")
const BRASS:=Color("d7ad5d")
const LEAVES:=Color("50815b")
const IRON:=Color("485267")
const INK:=Color("37354b")

class Waterwheel:
	extends MeshInstance3D
	var speed:=.18
	func _process(delta:float)->void:
		rotation.x=fmod(rotation.x+delta*speed,TAU)

static func _crown(dx:float)->float:
	return QUAY+1.7*maxf(0.,1.-pow(dx/13.5,2.))

# Called by the parent sampler with the origin of the whole city subtracted.
# Keeping the crossing separate from the water level lets a broom skim under it.
static func floor_at(x:float,z:float,y:float)->float:
	var dx:=absf(x-CANAL)
	if dx>14.45 or z< -100. or z>235.:return NONE
	var limit:=y+.65
	if dx<=13.55:
		for at:float in BRIDGES:
			if absf(z-at)<4.04:
				var level:=_crown(dx)
				if level<=limit:return level
	if dx>=11.17 and dx<=14.42 and z<=230. and QUAY<=limit:return QUAY
	var s:=z-(166. if x<CANAL else 94.)
	if s>=-2.5 and s<15.12 and dx>=8.32 and dx<=11.35:
		var step:=clampi(floori(s/.56)+1,0,27)
		var level:=QUAY-float(step)*.205
		if level<=limit:return level
	if s>=15.10 and s<=35.20 and dx>=7.14 and dx<=11.37 and 3.465<=limit:
		return 3.465
	return NONE

func build(b:Variant)->void:
	_quays(b)
	for j in BRIDGES.size():_cross(b,BRIDGES[j],j)
	for side:float in [-1.,1.]:
		_dock(b,side,166. if side<0. else 94.)
		_bank(b,side)
	# Gates are independent of the waterline; the southern gate straddles a road.
	_gate(b,Vector3(CANAL,QUAY,220.),true)
	var passage:Vector3=b._ground(0.,228.)
	_gate(b,passage,false)

func _quays(b:Variant)->void:
	for s:float in [-1.,1.]:
		var p:=Vector3(CANAL+s*12.82,0.,65.)
		b._box(p+Y*5.23,3.14,7.23,330.,GRANITE,STONE)
		b._box(p+Y*8.84,3.26,.32,330.,PALE,STONE)
		b._box(p-X*s*1.55+Y*3.19,.19,.34,330.,SHALE,STONE)
		b._box(p-X*s*1.55+Y*8.51,.25,.20,330.,HONEY,STONE)
		b._solid(p+Y*1.43,1.51,165.,7.47)
		for i in 25:
			var z:=-93.+i*12.5
			var breaks:=(s<0. and z>162. and z<205.) or (s>0. and z>90. and z<133.)
			if breaks or absf(z+55.)<5.5 or absf(z-36.)<5.5 or absf(z-134.)<5.5:continue
			var q:=Vector3(CANAL+s*11.58,0.,z)
			b._box(q+Y*5.57,1.26,6.53,1.21,HONEY,STONE)
			b._box(q+Y*8.92,1.39,.22,1.37,CAP,STONE)
			b._box(q+Y*9.30,.72,.57,.72,GRANITE,STONE)
			b._box(q+Y*9.62,.87,.14,.87,CAP,STONE)
			if i%3==0:_quay_light(b,q+Y*9.69)
	# A final cap at the head of the watercourse, not across the lock mouth.
	b._box(Vector3(CANAL,5.28,-99.6),22.7,7.18,1.09,GRANITE,STONE)
	b._box(Vector3(CANAL,8.89,-99.6),23.,.22,1.33,CAP,STONE)
	b._solid(Vector3(CANAL,1.25,-99.6),11.4,.5,7.60)

func _quay_light(b:Variant,p:Vector3)->void:
	b._pole(p,p+Y*1.89,.089,.057,IRON,7,TIMBER)
	b._pole(p+Y*1.84,p+Y*1.97,.115,.30,BRASS,8)
	b._pole(p+Y*1.97,p+Y*2.48,.20,.27,Color("f6cf84"),6,GOLD)
	b._pole(p+Y*2.48,p+Y*2.79,.36,.027,COBALT,6,TILE)

# Stone reveals (both elevations), the vault and sill are actual surfaces.
func _cross(b:Variant,z:float,index:int)->void:
	var spans:=3 if index==1 else 1
	var bay:=22.50/float(spans)
	var half:=bay*.5-.42
	var rise:=3.43 if spans==1 else 2.52
	for k in spans:
		var cx:=-11.25+(k+.5)*bay
		var foot:=5.46 if spans==1 else 5.87
		var steps:=28 if spans==1 else 14
		for j in steps:
			var a:=PI*j/steps
			var d:=PI*(j+1)/steps
			var xa:=cx-half*cos(a)
			var xb:=cx-half*cos(d)
			var p:=Vector3(CANAL+xa,foot+rise*sin(a),z)
			var q:=Vector3(CANAL+xb,foot+rise*sin(d),z)
			var u:=Vector3(p.x,_crown(xa)-.28,z)
			var v:=Vector3(q.x,_crown(xb)-.28,z)
			for side:float in [-1.,1.]:
				var face:=Z*side*3.84
				var lip:=Z*side*3.94
				var edge:=(HONEY if (j+k)%2==0 else CAP)
				b._q(p+face,q+face,v+face,u+face,GRANITE,STONE)
				var r:=p+Vector3(-.38*cos(a),.38*sin(a),0.)
				var t:=q+Vector3(-.38*cos(d),.38*sin(d),0.)
				b._q(p+lip,q+lip,t+lip,r+lip,edge,STONE)
			b._q(q+Z*3.84,p+Z*3.84,p-Z*3.84,q-Z*3.84,SHALE,STONE)
			var underside:=minf(p.y,q.y)
			b._solid(Vector3((p.x+q.x)*.5,underside,z),(q.x-p.x)*.5,3.78,maxf(u.y,v.y)-underside+.13)
	for j in range(spans+1):
		var x:=-11.25+float(j)*bay
		var base:=Vector3(CANAL+x,1.69,z)
		var height:=_crown(x)-1.97
		b._box(base+Y*height*.5,.87,height,7.79,HONEY,STONE)
		b._solid(base,.42,3.89,height)
		if j>0 and j<spans:
			for s:float in [-1.,1.]:
				var foot:=base+Z*3.87*s
				b._pole(foot,foot+Y*4.43,.97,.64,GRANITE,8,STONE)
				b._pole(foot+Y*4.43,foot+Y*4.80,.68,.16,HONEY,8,STONE)
	for j in 18:
		var xa:=-13.5+float(j)*1.50
		var xb:=xa+1.5
		var p:=Vector3(CANAL+xa,_crown(xa),z)
		var q:=Vector3(CANAL+xb,_crown(xb),z)
		var slope:=(q-p).normalized()
		var up:=Z.cross(slope)
		b._block((p+q)*.5-Y*.168,(q-p)*.506,up*.17,Z*4.02,PALE,STONE)
		for s:float in [-1.,1.]:
			var edge:=Z*3.69*s
			b._block((p+q)*.5+edge+Y*.38,(q-p)*.506,up*.39,Z*.24,HONEY,STONE)
			b._bar(p+edge+Y*.80,q+edge+Y*.80,.67,CAP,STONE,.17)
			b._solid((p+q)*.5+edge-Y*.22,.75,.23,1.08)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			var tip:=Vector3(CANAL+s*13.16,_crown(13.16),z+t*3.69)
			b._box(tip+Y*.59,.82,1.24,.82,GRANITE,STONE)
			b._box(tip+Y*1.24,1.,.22,1.,CAP,STONE)
			if index==1:_quay_light(b,tip+Y*1.35)

func _dock(b:Variant,s:float,z:float)->void:
	var start:=Vector3(CANAL+s*9.85,QUAY,z)
	b._box(start-Y*.22-Z*1.25,3.05,.44,2.53,CAP,STONE)
	var steps:=27
	for j in steps:
		var height:=QUAY-float(j+1)*.205
		var p:=Vector3(start.x,height,z+float(j)*.56+.28)
		b._box(p-Y*((height-2.1)*.5),3.05,height-2.1,.565,GRANITE,STONE)
		b._box(p-Y*.08,3.07,.16,.584,CAP,STONE)
		if j%6==0:
			b._box(p-X*s*1.41+Y*.31,.28,.73,.28,PALE,STONE)
	var a:=start-X*s*1.41+Y*.765
	b._bar(a,a+Z*15.12-Y*(.205*27.),.107,BEAM,TIMBER)
	var at:=Vector3(CANAL+s*9.25,3.465,z+25.16)
	for j in 42:
		b._box(at+Z*((j-20.5)*.478)-Y*.105,4.16,.21,.460,OAK if j%4!=0 else CUT,TIMBER)
	for i in 6:
		for k:float in [-1.,1.]:
			var q:=at+X*k*1.86+Z*(i*3.91-9.78)
			b._pole(q-Y*2.11,q+Y*.41,.19,.16,BEAM,8,TIMBER)
			b._pole(q+Y*.13,q+Y*.29,.183,.183,HONEY,8)
	for j in 3:
		var c:=at+X*s*.94+Z*(float(j)*1.19-7.91)
		b._pole(c,c+Y*.83,.46,.42,OAK,9,TIMBER)
		for h:float in [.13,.71]:
			b._pole(c+Y*h,c+Y*(h+.07),.47,.47,IRON,9)
	_boat(b,at-X*s*4.09+Z*.96-Y*.66,s)
	_boat(b,Vector3(CANAL-s*7.61,WATER,z-9.11),-s)

func _boat(b:Variant,p:Vector3,s:float)->void:
	var right:=X*s
	var along:=Z*s
	var boards:=[.025,.66,1.03,1.12,1.02,.66,.025]
	for j in 6:
		var a:=p+along*(j-3.)*1.06
		var c:=a+along*1.06
		var rw:float=boards[j]
		var sw:float=boards[j+1]
		var y0:=.53+.53*pow(1.-rw/1.12,2.)
		var y1:=.53+.53*pow(1.-sw/1.12,2.)
		for signx:float in [-1.,1.]:
			var u:=right*signx
			var l:=a+u*rw+Y*y0
			var r:=c+u*sw+Y*y1
			b._q(a+u*rw*.78-Y*.05,c+u*sw*.78-Y*.05,r,l,BEAM,TIMBER)
			b._bar(l,r,.10,CUT,TIMBER)
		b._q(a-right*rw*.83+Y*.13,a+right*rw*.83+Y*.13,c+right*sw*.83+Y*.13,c-right*sw*.83+Y*.13,OAK,TIMBER)
	for j in 3:
		var v:=p+along*(j-1.)*1.32+Y*.431
		b._box(v,1.91,.10,.42,CUT,TIMBER)
	b._bar(p+along*1.62-right*.64+Y*.58,p-along*1.73+right*1.01+Y*.59,.085,OAK)

# Frontage facing the canal, a second row facing the lanes beyond it.
# Deliberately uneven gaps expose herringbone timber, loft doors and hoists.
func _bank(b:Variant,s:float)->void:
	var parcels:=[-87.,-73.,-38.,-26.,-14.,-.2,13.8,53.,66.5,80.,94.,107.,118.,150.1,164.,177.4,190.,201.3]
	for j in parcels.size():
		var z:float=parcels[j]
		var k:=j+(43 if s>0. else 0)
		var mill:=(s<0. and j==9) or (s>0. and j==4)
		var width:=10.21+float((k*7)%3)*.71
		if j==10 or j==11 or j==12 or j==16 or j==17:width=9.67
		var depth:=10.81+float((k*5)%4)*1.15
		var front:=11.55 if mill else 17.84+1.43*sin(k*3.4)
		var q:Vector3=b._ground(CANAL+s*(front+depth*.5),z)
		if mill:
			q.y=QUAY
			_mill(b,s,z)
		_shop(b,q,Z*s,width,depth,k,true,mill)
		if j in [0,2,6,7,12,13,16]:
			var tree:Vector3=b._ground(CANAL+s*15.1,z+(5.43 if j%2 else -5.36))
			_linden(b,tree,k)
	if s>0.:return
	for j in 16:
		var z:=-85.+j*18.78
		if absf(z+55.)<11.0 or absf(z-36.)<11.5 or absf(z-134.)<12.:continue
		var q:Vector3=b._ground(-213.+sin(float(j)*2.4)*4.,z)
		_shop(b,q,-Z,12.4+float(j%3)*1.14,12.6,j+86,false,false)
		_linden(b,b._ground(q.x-10.75,z+6.),j)

func _shop(b:Variant,p:Vector3,r:Vector3,w:float,d:float,k:int,front:bool,mill:bool)->void:
	var n:=r.cross(Y)
	var roof:Color=[Color("bd6745"),Color("5c6680"),Color("a5543f"),Color("758259"),Color("bd7647"),Color("a95c44"),Color("67738e")][k%7]
	var tint:Color=[Color("ead9b4"),Color("ecdec0"),Color("d4a28a"),Color("b1c7bc"),Color("e9c18e"),Color("cfb29e"),Color("d3c4a5"),Color("d8dccf")][k%8]
	var truss:=BEAM if k%3==0 else DARK
	var panes:=Color("718793") if k%3 else Color("867783")
	var count:=3 if mill else 2+(k*13+int(k/3))%3
	var h:=3.22*count+.26
	var rise:=w*(.39+.076*(k%3))
	var origin:=p.y-.63
	for a:float in [-1.,1.]:
		for f:float in [-1.,1.]:
			var corner:=p+r*a*w*.51+n*f*d*.51
			var ground:Vector3=b._ground(corner.x,corner.z)
			origin=minf(origin,ground.y-.48)
	if mill:origin=1.88
	var floor0:=Vector3(p.x,origin,p.z)
	var base_h:=p.y-origin+.46
	b._box(floor0+Y*base_h*.5,w+.19,base_h,d+.24,GRANITE,STONE,r)
	b._gable(p+Y*.28,r,w,h-.28,d,rise,tint,roof)
	b._solid(floor0,w*.51,d*.51,p.y-origin+h+.10,false,r)
	# Tapering collision preserves clearance for the broom over the eaves.
	for j in 3:
		b._solid(p+Y*(h+float(j)*rise/3.),w*(.455-j*.16),d*.5,rise*.34,false,r)
	var face:=p+n*(d*.50+.075)
	for level in count:
		var q:=face+Y*(level*3.22+.32)
		var board:=q+Y*3.13
		b._box(board,w+.22,.22,.26,truss,TIMBER,r)
		for j in 3:
			var center:=q+r*(j-1)*w*.295
			if level==0 and j==1:
				b._box(center+Y*1.23+n*.048,1.87,2.49,.16,truss,TIMBER,r)
				b._box(center+Y*1.15+n*.15,1.48,2.29,.11,COBALT if k%2 else SAGE,TIMBER,r)
				b._panel(center+Y*1.40+n*.242,r,1.14,.63,Color("c09b6f"),GLASS)
				b._box(center+Y*.01+n*.22,2.16,.32,.71,HONEY,STONE,r)
			else:
				b._panel(center+Y*.71+n*.054,r,1.41,1.78,panes,GLASS)
				if front:b._box(center+Y*.71+n*.07,1.67,.145,.36,PALE,STONE,r)
			if front and level==1 and j==k%3:
				b._box(center+Y*.85+n*.24,1.65,.23,.44,OAK,TIMBER,r)
				for sprig in 4:
					var f:=center+Y*1.05+n*.31+r*(sprig-1.5)*.34
					b._clump(f,Vector3(.22,.15,.21),LEAVES,LEAF,4)
					b._clump(f+Y*.15,Vector3(.13,.10,.13),Color("e59197") if k%2 else Color("ecb962"),0,4)
		for t:float in [-1.,1.]:
			var a:=q+r*t*(w*.49)
			b._box(a+Y*1.58,.18,3.20,.24,truss,TIMBER,r)
			if front:
				b._box(q+r*t*w*.146+Y*1.58,.145,3.22,.215,truss,TIMBER,r)
				b._bar(a+Y*.14,q+r*t*w*.403+Y*1.23,.15,truss,TIMBER)
				if level%2==k%2:b._bar(a+Y*3.01,q+r*t*w*.403+Y*1.92,.15,truss,TIMBER)
		# Loft lane, visible between two narrow gables and from the ramparts.
		var inner:=p-n*(d*.5+.06)+Y*(level*3.22+.32)
		for j in 3:
			b._panel(inner+r*(j-1)*w*.292+Y*.71,-r,1.38,1.78,panes,GLASS)
		for side:float in [-1.,1.]:
			var g:=p+r*side*(w*.5+.04)+Y*(level*3.22+.32)
			for a:float in [-.28,0.,.28]:
				b._panel(g+n*d*a+Y*.72,-n*side,1.28,1.68,panes,GLASS)
			if level==0:b._box(g+Y*3.13,d,.22,.19,truss,TIMBER,-n*side)
	var peak:=face+Y*h
	b._box(peak+Y*rise*.47,.18,rise*.94,.20,truss,TIMBER,r)
	for t:float in [-1.,1.]:
		b._bar(peak+r*t*w*.405,peak+Y*rise*.48,.18,truss,TIMBER)
		b._bar(peak+r*t*w*.241,peak+r*t*w*.241+Y*rise*.50,.15,truss,TIMBER)
	b._box(peak+Y*rise*.44,w*.52,.17,.2,truss,TIMBER,r)
	b._panel(peak+n*.19+Y*.35,r,1.48,1.88,DARK,GLASS)
	var chimney:=p+Y*(h+rise*.59)+r*w*.30-n*d*.26
	b._box(chimney,1.04,3.91,1.12,Color("a27460"),STONE)
	b._box(chimney+Y*1.98,1.22,.26,1.31,PALE,STONE)
	if front and k%3==1:
		var beam:=peak+n*.54+Y*2.79
		b._bar(beam-n*.58,beam+n*1.43,.21,BEAM,TIMBER)
		b._bar(beam-Y*.97-n*.48,beam+n*.88,.14,BEAM,TIMBER)
		b._bar(beam+n*1.33,beam+n*1.33-Y*1.99,.043,OAK)
		b._pole(beam+n*1.33-Y*2.12,beam+n*1.33-Y*1.80,.15,.17,BRASS,6)
	if front and k%2==0 and not mill:
		for i in 9:
			var a:=face+r*(i-4)*.50+Y*3.41
			var v:=a+n*1.96-Y*.62
			var dye:=roof if i%2==0 else PALE
			b._q(a-r*.252,a+r*.252,v+r*.252,v-r*.252,dye,0)
			b._panel(v-Y*.20,r,.502,.20,dye,0)

func _linden(b:Variant,p:Vector3,index:int)->void:
	b._pole(p-Y*.32,p+Y*4.47,.28,.137,BEAM,7,TIMBER)
	b._solid(p,.19,.19,3.28,true)
	for j in 4:
		var theta:=float(index)+TAU*j*.25
		var q:=p+Vector3(cos(theta)*1.39,4.48+j*.57,sin(theta)*1.31)
		b._bar(p+Y*2.8,q,.13,BEAM,TIMBER)
		b._clump(q,Vector3(2.21,2.01,2.21),LEAVES.lightened(.026*float(j)),LEAF,9)

func _mill(b:Variant,s:float,z:float)->void:
	var center:=Vector3(CANAL+s*9.92,WATER+3.08,z)
	b._pole(center-X*s*1.75,center+X*s*2.48,.31,.32,BEAM,10,TIMBER)
	b._solid(center-Y*3.79,1.02,3.56,7.62)
	# Build in a temporary batch in spindle coordinates, then return the
	# shared district builder to its previous batch. One mesh per mill.
	var saved:Variant=b._batch
	var wheel_panels:Variant=saved.get_script().new()
	b._batch=wheel_panels
	var rim:=3.53
	for j in 24:
		var a:=TAU*j/24.
		var d:=TAU*(j+1)/24.
		var l:=Y*cos(a)+Z*sin(a)
		var r:=Y*cos(d)+Z*sin(d)
		for u:float in [-1.,1.]:
			var o:=X*u*.77
			b._bar(o+l*rim,o+r*rim,.21,BEAM,TIMBER)
			b._bar(o+l*3.24,o+r*3.24,.131,OAK,TIMBER)
			if j%3==0:b._bar(o,o+l*rim,.17,OAK,TIMBER)
		b._block(l*3.55,X*.95,l*.239,l.cross(X)*.062,CUT,TIMBER)
	b._pole(-X*1.11,X*1.11,.49,.49,BEAM,12,TIMBER)
	for u:float in [-1.,1.]:
		b._pole(X*u*1.09,X*u*1.21,.31,.28,BRASS,10,GOLD)
	var wheel:=Waterwheel.new()
	wheel.name="DyersWheelWest" if s<0. else "CoopersWheelEast"
	wheel.speed=-s*.184
	wheel.mesh=wheel_panels.mesh()
	wheel.material_override=b._material
	wheel.position=b._center+center
	wheel.visibility_range_end=335.
	wheel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b._batch=saved
	b.add_child(wheel)

# Paired locks share the brass seal. The comb is held up, not a collision
# plane across the aperture. Water and road both remain open through the gate.
func _gate(b:Variant,p:Vector3,water_gate:bool)->void:
	var radius:=5.34 if water_gate else 5.18
	var width:=14.84 if water_gate else 10.54
	var depth:=7.22 if water_gate else 6.92
	var opening:=width-radius+.43
	var top:=12.97 if water_gate else 14.43
	var spring:=top-opening-.47
	var foot:=p-Y*(7.5 if water_gate else 3.66)
	for s:float in [-1.,1.]:
		var axis:=foot+X*width*s
		var height:=p.y-foot.y+top+4.15
		var crown:=axis+Y*height
		b._pole(axis,crown,radius,radius-.19,HONEY,20,STONE)
		b._solid(axis,radius,radius,height+.29,true)
		b._pole(axis+Y*(p.y-foot.y-.38),axis+Y*(p.y-foot.y+1.13),radius+.35,radius+.05,GRANITE,20,STONE)
		for h:float in [-9.35,-4.34,-1.11]:
			b._pole(crown+Y*h,crown+Y*(h+.34),radius+.12,radius+.06,CAP,20,STONE)
		b._pole(crown-Y*.82,crown+Y*.13,radius-.17,radius+.63,PALE,20,STONE)
		b._pole(crown+Y*.14,crown+Y*.72,radius+.64,radius+.51,GRANITE,20,STONE)
		for j in 16:
			var theta:=TAU*j/16.
			var ray:=Vector3(sin(theta),0.,cos(theta))
			var across:=Y.cross(ray)
			var out:=crown+ray*(radius+.03)
			b._box(out+Y*.96,1.14,.80,1.07,HONEY,STONE,across)
			b._box(out+Y*1.35,1.27,.21,1.22,CAP,STONE,across)
			b._bar(out-Y*1.43-ray*.33,out-Y*.19+ray*.23,.31,PALE,STONE)
			if j%2==0:
				for h:float in [-8.18,-3.95]:
					b._panel(out+Y*h,across,.64,1.99,INK,GLASS)
					b._box(out+Y*h,1.01,.21,.49,CAP,STONE,across)
		var peak:=crown+Y*(10.33 if water_gate else 13.46)
		b._pole(crown+Y*.92,peak,radius-.19,.16,CORAL if s<0. else Color("ac5640"),20,TILE)
		b._pole(crown+Y*.84,crown+Y*1.17,radius+.06,radius-.13,DARK,20,TIMBER)
		b._solid(crown+Y*.24,radius-.24,radius-.24,3.39,true)
		b._solid(crown+Y*3.54,radius*.68,radius*.68,3.67,true)
		b._solid(crown+Y*7.16,radius*.34,radius*.34,peak.y-crown.y-7.12,true)
		b._pole(peak-Y*.23,peak+Y*.95,.41,.05,BRASS,9,GOLD)
		b._pole(peak,peak+Y*3.29,.062,.045,IRON,6)
		var f:=peak+Y*3.20
		b._q(f,f+X*2.45+Z*.29-Y*.14,f+X*2.21+Z*.29-Y*1.13,f-Y*1.17,SAGE if water_gate else CORAL,ENSIGN)
		# Square spandrels tie the round sentries to the masonry vault.
		var leg:=p+X*s*(opening+.98)
		b._box(leg+Y*((top+foot.y-p.y)*.5),1.99,top+p.y-foot.y,depth-.04,GRANITE,STONE)
		b._solid(Vector3(leg.x,foot.y,p.z),.98,depth*.5,top+p.y-foot.y)
	for j in 24:
		var a:=PI*j/24.
		var d:=PI*(j+1)/24.
		var l:=p-X*opening*cos(a)+Y*(spring+opening*sin(a))
		var r:=p-X*opening*cos(d)+Y*(spring+opening*sin(d))
		var u:=Vector3(l.x,p.y+top,p.z)
		var v:=Vector3(r.x,p.y+top,p.z)
		var face:=Z*depth*.50
		for t:float in [-1.,1.]:
			var lip:=face*t+Z*t*.11
			b._q(l+face*t,r+face*t,v+face*t,u+face*t,PALE,STONE)
			b._q(l+lip,r+lip,r+lip+Vector3(-.54*cos(d),.53*sin(d),0.),l+lip+Vector3(-.54*cos(a),.53*sin(a),0.),CAP if j%2 else HONEY,STONE)
		b._q(l-face,r-face,r+face,l+face,SHALE,STONE)
		var low:=minf(l.y,r.y)
		b._solid(Vector3((l.x+r.x)*.5,low,p.z),(r.x-l.x)*.5,depth*.5,p.y+top+1.93-low)
	var beam:=p+Y*top
	b._box(beam+Y*.24,width*2.01,.50,depth+.44,HONEY,STONE)
	b._box(beam+Y*.58,width*2.02,.22,depth+.84,CAP,STONE)
	for t:float in [-1.,1.]:
		var lane:=beam+Z*t*(depth*.5-.19)
		b._box(lane+Y*1.08,width*2.,.81,.79,GRANITE,STONE)
		for j in 9:
			b._box(lane+Y*1.78+X*(j-4)*width*.203,width*.109,.74,.86,PALE,STONE)
		for s:float in [-1.,1.]:
			b._pennant(lane+X*s*(opening+.17)+Z*t*.87+Y*.05,X*t,1.34,3.12,SAGE if water_gate else CORAL)
		var seal:=lane+Z*t*.85-Y*.03
		b._pole(seal,seal+Z*t*.24,1.18,1.10,BRASS,12,GOLD)
		b._pole(seal+Z*t*.24,seal+Z*t*.31,.91,.85,COBALT,12)
		var star:=seal+Z*t*.33
		for j in 8:
			var a:=TAU*j/8.
			b._t(star+X*cos(a)*.82+Y*sin(a)*.82,star+X*cos(a+1.44)*.18+Y*sin(a+1.44)*.18,star+X*cos(a-1.44)*.18+Y*sin(a-1.44)*.18,BRASS,GOLD)
	# Retracted iron comb and two thicker crossbars behind the arch.
	var head:=beam-Z*1.74
	for j in 21:
		var x:=opening*(j-10.)*.097
		var tooth:=head+X*x-Y*(3.36+.19*(j%2))
		b._bar(head+X*x,tooth,.097,IRON)
		b._pole(tooth,tooth-Y*.36,.16,.002,IRON,4)
	for h:float in [1.22,2.93]:
		b._box(head-Y*h,opening*2.09,.134,.16,IRON)
	b._solid(head-Y*3.86,opening,.14,3.91)
