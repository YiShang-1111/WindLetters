extends RefCounted
## Robetta • Couronne du Nord. All measurements are local metres.
## Each elevation is drawn from the same five-part section: ivory base,
## recessed lancets, pale string course, broken slate pitch and gilt crest.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CALC := Color("f0e9d7")
const IVORY := Color("f7f1df")
const SHELL := Color("e1dac6")
const VEIL := Color("c0c3d2")
const LILAC := Color("9a9fb4")
const SHADOW := Color("797e97")
const WATER := Color("69bac2")
const SLATE := Color("465574")
const BLUE := Color("536986")
const INK := Color("445577")
const LATTE := Color("bfb197")
const GOLD := Color("d5a451")
const LIGHT := Color("ffe09a")
const MOSS := Color("79994d")
const LEAF := Color("3e765f")
const STONE := 1
const LIME := 2
const TILE := 3
const HEDGE := 5
const GILT := 8
const PORCH := -211.
const STAIR_Z := -187.
const RISER := .20
const TREAD := .59
const FLIGHT := 10
const GAP := 2.
const STEP_RUN := FLIGHT*TREAD
const STEP_RISE := FLIGHT*RISER
const PLINTH := 3.*STEP_RISE

# Terraced stair widths diminish toward the door. Height sampler intentionally
# uses the same piecewise closed profile as the geometry (no inclined hitbox).
static func floor_at(x:float,z:float,base_y:float)->float:
	var t:=STAIR_Z-z
	if t<0. or t>STAIR_Z-PORCH+.7:return -1.e6
	var f:=mini(2,floori(t/(STEP_RUN+GAP)))
	if absf(x)>17.0-2.0*f:return -1.e6
	var step:=mini(FLIGHT,1+floori((t-f*(STEP_RUN+GAP))/TREAD))
	return base_y+STEP_RISE*f+RISER*step

func build(b:Variant)->void:
	var origin:Vector3=b._ground(0.,PORCH)
	var p:=Vector3(0.,origin.y,0.)
	# Set back the roofs in plan and in elevation so the silhouette reads
	# as a single hilltop complex instead of a succession of identical towers.
	_hall(b,p)
	for s:float in [-1.,1.]:
		_academy(b,p,s)
		_parterre(b,p,s)
	_stair(b,p)
	_bell(b,p+Vector3(0,45.,-226.))
	_court(b,p)

# A restrained rounded arch with an actual projecting bevel, sill and inset
# glass. Thin mouldings use one-sided strips; the city shader is two-sided.
func _archlight(b:Variant,p:Vector3,u:Vector3,w:float,h:float,rich:bool=true,col:Color=INK)->void:
	var v:=u.cross(Y)
	var r:=w*.5
	var rim:=clampf(w*.085,.095,.34)
	var c:=p+Y*(h-r)+v*.047
	var bottom:=p+v*.047
	b._panel(bottom,u,w,h-r,col,0)
	var count:=8 if rich else 5
	var prev:=-u
	for k in count:
		var a:=PI*(k+1)/count
		var ray:=-u*cos(a)+Y*sin(a)
		var inner:=c+prev*r
		var next:=c+ray*r
		b._t(c,inner,next,col.lightened(.068),0)
		b._q(inner,next,c+ray*(r+rim)+v*rim,c+prev*(r+rim)+v*rim,VEIL if k<count/2 else IVORY,0)
		prev=ray
	for s:float in [-1.,1.]:
		var a:=bottom+s*u*r
		var z:=s*u*rim+v*rim
		b._q(a,a+z,c+s*u*r+z,c+s*u*r,VEIL if s<0. else CALC,0)
	var lead:=maxf(.055,w*.048)
	b._panel(bottom+v*.036,u,lead,h-.07,CALC,0)
	b._panel(bottom+Y*(h-r-.09)+v*.041,u,w,lead,IVORY,0)
	if rich:
		b._panel(bottom+Y*(h-r)*.52+v*.042,u,w,lead,VEIL,0)
		# Shaded lintels and stone sill catch light at grazing flight angles.
		b._box(bottom+v*.12,w+rim*3.,rim*.91,.39,IVORY,0,u)
		b._panel(bottom+v*.049-Y*rim*1.28,u,w+rim*2.,rim*.70,LILAC,0)

