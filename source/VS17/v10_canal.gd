extends Node3D
## Greyglass Estuary · a working harbour, a civic arcade and a stepped landing.
## Coordinates below are metres from the central bridge; +Z is the south bank.
## Quay walls, bridges and stairs all share their extents with the floor sampler.
const ORIGIN := Vector3(1160.,7.50,155.)
const LOW := -1.0e6
const MAX_X := 133.
const MIN_X := -128.
const QUAY := .05
const WALK := .09
const WALL := 9.
const DOCK := -6.52
const TREADS := 25
const PITCH := .80
const FIRST := 90.
const END := FIRST+PITCH*TREADS
const SPANS := [Vector2(-80,3.95),Vector2(0,4.70),Vector2(80,3.35)]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const LIMESTONE := Color("d7cbab")
const CREAM := Color("f2e5cb")
const ASH := Color("838184")
const DARK := Color("423c45")
const BRASS := Color("e5b560")
const BEAM := Color("68453d")
const PINE := Color("3f6e60")
const BRICK := Color("a95442")
const TEAL := Color("458a8b")
const BLUE := Color("4d5980")
const VIOLET := Color("755980")
const MOSS := Color("729345")
const IVY := Color("42704c")
const RUIN_LIGHT := Color("c9c1a8")
const RUIN_MID := Color("a9a999")
const RUIN_SHADE := Color("7d817c")
const MARBLE := Color("f1e7d5")
const AZURE := Color("78dae0")
enum { PLAIN, STONE, PLASTER, SHINGLE, TIMBER, LEAF, GLASS, WATER, GILT, ENSIGN, MOSAIC, CLOUD, CLIFF }


const SALMON := Color("ba7056")
const CANVAS := Color("f1e6c5")
const SLATE := Color("455873")
const VERDIGRIS := Color("31717c")
const CEDAR := Color("714d40")
const WINE := Color("994442")
const HONEY := Color("dda151")
const GLAZE := Color("50758a")
const CURB := Color("988f84")
const BASALT := Color("566070")
var _center := ORIGIN
var _rng := RandomNumberGenerator.new()
var _material: ShaderMaterial
var _batch: Panels
var _solids := {}
var tri_count := 0
var site_counts := {}
var _built := false

class Panels:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	# Use clockwise front faces as required by Godot. Both sides render;
	# interior arch stones also shade on their inward-facing soffits.
	func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,paint: int) -> void:
		var n := (b-a).cross(d-a).normalized()
		if n == Vector3.ZERO:
			return
		var k := points.size()
		col.a = float(paint)/15.
		points.append(a)
		points.append(b)
		points.append(c)
		normals.append(n)
		normals.append(n)
		normals.append(n)
		colors.append(col)
		colors.append(col)
		colors.append(col)
		uv.append(Vector2.ZERO)
		uv.append(Vector2.RIGHT)
		uv.append(Vector2.ONE)
		ix.append(k)
		ix.append(k+2)
		ix.append(k+1)
		if d != c:
			points.append(d)
			normals.append(n)
			colors.append(col)
			uv.append(Vector2.DOWN)
			ix.append(k)
			ix.append(k+3)
			ix.append(k+2)
	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_INDEX] = ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return m

func _flush(label: String,reach: float) -> void:
	if _batch.ix.is_empty(): return
	var view := MeshInstance3D.new()
	view.name = label
	view.position = _center
	view.mesh = _batch.mesh()
	view.material_override = _material
	view.visibility_range_end = reach
	view.visibility_range_end_margin = 25.
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(view)
	site_counts[label] = _batch.ix.size() / 3
	tri_count += _batch.ix.size() / 3
	_batch = Panels.new()

func _solid(bottom: Vector3,rx: float,rz: float,height: float,round_shape := false,right := X) -> void:
	var w := bottom+_center
	var size := Vector2(rx+.26,rz+.26)
	var bounds := [Vector2(w.x,w.z),size,w.y,w.y+height,round_shape,Vector2(right.x,right.z)]
	var diameter := size.length()
	for i in range(floori((w.x-diameter)/10.),floori((w.x+diameter)/10.)+1):
		for j in range(floori((w.z-diameter)/10.),floori((w.z+diameter)/10.)+1):
			var k := Vector2i(i,j)
			if not _solids.has(k): _solids[k]=[]
			_solids[k].append(bounds)

func _blocked_by_shape(x: float,z: float,y: float) -> bool:
	var key := Vector2i(floori(x/10.),floori(z/10.))
	if not _solids.has(key): return false
	var p := Vector2(x,z)
	for b in _solids[key]:
		if y>b[3] or y+1.5<b[2]: continue
		var d: Vector2 = p-b[0]
		var half: Vector2 = b[1]
		if b[4]:
			if d.length_squared()<half.x*half.x: return true
		elif absf(d.dot(b[5]))<half.x and absf(d.cross(b[5]))<half.y:
			return true
	return false

func _rad(a:float,r:=1.) -> Vector3:
	return Vector3(sin(a)*r,0.,cos(a)*r)

func _jitter(r: float) -> float:
	return _rng.randf_range(-r,r)

func _tone(c: Color,k:=.085) -> Color:
	return c*(1.+_jitter(k))

func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:Color,style:=PLAIN) -> void:
	_batch.face(a,b,c,d,t,style)

func _t(a:Vector3,b:Vector3,c:Vector3,t:Color,style:=PLAIN) -> void:
	_batch.face(a,b,c,c,t,style)

func _block(p:Vector3,a:Vector3,b:Vector3,c:Vector3,t:Color,style:=PLAIN) -> void:
	_q(p-a-b+c,p+a-b+c,p+a+b+c,p-a+b+c,t,style)
	_q(p+a-b-c,p-a-b-c,p-a+b-c,p+a+b-c,t,style)
	_q(p+a-b+c,p+a-b-c,p+a+b-c,p+a+b+c,t,style)
	_q(p-a-b-c,p-a-b+c,p-a+b+c,p-a+b-c,t,style)
	_q(p-a+b+c,p+a+b+c,p+a+b-c,p-a+b-c,t,style)
	_q(p-a-b-c,p+a-b-c,p+a-b+c,p-a-b+c,t,style)

func _box(p:Vector3,w:float,h:float,d:float,c:Color,style:=PLAIN,right:=X) -> void:
	_block(p,right*w*.5,Y*h*.5,right.cross(Y)*d*.5,c,style)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,style:=PLAIN,depth:=-1.) -> void:
	var v := (b-a).normalized()
	var side := v.cross(Y if absf(v.y)<.998 else Z).normalized()
	var normal := side.cross(v).normalized()
	_block((a+b)*.5,side*w*.5,(b-a)*.5,normal*(depth if depth>0. else w)*.5,c,style)

