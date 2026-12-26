extends RefCounted
## Robetta: east commercial quarter, two levels of landing porches and a
## three-span elevated crossing. All geometry goes into the city's current
## batch; the small deck registry stores coordinates in *world* space.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STONE:=1
const PLASTER:=2
const TILE:=3
const TIMBER:=4
const LEAF:=5
const GLASS:=6
const GLOW:=8
const ENAMEL:=9
const IVORY:=Color("eee2c7")
const PALE:=Color("d7d0be")
const ASH:=Color("aba9a8")
const BASE:=Color("808291")
const BAND:=Color("626781")
const WOOD:=Color("765545")
const RAIL:=Color("494757")
const GOLD:=Color("ce9f55")
const IRON:=Color("695234")
const GLAZE:=Color("687a93")
const APPLE:=Color("a9f875")
const LAVENDER:=Color("875b80")
const ROOFS:=[Color("ac5745"),Color("5b6881"),Color("858557"),Color("af704c"),Color("83647d"),Color("638481")]
const PLASTER_TONES:=[Color("edd8ab"),Color("e3d8c6"),Color("ded8ca"),Color("d6c4ae"),Color("dbc6b8"),Color("ccd1c7")]
const SHOPS:=[Color("609383"),Color("b07164"),Color("786390"),Color("866043"),Color("538198"),Color("847955")]
const GROUND_FLOOR:=5.85
const STOREY:=4.20
var _origin:=Vector3.ZERO
var _shelves:Array[Vector4]=[]
var _levels:=PackedFloat32Array()

func build(b:Variant)->void:
	_origin=b._center
	_shelves.clear()
	_levels.clear()
	# Vary the frontage widths, back courts and alleys deliberately. The
	# northern vista stays open toward the hill rather than ending at a wall.
	var fronts:=[Vector2(87.,105.4),Vector2(71.1,86.6),Vector2(50.0,63.9),Vector2(33.4,49.7),Vector2(17.6,33.1),Vector2(1.35,17.3),Vector2(-21.7,-9.1)]
	for s:float in [-1.,1.]:
		for j in fronts.size():
			var bound:Vector2=fronts[j]
			var i:=j+(7 if s>0. else 0)
			var zmid:=(bound.x+bound.y)*.5
			var p:Vector3=b._ground(128.+s*(13.1+.29*float((i*5)%4)),zmid)
			_shop(b,p,Z*s,bound.y-bound.x,14.2+float((i+1)%3)*1.26,i)
		for j in 4:
			var z:=-32.0-j*21.85
			_house(b,128.+s*(23.5+1.71*(j%2)),z,14.7+(j%3),15.7,20+j+(3 if s>0. else 0),s)
		# Side street houses present finished facades to both the old town
		# and the ring wall. Gaps align with the flying street's cross alleys.
		for lane in (2 if s>0. else 1):
			var x:=128.+s*(44.4+22.3*lane)
			for j in 11:
				if (j==5 and lane==0) or (j==9 and s<0.):continue
				var index:=j+lane*11+(7 if s>0. else 0)
				var z:=96.1-j*19.86+float((index*5)%3)*1.14
				_house(b,x+sin(float(index)*2.74)*1.92,z,12.8+(index%3)*1.94,12.1+(index%4)*1.28,index,s)
		for k in 5:
			var p:Vector3=b._ground(128.+s*(9.62+.29*(k%2)),[103.8,67.3,24.5,-31.4,-77.7][k])
			_lantern(b,p,4.0)
		for z:float in [-92.,-62.,-40.,68.]:
			var p:Vector3=b._ground(128.+s*13.25,z)
			_plane_tree(b,p)
	_crossing(b)
	_belfry(b,Vector2(141.9,-95.7),true)
	_belfry(b,Vector2(107.6,109.6),false)

func _deck(mid:Vector3,hx:float,hz:float)->void:
	var w:=mid+_origin
	_shelves.append(Vector4(w.x-hx,w.z-hz,w.x+hx,w.z+hz))
	_levels.append(w.y)