func _rib(b:Variant,q:Vector3,h:float,w:float=.86)->void:
	b._box(q+Y*h*.5,w,h,.81,IVORY,LIME)
	b._box(q+Y*.81,w+.52,1.62,1.1,SHELL,STONE)
	b._box(q+Y*(h-.74),w+.55,.66,1.20,CALC,0)
	b._box(q+Y*(h-.27),w+.78,.28,1.43,IVORY,0)

# Two successive frusta, not a steep gable. All ridges are real profile
# changes; copper seams and a crown of inset dormers are visible from above.
func _mansard(b:Variant,e:Vector3,w:float,d:float,h:float,tone:Color,dormers:int)->void:
	var a:=X*(w*.5+.68)
	var c:=Z*(d*.5+.68)
	var i:=minf(h*.265,minf(w,d)*.215)
	var mid:=e+Y*h*.746
	var peak:=e+Y*h
	var a2:=a-X*i
	var c2:=c-Z*i
	var a3:=a2*.73
	var c3:=c2*.60
	b._box(e-Y*.35,w+1.47,.66,d+1.47,IVORY)
	b._box(e-Y*.86,w+.76,.39,d+.76,LILAC)
	b._box(e+Y*.06,w+1.63,.15,d+1.63,LATTE)
	for s:float in [-1.,1.]:
		b._q(e+(c-a)*s,e+(c+a)*s,mid+(c2+a2)*s,mid+(c2-a2)*s,tone,TILE)
		b._q(e+(a+c)*s,e+(a-c)*s,mid+(a2-c2)*s,mid+(a2+c2)*s,tone.darkened(.08),TILE)
		b._q(mid+(c2-a2)*s,mid+(c2+a2)*s,peak+(c3+a3)*s,peak+(c3-a3)*s,tone.lightened(.14),TILE)
		b._q(mid+(a2+c2)*s,mid+(a2-c2)*s,peak+(a3-c3)*s,peak+(a3+c3)*s,tone.lightened(.09),TILE)
		b._bar(mid+(c2-a2)*s,mid+(c2+a2)*s,.15,GOLD,GILT)
		b._bar(peak+(c3-a3)*s,peak+(c3+a3)*s,.21,GOLD,GILT)
		for r:float in [-1.,1.]:
			b._bar(e+a*s+c*r,mid+a2*s+c2*r,.175,LATTE,0)
			b._bar(mid+a2*s+c2*r,peak+a3*s+c3*r,.14,GOLD,GILT)
	b._q(peak-a3-c3,peak-a3+c3,peak+a3+c3,peak+a3-c3,tone.lightened(.14),TILE)
	# The highest cap is narrower than the eaves. Avoid invisible blockers
	# in the last metres beside a rider approaching a roof ledge.
	b._solid(e,w*.49,d*.49,h*.54)
	b._solid(e+Y*h*.53,a2.x,c2.z,h*.37)
	b._solid(e+Y*h*.89,a3.x,c3.z,h*.11)
	for j in dormers:
		var t:=(float(j)+.5)/dormers-.5
		var p:=e+X*(w*t*.90)+Z*(c.z-.30)+Y*.28
		var span:=minf(2.68,w/dormers*.65)
		var rise:=minf(h*.48,3.74)
		b._box(p+Y*rise*.5-Z*.68,span,rise,1.55,CALC,LIME)
		b._t(p-X*span*.56+Y*rise+Z*.138,p+X*span*.56+Y*rise+Z*.138,p+Y*(rise+span*.36)+Z*.138,IVORY)
		for k:float in [-1.,1.]:
			var edge:=p+Y*rise+X*k*span*.58+Z*.17
			var ridge:=p+Y*(rise+span*.38)+Z*.17
			b._q(edge,edge-Z*1.85,ridge-Z*1.85,ridge,tone,TILE)
			b._bar(edge,ridge,.12,GOLD,GILT)
		_archlight(b,p+Z*.12+Y*.30,X,span*.59,rise*.84,false,INK)