func _pole(a:Vector3,b:Vector3,r:float,s:float,c:Color,n:=8,style:=PLAIN,caps:=true) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Z if absf(axis.y)>.998 else Y).normalized()
	var z := x.cross(axis)
	var prev := z
	for i in range(1,n+1):
		var angle := TAU*i/n
		var d := x*sin(angle)+z*cos(angle)
		var l := a+prev*r
		var j := a+d*r
		if s<.0001:
			_t(l,j,b,c,style)
		else:
			_q(l,j,b+d*s,b+prev*s,c,style)
			if caps: _t(b,b+prev*s,b+d*s,c,style)
		if caps: _t(a,j,l,c,style)
		prev=d

func _disc(p:Vector3,r:float,c:Color,n:=24,style:=PLAIN) -> void:
	for i in n: _t(p,p+_rad(TAU*i/n,r),p+_rad(TAU*(i+1)/n,r),c,style)

func _band(p:Vector3,r:float,R:float,a:float,b:float,c:Color,style:=PLAIN) -> void:
	_q(p+_rad(a,r),p+_rad(a,R),p+_rad(b,R),p+_rad(b,r),c,style)

func _annulus(p:Vector3,r:float,R:float,c:Color,n:=48,style:=PLAIN) -> void:
	for i in n: _band(p,r,R,TAU*i/n,TAU*(i+1)/n,c,style)

func _clump(p:Vector3,size:Vector3,t:Color,style:=LEAF,n:=8) -> void:
	# Three uneven contour lines break the sphere silhouette. Bright crown
	# planes, deep blue undersides, and the shader's flecks form leaf masses.
	var phase := _jitter(PI)
	var top := p+size*Vector3(.15,1.,-.1)
	var base := p-size*Vector3(.1,.8,.15)
	var rim := PackedVector3Array()
	var crown := PackedVector3Array()
	for j in n:
		var v := _rad(phase+j*TAU/n,1.+_jitter(.18))
		rim.append(p+(v+Y*_jitter(.18))*size)
		crown.append(p+(v*.77+Y*(.53+_jitter(.18)))*size)
	for j in n:
		var k := (j+1)%n
		_t(base,rim[k],rim[j],t*.7,style)
		_q(rim[j],rim[k],crown[k],crown[j],_tone(t),style)
		_t(top,crown[j],crown[k],_tone(t*1.085),style)

