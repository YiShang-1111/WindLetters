extends "res://r317_shops.gd"
## Original G1 masonry and the G01 causeway remain the masters. The gate gets a
## single local batch: two elevations, the two journals, inlaid arch & threshold.
const LAPIS:=Color("334c76")
const DUSK:=Color("2d3b5b")
const GLASS:=Color("406a83")
const TILE:=Color("458784")
const SEAL:=Color("a7524c")
const STONE:=Color("cfc2a7")
const CHALK:=Color("ebdbbd")
const SAND:=Color("b3a083")
const SHALE:=Color("8e8171")
const VERDIGRIS:=Color("416d70")
const BRONZE:=Color("90613d")
const NIGHT:=Color("273859")
const MILK:=Color("fff1c1")
const SKY:=Color("97d6c8")
var u_start:=0.
var u_center:=Vector3.ZERO

func _v(p:Vector3)->void:
	face.set_uv2(Vector2(u_start+(p-u_center).dot(right),p.y))
	face.add_vertex(p)

func _orient(o:Vector3,n:Vector3)->void:
	offset=o
	near=n
	right=Vector3(n.z,0.,-n.x)
	gilded=0.
	panel=0.

func _gem(x:float,y:float,a:float,b:float,z:float,c:Color)->void:
	var t:=Vector2(x,y+b)
	var l:=Vector2(x-a,y)
	var r:=Vector2(x+a,y)
	var f:=Vector2(x,y-b)
	_tri(t,l,f,z,c)
	_tri(t,r,f,z,c.darkened(.185))

func _light(x:float,y:float,w:float,h:float,z:float,b:int)->void:
	var top:=y+h*.50
	var edge:=w*.5
	var spire:=Vector2(x,top+w*.46)
	# The old reveals (hollow pointed silhouettes) frame the new lead came.
	panel=3.
	gilded=.54 if b%3 else .23
	_rect(x,y,w-.036,h-.04,z,GLASS if b%2 else LAPIS)
	_tri(Vector2(x-edge+.024,top-.025),Vector2(x+edge-.024,top-.025),spire,z+.002,GLASS)
	panel=0.
	gilded=.15
	_rect(x,y+.037,.048,h+.124,z+.016,SAND)
	_rect(x,y+.102,w,.063,z+.019,CHALK)
	for k in [-1.,1.]:
		var end:=Vector2(x+edge*k,top)
		_stick(end,spire,.077,z+.027,CHALK)
		_rect(x+k*(edge+.065),y-.015,.101,h+.081,z+.038,CHALK,.131)
	_rect(x,y-h*.5-.086,w+.342,.151,z+.134,CHALK,.204)
	if w>.55:
		_rect(x,y-h*.5-.23,w+.17,.126,z+.083,SAND,.144)
		_gem(x,top-.195,w*.19,.202,z+.052,BRASS)

func _flag()->void:
	panel=0.
	_rect(0.,16.74,2.92,.107,.187,BRASS,.24)
	for s in [-1.,1.]:
		_disk(1.419*s,16.74,.126,.26,GOLD,10)
		_rect(s*.842,16.583,.113,.322,.238,BRONZE)
	panel=2.
	# Split the cloth into short panels so the breeze bends the whole hem.
	for i in 15:
		var y:=16.62-(i+.5)*.461
		for j in 6:
			_rect((j-2.5)*.395,y,.395,.461,.128,LAPIS if j%5 else DUSK)
		for s in [-1.,1.]:
			_rect(s*1.074,y,.051,.461,.149,BRASS)
			_rect(s*.979,y,.021,.461,.151,GOLD)
	# The pointed hem shares the last six edges. No T-junction when windy.
	for j in 6:
		_tri(Vector2((j-3)*.395,9.705),Vector2((j-2)*.395,9.705),Vector2(0.,8.409),.128,LAPIS)
	gilded=.47
	for s in [-1.,1.]:
		_stick(Vector2(s*1.069,9.732),Vector2(0.,8.565),.055,.156,BRASS)
		for j in 3:_gem(s*.547,15.68-.426*j,.075,.136,.187,NOTE)
	_rect(0.,16.217,2.19,.081,.178,GOLD)
	_arc(0.,13.04,.763,.054,0.,TAU,.173,GOLD,24)
	_arc(0.,13.04,.664,.039,0.,TAU,.189,SKY,22)
	_gem(0.,13.04,.311,1.347,.215,BRASS)
	_gem(0.,13.04,.898,.202,.228,GOLD)
	_gem(0.,13.04,.211,.511,.245,TILE)
	_spark(0.,13.04,.139,.261,MILK)
	for j in 3:_gem(0.,11.28-.716*j,.109,.228,.198,GOLD)
	panel=0.
	gilded=0.