func _hall(b:Variant,p:Vector3)->void:
	# Main three-aisled hall, with an ivory projecting frontispiece.
	var q:=p+Z*PORCH
	var mid:=q-Z*21.
	b._box(mid+Y*21.,31.4,43.,42.,CALC,LIME)
	b._solid(mid-Y*.50,15.7,21.,43.)
	b._box(mid+Y*2.89,32.12,6.25,42.24,VEIL,STONE)
	b._box(mid+Y*6.14,32.8,.54,42.9,IVORY)
	b._box(mid+Y*19.3,32.65,.75,42.79,SHELL)
	b._box(mid+Y*34.05,32.77,.54,42.89,VEIL)
	_mansard(b,mid+Y*42.5,31.4,42.,9.4,SLATE,5)
	for s:float in [-1.,1.]:
		for k in 3:
			var at:=q+X*s*(9.35+k*2.57)+Z*.13
			for i in 2:_archlight(b,at+Y*(7.80+12.9*i),X,1.63,10.25,true,BLUE)
			_archlight(b,at+Y*35.,X,1.55,5.65,false)
		for j in 6:
			var side:=mid+X*s*15.75+Z*(j-2.5)*6.58
			for level in 3:_archlight(b,side+Y*(6.96+11.56*level),-Z*s,3.13,9.40,false,BLUE)
		for offset:float in [8.75,15.28]:
			var stem:=q+X*s*offset+Z*.74
			_rib(b,stem,43.2,1.18)
			_pin(b,stem+Y*42.57,1.50,7.6,BLUE)
	# Portal and two giant arches echoed by a four-leaf rosette above.
	var face:=q+Y*PLINTH+Z*.42
	_archlight(b,face,X,11.06,11.68,true,Color("344969"))
	for s:float in [-1.,1.]:
		var door:=face+X*s*2.33+Z*.35
		b._panel(door,X,4.42,6.72,Color("494763"),0)
		for t:float in [-1.,1.]:
			b._panel(door+X*t*1.72+Y*.48+Z*.049,X,.12,5.86,GOLD,GILT)
			b._panel(door+Y*(3.37+2.89*t)+Z*.055,X,3.57,.112,GOLD,GILT)
		b._box(door-X*s*1.73+Y*3.28+Z*.18,.14,1.29,.23,LIGHT,GILT)
		_archlight(b,face+X*s*3.49+Y*14.48,X,5.33,12.39,true,BLUE)
	# The tall arch is profiled in three nested rings, not a texture.
	var center:=q+Y*34.3+Z*1.62
	for j in 20:
		var a:=PI*j/20.
		var d:=PI*(j+1)/20.
		var left:=X*cos(a)+Y*sin(a)
		var right:=X*cos(d)+Y*sin(d)
		var shade:Color=IVORY if j%2==0 else CALC
		b._q(center+left*7.45,center+left*9.55,center+right*9.55,center+right*7.45,shade)
		b._q(center+left*9.55,center+left*9.55-Z*1.95,center+right*9.55-Z*1.95,center+right*9.55,SHELL)
		b._bar(center+left*7.6,center+right*7.6,.16,GOLD,GILT)
	b._rosette(q+Y*36.6+Z*.68,X,3.10)
	# Back wall is finished as well: the palace can be circled on a broom.
	for i in 7:
		for j in 3:
			_archlight(b,mid-Z*21.043+X*(i-3)*4.20+Y*(7.9+j*11.25),-X,2.58,8.51,false)

