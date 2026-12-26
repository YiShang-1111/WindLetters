extends "res://r317_shops.gd"
## Reuse the shop artisans' primitive strokes only. The whole clock is cooked
## into two shared relief meshes, without a node per number/star/moving part.
const SKY:=Color("284565")
const LAPIS:=Color("29375c")
const GROUND:=Color("182641")
const MAIL:=Color("437579")
const IVORY:=Color("ded1af")
const COIN:=Color("c08e4d")
const COPPER:=Color("865e40")
const AGE:=Color("a89078")
const PLUM:=Color("72566d")
const HAZE:=Color("617f9f")
const SHELL:=Color("f8e5c0")
const TEAL:=Color("6b9d9b")
const XII:=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]
const ZERO:=Vector2.ZERO

func _ray(t:float)->Vector2:
	return Vector2(sin(t),cos(t))

func _roman(j:int)->void:
	var txt:String=XII[j]
	var u:=_ray(j*TAU/12.)
	var v:=Vector2(u.y,-u.x)
	var pivot:=u*1.619
	if j>3 and j<9:
		u=-u
		v=-v
	var size:=.0
	for k in txt.length():size+=.116 if txt[k]=="I" else .219
	var progress:=-.5*size
	for k in txt.length():
		var label:=txt[k]
		var advance:=.116 if label=="I" else .219
		var c:=pivot+v*(progress+.5*advance)
		var a:=c-u*.144
		var b:=c+u*.144
		if label=="I":
			_stick(a,b,.048,5.41,SHELL)
		else:
			_stick(a-v*(.079 if label=="X" else 0.),b+v*.079,.034,5.41,SHELL)
			_stick(a+v*(.079 if label=="X" else 0.),b-v*.079,.049,5.41,SHELL)
		for side in [a,b]:_stick(side-v*(advance*.39),side+v*(advance*.39),.024,5.414,GOLD)
		progress+=advance

func _sun_moon()->void:
	panel=4.
	gilded=.96
	# A solar reading crossing the zenith at noon, a lunar one at midnight.
	for j in 12:
		var u:=_ray(TAU*j/12.)
		var v:=u.orthogonal()
		var p:=Vector2(0.,.884)
		_tri(p+u*.167-v*.042,p+u*(.316 if j%2==0 else .26),p+u*.167+v*.042,5.455,BRASS)
	_disk(0.,.884,.189,5.464,BRASS,20)
	_disk(0.,.884,.156,5.475,GOLD,20)
	_disk(0.,-.884,.207,5.463,Color("d2eef6"),20)
	gilded=.21
	_disk(.079,-.837,.179,5.473,SKY,20)
	gilded=.9
	_spark(.074,-.839,.098,5.486,LIGHT)
	panel=0.