func floor_at(x:float,z:float,y:float)->float:
	var result:=-1.0e6
	if absf(x-_origin.x-128.)>23. or z<_origin.z-23. or z>_origin.z+107.:return result
	for j in _shelves.size():
		var bounds:=_shelves[j]
		if x>=bounds.x and z>=bounds.y and x<=bounds.z and z<=bounds.w and y+.51>=_levels[j]:
			result=maxf(result,_levels[j])
	return result

func _footing(b:Variant,p:Vector3,r:Vector3,w:float,d:float)->float:
	var n:=r.cross(Y)
	var low:=p.y-.74
	for a:float in [-.51,0.,.51]:
		for k:float in [-.51,.51]:
			var corner:=p+r*(a*w)+n*(k*d)
			var point:Vector3=b._ground(corner.x,corner.z)
			low=minf(low,point.y-.53)
	var fill:=p.y-low
	b._box(p+Y*(.12-fill*.5),w+.10,fill+.24,d+.10,ASH,STONE,r)
	return fill

func _shop(b:Variant,p:Vector3,r:Vector3,w:float,d:float,i:int)->void:
	var n:=r.cross(Y)
	var tone:Color=PLASTER_TONES[(i*5+3)%6]
	var roof:Color=ROOFS[(i*7+1)%6]
	var accent:Color=SHOPS[(i*5)%6]
	var floors:=2 if i in [0,3,5,8,11,13] else 3
	var h:=GROUND_FLOOR+STOREY*floors+.20
	var store:=p-n*3.05
	var base:=store-n*(d-3.05)*.5
	var center:=p-n*d*.5
	var fill:=_footing(b,base,r,w,d-3.05)
	b._box(base+Y*2.77,w,5.55,d-3.05,tone.darkened(.10),PLASTER,r)
	b._solid(base-Y*fill,w*.5,(d-3.05)*.5,fill+5.58,false,r)
	b._box(center+Y*((h+5.49)*.5),w,h-5.49,d,tone,PLASTER,r)
	b._solid(center+Y*5.49,w*.5,d*.5,h-5.49,false,r)
	# Vaults are not a painted arch: under the piers there is a three-metre
	# deep, open gallery and a recessed timber shopfront.
	var span:=(w-.81)/3.
	for j in 4:
		var u:=p+r*((j-1.5)*span)-n*.38
		b._box(u+Y*2.75,.75,5.73,.91,PALE,STONE,r)
		b._box(u+Y*.35,1.01,.79,1.11,ASH,STONE,r)
		b._box(u+Y*2.97,.99,.26,1.02,IVORY,STONE,r)
		b._solid(u-Y*.14,.48,.48,5.76,false,r)
		if j==3:continue
		var middle:=u+r*(span*.5)
		_arch(b,middle,r,span-.75,3.04,1.99,5.55,.90,PALE,.20,9)
		var panel:=store+r*((float(j)-1.)*span)
		_glazer(b,panel,r,span-.59,j==1,accent)
		var trim:=middle-n*1.45+Y*5.32
		b._box(trim,span+.08,.31,2.64,BAND,0,r)
	b._box(p+Y*5.63,w+.14,.34,.51,BAND,0,r)
	b._box(p+Y*5.85,w+.17,.12,.64,IVORY,STONE,r)
	for f in floors:
		var floor_y:=GROUND_FLOOR+STOREY*f
		b._box(p+Y*(floor_y+4.04),w+.17,.16,.33,PALE,STONE,r)
		for j in 4:
			var win:=p+r*((float(j)-1.5)*(w/4.23))+Y*(floor_y+.55)
			var door:bool=(f==0 and j==1) or (f==1 and j==2)
			_casement(b,win-Y*(.40 if door else 0.),r,1.68,3.25 if door else 2.85,f==floors-1 and (i%2==0),tone)
	for k:float in [-1.,1.]:
		b._box(p+r*k*(w*.5-.22)+Y*((h+5.84)*.5),.36,h-5.84,.25,PALE,STONE,r)
		# Finish exposed short elevations at the ends/cross streets.
		if i%7 in [0,1,2,5,6]:
			for j in 3:
				var q:=center+r*k*(w*.5+.027)+n*float(j-1)*d*.247
				for level in floors:
					b._window(q+Y*(6.80+level*STOREY),-n*k,1.52,2.39,GLAZE)
	for level in floors:
		for j in 4:
			var q:=center-n*(.5*d+.04)-r*((float(j)-1.5)*w*.231)
			b._window(q+Y*(6.79+level*STOREY),-r,1.39,2.35,GLAZE)
	_porche(b,p-r*(w/8.46)+Y*GROUND_FLOOR,r,5.29+.26*(i%3),3.55,false,i)
	_porche(b,p+r*(w/8.46)+Y*(GROUND_FLOOR+STOREY),r,4.98+.39*((i+1)%3),3.13,true,i)
	_sign(b,p+r*(w*.36)+Y*(7.92+.61*float(i%2)),n,accent,i)
	if i%2==1:
		_sign(b,p-r*(w*.34)+Y*12.85,n,SHOPS[(i+2)%6],i+1)
	_mansard(b,center+Y*h,r,w,d,roof,i)