func _towers(yaw:float)->void:
	for sign_x in [-1.,1.]:
		var t:=Vector3.RIGHT*10.6*float(sign_x)
		for j in 16:
			var a:=TAU*(j+.5)/16.+yaw
			var n:=Vector3(cos(a),0.,sin(a))
			var o:=t+n*5.565
			_orient(o,n)
			u_center=o
			u_start=-j*2.211
			panel=1.
			# Apothem 5.541. Join the tangent faces at the original arrises.
			_rect(0.,12.27,2.216,25.72,-.007,STONE)
			panel=0.
			for m in [[3.01,.233,.212,CHALK],[3.203,.124,.109,SHALE],[7.56,.219,.181,SAND],[7.771,.208,.285,CHALK],[7.929,.092,.145,BRONZE],[17.18,.193,.178,CHALK],[20.862,.124,.139,SHALE],[24.918,.185,.225,BRONZE]]:
				_rect(0.,m[0],2.216+float(m[2])*.402,m[1],m[2],m[3],m[2]+.069)
			_light(0.,23.47,.66,2.02,.074,j)
			if absf(n.z)>.975:_flag()
			elif j%2==0 and absf(n.z)>.35:_light(0.,10.8,.42,1.52,.074,j+1)
			if absf(n.z)>.51 and absf(o.x)>7.7:_light(0.,5.23,.44,1.47,.074,j)
			# Projecting corbels bracket each top lamp bay.
			for k in [-1.,1.]:
				_rect(.698*k,25.295,.26,.574,.291,SAND,.344)
				_rect(.698*k,25.475,.313,.287,.468,CHALK,.457)
			if absf(n.z)>.51:
				_rect(0.,21.29,.472,.488,.149,SAND,.19)
				_gem(0.,21.29,.133,.159,.173,BRASS)
	u_start=0.
	u_center=Vector3.ZERO

func _lantern(x:float)->void:
	# Six-sided lamp, warm glass under a verdigris canopy.
	_rect(x,4.95,.385,1.88,4.084,BRONZE,.912)
	_rect(x,5.474,.156,.145,4.884,BRASS,1.18)
	_gem(x,5.373,.108,.245,4.896,BRONZE)
	var p:=_point(Vector2(x,4.626),4.85)
	for k in 8:
		var a:=(k+.5)*TAU/8.
		var b:=(k+1.5)*TAU/8.
		var u:=Vector3(cos(a),0.,sin(a))
		var v:=Vector3(cos(b),0.,sin(b))
		var n:=(u+v).normalized()
		for piece in [[-.82,.063,-.529,.235,BRONZE],[-.529,.235,-.444,.354,BRASS],[-.444,.283,.302,.388,NOTE],[.302,.519,.384,.513,BRASS],[.384,.513,.697,.133,VERDIGRIS],[.697,.156,.853,.048,BRONZE]]:
			var g:Vector3=p+Vector3.UP*float(piece[0])
			var h:Vector3=p+Vector3.UP*float(piece[2])
			var r:float=piece[1]
			var s:float=piece[3]
			if piece[4]==NOTE:
				panel=3.
				gilded=.91
			_polygon(g+u*r,g+v*r,h+v*s,h+u*s,piece[4],n)
			panel=0.
			gilded=.04
		var a1:=p+u*.302-Vector3.UP*.444
		var a2:=p+u*.401+Vector3.UP*.302
		var slat:=(v-u).normalized()*.027
		_polygon(a1-slat,a1+slat,a2+slat,a2-slat,BRONZE,n)
	gilded=0.