func _pin(b:Variant,p:Vector3,r:float,h:float,tone:Color)->void:
	b._pole(p,p+Y*h*.15,r*1.14,r*.84,IVORY,8,STONE)
	b._pole(p+Y*h*.15,p+Y*h*.26,r*1.18,r*.84,tone,8,TILE,false)
	b._pole(p+Y*h*.26,p+Y*h*.82,r*.84,.075,tone,8,TILE,false)
	b._pole(p+Y*h*.79,p+Y*h,r*.084,.019,GOLD,8,GILT)
	b._pole(p+Y*h*.84,p+Y*h*.88,r*.15,r*.17,LIGHT,8,GILT)
	b._solid(p,r,r,h*.62,true)

func _clock(b:Variant,m:Vector3,u:Vector3,r:float)->void:
	var v:=u.cross(Y)
	b._pole(m,m+v*.31,r*1.081,r*1.068,LILAC,32,0)
	b._pole(m+v*.307,m+v*.39,r*1.028,r,GOLD,32,GILT)
	b._pole(m+v*.39,m+v*.43,r*.91,r*.91,Color("3d516f"),32,0)
	for i in 12:
		var dir:=Y*cos(TAU*i/12.)+u*sin(TAU*i/12.)
		b._bar(m+dir*r*.68+v*.47,m+dir*r*.823+v*.47,.13 if i%3 else .23,LIGHT,GILT)
	b._bar(m+v*.51,m+v*.51+(Y*.27-u*.44)*r,.20,LIGHT,GILT)
	b._bar(m+v*.54,m+v*.54+(Y*.27+u*.68)*r,.15,LIGHT,GILT)
	b._pole(m+v*.55,m+v*.68,.27,.23,GOLD,10,GILT)

func _bell(b:Variant,p:Vector3)->void:
	# Central belfry. Clock on all four faces and an open lantern above.
	b._box(p+Y*8.75,13.25,17.5,13.25,IVORY,LIME)
	b._solid(p,6.85,6.85,17.8)
	for h:float in [5.95,16.80,18.05]:
		b._box(p+Y*h,14.69,.64,14.69,VEIL if h<17. else CALC)
	for i in 4:
		var u:=X.rotated(Y,PI*.5*i)
		var v:=u.cross(Y)
		var face:=p+v*6.66
		_clock(b,face+Y*11.54,u,4.15)
		_rib(b,p+v*6.20+u*6.20,18.0,1.39)
		var at:=p+v*5.05+u*5.05
		b._pole(at+Y*18.,at+Y*25.3,.87,.64,IVORY,8,LIME)
		b._arch(at+Y*18.,at+Y*18.-u*10.10,8.9,1.16,CALC,10)
		_pin(b,p+v*6.59+u*6.59+Y*17.4,1.13,7.06,SLATE)
	b._box(p+Y*27.1,12.78,.91,12.78,IVORY)
	b._solid(p+Y*17.83,5.84,5.84,10.02)
	b._pole(p+Y*22.04,p+Y*24.61,2.82,1.31,GOLD,12,GILT)
	b._pole(p+Y*24.55,p+Y*26.92,.42,.30,SHADOW,8)
	b._pole(p+Y*27.50,p+Y*31.91,8.92,5.63,BLUE,8,TILE)
	b._pole(p+Y*31.88,p+Y*32.37,5.83,5.99,GOLD,8,GILT)
	b._pole(p+Y*32.35,p+Y*48.6,5.78,.13,SLATE,8,TILE)
	b._pole(p+Y*48.48,p+Y*52.45,.22,.078,GOLD,8,GILT)
	b._pole(p+Y*48.99,p+Y*50.24,.66,.48,LIGHT,8,GILT)
	b._solid(p+Y*27.58,6.91,6.91,5.22,true)
	b._solid(p+Y*32.8,3.49,3.49,10.9,true)
	b._solid(p+Y*43.70,1.54,1.54,6.36,true)