func _arch(b:Variant,c:Vector3,r:Vector3,width:float,spring:float,rise:float,top:float,depth:float,col:Color,edge:float,steps:int)->void:
	var n:=r.cross(Y)
	var h:=n*depth*.5
	var radius:=width*.5
	for j in steps:
		var a:=PI*j/steps
		var e:=PI*(j+1)/steps
		var p:=c-r*radius*cos(a)+Y*(spring+rise*sin(a))
		var q:=c-r*radius*cos(e)+Y*(spring+rise*sin(e))
		var cap0:=c-r*radius*cos(a)+Y*top
		var cap1:=c-r*radius*cos(e)+Y*top
		b._q(p+h,q+h,cap1+h,cap0+h,col,STONE)
		b._q(q-h,p-h,cap0-h,cap1-h,col,STONE)
		b._q(p-h,q-h,q+h,p+h,BASE,STONE)
		for k:float in [-1.,1.]:
			var out:=h*k+n*.054*k
			var trim:=(IVORY if j%2==0 else PALE)
			var inner0:=p+out
			var inner1:=q+out
			var outer0:=inner0-r*edge*cos(a)+Y*edge*sin(a)
			var outer1:=inner1-r*edge*cos(e)+Y*edge*sin(e)
			b._q(inner0,inner1,outer1,outer0,trim,STONE)
		if j%2==0:
			var next:=mini(steps,j+2)
			var x0:=-radius*cos(a)
			var x1:=-radius*cos(PI*next/steps)
			var heel:=spring+rise*minf(sin(a),sin(PI*next/steps))
			b._solid(c+r*((x0+x1)*.5)+Y*heel,(x1-x0)*.5,depth*.5,top-heel,false,r)

func _glazer(b:Variant,p:Vector3,r:Vector3,w:float,door:bool,accent:Color)->void:
	var n:=r.cross(Y)
	b._box(p+Y*1.9+n*.056,w,3.87,.16,WOOD,TIMBER,r)
	b._panel(p+Y*(.29 if door else .86)+n*.15,r,w-.36,3.00 if door else 2.43,Color("7e8985"),GLASS)
	b._box(p+Y*3.69+n*.14,w+.22,.48,.24,accent,TIMBER,r)
	b._box(p+Y*3.98+n*.13,w+.37,.14,.43,IVORY,0,r)
	b._box(p+Y*2.69+n*.19,w-.3,.09,.07,GOLD,0,r)
	for side:float in [-1.,1.]:
		b._box(p+r*side*(w*.5-.075)+Y*1.66+n*.18,.12,3.49,.18,WOOD,TIMBER,r)
	if not door:
		b._box(p+Y*.79+n*.22,w,.11,.48,WOOD,TIMBER,r)
	else:
		b._box(p+Y*1.67+n*.17,.097,3.30,.09,WOOD,TIMBER,r)
		b._box(p+Y*1.12+n*.26+r*.19,.071,.28,.16,GOLD,GLOW,r)

