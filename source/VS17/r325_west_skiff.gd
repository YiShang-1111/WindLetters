extends RefCounted
## Local axes: bow -Z, starboard +X. One opaque draw for each completed boat.
const BOW:=Vector3(0.,.574,-2.249)
const TIMBER:=Color("ae7b53")
const HONEY:=Color("ddad72")
const DARK:=Color("664235")
const BRASS:=Color("e0bb72")
const INK:=Color("34404a")
var st:=SurfaceTool.new()
func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	var n:=(c-a).cross(b-a)
	if n.length_squared()<.000000001:return
	st.set_normal(n.normalized())
	st.set_color(col)
	for v in [a,b,c,a,c,d]:st.add_vertex(v)
func _beam(a:Vector3,b:Vector3,w:float,h:float,col:Color)->void:
	var up:=Vector3.UP
	var f:=(b-a).normalized()
	if absf(f.y)>.98:up=Vector3.FORWARD
	var u:=f.cross(up).normalized()*.5*w
	var v:=u.cross(f).normalized()*.5*h
	_face(a-u+v,b-u+v,b+u+v,a+u+v,col.lightened(.095))
	_face(a-u-v,a+u-v,b+u-v,b-u-v,col.darkened(.15))
	_face(a-u+v,a-u-v,b-u-v,b-u+v,col)
	_face(a+u-v,a+u+v,b+u+v,b+u-v,col)
	_face(a-u-v,a-u+v,a+u+v,a+u-v,col)
	_face(b-u+v,b-u-v,b+u-v,b+u+v,col)
func _end()->ArrayMesh:
	st.index()
	return st.commit()
func line_mesh()->ArrayMesh:
	# Local Z is stretched by a moving basis between the two cleats; sag is unscaled.
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector3.ZERO
	for k in 9:
		var t:=(k+1.)/9.
		var b:=Vector3(0.,-.175*sin(PI*t),t)
		_beam(a,b,.042,.042,Color("e5c68c") if k%2 else Color("b5976f"))
		a=b
	return _end()
func _bundle(p:Vector3,red:bool)->void:
	var c:=Color("a96951") if red else Color("527d74")
	_beam(p+Vector3(0.,.137,-.278),p+Vector3(0.,.137,.278),.58,.274,c)
	for s in [-.176,.176]:
		var d:=p+Vector3(s,.139,0.)
		_beam(d+Vector3(0.,0.,-.287),d+Vector3(0.,0.,.287),.039,.293,Color("ecd29f"))
	_beam(p+Vector3(-.301,.145,.036),p+Vector3(.301,.145,.036),.042,.289,Color("79573c"))
	_beam(p+Vector3(0.,.222,-.305),p+Vector3(0.,.222,-.276),.182,.074,Color("e9ddbb"))
func _gunwale(z:float)->float:
	return .333+.145*pow(absf(z)*.39,2.4)
func hull_mesh(red:bool)->ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame:=Color("a34c3d") if red else Color("3e7970")
	var line:=[Vector2(.028,-2.62),Vector2(.37,-2.11),Vector2(.63,-1.32),Vector2(.76,-.36),Vector2(.74,.55),Vector2(.60,1.42),Vector2(.33,2.14),Vector2(.026,2.55)]
	for j in line.size()-1:
		var a:Vector2=line[j]
		var b:Vector2=line[j+1]
		var y0:=_gunwale(a.y)
		var y1:=_gunwale(b.y)
		# Closed, sloped inner planking; floor remains above water at maximum heave.
		_face(Vector3(-a.x*.706,.068,a.y),Vector3(-b.x*.706,.068,b.y),Vector3(b.x*.706,.068,b.y),Vector3(a.x*.706,.068,a.y),TIMBER.darkened(.18+.068*(j%2)))
		_face(Vector3(-a.x*.52,-.33,a.y),Vector3(a.x*.52,-.33,a.y),Vector3(b.x*.52,-.33,b.y),Vector3(-b.x*.52,-.33,b.y),DARK)
		for s in [-1.,1.]:
			var A:=Vector3(s*a.x,y0,a.y)
			var B:=Vector3(s*b.x,y1,b.y)
			var C:=Vector3(s*b.x*.52,-.33,b.y)
			var D:=Vector3(s*a.x*.52,-.33,a.y)
			var pp:=A
			var qq:=B
			for k in 4:
				var t:float=[.15,.29,.48,1.][k]
				var e:=A.lerp(D,t)
				var f:=B.lerp(C,t)
				_face(pp,qq,f,e,[frame,BRASS,frame.darkened(.24),DARK][k])
				pp=e;qq=f
			var inner_a:=Vector3(s*a.x*.706,.068,a.y)
			var inner_b:=Vector3(s*b.x*.706,.068,b.y)
			var lip_a:=Vector3(s*maxf(.014,a.x-.068),y0,a.y)
			var lip_b:=Vector3(s*maxf(.014,b.x-.068),y1,b.y)
			_face(lip_a,inner_a,inner_b,lip_b,TIMBER.darkened(.126))
			_face(A,lip_a,lip_b,B,TIMBER)
			_beam((A+lip_a)*.5,(B+lip_b)*.5,.089,.064,HONEY)
			if j>0:_beam(inner_a,lip_a,.051,.057,DARK)
	# End posts seal the stem and transom. Two thwarts, stern seat, floor gratings.
	for z in [-2.62,2.55]:
		_beam(Vector3(0.,-.33,z),Vector3(0.,_gunwale(z)+.119,z),.113,.106,TIMBER)
		_beam(Vector3(0.,_gunwale(z)+.08,z),Vector3(0.,_gunwale(z)+.141,z),.124,.12,BRASS)
	for x in [-.235,-.113,.005,.123,.242]:
		_beam(Vector3(x,.089,-1.69),Vector3(x,.089,1.63),.091,.041,TIMBER.lightened(.051))
	for a in [Vector2(.466,-1.29),Vector2(.607,-.05),Vector2(.469,1.32)]:
		var p:=Vector3(0.,.223,a.y)
		for s in [-1.,1.]:
			_beam(p+Vector3(s*a.x*.75,-.144,0.),p+Vector3(s*a.x*.75,0.,0.),.088,.088,DARK)
		_beam(p-Vector3.RIGHT*a.x,p+Vector3.RIGHT*a.x,.287,.065,HONEY)
		_beam(p+Vector3(-a.x,.033,.032),p+Vector3(a.x,.033,.032),.009,.006,DARK)
	_bundle(Vector3(0.,.11,-.695),red)
	# Stowed paddle on the thwarts, wholly inside the sheer line.
	_beam(Vector3(-.37,.288,-1.65),Vector3(-.395,.288,.736),.054,.054,DARK)
	_beam(Vector3(-.395,.288,.736),Vector3(-.306,.288,1.62),.122,.044,HONEY)
	_beam(Vector3(-.392,.288,.91),Vector3(-.375,.288,1.03),.129,.048,frame)
	_beam(Vector3(-.185,.421,BOW.z),Vector3(.185,.421,BOW.z),.209,.055,HONEY)
	_beam(Vector3(0.,.435,BOW.z),BOW,.08,.082,INK)
	_beam(BOW-Vector3.RIGHT*.105,BOW+Vector3.RIGHT*.105,.069,.049,BRASS)
	return _end()