# Courtyard pavilions: principal, connecting wing, projecting corner block,
# open span of the academy cloister, then the lower library on each side.
func _academy(b:Variant,p:Vector3,s:float)->void:
	_pavilion(b,p+Vector3(s*24.,0.,-234.),17.5,36.,33.5,10.2,3,SLATE)
	_pavilion(b,p+Vector3(s*43.,0.,-238.),21.,34.,25.70,7.7,5,BLUE)
	_pavilion(b,p+Vector3(s*60.,0.,-232.),14.,28.,29.,8.5,3,SLATE)
	_pavilion(b,p+Vector3(s*104.,0.,-234.),21.,28.,20.5,7.5,4,BLUE)
	_pavilion(b,p+Vector3(s*108.,0.,-203.),16.,34.,15.9,6.25,3,SLATE)
	for v:Vector4 in [Vector4(18.2,-215.8,38.6,3.04),Vector4(32.0,-215.8,34.9,2.78),Vector4(60.1,-217.6,27.5,3.28),Vector4(113.7,-185.8,17.0,3.27)]:
		_turret(b,p+Vector3(v.x*s,0.,v.y),v.z,v.w)
	var span:=6.76
	for row in 2:
		var path:=p+Vector3(s*66.90,0.,-232.-row*10.1)
		for j in 5:
			var axis:=path+X*s*span*j
			b._box(axis+Y*9.60,1.05,19.45,1.78,IVORY,STONE)
			b._box(axis+Y*.82,1.57,1.73,2.25,SHELL,STONE)
			b._solid(axis,.57,.91,19.40)
			if j==4:continue
			for k in 2:
				var a:=axis+Y*k*10.8
				var rise:=10.4 if k==0 else 7.75
				b._arch(a,a+X*span*s,rise,1.5,CALC,8)
				b._solid(a+X*span*s*.5+Y*(rise-1.25),span*.5,.77,1.41)
		for h:float in [10.57,18.76]:
			var q:=path+X*s*span*2.+Y*h
			b._box(q,span*4.+.85,.68,2.16,IVORY)
			b._box(q-Y*.48,span*4.+.55,.27,1.93,VEIL)
			b._box(q+Y*.40,span*4.+.81,.16,2.27,LATTE)
	for h:float in [10.54,18.7]:
		var m:=p+Vector3(s*80.4,h,-237.05)
		b._box(m,27.,.40,10.2,SHELL,STONE)
		b._solid(m-Y*.20,13.5,5.10,.40)
	# Narrow colonnade where the library turns south; the visitor can
	# follow it around the garden without a forced detour up the stairs.
	for i in 6:
		var q:=p+Vector3(s*96.3,0.,-217.6+i*6.2)
		b._pole(q-Y*.40,q+Y*5.61,.62,.47,IVORY,8,STONE)
		b._solid(q,.65,.65,6.32,true)
		b._box(q+Y*5.08,1.31,.55,1.31,VEIL)
		if i<5:
			b._arch(q,q+Z*6.2,7.57,1.21,CALC,9)
			b._solid(q+Z*3.1+Y*6.20,.64,3.04,1.74)
	var m:=p+Vector3(s*98.19,7.74,-202.1)
	b._box(m,4.92,.57,32.44,IVORY,STONE)
	b._solid(m-Y*.31,2.46,16.22,.60)

func _pavilion(b:Variant,p:Vector3,w:float,d:float,h:float,rise:float,bays:int,tone:Color)->void:
	var faces:=3 if h>=23. else 2
	var pitch:=(h-3.)/faces
	b._box(p+Y*(h*.50-.26),w,h+.52,d,CALC,LIME)
	b._solid(p-Y*.48,w*.50,d*.50,h+.50)
	b._box(p+Y*1.02,w+.55,2.34,d+.55,VEIL,STONE)
	b._box(p+Y*2.27,w+.95,.32,d+.95,IVORY)
	for level in range(1,faces):
		b._box(p+Y*(2.75+level*pitch),w+.70,.45,d+.70,VEIL)
		b._box(p+Y*(2.89+level*pitch),w+.96,.15,d+.96,IVORY)
	var ledge:=p+Z*(d*.5+.08)
	for j in range(bays+1):
		var at:=ledge+X*(j*1./bays-.5)*(w-.5)
		_rib(b,at,h,.88 if j==0 or j==bays else .55)
	for k in 4:
		var u:=X.rotated(Y,PI*.5*k)
		var v:=u.cross(Y)
		var span:=w if k%2==0 else d
		var count:=bays if k%2==0 else maxi(3,roundi(d/5.64))
		var front:=p+v*((d if k%2==0 else w)*.50+.039)
		for j in count:
			var anchor:=front+u*span*((float(j)+.5)/count-.50)
			for level in faces:
				var width:=minf(span/count*.58,3.05)
				var height:=pitch-1.68
				var pos:=anchor+Y*(3.15+level*pitch)
				if k==0:_archlight(b,pos,u,width,height,true,BLUE if j%2==0 else INK)
				else:
					b._panel(pos,u,width,height-.42,Color("617594"),0)
					b._panel(pos+v*.036,u,.135,height-.42,SHELL,0)
					b._panel(pos+v*.038+Y*height*.62,u,width,.105,CALC,0)
	_mansard(b,p+Y*h,w,d,rise,tone,bays)