func _casement(b:Variant,p:Vector3,r:Vector3,w:float,h:float,curved:bool,tone:Color)->void:
	var n:=r.cross(Y)
	var hc:=h-.65 if curved else h
	b._panel(p+n*.065,r,w,hc,GLAZE,GLASS)
	b._box(p+n*.10-Y*.065,w+.36,.16,.35,BAND,0,r)
	for s:float in [-1.,1.]:
		b._box(p+n*.083+r*(w*.5+.065)*s+Y*(hc*.5),.13,hc,.153,IVORY,0,r)
	if curved:
		var q:=p+n*.067+Y*hc
		for k in 6:
			var a:=k*PI/6.
			var z:=(k+1)*PI/6.
			var left:=Y*.65*sin(a)-r*(.5*w*cos(a))
			var right:=Y*.65*sin(z)-r*(.5*w*cos(z))
			b._t(q,q+left,q+right,GLAZE,0)
			b._q(q+left,q+right,q+right*1.18,q+left*1.18,tone.lightened(.10),0)
	else:
		b._box(p+n*.096+Y*(h+.04),w+.35,.16,.29,IVORY,0,r)
	b._panel(p+n*.101,r,.068,hc,IVORY,0)

func _porche(b:Variant,p:Vector3,r:Vector3,w:float,d:float,wooden:bool,k:int)->void:
	var n:=r.cross(Y)
	var mid:=p+n*(d*.5)
	var lip:=p+n*d
	var style:=TIMBER if wooden else STONE
	var colour:=WOOD if wooden else ASH
	var trim:=Color("ad8765") if wooden else IVORY
	b._box(mid-Y*.21,w,.42,d,colour,style,r)
	b._box(mid-Y*.075,w+.13,.15,d+.13,trim,style,r)
	b._box(lip-Y*.33,w+.06,.12,.15,BAND,0,r)
	b._solid(mid-Y*.43,w*.5,d*.5,.39,false,r)
	_deck(mid,d*.5,w*.5)
	for side:float in [-1.,1.]:
		# Tapered corbel, concave soffit: not a floating floor plane.
		var root:=p+r*side*(w*.5-.43)
		if wooden:
			b._bar(root-Y*2.02,root+n*(d-.3)-Y*.39,.21,WOOD,TIMBER)
			b._bar(root-Y*2.08,root-Y*.24,.27,WOOD,TIMBER)
		else:
			var aa:=root-Y*2.02
			var ad:=root-Y*.37
			for j in 5:
				var t:=(j+1)*.2
				var bb:=root+n*((d-.27)*t)-Y*(.44+1.58*pow(1.-t,2.55))
				var bd:=root+n*((d-.27)*t)-Y*.37
				var v:=r*.205
				b._q(aa-v,bb-v,bd-v,ad-v,PALE,STONE)
				b._q(bb+v,aa+v,ad+v,bd+v,PALE,STONE)
				b._q(aa+v,bb+v,bb-v,aa-v,BASE,0)
				b._bar(aa,bb,.132,IVORY,0,.53)
				aa=bb
				ad=bd
		var end:=p+r*side*(w*.5-.1)
		var edge:=end+n*(d-.12)
		b._box(edge+Y*.45,.21,.91,.21,trim,style,r)
		b._bar(end+Y*.84,edge+Y*.84,.133,trim,style)
		b._bar(edge+Y*.84,edge-r*side*(w*.5-1.39)+Y*.84,.13,trim,style)
		b._box(edge-r*.98*side+Y*.41,.109,.83,.12,RAIL,0,r)
		b._box(edge-n*(d*.5)+Y*.43,.086,.80,.091,RAIL,0,r)
		if (k%3==0 and side>0.) or (k%3==1 and side<0.):
			_orb(b,edge+Y*1.11,.236)
	# Clear opening at the front for a broom to settle onto the slab.
	if wooden:
		for j in 5:
			var pl:=p+n*(float(j+1)*d/6.)
			b._q(pl-r*w*.49,pl+r*w*.49,pl+r*w*.49+n*.035,pl-r*w*.49+n*.035,RAIL,0)