func _dialwork()->void:
	offset=Vector3(0.,26.20,0.)
	gilded=.16
	for i in 72:
		var a:=_ray(TAU*i/72.)*2.205
		var b:=_ray(TAU*(i+1)/72.)*2.205
		var axis:=Vector3(a.x,a.y,0.).normalized()
		_polygon(_point(a,5.098),_point(a,5.372),_point(b,5.372),_point(b,5.098),COPPER,axis)
	_disk(0.,0.,2.207,5.369,COPPER,72)
	_arc(0.,0.,2.18,.058,0.,TAU,5.393,GOLD,72)
	_disk(0.,0.,2.114,5.385,GROUND,72)
	_arc(0.,0.,1.844,.023,0.,TAU,5.399,COIN,72)
	_arc(0.,0.,1.394,.052,0.,TAU,5.407,COIN,72)
	for i in 24:_arc(0.,0.,1.334,.098,i*TAU/24.+.013,TAU/24.-.026,5.397,MAIL if i%2==0 else HAZE,4)
	_disk(0.,0.,1.223,5.391,SKY,64)
	_disk(0.,0.,.711,5.399,LAPIS,48)
	gilded=.62
	_arc(0.,0.,.713,.013,0.,TAU,5.405,BRASS,48)
	_arc(0.,0.,.899,.015,0.,TAU,5.411,BRASS,50)
	_arc(0.,0.,1.118,.011,0.,TAU,5.411,NOTE,52)
	for i in 8:
		var r:=_ray(PI*i*.25)
		var t:=r.orthogonal()
		_tri(r*.205-t*.108,r*(.686 if i%2==0 else .448),r*.103,5.421,TEAL)
		_tri(r*.205+t*.108,r*(.686 if i%2==0 else .448),r*.103,5.421,COIN)
	for i in 30:
		var pos:=_ray(i*TAU/30.+.183)*(.792 if i%2 else 1.009)
		_spark(pos.x,pos.y,.05 if i%3 else .077,5.415,SHELL)
	gilded=.924
	for i in 60:
		var r:=_ray(TAU*i/60.)
		if i%5==0:
			var v:=r.orthogonal()
			_quad(r*1.839,r*1.971+v*.077,r*2.096,r*1.971-v*.077,5.415,GOLD)
			_roman(i/5)
		else:_stick(r*1.954,r*2.061,.034,5.412,NOTE)
	_sun_moon()
	for hand in [1,2]:
		panel=hand
		var z:float=5.493+.031*(hand-1)
		var h:=1.19 if hand==1 else 1.81
		var w:=.125 if hand==1 else .077
		var c:=GOLD if hand==1 else LIGHT
		gilded=.20
		_stick(Vector2(0.,-.281),Vector2(0.,h),w+.072,z,DARK)
		gilded=.98
		_stick(Vector2(0.,-.258),Vector2(0.,h-.197),w,z+.008,c)
		_quad(Vector2(0.,h-.41),Vector2(-w*1.311,h-.22),Vector2(0.,h+.04),Vector2(w*1.311,h-.22),z+.014,c)
		_disk(0.,h-.222,w*.49,z+.018,COPPER,8)
	panel=3.
	_stick(Vector2(0.,-.482),Vector2(0.,2.025),.037,5.556,Color("ff865b"))
	_disk(0.,-.455,.093,5.56,Color("eb7654"),12)
	_disk(0.,-.455,.046,5.564,DARK,10)
	panel=0.
	_disk(0.,0.,.183,5.58,BRASS,16)
	_disk(0.,0.,.129,5.59,IVORY,16)
	_disk(0.,0.,.084,5.6,WAX,12)
	# The clock is framed by cusped wing panels; the dials stay visible at
	# courtyard angles by keeping all ornament outside the bearing ring.
	for sign_x in [-1.,1.]:
		var x:float=sign_x*3.287
		gilded=.07
		_rect(x,.107,1.647,3.71,5.161,AGE,.081)
		_rect(x,.141,1.439,3.478,5.19,SKY,.06)
		_rect(x,.141,1.328,3.295,5.21,MAIL,.04)
		gilded=.55
		for j in [-1.,1.]:
			_stick(Vector2(x-.696,.096),Vector2(x,j*1.455+.096),.043,5.247,BRASS)
			_stick(Vector2(x+.696,.096),Vector2(x,j*1.455+.096),.043,5.247,BRASS)
			_spark(x,.096+j*1.464,.168,5.258,GOLD)
		_arc(x,.096,.476,.051,0.,TAU,5.266,COIN,24)
		_spark(x,.096,.648,5.282,GOLD)
		_disk(x,.096,.118,5.291,LIGHT,12)

func _leaded(x:float,y:float,r:float,h:float,hue:Color)->void:
	# Fit the tracery between the existing mullions, leaving the stone reveal.
	var center:=Vector2(x,y+h)
	for j in 12:
		var a:=Vector2.from_angle(PI*j/12.)
		var b:=Vector2.from_angle(PI*(j+1)/12.)
		var crest:=r*.98
		var t0:=Vector2(a.x*r,a.y*crest)
		var t1:=Vector2(b.x*r,b.y*crest)
		_tri(center,center+t0,center+t1,6.814,hue if j%3 else HONEY)
		_stick(center,center+t0,.036,6.843,COPPER)
	for i in 4:
		var pt:=Vector2(x,y+(i+.5)*h/4.)
		var ah:=Vector2(0.,h*.121)
		var aw:=Vector2(r*.98,0.)
		_rect(x,pt.y,r*1.948,h*.246,6.799,hue if i%2 else hue.darkened(.17))
		_quad(pt-ah,pt-aw,pt+ah,pt+aw,6.812,HAZE if i%2 else MAIL)
		for s in [-1.,1.]:
			_stick(pt-aw,pt+ah*s,.038,6.848,COIN)
			_stick(pt+aw,pt+ah*s,.038,6.848,COIN)
		_spark(x,pt.y,.255 if i%2 else .173,6.878,GOLD if i%2 else NOTE)
	_arc(x,y+h,r,.051,0.,PI,6.861,BRASS,22)
	_rect(x,y+h*.5,.051,h,6.849,COIN)