const PAINT := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying vec3 world;
varying vec3 side;
float rnd(vec2 p) {
	vec3 h = fract(vec3(p.xyx)*vec3(.1337,.121,.117));
	h += dot(h,h.yzx+34.29);
	return fract((h.x+h.z)*h.y);
}
float dab(vec2 p) {
	vec2 a=floor(p),b=fract(p); b*=b*(3.-2.*b);
	return mix(mix(rnd(a),rnd(a+vec2(1.,0.)),b.x),mix(rnd(a+vec2(0.,1.)),rnd(a+vec2(1.)),b.x),b.y);
}
float seam(vec2 b,float width) {
	vec2 f=abs(fract(b)-.5);
	vec2 aa=clamp(fwidth(b),vec2(.002),vec2(.2));
	vec2 line=smoothstep(.5-width-aa,.5-width+aa,f);
	return max(line.x,line.y)*(1.-smoothstep(.13,.33,max(aa.x,aa.y)));
}
void vertex() {
	world=VERTEX; side=NORMAL;
}
void fragment() {
	int mode=int(round(COLOR.a*15.));
	vec3 c=COLOR.rgb;
	vec2 uv=abs(side.y)>.71 ? world.xz : vec2(abs(side.x)>abs(side.z)?world.z:world.x,world.y);
	float stain=dab(uv*.75);
	float dry=dab(uv*vec2(5.,9.));
	float glow=.012;
	c*=.915+.10*stain+.067*dry;
	if(mode==1||mode==10) {
		vec2 grid=uv*(mode==1 ? vec2(.94,2.21):vec2(1.44,1.54));
		grid.x+=.5*mod(floor(grid.y),2.);
		c*=.92+.13*rnd(floor(grid))-.17*seam(grid,.022);
	} else if(mode==2) {
		c*=.92+.08*stain+.055*smoothstep(.0,.35,UV.y);
	} else if(mode==3) {
		vec2 grid=vec2(world.z*3.8,world.y*3.2);
		if(abs(side.z)>abs(side.x))grid.x=world.x*3.8;
		grid.x+=.5*mod(floor(grid.y),2.);
		c*=.91+.135*rnd(floor(grid))+.06*fract(grid.y)-.19*seam(grid,.037);
	} else if(mode==4) {
		c*=.87+.22*dab(uv*vec2(.87,16.))+.065*stain-.19*seam(uv*vec2(.28,3.45),.018);
	} else if(mode==5) {
		float cl=dab((world.xz+world.y*.45)*1.48);
		c*=.78+.15*stain+.22*step(.51,cl)+.13*step(.72,dry);
		c+=vec3(.03,.031,.01)*smoothstep(.67,.92,cl);
		glow=.085;
	} else if(mode==6) {
		vec2 grid=UV*vec2(2.,3.);
		c=mix(c*.57,c,UV.y+.12);
		c+=vec3(.17,.18,.18)*smoothstep(.33,.68,fract(UV.y+UV.x*.39));
		c=mix(c,vec3(.23,.19,.16),.97*seam(grid,.036));
		if(max(abs(UV.x-.5),abs(UV.y-.5))>.438)c=vec3(.28,.22,.22);
		glow=.10;
	} else if(mode==7) {
		float flow=dab(vec2(uv.x*2.4,uv.y*.24+TIME*.8));
		c=mix(c,vec3(.97,1.,1.),smoothstep(.61,.91,flow)*.72);
		glow=.21;
	} else if(mode==8) {
		glow=.31;
	} else if(mode==9) {
		float d=abs(UV.x-.5);
		if(d>.425||abs(UV.y-.89)<.025||d+abs(UV.y-.54)*1.9<.21)c=vec3(.99,.81,.48);
		c*=.94+.11*cos(UV.x*12.);
	} else if(mode==11) {
		glow=.31;
	} else if(mode==12) {
		c*=.81+.18*stain+.09*dab(uv*vec2(1.2,.19));
	}
	ALBEDO=OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	EMISSION=ALBEDO*glow;
	ROUGHNESS=.92;
}
"""

func _panel(p:Vector3,right:Vector3,w:float,h:float,c:Color,style:int) -> void:
	var d := right*w*.5
	_q(p-d,p+d,p+d+Y*h,p-d+Y*h,c,style)

func _gable(p:Vector3,right:Vector3,w:float,h:float,d:float,rise:float,wall:Color,roof:Color) -> void:
	var f := right.cross(Y)
	var top := p+Y*h
	var a := right*w*.5
	var b := f*d*.5
	_box(p+Y*(h-.25)*.5,w,h+.25,d,wall,PLASTER,right)
	for side: float in [-1.,1.]:
		var g := top+b*side
		_t(g-a*side,g+a*side,g+Y*rise,wall,PLASTER)
		var end := top+(b+f*.48)*side
		for sign_x: float in [-1.,1.]:
			_bar(end+Y*rise,end+(a+right*.55)*sign_x-Y*.32,.22,BEAM,TIMBER)
		var eave := top+(a+right*.55)*side-Y*.32
		var peak := top+Y*rise
		var ext := b+f*.45
		_q(eave+ext*side,eave-ext*side,peak-ext*side,peak+ext*side,roof,SHINGLE)
		_bar(eave+ext,eave-ext,.22,BEAM,TIMBER)
	_bar(top+Y*rise+b+f*.62,top+Y*rise-b-f*.62,.24,roof*.76)

func _window(p:Vector3,right:Vector3,w:float,h:float,shade:Color) -> void:
	var front := right.cross(Y)
	_panel(p+front*.055,right,w,h,shade,GLASS)
	_box(p+front*.09,right.length()*(w+.19),.12,.27,BEAM,TIMBER,right)
	_box(p+Y*h+front*.09,w+.24,.145,.25,CREAM,PLAIN,right)

func _arch(a:Vector3,b:Vector3,h:float,depth:float,c:Color,n:int) -> void:
	var r := a.distance_to(b)*.5
	var axis := (b-a).normalized()
	var face := axis.cross(Y)*depth*.5
	var center := (a+b)*.5
	var span := r-.38
	var rise := minf(span*.86,h*.56)
	var spring := h-rise-.43
	for j in n:
		var left := PI*j/n
		var right := PI*(j+1)/n
		var x0 := center-axis*span*cos(left)
		var x1 := center-axis*span*cos(right)
		var l := x0+Y*(spring+rise*sin(left))
		var r1 := x1+Y*(spring+rise*sin(right))
		var u := x0+Y*h
		var v := x1+Y*h
		var col := c*(.96 if j%2 else 1.)
		_q(l+face,r1+face,v+face,u+face,col,STONE)
		_q(r1-face,l-face,u-face,v-face,col,STONE)
		_q(l-face,r1-face,r1+face,l+face,col*.81,STONE)
		_q(u+face,v+face,v-face,u-face,col,STONE)
		for s:float in [-1.,1.]:
			var outer := face*1.09*s
			var lp := center-axis*(span+.21)*cos(left)+Y*(spring+(rise+.22)*sin(left))
			var rp := center-axis*(span+.21)*cos(right)+Y*(spring+(rise+.22)*sin(right))
			_q(l+outer,r1+outer,rp+outer,lp+outer,_tone(RUIN_LIGHT,.057),STONE)

func _pennant(top:Vector3,r:Vector3,w:float,h:float,c:Color) -> void:
	var d := r.cross(Y)
	_bar(top-r*.59*w,top+r*.59*w,.086,BRASS)
	var tip := top-Y*h+d*.21
	_q(top-r*w*.5,top+r*w*.5,tip+r*w*.48,tip-r*w*.48,c,ENSIGN)
	_t(tip-r*w*.48,tip+r*w*.48,tip-Y*w*.61,c)

func _vine(at:Vector3,h:float,face:Vector3) -> void:
	var side := Y.cross(face)
	var prev := at
	var n := maxi(5,ceili(h*2.25))
	var phase := _jitter(PI)
	for j in n:
		var t := (j+1.)/n
		var p := at-Y*t*h+side*(.15*sin(phase+t*8.))+face*(.09+.12*sin(t*5.+phase))
		_q(prev-side*.043,prev+side*.043,p+side*.037,p-side*.037,IVY)
		var s := side*(1. if j%2 else -1.)*(1.-.44*t)
		var tip := p+s*.45-Y*.42+face*.04
		var tint := _tone(MOSS if j%3!=2 else IVY,.19)
		_q(p+Y*.12,p+s*.35+face*.15,tip,p-Y*.27+face*.09,tint,LEAF)
		_t(p,tip,tip-s*.48+Y*.08,tint*.82,LEAF)
		prev=p

func _compass(p:Vector3,r:float,ink:Color,light:Color) -> void:
	_disc(p,r,ink,64,MOSAIC)
	for i in 16:
		var a := TAU*i/16.
		var point := p+_rad(a,r*(.87 if i%2==0 else .57))+Y*.02
		var start := p+_rad(a-.19,r*.28)+Y*.02
		var end := p+_rad(a+.19,r*.28)+Y*.02
		_t(start,point,p+Y*.02,light)
		_t(end,point,p+Y*.02,BRASS)
	for f:float in [.31,.72,.95]:
		_annulus(p+Y*.031,r*(f-.021),r*f,BRASS,64,GILT)

func _stair_height(dx:float) -> float:
	var n := clampf(floorf((dx-FIRST)/PITCH)+1.,0.,TREADS)
	return lerpf(QUAY,DOCK,n/TREADS)

func floor_at(x:float,z:float,y:float) -> float:
	var u := x-ORIGIN.x
	var v := z-ORIGIN.z
	if u<MIN_X-.01 or u>MAX_X+.01 or absf(v)>80.: return LOW
	var floor_y := LOW
	if absf(v)>=WALL and absf(v)<=23.5:
		floor_y=QUAY
	if absf(v)<=13.:
		for span:Vector2 in SPANS:
			if absf(u-span.x)<=span.y:
				floor_y=WALK
				break
	if v>=4.65 and v<WALL and u>=FIRST-2.1 and u<=END:
		floor_y=_stair_height(u)
	if u>=END and u<=131.5 and v>=3.6 and v<WALL: floor_y=DOCK
	if absf(u)<21. and (v>=23.45 and v<=48. or v<=-23.45 and v>=-49.):
		floor_y=QUAY
	if u>93. and u<131. and v>=23.4 and v<40.: floor_y=QUAY
	if floor_y==LOW or y<ORIGIN.y+floor_y-.66: return LOW
	return ORIGIN.y+floor_y

func blocked(x:float,z:float,y:float) -> bool:
	var u := x-ORIGIN.x
	var v := z-ORIGIN.z
	var h := y-ORIGIN.y
	if u<MIN_X-4. or u>MAX_X+5. or absf(v)>94.: return false
	if h<-.07 and absf(v)>WALL-.30 and absf(v)<WALL+.3 and u>=MIN_X and u<=MAX_X:
		return true
	if absf(v)<WALL:
		for span:Vector2 in SPANS:
			if absf(u-span.x)>span.y+.28: continue
			# Open barrel vault below each stone deck. Brooms can pass at low tide.
			var underside := -5.92+4.98*sqrt(maxf(0.,1.-(v/8.56)*(v/8.56)))
			if h<-.08 and h+1.62>underside: return true
		if u>=FIRST-.5 and u<=END and v>4.42:
			if h<_stair_height(u)-.36: return true
	return _blocked_by_shape(x,z,y)

func build(_land:Node3D) -> void:
	if _built: return
	_built=true
	_rng.seed=166052
	_material=ShaderMaterial.new()
	_material.shader=Shader.new()
	_material.shader.code=PAINT
	_batch=Panels.new()
	_embankments()
	for i in SPANS.size(): _crossing(SPANS[i],i)
	_landing()
	_flush("Tidewalls and the three spans",930.)
	_exchange()
	_flush("Votive square and customs house",1000.)
	_market()
	_flush("Morning market and the linen arcade",780.)
	_harbour()
	_flush("Blue lantern and outer basin",1080.)
	_quarters()
	_flush("Mews and dockside lanes",820.)
	_berths()
	_flush("Estuary packet boats",620.)
	_batch=null

func _pave(x:float,z:float,w:float,d:float) -> void:
	var c := Vector3(x,QUAY-.12,z)
	_box(c,w,.24,d,Color("c4b9a5"),MOSAIC)

func _fence(a:Vector3,b:Vector3,iron:=true) -> void:
	var t := a.distance_to(b)
	if t<.38: return
	var axis := (b-a).normalized()
	var num := ceili(t/4.6)
	var rail := SLATE if iron else CEDAR
	for i in num+1:
		var p := a.lerp(b,float(i)/num)
		_box(p+Y*.53,.33,1.08,.33,CURB,STONE)
		_box(p+Y*1.10,.43,.14,.43,LIMESTONE,STONE)
	_bar(a+Y*.97,b+Y*.97,.122,rail)
	_bar(a+Y*.48,b+Y*.48,.072,rail)
	_solid((a+b)*.5,t*.5,.17,1.19,false,axis)

func _lamp(p:Vector3,h:=3.55) -> void:
	_solid(p,.23,.23,h+.54,true)
	_pole(p,p+Y*.55,.24,.16,BASALT,6)
	_pole(p+Y*.5,p+Y*h,.102,.067,DARK,6)
	var end := p+Y*h
	_pole(end-Y*.2,end,.125,.33,BRASS,6)
	_pole(end,end+Y*.57,.27,.33,Color("ffd98d"),6,GILT)
	_pole(end+Y*.57,end+Y*.96,.42,.06,SLATE,6)

func _embankments() -> void:
	for sign_z:float in [-1.,1.]:
		# Submerged masonry reaches the terrain slope, including on the last tile.
		var pos := Vector3((MIN_X+MAX_X)*.5,-4.06,sign_z*11.4)
		_box(pos,MAX_X-MIN_X,8.,4.8,Color("827c78"),STONE)
		_pave(pos.x,sign_z*16.25,MAX_X-MIN_X,14.50)
		_box(Vector3(pos.x,-.18,sign_z*9.12),MAX_X-MIN_X,.46,.71,LIMESTONE,STONE)
		_box(Vector3(pos.x,.049,sign_z*10.38),MAX_X-MIN_X,.023,.36,SLATE,STONE)
		_box(Vector3(pos.x,.048,sign_z*21.47),MAX_X-MIN_X,.022,.23,CREAM,STONE)
		for j in 25:
			var p := Vector3(-124.+j*10.5,-7.91,sign_z*8.9)
			_box(p+Y*3.72,1.05,7.45,.82,CURB,STONE)
			_box(p+Y*7.24,1.34,.52,1.08,LIMESTONE,STONE)
		var edge := Vector3(0.,QUAY,sign_z*9.42)
		var last := MIN_X
		for crossing:Vector2 in SPANS:
			var r := crossing.y-.17
			_fence(edge+X*last,edge+X*(crossing.x-r))
			last=crossing.x+r
		if sign_z>0.:
			_fence(edge+X*last,edge+X*87.9)
			_fence(edge+X*91.,edge+X*MAX_X)
		else:
			_fence(edge+X*last,edge+X*MAX_X)
		for x:float in [-123.,-99.,-65.,-44.,-22.,-7.,8.,30.,54.,71.,86.,106.,127.]:
			_lamp(Vector3(x,QUAY,sign_z*10.92),3.04)
	_box(Vector3(MIN_X-.48,-4.,0.),1.,8.,WALL*2.,CURB,STONE)
	_fence(Vector3(MIN_X,QUAY,-WALL),Vector3(MIN_X,QUAY,WALL))
	_solid(Vector3(MIN_X,-8.,0.),.6,WALL,8.)
	_pave(0,35.75,42.,24.5)
	_pave(0,-36.25,42.,25.5)
	_pave(112.,31.75,38.,16.5)
	_compass(Vector3(0,.063,33),6.9,Color("496675"),CREAM)
	_compass(Vector3(112,.068,23),4.2,SLATE,LIMESTONE)

func _crossing(span:Vector2,index:int) -> void:
	var p := X*span.x
	var half := span.y
	# Full arch extruded across the roadway, not a printed silhouette.
	var base := p-Y*7.01
	_arch(base-Z*8.94,base+Z*8.94,6.7,half*2.,Color("918c86"),22)
	_box(p-Y*.118,half*2.,.416,26.,Color("cabda6"),MOSAIC)
	for s:float in [-1.,1.]:
		var a := p+X*s*(half-.18)+Y*WALK
		_box(a-X*s*.58,.155,.025,25.95,GLAZE,STONE)
		for j in 7:
			var q := a+Z*(-9.+3.*j)
			_box(q+Y*.5,.35,1.,.44,LIMESTONE,STONE)
			_box(q+Y*1.06,.45,.12,.54,CREAM,STONE)
		_solid(a,.185,9.12,1.08)
		_box(a+Y*.96,.27,.18,18.3,LIMESTONE,STONE)
		if index==0: _box(a+Y*.48,.24,.83,18.,CURB,STONE)
		else:
			_box(a+Y*.16,.23,.23,17.96,CREAM,STONE)
			for j in 28: _box(a+Z*(j*.63-8.54)+Y*.55,.14,.70,.135,CURB)
		if index!=1: continue
		for sign_z:float in [-1.,1.]:
			var pier := a+Z*sign_z*8.15
			_box(pier+Y*2.95,.87,5.9,1.03,LIMESTONE,STONE)
			_solid(pier,.45,.54,6.4)
			_box(pier+Y*5.59,1.19,.22,1.27,CREAM)
			_pole(pier+Y*5.8,pier+Y*7.56,.91,0.,VERDIGRIS,8,SHINGLE)
			_pennant(pier+Y*5.37+Z*.58*sign_z,X*sign_z,1.,2.65,WINE)
	if index==1:
		for z:float in [-8.15,8.15]:
			var foot := p+Z*z
			_arch(foot-X*(half-.18),foot+X*(half-.18),6.06,.90,LIMESTONE,16)
			_solid(foot+Y*5.54,half,.5,.65)
			for s:float in [-1.,1.]:
				_solid(foot+X*(half-1.02)*s+Y*4.08,.60,.5,1.50)
			_box(foot+Y*6.08,2.*half,.21,1.19,BRASS)
		for j in 6:
			var t := j/5.
			var mount := p+X*lerpf(-3.53,3.53,t)+Y*(4.05+1.48*sin(PI*t))
			_bar(mount-Z*8.,mount+Z*8.,.056,SLATE)
			for side:float in [-1.,1.]:
				var tip := mount+Z*side*4.
				_t(tip-Z*.44,tip+Z*.44,tip-Y*.70,HONEY if j%2 else SALMON)

func _landing() -> void:
	# The wooden quay actually connects to the upper promenade; unbroken
	# rails catch both sides of the stairs except at the turn-in and landing.
	var p := Vector3(FIRST-1.05,QUAY,6.825)
	_box(p-Y*.17,2.1,.34,4.35,CEDAR,TIMBER)
	_fence(p-X*.96-Z*2.06,p-X*.96+Z*2.06,false)
	var step_h := (QUAY-DOCK)/TREADS
	for j in TREADS:
		var a := FIRST+PITCH*j
		var rise := _stair_height(a+.1)
		var k := Vector3(a+PITCH*.5,rise,6.825)
		_box(k-Y*(step_h*.51+.13),PITCH,step_h+.26,4.35,CEDAR,TIMBER)
		_box(k-Y*.04,PITCH-.015,.081,4.38,Color("a87550"),TIMBER)
		if j%4==0:
			_box(k-Y*(4.53+rise*.5),.31,9.+rise,4.,BASALT,STONE)
		var foot := Vector3(a+PITCH*.5,rise,4.76)
		_solid(foot,PITCH*.5,.1,1.04)
		if j%3==0: _box(foot+Y*.52,.13,1.1,.14,CEDAR,TIMBER)
	for j in 2:
		var z := 4.76 if j==0 else 8.82
		var a := Vector3(FIRST,QUAY+.93,z)
		var b := Vector3(END,DOCK+.93,z)
		_bar(a,b,.15,BEAM,TIMBER)
		_bar(a-Y*1.24,b-Y*1.24,.23,BEAM,TIMBER)
	_fence(Vector3(FIRST-2.,QUAY,4.76),Vector3(FIRST,QUAY,4.76),false)
	_box(Vector3(120.75,DOCK-.22,6.30),21.5,.44,5.40,Color("9f7256"),TIMBER)
	for j in 30:
		_box(Vector3(110.36+j*.716,DOCK-.12,6.30),.685,.25,5.4,_tone(Color("ac825e"),.09),TIMBER)
	for j in 6:
		var stem := Vector3(111.+j*4.,DOCK,3.79)
		_pole(stem-Y*1.6,stem+Y*.63,.216,.20,BEAM,8,TIMBER)
		_pole(stem+Y*.37,stem+Y*.48,.235,.235,BRASS)
		_solid(stem,.215,.215,.65)
	_fence(Vector3(131.34,DOCK,3.72),Vector3(131.34,DOCK,8.8),false)

func _pane(p:Vector3,r:Vector3,w:float,h:float,colour:Color,ornate:=false) -> void:
	var f := r.cross(Y)
	var face := p+f*.049
	var half := r*(w*.5+.055)
	_panel(face,r,w,h,colour,GLASS)
	_box(face+f*.046,w+.36,.135,.34,LIMESTONE,STONE,r)
	for s:float in [-1.,1.]:
		_box(face+half*s+Y*h*.5,.135,h,.198,LIMESTONE,STONE,r)
	if not ornate:
		_box(face+Y*h,w+.24,.154,.195,CREAM,STONE,r)
		return
	var c := face+Y*h
	var a := c+r*w*.5
	for i in 7:
		var angle := PI*float(i+1)/7.
		var b := c+(r*cos(angle)+Y*sin(angle))*(w*.5)
		_t(c,b,a,colour*.73)
		_bar(a+f*.01,b+f*.01,.145,CREAM,STONE)
		a=b
	_box(c,w+.35,.096,.205,LIMESTONE,STONE,r)

func _hip(p:Vector3,w:float,d:float,rise:float,c:Color) -> void:
	var a := X*(w*.5+.57)
	var b := Z*(d*.5+.53)
	var ridge := X*maxf(.31,w*.5-d*.32)
	var high := p+Y*rise
	for s:float in [-1.,1.]:
		_q(p-a*s+b*s,p+a*s+b*s,high+ridge*s,high-ridge*s,c,SHINGLE)
		_t(p+a*s+b*s,p+a*s-b*s,high+ridge*s,c*.92,SHINGLE)
		_bar(high+ridge*s,p+a*s+b*s,.14,CURB)
		_bar(high+ridge*s,p+a*s-b*s,.14,CURB)
	_bar(high-ridge,high+ridge,.215,c*.68)

func _blockhouse(p:Vector3,w:float,d:float,floors:int,skin:Color,roof:Color,kind:int) -> void:
	# Different structural bays for ship chandlers, lodgings and counting houses.
	var storey := 3.43 if kind!=3 else 4.22
	var h := .47+storey*floors
	var peak := p+Y*h
	var face_sign := 1. if p.z<0. else -1.
	var rise := minf(w*.33,4.85) if kind==0 or kind==3 else (3.25 if kind==1 else .75)
	if kind==0 or kind==3:
		_gable(p,X,w,h,d,rise,skin,roof)
	else:
		_box(p+Y*(h*.5-.1),w,h+.2,d,skin,PLASTER)
		if kind==1: _hip(peak,w,d,rise,roof)
		else:
			_box(peak+Y*.125,w+.25,.3,d+.25,CURB,STONE)
			for side:float in [-1.,1.]:
				_box(peak+Y*.48+Z*(d*.5)*side,w,.75,.29,CREAM,STONE)
				_box(peak+Y*.48+X*(w*.5)*side,.3,.75,d,CREAM,STONE)
	_solid(p,w*.5,d*.5,h+rise*.78)
	_box(p+Y*.48,w+.17,.98,d+.15,CURB,STONE)
	_box(peak-Y*.31,w+.39,.24,d+.41,LIMESTONE,STONE)
	for j in range(1,floors):
		_box(p+Y*(storey*j+.32),w+.28,.186,d+.28,LIMESTONE,STONE)
	for s:float in [-1.,1.]:
		for v:float in [-1.,1.]:
			_box(p+X*(w*.5-.2)*s+Z*(d*.5-.2)*v+Y*h*.49,.63,h*.98,.63,LIMESTONE,STONE)
	var facades := [X*face_sign,X*-face_sign,Z,-Z]
	for k in 4:
		var r:Vector3=facades[k]
		var f := r.cross(Y)
		var span := w if k<2 else d
		var at := p+f*(d if k<2 else w)*.5
		var bays := maxi(2,roundi((span-.68)/(3.77 if kind==3 else 3.16)))
		var pitch := (span-.85)/bays
		for j in bays:
			var window := at+r*((j+.5-bays*.5)*pitch)
			for level in floors:
				var origin := window+Y*storey*level
				if k==0 and level==0 and (j==floori(bays*.5) or kind==3):
					var drive := kind==3
					var broad := pitch*.88 if drive else 1.67
					var high := 3.58 if drive else 2.79
					_panel(origin+f*.111,r,broad,high,CEDAR,TIMBER)
					_box(origin+f*.18+Y*high,broad+.39,.23,.39,LIMESTONE,STONE,r)
					_box(origin+f*.14+Y*high*.52,.106,high,.123,BRASS,TIMBER,r)
					if drive:
						_bar(origin-r*broad*.45+f*.154+Y*.26,origin+r*broad*.45+f*.154+Y*3.21,.157,BEAM,TIMBER)
					continue
				var o := origin+Y*(1.08 if level==0 else .86)
				if level==0: o+=f*.06
				if k==0:
					_pane(o,r,minf(1.56,pitch*.51),1.66 if level else 1.74,GLAZE,kind==2 or (level==floors-1 and kind==1))
				else:
					_window(o,r,pitch*.43,1.64,GLAZE)
			if k==0 and j%3==0 and floors>1 and kind!=3:
				var floor_p := window+Y*(storey+.65)
				_box(floor_p+f*.45,pitch*.84,.20,1.12,CURB,STONE,r)
				_box(floor_p+Y*.97+f*.91,pitch*.83,.11,.105,SLATE,PLAIN,r)
				for k2 in 6:
					_box(floor_p+Y*.46+f*.91+r*pitch*(k2-2.5)*.157,.063,.91,.069,SLATE)
		if kind==0 and k<2:
			_pane(at+Y*(h+.18),r,1.04,1.25,GLAZE)
		if kind==3 and k==0:
			var boom := at+Y*(h+1.12)
			_bar(boom,boom+f*2.83,.22,BEAM,TIMBER)
			_bar(boom-Y*1.55,boom+f*1.86,.19,BEAM,TIMBER)
			_pole(boom+f*2.48,boom+f*2.48-Y*2.10,.047,.047,DARK,5)
	if kind!=2:
		var flue := peak+Vector3(w*.24,rise*.72,d*.19)
		_box(flue,1.12,4.6,.93,skin*.87,STONE)
		_box(flue+Y*2.3,1.34,.24,1.15,LIMESTONE,STONE)

func _arcade(a:Vector3,b:Vector3,bays:int,h:float) -> void:
	var axis := (b-a).normalized()
	for k in bays+1:
		var p := a.lerp(b,float(k)/bays)
		_box(p+Y*h*.5,.91,h,.91,LIMESTONE,STONE)
		_box(p+Y*.44,1.28,.88,1.28,CURB,STONE)
		_box(p+Y*h*.58,1.21,.31,1.18,CREAM,STONE)
		_solid(p,.48,.48,h)
		if k>0: _arch(a.lerp(b,float(k-1)/bays),p,h,.87,Color("c3b6a0"),11)
	_bar(a+Y*h,b+Y*h,1.24,CREAM,STONE,.29)
	_solid((a+b)*.5+Y*(h-1.45),a.distance_to(b)*.5,.52,1.61,false,axis)

func _cupola(p:Vector3,r:float,c:Color) -> void:
	_pole(p,p+Y*r*.35,r*.97,r,CREAM,16,STONE)
	for j in 7:
		var a:=PI*.5*j/7.
		var b:=PI*.5*(j+1.)/7.
		var foot:=p+Y*r*(.35+sin(a)*.91)
		var crest:=p+Y*r*(.35+sin(b)*.91)
		_pole(foot,crest,r*cos(a),maxf(r*cos(b),.02),c,16,SHINGLE,false)
		for k in 8:
			var axis := _rad(k*PI*.25)
			_bar(foot+axis*r*cos(a),crest+axis*r*cos(b),.11,BRASS,GILT)
	_pole(p+Y*r*1.26,p+Y*(r*1.26+1.67),.37,.024,BRASS,8,GILT)

func _clock(p:Vector3,r:Vector3,w:float) -> void:
	var f := r.cross(Y)
	_pole(p,p+f*.19,w,w,SLATE,32)
	p+=f*.19
	_pole(p,p+f*.13,w*.88,w*.88,Color("f1d49c"),32,GILT)
	p+=f*.148
	for j in 12:
		var ray := r*sin(TAU*j/12.)+Y*cos(TAU*j/12.)
		_bar(p+ray*w*.60,p+ray*w*.79,.098,DARK)
	_bar(p,p+r*w*.53+Y*w*.38,.137,DARK)
	_bar(p,p-r*w*.4+Y*w*.26,.141,DARK)

func _bell(p:Vector3,h:float) -> void:
	_box(p+Y*h*.49,9.4,h*.98,9.4,Color("99908a"),STONE)
	_solid(p,4.77,4.77,h+6.)
	for y:float in [1.1,6.1,h-7.,h-.57,h-.05]:
		_box(p+Y*y,10.3,.34,10.3,LIMESTONE,STONE)
	for i in 4:
		var axis := _rad(i*PI*.5)
		var front := axis.cross(Y)
		var at := p+front*4.735
		_box(at+axis*4.4+Y*h*.5,.63,h,.71,LIMESTONE,STONE)
		_clock(at+Y*(h-3.76),axis,2.37)
		for j in 3:
			_pane(at+Y*(8.+j*4.6),axis,1.32,2.26,GLAZE,true)
		_arcade(p+Y*h+front*4.06-axis*4.06,p+Y*h+front*4.06+axis*4.06,2,5.73)
	_pole(p+Y*(h+1.42),p+Y*(h+4.81),1.69,.71,BRASS,12)
	_box(p+Y*(h+5.81),9.7,.37,9.7,LIMESTONE,STONE)
	_cupola(p+Y*(h+5.94),4.93,VERDIGRIS)
	_solid(p+Y*(h+5.3),4.63,4.63,6.42,true)

func _tree(p:Vector3,h:float) -> void:
	_pole(p,p+Y*h*.74,.31,.12,BEAM,8,TIMBER)
	_solid(p,.26,.26,h*.79,true)
	for j in 4:
		var center:=p+Y*h*(.68+.04*j)+_rad(j*1.96,h*.131)
		_clump(center,Vector3(.23,.26,.24)*h,_tone(IVY.lerp(MOSS,float(j)/4.),.07))

func _exchange() -> void:
	# The open arcade faces the main span. Keep the wind rose unobstructed.
	_blockhouse(Vector3(0,0,75.5),30.,14.8,3,Color("dacaaf"),VERDIGRIS,1)
	_cupola(Vector3(0,12.10,75.5),7.81,VERDIGRIS)
	_solid(Vector3(0,11.4,75.5),7.85,7.85,10.,true)
	_arcade(Vector3(-15,0,48),Vector3(15,0,48),5,6.25)
	_box(Vector3(0,6.29,51.),31.,.51,6.42,LIMESTONE,STONE)
	_solid(Vector3(0,6.,51.),15.47,3.21,.62)
	for j in 15: _box(Vector3(-14+j*2.,6.96,48.),.275,1.06,.36,LIMESTONE)
	_box(Vector3(0,7.49,48.),30.,.19,.42,CREAM,STONE)
	_bell(Vector3(-26.,0.,29.4),25.1)
	for i in 2:
		var p := Vector3(17.*(1.-2.*i),0,33.)
		_pole(p,p+Y*.59,2.48,2.39,CURB,16,STONE)
		_tree(p+Y*.56,7.5)
		_solid(p,2.38,2.38,.64,true)
		for z:float in [25.,41.]: _lamp(Vector3(p.x,.05,z))
	_blockhouse(Vector3(30,0,38.),15.3,21.2,4,Color("e0b493"),SLATE,2)
	_arcade(Vector3(20.3,0,25.),Vector3(20.3,0,49.),4,5.66)
	_box(Vector3(21.47,5.7,37.),3.05,.41,24.2,CREAM,STONE)
	_solid(Vector3(21.47,5.43,37.),1.56,12.12,.56)
	for z:float in [30.,37.,43.]:
		_pennant(Vector3(19.79,5.13,z),Z,1.15,2.28,WINE)

func _stall(p:Vector3,w:float,c:Color) -> void:
	_solid(p,w*.5,1.32,3.37)
	for side:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			_box(p+Z*side*1.22+X*end*(w*.5-.22)+Y*1.46,.13,2.9,.13,BEAM,TIMBER)
		for k in 8:
			var a := p+X*(w*(k*.125-.5))
			var b := a+X*(w*.125)
			var dy := Y*3.68
			var down := Z*side*1.76+Y*2.69
			var tint := c if k%2==0 else CANVAS
			_q(a+dy,b+dy,b+down,a+down,tint)
			_q(a+down,b+down,b+down-Y*.27,a+down-Y*.27,tint)
	_box(p+Y*.54,w,.93,1.85,CEDAR,TIMBER)
	for k in 4:
		var spot := p+X*w*(k*.24-.36)+Y*1.08
		_box(spot,w*.222,.25,1.60,Color("ab7d56"),TIMBER)
		_clump(spot+Y*.18,Vector3(w*.102,.24,.61),[HONEY,PINE,IVY,SALMON][k],PLAIN,6)

func _market() -> void:
	_arcade(Vector3(-21.,0.,-49.),Vector3(21.,0.,-49.),7,6.17)
	_arcade(Vector3(-21.,0.,-58.),Vector3(21.,0.,-58.),7,6.17)
	_hip(Vector3(0.,6.22,-53.5),43.,10.45,3.55,SALMON)
	_solid(Vector3(0.,6.07,-53.5),21.5,5.21,3.74)
	for j in 5:
		_stall(Vector3(-17.+j*8.5,0.,-53.5),4.25,[TEAL,HONEY,WINE,TEAL,SALMON][j])
	for i in 2:
		for j in 3:
			_stall(Vector3(14.*(1.-2.*i),.05,-27.-j*7.35),5.48,[TEAL,WINE,HONEY][(j+i)%3])
		_lamp(Vector3(8.5*(1.-2.*i),.05,-27.3))
		_tree(Vector3(17.5*(1.-2.*i),0.,-61.),7.4)
	_blockhouse(Vector3(-28.,0.,-35.),11.8,18.6,4,Color("cab69d"),BRICK,0)
	_blockhouse(Vector3(30.,0.,-37.),15.,22.,3,Color("b3c4bb"),SLATE,1)
	_blockhouse(Vector3(0.,0.,-73.),27.,16.,4,Color("d2bb97"),TEAL,2)

func _harbour() -> void:
	# At the mouth of the channel an octagonal daymark stands opposite
	# the chart room. The round colonnade frames the view back inland.
	var p:=Vector3(116.,0.,-29.)
	_pole(p,p+Y*2.6,8.,7.63,BASALT,16,STONE)
	_pole(p+Y*2.6,p+Y*3.2,7.67,7.96,CREAM,16,STONE)
	_pole(p+Y*3.2,p+Y*23.,5.57,4.14,Color("e1cdac"),12,STONE)
	_solid(p,7.98,7.98,3.25,true)
	_solid(p,5.54,5.54,20.8,true)
	for j in 3:
		var h:=6.82+5.31*j
		var r:=5.39-.38*j
		_pole(p+Y*h,p+Y*(h+1.42),r,r-.10,WINE,12,STONE)
		for k in 6:
			var side:=_rad(k*PI/3.+PI/12.)
			_pane(p+side*(r-.22)+Y*(h+1.81),Y.cross(side),.71,1.35,SLATE)
	var crown:=p+Y*23.
	_pole(crown-Y*1.17,crown,4.33,5.96,SLATE,16,STONE)
	_pole(crown,crown+Y*.66,6.22,6.,CREAM,16,STONE)
	_pole(crown+Y*.67,crown+Y*4.44,2.72,2.72,Color("ffca6e"),12,GILT)
	for j in 12:
		var foot:=crown+_rad(j*TAU/12.,3.19)
		_pole(foot,foot+Y*4.6,.20,.20,DARK,6)
		_bar(foot+Y*1.43,crown+_rad((j+1)*TAU/12.,3.19)+Y*1.43,.108,BRASS)
	_cupola(crown+Y*4.51,4.26,SLATE)
	_solid(crown-Y*2.21,6.23,6.23,3.0,true)
	_solid(crown,4.25,4.25,10.4,true)
	var base:=Vector3(112.,0.,23.)
	for j in 8:
		var a:=.15+j*.372
		var b:=a+.372
		var u:=base+_rad(a-PI*.5,14.65)
		var v:=base+_rad(b-PI*.5,14.65)
		_arcade(u,v,1,5.3)
		_bar(u+Y*5.5,v+Y*5.5,1.56,TEAL,SHINGLE,.33)
		if j%2==0: _vine(u+Y*5.3,2.7,_rad(a-PI*.5))
	for x: float in [97.,126.]:
		_tree(Vector3(x,0.,42.),9.3)
	_blockhouse(Vector3(112.,0.,55.),23.,14.,2,Color("cbb6a0"),VERDIGRIS,1)
	# Open-work swinging derrick with a suspended bronze hook.
	var pivot:=Vector3(96.,0.,-13.5)
	_box(pivot+Y*.78,3.58,1.54,3.58,BASALT,STONE)
	_solid(pivot,1.86,1.86,1.64)
	_pole(pivot+Y*1.45,pivot+Y*11.76,.49,.28,BEAM,10,TIMBER)
	_solid(pivot,.48,.48,11.93,true)
	var tip:=pivot+Vector3(3.,9.5,8.6)
	_bar(pivot+Y*3.86,tip,.37,BEAM,TIMBER)
	_bar(pivot+Y*11.7,tip,.095,SLATE)
	_bar(tip,tip-Y*5.83,.081,DARK)
	_pole(tip-Y*5.43,tip-Y*6.05,.29,.31,BRASS,8,GILT)
	_solid((pivot+tip)*.5-Y*1.1,.31,4.79,6.1,false,Vector3(.944,0,-.33))

func _quarters() -> void:
	# Individually sited blocks. Each group has a different frontage,
	# gable rhythm and sill datum. Leave both quay roads continuously open.
	var blocks := [
		[-117,-34,16,18,2,0],[-100,-37,15,22,3,3],[-64,-34,16,18,2,3],[-45,-34,17,21,3,1],
		[-114,36,20,19,3,1],[-94,32,13,16,3,0],[-63,38,18,24,3,2],[-45,35,13,18,4,0],
		[47,-34,13,18,4,0],[64,-37,16,22,3,3],[94,-35,12,16,2,3],
		[50,35,17,22,3,1],[67,35,12,20,2,0],[91,41,11,16,3,0],
		[-114,-66,21,17,3,3],[-88,-67,17,21,2,0],[-65,-63,18,23,3,2],[-37,-68,19,20,3,1],
		[32,-70,23,20,3,1],[56,-67,15,20,2,0],[73,-67,14,21,3,3],[96,-63,18,19,4,2],[116,-55,15,21,3,0],
		[-114,76,21,11,2,1],[-92,76,14,14,3,2],[-65,76,17,12,3,0],[-41,76,13,12,2,0],
		[29,68,14,19,4,1],[47,69,17,20,3,2],[68,68,15,18,3,0],[88,69,15,20,2,3]
	]
	var colors: Array[Color] = [Color("d8c1a4"),Color("a8b4b7"),Color("e7d7ad"),Color("c58668"),Color("d3c6b8"),Color("b4bea4"),Color("d4ac78")]
	var tiling: Array[Color] = [Color("874437"),SLATE,BRICK,TEAL,Color("604e58"),Color("a14e3d")]
	for j in blocks.size():
		var v:Array=blocks[j]
		_blockhouse(Vector3(v[0],0.,v[1]),v[2],v[3],v[4],_tone(colors[(3*j+j/5)%7],.042),tiling[(j*5+j/4)%6],v[5])
	for q:Vector2 in [Vector2(-90,-51),Vector2(-118,53),Vector2(-34,44),Vector2(-43,-50),Vector2(12,-65),Vector2(66,-52),Vector2(94,24),Vector2(52,53),Vector2(-57,52),Vector2(124,-44)]:
		_tree(Vector3(q.x,0.,q.y),_rng.randf_range(5.5,9.5))
	for x:float in [-109.,-58.,43.,68.,97.]:
		var p:=Vector3(x,.05,-21.51)
		for i in 4:
			var center:=p+Vector3(i%3*1.24,1.04*floorf(i/3.),0.)
			_box(center+Y*.52,1.10,1.04,1.12,Color("986e4e"),TIMBER)
			_bar(center+Vector3(-.50,.03,.58),center+Vector3(.50,1.01,.58),.117,BEAM,TIMBER)
		_solid(p+X*1.25,1.88,.6,2.1)

func _boat(p:Vector3,length_m:float,shade:Color) -> void:
	var old_r:=O
	var old_l:=O
	for i in 13:
		var a:=float(i)/12.
		var x:=length_m*(a-.5)
		var radius:=(.105+.86*pow(sin(a*PI),.53))*length_m*.167
		var point:=p+X*x+Y*(.66+.51*pow(absf(a-.5)*2.,3.))
		var l:=point-Z*radius
		var r:=point+Z*radius
		if i>0:
			_q(old_l,old_r,r,l,Color("b68a67"),TIMBER)
			_q(old_r,old_r-Y*1.36,r-Y*1.36,r,BEAM,TIMBER)
			_q(l,l-Y*1.36,old_l-Y*1.36,old_l,BEAM,TIMBER)
			_bar(old_l,l,.121,CREAM)
			_bar(old_r,r,.121,CREAM)
		old_l=l
		old_r=r
	_solid(p,length_m*.49,length_m*.146,1.13)
	var mast:=p-X*(length_m*.125)
	var h:=length_m*.83
	_pole(mast,mast+Y*h,.125,.081,CEDAR,8,TIMBER)
	_solid(mast,.17,.17,h,true)
	_bar(mast+Y*h*.82-X*1.45,mast+Y*h*.82+X*(length_m*.39),.141,BEAM,TIMBER)
	for k in 10:
		var t:=k*.1
		var a:=mast+Y*h*.82+X*(length_m*.39*t)
		var b:=a+X*length_m*.039
		var a1:=a-Y*(.77+.51*sin(t*PI))+Z*.44
		var b1:=b-Y*(.77+.51*sin((t+.1)*PI))+Z*.44
		_q(a,b,b1,a1,shade if k%4==0 else CANVAS)
	for s:float in [-1.,1.]:
		_bar(p+X*length_m*.47*s+Y*1.04,mast+Y*h*.92,.051,BEAM,TIMBER)
	_solid(mast+X*length_m*.135+Y*(h*.82-1.39),length_m*.27,.52,1.54)

func _berths() -> void:
	_boat(Vector3(-108,-7.5,-4.1),8.2,WINE)
	_boat(Vector3(-39,-7.5,4.7),10.4,TEAL)
	_boat(Vector3(46,-7.5,-4.8),9.6,HONEY)
	_boat(Vector3(119,-7.5,.88),12.5,VERDIGRIS)