func _sign(b:Variant,p:Vector3,n:Vector3,col:Color,idx:int)->void:
	var signboard:=p+n*2.38-Y*1.28
	b._bar(p,p+n*3.56,.104,IRON)
	b._bar(p-Y*.52,p+Y*.82,.137,IRON)
	# Gold leaf on a curled iron bracket: curved ribbon seen from both
	# directions along the street, with the enamel suspended below.
	var prev:=p+n*.18+Y*.064
	for j in 15:
		var t:=float(j+1)/15.
		var a:=lerpf(PI,-1.67*PI,t)
		var q:=p+n*(1.62+(1.44-.99*t)*cos(a))+Y*(.065+(.97-.70*t)*sin(a))
		b._q(prev,prev+Y*.074,q+Y*.074,q,GOLD,0)
		prev=q
	for side:float in [-1.,1.]:
		var u:=p+n*(2.38+.50*side)
		b._bar(u,u-Y*.59,.046,IRON)
	b._box(signboard,1.68,1.68,.126,GOLD,0,n)
	for s:float in [-1.,1.]:
		var q:=signboard+n.cross(Y)*(.075*s)
		b._panel(q-Y*.74,n*s,1.47,1.47,col,ENAMEL)
		if idx%2==0:
			b._q(q+n.cross(Y)*(.012*s)-Y*.48,q+n.cross(Y)*(.012*s)+n*.41,q+n.cross(Y)*(.012*s)+Y*.48,q+n.cross(Y)*(.012*s)-n*.41,IVORY,0)

func _orb(b:Variant,p:Vector3,r:float)->void:
	b._pole(p-Y*(.98*r),p-Y*(.55*r),.23*r,.83*r,Color("59a160"),8,GLOW,false)
	b._pole(p-Y*(.55*r),p+Y*(.34*r),.83*r,r,APPLE,9,GLOW,false)
	b._pole(p+Y*(.34*r),p+Y*(.81*r),r,.62*r,Color("c4ff96"),9,GLOW,false)
	b._pole(p+Y*(.81*r),p+Y*r,.62*r,0.,Color("e4ffd5"),9,GLOW,false)
	b._pole(p-Y*(1.11*r),p-Y*(.67*r),.56*r,.83*r,RAIL,8,0)

func _lantern(b:Variant,p:Vector3,h:float)->void:
	b._pole(p-Y*.62,p+Y*.46,.31,.20,BASE,8,STONE)
	b._pole(p+Y*.31,p+Y*(h-.27),.107,.069,RAIL,7,0)
	b._pole(p+Y*(h-.68),p+Y*(h-.43),.17,.35,GOLD,8,0)
	_orb(b,p+Y*h,.46)
	b._solid(p-Y*.24,.17,.17,h+.44,true)

func _mansard(b:Variant,top:Vector3,r:Vector3,w:float,d:float,tile:Color,k:int)->void:
	var n:=r.cross(Y)
	var rise:=3.55+float(k%3)*.68
	b._box(top,w+.48,.36,d+.47,BAND,0,r)
	b._box(top+Y*.23,w+.74,.18,d+.63,IVORY,0,r)
	var c:=top+Y*.32
	var t:=c+Y*rise
	for side:float in [-1.,1.]:
		var a:=c+n*side*(d*.5+.48)
		var e:=t+n*side*d*.26
		b._q(a-r*(w*.5+.37),a+r*(w*.5+.37),e+r*(w*.5-.56),e-r*(w*.5-.56),tile,TILE)
		b._q(e-r*(w*.5-.56),e+r*(w*.5-.56),t+Y*1.65+r*(w*.5-1.36),t+Y*1.65-r*(w*.5-1.36),tile,TILE)
		var u:=c+r*side*(w*.5+.37)
		var v:=t+r*side*(w*.5-.56)
		b._q(u-n*(d*.5+.48),u+n*(d*.5+.48),v+n*(d*.26),v-n*(d*.26),tile,TILE)
		b._t(v-n*(d*.26),v+n*(d*.26),t+Y*1.65+r*side*(w*.5-1.36),tile,TILE)
		b._bar(e-r*(w*.5-.56),e+r*(w*.5-.56),.112,tile.darkened(.25))
	b._box(t+Y*1.66,w-2.39,.16,.19,tile.darkened(.19),TILE,r)
	b._solid(top,w*.488,d*.42,rise+.48,false,r)
	b._solid(t,w*.382,d*.22,1.71,false,r)
	for j in 3:
		var p:=c+r*float(j-1)*w*.284+n*(d*.5-.44)+Y*.79
		b._box(p-n*.76+Y*.89,1.62,1.90,1.72,IVORY,PLASTER,r)
		b._panel(p+n*.119+Y*.14,r,1.08,1.43,GLAZE,GLASS)
		b._box(p+n*.13+Y*1.72,1.86,.19,.45,tile,TILE,r)
		b._t(p-r*.90+n*.13+Y*1.81,p+r*.90+n*.13+Y*1.81,p+n*.13+Y*2.41,IVORY)
	var chimney:=t-r*(w*.33)-n*(d*.17)
	b._box(chimney+Y*.75,.90,3.88,1.04,ASH,STONE,r)
	b._box(chimney+Y*2.73,1.17,.26,1.29,PALE,STONE,r)