func _outer_arch()->void:
	var spring:=Vector2(0.,8.05)
	for j in 25:
		var a:=Vector2.from_angle(PI*(j+.031)/25.)
		var b:=Vector2.from_angle(PI*(j+.969)/25.)
		var r:=6.21 if j==12 else 5.88
		var z:=3.707 if j==12 else 3.601
		_quad(spring+a*4.976,spring+b*4.976,spring+b*r,spring+a*r,z,[CHALK,STONE,Color("e1cfac")][j%3])
		var u:=(a+b).normalized()
		var t:=Vector2(-u.y,u.x)
		var p:=spring+u*5.46
		panel=6.
		gilded=.49
		_quad(p+u*.222,p+t*.145,p-u*.222,p-t*.145,z+.026,BRONZE if j%2 else VERDIGRIS)
		if j%2==0:_spark(p.x,p.y,.112,z+.043,GOLD)
		panel=0.
		gilded=.0
	for band in [[5.106,.092,BRONZE],[5.217,.102,VERDIGRIS],[5.853,.079,BRASS],[5.974,.107,SHALE],[6.046,.074,CHALK]]:
		_arc(0.,8.05,band[0],band[1],0.,PI,3.644,band[2],50)
	for s in [-1.,1.]:
		var x:float=s*5.537
		_rect(x,4.205,.585,5.781,3.684,SAND,.141)
		_rect(x,4.412,.319,5.018,3.704,CHALK,.049)
		for y in [1.468,7.502,7.83,8.145]:
			_rect(x,y,1.122,.206,3.834,CHALK,.423)
			_rect(x,y-.119,1.084,.068,3.794,SHALE,.417)
		_gem(x,4.443,.287,.641,3.745,BRONZE)
		_gem(x,4.443,.183,.434,3.771,VERDIGRIS)
		_lantern(s*6.571)
		# Relief of a winged star on each arch spandrel.
		var a:float=s*5.129
		_disk(a,12.81,.674,3.565,SAND,20)
		_disk(a,12.81,.556,3.579,GLASS,20)
		_arc(a,12.81,.534,.046,0.,TAU,3.631,BRASS,20)
		_spark(a,12.81,.469,3.664,GOLD)
	for j in range(-3,4):_light(1.56*j,16.38,.74,1.77,3.523-offset.z,j)
	_rect(0.,14.97,12.12,.098,3.667,BRASS,.164)
	_rect(0.,14.29,6.048,1.475,3.81,BRONZE,.44)
	_rect(0.,14.29,5.922,1.327,3.843,BRASS,.105)
	_rect(0.,14.29,5.764,1.172,3.867,LAPIS,.094)
	for s in [-1.,1.]:
		for j in 4:
			var base:=Vector2(2.881*s,13.813+j*.276)
			var length:=1.29+.53*j
			_quad(base,base+Vector2(.208*s,.264),base+Vector2(length*s,.553),base+Vector2((length-.192)*s,.275),3.922,BRASS if j%2==0 else GOLD)
		_gem(2.919*s,14.285,.253,.534,3.937,BRONZE)
		_gem(2.919*s,14.285,.177,.434,3.964,SKY)

func _mural(home:bool)->void:
	panel=1.
	_rect(0.,4.564,6.797,7.,.004,SAND)
	panel=0.
	for h in [1.46,5.785,7.748]:
		_rect(0.,h,6.8,.211,.008,SHALE)
		_rect(0.,h+.145,6.8,.095,.011,CHALK)
	_rect(0.,3.759,5.471,3.233,.009,VERDIGRIS)
	_rect(0.,3.759,5.294,3.092,.012,NOTE)
	panel=4.
	gilded=.37
	_rect(0.,3.759,5.146,2.935,.014,LAPIS if home else GLASS)
	panel=0.
	_disk(-1.262,4.319,.493,.0155,GOLD if home else LIGHT,32)
	for k in 28:
		var x:=2.404*sin(k*37.777)
		var y:=4.443+.701*cos(k*32.79)
		if Vector2(x+1.262,y-4.319).length()>.597:_spark(x,y,.037+.025*(k%3),.016,SKY if k%3==0 else MILK)
	for i in 13:
		var x:float=(i-6)*.393
		var h:=.552+.306*sin(i*2.89)
		_tri(Vector2(x-.203,2.833),Vector2(x,2.833+h),Vector2(x+.205,2.833),.017,TILE)
	if home:
		for i in range(-3,4):
			var x:float=i*.48
			var h:=1.352-absf(x)*.46+(0. if i%2 else .211)
			_rect(x,2.946+h*.5,.465,h,.018,NOTE if i%2 else CHALK)
			_tri(Vector2(x-.245,2.944+h),Vector2(x,3.34+h),Vector2(x+.245,2.944+h),.019,SEAL if i%2 else GOLD)
			for t in [-1.,1.]:_rect(x+t*.091,2.806+h,.081,.212,.020,GLASS)
			if i==0:_spark(0.,5.,.152,.022,GOLD)
	else:
		_quad(Vector2(-1.334,3.182),Vector2(1.464,3.182),Vector2(.774,2.799),Vector2(-.985,2.799),.019,BRONZE)
		_rect(0.,3.982,.064,1.704,.021,GOLD)
		_tri(Vector2(.083,4.72),Vector2(.083,3.309),Vector2(1.225,3.309),.022,CHALK)
		_tri(Vector2(-.128,4.473),Vector2(-.128,3.373),Vector2(-1.055,3.373),.022,LIGHT)
		_tri(Vector2(.05,4.83),Vector2(.05,4.58),Vector2(.621,4.708),.022,SEAL)
	_rect(0.,2.592,5.144,.536,.021,VERDIGRIS)
	panel=6.
	gilded=.66
	for j in 32:
		var x:float=-2.533+.158*j
		_stick(Vector2(x,2.632+.058*sin(x*7.)),Vector2(x+.16,2.632+.058*sin((x+.16)*7.)),.045,.023,SKY)
	for s in [-1.,1.]:
		var x:float=s*3.036
		_rect(x,4.509,.067,6.63,.012,DUSK)
		_rect(x,4.509,.04,6.63,.015,BRASS)
		for j in 5:_gem(x,2.+1.25*j,.125,.286,.019,MILK)
	_rect(0.,6.86,6.79,.916,.009,NIGHT)
	for j in 15:
		var x:=.438*(j-7)
		_gem(x,6.86,.172,.362,.015,TILE)
		_spark(x,6.86,.144 if j%2 else .076,.021,LIGHT)
	gilded=0.
	panel=0.