func _turret(b:Variant,p:Vector3,h:float,r:float)->void:
	b._pole(p-Y*.51,p+Y*h,r,r,CALC,12,LIME)
	b._solid(p-Y*.52,r,r,h+.53,true)
	for t:float in [.10,.57,.95,1.0]:
		b._pole(p+Y*(h*t-.42),p+Y*(h*t+.19),r+.30,r+.38,VEIL if t<.99 else IVORY,12,STONE)
	for j in 8:
		var n:=Vector3(sin(j*PI*.25),0.,cos(j*PI*.25))
		var u:=Y.cross(n)
		var a:=p+n*(r+.055)
		for t:float in [.20,.65]:_archlight(b,a+Y*h*t,u,r*.45,h*.212,false,BLUE)
	_pin(b,p+Y*h,r*1.03,r*3.84,SLATE)

func _stair(b:Variant,p:Vector3)->void:
	for f in 3:
		var run:=f*(STEP_RUN+GAP)
		var span:=17.-f*2.
		for i in FLIGHT:
			var depth:=TREAD if i<FLIGHT-1 else TREAD+GAP
			if f==2 and i==FLIGHT-1:depth=STAIR_Z-PORCH+.14-run-i*TREAD
			var t:=run+i*TREAD
			var h:=f*STEP_RISE+(i+1)*RISER
			var q:=p+Z*(STAIR_Z-t)
			b._box(q+Y*(h*.5-.11)-Z*depth*.5,2.*span,h+.22,depth,CALC if i%2==0 else SHELL,STONE)
			b._box(q+Y*(h-.044)+Z*.01,2.*span+.028,.077,.145,IVORY,0)
		for s:float in [-1.,1.]:
			var start:=p+Vector3(s*(span+.48),f*STEP_RISE,STAIR_Z-run)
			var end:=start+Vector3(0.,STEP_RISE,-STEP_RUN)
			b._bar(start+Y*.65,end+Y*.65,.81,VEIL,STONE,.95)
			b._bar(start+Y*1.13,end+Y*1.13,.97,IVORY,0,.20)
			for q:Vector3 in [start,end]:
				var low:=Vector3(q.x,p.y-.18,q.z)
				var rise:=q.y-low.y+1.24
				b._box(low+Y*rise*.5,1.41,rise,1.32,CALC,STONE)
				b._solid(low,.68,.64,rise)
				b._box(q+Y*1.27,1.56,.20,1.43,IVORY)
				b._pole(q+Y*1.36,q+Y*1.79,.37,.19,GOLD,8,GILT)
			b._solid(start-Y*f*STEP_RISE-Z*STEP_RUN*.5,.37,STEP_RUN*.5,(f+1)*STEP_RISE+1.15)
	# Matching stone apron and little gold border on the path to the stairs.
	b._box(p+Vector3(0.,-.09,-171.),23.4,.236,31.9,SHELL,STONE)
	for s:float in [-1.,1.]:
		b._box(p+Vector3(s*10.55,.04,-171.),.43,.06,31.9,LILAC,0)
		b._box(p+Vector3(s*10.11,.04,-171.),.11,.06,31.9,GOLD,0)
	var ring:=p+Vector3(0.,.045,-172.)
	b._annulus(ring,6.2,6.61,LILAC,32)
	b._annulus(ring+Y*.007,5.64,5.85,GOLD,32)
	for j in 8:
		var u:=X.rotated(Y,j*PI/4.)
		var tip:=ring+u*(5.29 if j%2==0 else 3.98)
		var v:=u.cross(Y)
		b._t(ring,tip,ring+u*1.55+v*.71,BLUE)
		b._t(ring,ring+u*1.55-v*.71,tip,VEIL)