func _house(b:Variant,x:float,z:float,w:float,d:float,i:int,s:float)->void:
	var r:=Z*s
	var n:=r.cross(Y)
	var p:Vector3=b._ground(x,z)
	# Tuck the northern cellars into the rising terrace. The uphill
	# elevation keeps its arched windows above the retaining line.
	var north:Vector3=b._ground(x,z-w*.51)
	var south:Vector3=b._ground(x,z+w*.51)
	p.y=maxf(p.y,maxf(north.y,south.y)-1.72)
	var h:=8.55+3.14*(i%3)
	var rise:=4.25+.72*(i%2)
	var wall:Color=PLASTER_TONES[(i*7+1)%6]
	var roof:Color=ROOFS[(i*5+1)%6]
	var fill:=_footing(b,p,r,w,d)
	# Place a long ridge parallel to the street to vary the silhouettes.
	b._gable(p,-n,d,h,w,rise,wall,roof)
	b._solid(p-Y*fill,w*.5,d*.5,h+fill,false,r)
	b._solid(p+Y*h,w*.485,d*.355,rise*.83,false,r)
	for side:float in [-1.,1.]:
		var front:=p+n*side*(d*.5+.06)
		b._box(front+Y*.38,w,.61,.21,ASH,STONE,r)
		for level in (2+i%3):
			for j in 3:
				var q:=front+r*(j-1.)*w*.29+Y*(1.36+level*3.26)
				b._panel(q,r*side,1.54,2.13,GLAZE,GLASS)
				b._box(q-Y*.14,1.78,.165,.30,IVORY,0,r)
		b._box(front+Y*(h-.15),w,.23,.39,BAND,0,r)
		var end:=p+r*side*(w*.5+.064)
		for j in 2:
			b._window(end+n*(j-.5)*d*.38+Y*3.65,-n*side,1.63,2.73,GLAZE)
		b._panel(end+Y*(h+.36),-n*side,1.21,1.83,GLAZE,GLASS)
	if p.y-south.y>4.03:
		var downhill:=p+Z*(w*.5+.061)
		b._box(downhill-Y*.38,d,.34,.27,IVORY,STONE)
		for j in 3:
			b._window(downhill+X*(j-1)*d*.267-Y*3.32,X,1.14,1.67,GLAZE)
	var chim:=p+Y*(h+rise-.43)+r*(w*.31)-n*1.12
	b._box(chim,.95,3.49,.95,ASH,STONE,r)
	b._box(chim+Y*1.84,1.29,.22,1.20,IVORY,STONE,r)