func _vault()->void:
	# Exact 25 original facets. Chords stay parallel to the matching arch.
	for j in 25:
		var a:=(j+.5)*PI/25.
		var axis:=Vector3(cos(a),sin(a),0.)
		var tangent:=Vector3(-sin(a),cos(a),0.)
		var o:=Vector3.UP*8.05+axis*(4.975*cos(PI/50.)-.006)
		panel=4.
		gilded=.12
		var w:=4.975*sin(PI/50.)
		for k in 7:
			var z:float=(k-3)*.959
			var c:=o+Vector3.BACK*z
			var u:=tangent*(w-.011)
			var t:=Vector3.BACK*.466
			var color:=LAPIS if (j+k)%2 else NIGHT
			if absi(k-3)==3:color=VERDIGRIS
			_polygon(c+t-u,c+t+u,c-t+u,c-t-u,color,-axis)
			if j%2==k%2 or k==3:
				panel=6.
				gilded=.77
				var h:=c-axis*.01
				var l:=u*.498 if k==3 else u*.34
				var b:=t*.682 if k==3 else t*.377
				_polygon(h-l,h+b,h+l,h-b,GOLD,-axis)
				panel=4.
				gilded=.12
		for z in [-3.315,-2.415,-.466,.466,2.415,3.315]:
			var p:Vector3=o+Vector3.BACK*z-axis*.011
			var t:=tangent*w
			var d:=Vector3.BACK*.049
			_polygon(p-t+d,p+t+d,p+t-d,p-t-d,BRASS,-axis)
	panel=0.
	gilded=0.

func _threshold(h:float)->void:
	panel=7.
	gilded=.83
	for s in [-1.,1.]:
		var x:float=s*3.511
		for k in 9:
			var p:=Vector3(x,h+.012,(k-4)*.86)
			var d:=Vector3.BACK*.399
			var w:=Vector3.RIGHT*.163
			_polygon(p+w+d,p-w+d,p-w-d,p+w-d,VERDIGRIS,Vector3.UP)
			p.y+=.004
			_polygon(p+w*.84,p+d*.851,p-w*.84,p-d*.851,GOLD,Vector3.UP)
		for j in [-1.,1.]:
			var p:=Vector3(x+j*.246,h+.013,0.)
			var d:=Vector3.BACK*3.873
			var w:=Vector3.RIGHT*.032
			_polygon(p+w+d,p-w+d,p-w-d,p+w-d,BRASS,Vector3.UP)
	gilded=0.
	panel=0.

func compose(yaw:float,deck:float)->ArrayMesh:
	face=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	_towers(yaw)
	for side in [1.,-1.]:
		_orient(Vector3.BACK*(1.8 if side>0. else 0.),Vector3.BACK*float(side))
		_outer_arch()
		_orient(Vector3.RIGHT*4.975*float(side),Vector3.LEFT*float(side))
		_mural(side>0.)
	_vault()
	_threshold(deck)
	return face.commit()