func _portal()->void:
	offset=Vector3.ZERO
	gilded=.61
	for side in [-1.,1.]:
		_leaded(3.602*side,4.238,.642,4.91,LAPIS)
		for x in [1.43,3.86]:_leaded(x*side,15.426,.86,4.99,SKY if x<2. else PLUM)
	gilded=.073
	for side in [-1.,1.]:
		var x:float=side*2.081
		_rect(x,2.24,.444,4.26,6.957,AGE,.252)
		for j in 8:
			_rect(x,.377+.532*j,.408,.496,7.008,SHELL if j%3==0 else IVORY,.116)
		for y in [.406,4.218]:
			_rect(x,y,.673,.218,7.081,IVORY,.311)
			_rect(x,y+.14,.601,.075,7.082,COIN,.227)
		for i in 6:
			var px:float=side*(.155+i*.276)
			_rect(px,2.247,.266,4.109,7.073,WOOD.lerp(BARK,.39+.058*(i%3)),.046)
		_rect(.85*side,2.22,1.601,3.841,7.09,BARK)
		for y in [1.10,2.28,3.467]:
			_rect(.871*side,y,1.363,1.058,7.113,COIN,.025)
			_rect(.871*side,y,1.275,.97,7.131,WOOD,.021)
			_rect(.871*side,y,1.125,.82,7.143,BARK)
			for d in [-1.,1.]:
				_stick(Vector2(.872*side-.529,y),Vector2(.872*side,y+.38*d),.033,7.158,HONEY)
				_stick(Vector2(.872*side+.529,y),Vector2(.872*side,y+.38*d),.033,7.158,HONEY)
			_spark(.872*side,y,.241,7.161,BRASS)
		_disk(.236*side,1.747,.147,7.173,BRASS,16)
		_disk(.236*side,1.747,.091,7.181,GOLD,12)
		_arc(.236*side,1.611,.147,.044,0.,TAU,7.193,COIN,16)
	_rect(0.,4.37,4.213,.152,7.115,COIN,.214)
	# Radial limestone voussoirs enclosing a stained-glass rising sun.
	var center:=Vector2(0.,4.396)
	for j in 17:
		var a:=Vector2.from_angle(PI*(j+.035)/17.)
		var b:=Vector2.from_angle(PI*(j+.965)/17.)
		var d:=2.289 if j==8 else 2.152
		_quad(center+a*1.78,center+b*1.78,center+b*d,center+a*d,7.106,IVORY if j%3 else SHELL)
	_arc(0.,4.396,1.806,.083,0.,PI,7.125,BRASS,32)
	gilded=.70
	for j in 16:
		var a:=Vector2.from_angle(PI*j/16.)
		var b:=Vector2.from_angle(PI*(j+1)/16.)
		_tri(center,center+a*1.717,center+b*1.717,7.059,[SKY,TEAL,MAIL,LAPIS][j%4])
		_stick(center,center+a*1.726,.037,7.101,COIN)
		_quad(center+a*.51,center+(a+b)*(.687 if j%2 else .564),center+b*.51,center+(a+b)*.18,7.118,BRASS if j%2 else GOLD)
	_arc(0.,4.396,.613,.082,0.,PI,7.139,LIGHT,18)
	_arc(0.,4.396,1.56,.038,0.,PI,7.136,BRASS,28)
	_rect(0.,4.39,3.529,.109,7.165,BRASS,.139)

func _banner(east:bool)->void:
	panel=5.
	gilded=.103
	var tone:=MAIL if east else LAPIS
	var z:=7.03
	# Same silhouette as the old flat pennant, now embroidered on moving cloth.
	for j in 12:
		var a:=-1.15+2.30*j/12.
		var b:=-1.15+2.30*(j+1)/12.
		var foot_a:=6.66+absf(a)*.86/1.15
		var foot_b:=6.66+absf(b)*.86/1.15
		for k in 9:
			var lo:=Vector2(a,lerpf(foot_a,12.81,k/9.))
			var hi:=Vector2(b,lerpf(foot_b,12.81,k/9.))
			var p:=Vector2(a,lerpf(foot_a,12.81,(k+1.)/9.))
			var q:=Vector2(b,lerpf(foot_b,12.81,(k+1.)/9.))
			_quad(lo,hi,q,p,z,tone)
		_stick(Vector2(a,foot_a+.19),Vector2(b,foot_b+.19),.082,z+.046,COIN)
	gilded=.54
	for s in [-1.,1.]:
		for j in 5:
			_rect(s*1.023,7.98+.965*j,.059,.969,z+.058,BRASS)
		_stick(Vector2(.0,7.39),Vector2(s*.918,8.27),.05,z+.089,GOLD)
		_stick(Vector2(.0,12.433),Vector2(s*.918,11.75),.05,z+.089,GOLD)
	var hub:=Vector2(0.,10.14)
	for k in 8:
		var u:=_ray(PI*k*.25)
		var v:=u.orthogonal()
		_tri(hub-v*.139,hub+u*(.97 if k%2==0 else .53),hub+v*.139,z+.092,GOLD if k%2==0 else COIN)
	_arc(0.,hub.y,.677,.035,0.,TAU,z+.11,GOLD,28)
	_disk(0.,hub.y,.182,z+.12,LIGHT)
	for j in [8.069,8.791,11.55,12.00]:_spark(0.,j,.143,z+.11,BRASS)
	panel=0.

func build_face(east:bool)->ArrayMesh:
	face=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	_dialwork()
	_portal()
	_banner(east)
	var result:=face.commit()
	face=null
	return result