func _crossing(b:Variant)->void:
	var p:Vector3=b._ground(128.,-4.)
	var spans:=[-22.,-10.1,10.1,22.]
	for anchor:float in spans:
		var u:=p+X*anchor
		b._box(u+Y*5.8,1.57,11.85,5.,PALE,STONE)
		b._box(u+Y*.64,2.04,1.37,5.39,ASH,STONE)
		b._box(u+Y*5.67,1.98,.34,5.31,IVORY,STONE)
		b._solid(u-Y*.28,.93,2.52,12.32)
		for s:float in [-1.,1.]:
			b._pennant(u+Z*(s*2.59)+Y*10.94,X*s,1.11,3.25,Color("b36b67"))
	for j in 3:
		var l:float=spans[j]
		var h:float=spans[j+1]
		_arch(b,p+X*((l+h)*.5),X,h-l-1.57,5.86,5.20 if j==1 else 4.71,11.83,5.0,PALE,.44,30 if j==1 else 17)
	var deck:=p+Y*12.6
	b._box(deck-Y*.48,45.67,.85,5.19,BAND,0)
	b._box(deck-Y*.18,45.87,.34,5.25,IVORY,STONE)
	b._solid(deck-Y*.94,22.87,2.58,.87)
	_deck(deck,22.90,2.62)
	for side:float in [-1.,1.]:
		var lip:=deck+Z*side*2.47
		b._box(lip+Y*.18,45.77,.30,.29,ASH,STONE)
		b._box(lip+Y*1.03,45.84,.15,.28,IVORY,STONE)
		b._solid(lip,22.84,.12,1.08)
		for k in 42:
			b._box(lip+X*((k-20.5)*1.105)+Y*.62,.145,.83,.16,IVORY,STONE)
		for a:float in [-22.,-10.1,10.1,22.]:
			var post:=lip+X*a
			b._box(post+Y*.59,.49,1.27,.49,IVORY,STONE)
			_orb(b,post+Y*1.59,.349)

func _belfry(b:Variant,point:Vector2,tall:bool)->void:
	var p:Vector3=b._ground(point.x,point.y)
	var h:=24.6 if tall else 19.9
	var r:=4.01 if tall else 3.09
	var tint:=LAVENDER if tall else Color("657692")
	b._pole(p-Y*3.8,p+Y*h,r,r,IVORY,8,PLASTER)
	for off:float in [.51,h*.57,h-.12]:
		b._pole(p+Y*off,p+Y*(off+.39),r+.24,r+.19,BAND,8,STONE)
	for j in 8:
		var a:=(j+.5)*PI/4.
		var n:=Vector3(sin(a),0.,cos(a))
		var u:=Y.cross(n)
		var q:=p+n*(r*.928)
		b._lancet(q+Y*(h*.62),u,1.63,h*.301,GLAZE)
		b._panel(q+Y*4.6,u,1.12,3.94,GLAZE,GLASS)
		b._box(q+Y*4.47,1.48,.18,.28,BAND,0,u)
		# Ribbed violet onion dome over a slate band.
		var rim:=p+Y*(h+.51)
		b._bar(rim+n*r,rim+Y*2.48+n*(r*.87),.108,IVORY)
		b._bar(rim+Y*2.48+n*(r*.87),rim+Y*4.30+n*(r*.54),.096,IVORY)
	b._pole(p+Y*(h+.51),p+Y*(h+2.99),r+.06,r*.87,tint,16,TILE)
	b._pole(p+Y*(h+2.99),p+Y*(h+4.81),r*.87,r*.54,tint,16,TILE)
	b._pole(p+Y*(h+4.81),p+Y*(h+6.13),r*.54,.23,tint,16,TILE)
	b._pole(p+Y*(h+6.12),p+Y*(h+9.18),.25,.032,GOLD,9,GLOW)
	b._solid(p-Y*3.8,r,r,h+7.41,true)
	b._solid(p+Y*(h+3.58),r*.54,r*.54,2.66,true)

func _plane_tree(b:Variant,p:Vector3)->void:
	b._pole(p-Y*.52,p+Y*4.61,.30,.171,WOOD,7,TIMBER)
	b._solid(p-Y*.56,.24,.24,5.04,true)
	for j in 4:
		var n:=Vector3(cos(j*2.1),0,sin(j*2.1))
		var q:=p+n*1.03+Y*(4.91+1.37*float(j%2))
		b._clump(q,Vector3(1.94,2.11,2.06),[Color("628464"),Color("819761"),Color("617e5e"),Color("739260")][j],LEAF,8)