func _parterre(b:Variant,p:Vector3,s:float)->void:
	# Two pairs of mirrored knot-gardens, with a thin lavender stone border,
	# stepped topiary and a diagonal opening visible from the upper galleries.
	for j in 2:
		for i in 2:
			var a:=p+Vector3((33.+37.*i)*s,0,-170.-26.*j)
			b._box(a-Y*.05,31.8,.29,19.65,SHELL,STONE)
			b._box(a+Y*.085,30.8,.128,18.65,MOSS,HEDGE)
			for k:float in [-1.,1.]:
				b._box(a+Vector3(k*14.64,.60,0.),1.02,1.08,17.75,LEAF,HEDGE)
				b._box(a+Vector3(0.,.61,k*8.33),28.95,1.11,.99,LEAF,HEDGE)
				for v:float in [-1.,1.]:
					var u:=a+X*k*11.43+Y*.57
					var r:=a+Z*v*6.32+Y*.57
					b._bar(u,r,.83,Color("50804e"),HEDGE,.77)
			var pool:=a+Y*.16
			b._pole(pool,pool+Y*.51,3.25,3.51,IVORY,20,STONE)
			b._disc(pool+Y*.52,3.09,WATER,20,7)
			b._pole(pool+Y*.50,pool+Y*1.99,.73,.28,CALC,10,STONE)
			b._pole(pool+Y*1.90,pool+Y*2.46,.40,1.47,IVORY,14,LIME)
			b._disc(pool+Y*2.48,1.30,WATER,14,7)
			b._pole(pool+Y*2.48,pool+Y*2.94,.46,.17,GOLD,8,GILT)
			b._solid(a,15.12,8.95,1.19)
			b._solid(a,1.33,1.33,2.76,true)
	for i in 7:
		var q:=p+Vector3(s*(17.+12.0*i),0,-157.7)
		_cypress(b,q,4.45+.60*float(i%3))
	for i in 5:
		_cypress(b,p+Vector3(s*91.20,0.,-162.-i*11.2),6.65 if i%2 else 7.35)

func _cypress(b:Variant,p:Vector3,h:float)->void:
	b._pole(p-Y*.26,p+Y*.75,.84,1.18,VEIL,8,STONE)
	b._pole(p+Y*.65,p+Y*.94,1.25,1.27,IVORY,8,STONE)
	b._pole(p+Y*.87,p+Y*h*.37,.77,1.20,LEAF,9,HEDGE)
	b._pole(p+Y*h*.37,p+Y*h*.70,1.20,.85,Color("4d8459"),9,HEDGE,false)
	b._pole(p+Y*h*.70,p+Y*h,.85,.064,Color("708f54"),9,HEDGE,false)
	b._solid(p,1.0,1.0,h*.80,true)

func _court(b:Variant,p:Vector3)->void:
	# Minor rear-facing council wing and garden: finish the northern aspect
	# without hiding the arcades or producing another competing skyline.
	var court:=p+Z*(-260.)
	b._box(court-Y*.12,118.,.31,12.13,SHELL,STONE)
	for s:float in [-1.,1.]:
		for j in 6:
			var q:=court+X*s*(8.+j*9.58)-Z*4.39
			_cypress(b,q,5.0+(j%3)*.91)
			var rail:=q+X*s*4.29
			b._box(rail+Y*.66,8.52,1.18,.82,LEAF,HEDGE)
			b._solid(rail,4.26,.41,1.17)
