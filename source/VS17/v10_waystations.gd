extends Node3D
## Two vintages. A walled pass, paired wine farms, and three different
## roadside waystations. Painterly mesh helpers shared with V7 Wonders;
## independent batch per region, world-space hash for structural collision.
const PASS := Vector2(972,-748)
const MILL := Vector2(-271,156)
const SHELTER := Vector2(-207,-226)
const CARAVAN := Vector2(309,18)
const CLARET := Color("91445a")
const SAGE := Color("507563")
const GRAPE := Color("75518b")
const STRAW := Color("ddc05e")
const TERRACOTTA := Color("b66244")
const PLANK := Color("8f6043")
const OAK := Color("a87749")
const IRON := Color("565353")
const SNOW := Color("e2ede9")
const GREEN := Color("8da553")
const HONEY := Color("eccf88")
const NONE := -1.0e6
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

var _land: Node3D
var _center := O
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


var _wheel:MeshInstance3D
var _pass_y:=0.

func build(land:Node3D) -> void:
	if _built: return
	_built=true
	_land=land
	_rng.seed=921706
	_material=ShaderMaterial.new()
	_material.shader=Shader.new()
	_material.shader.code=PAINT
	_begin(PASS)
	_pass_y=_center.y
	_border()
	_flush("HarvestPass",800.)
	_hamlets()
	_flush("CellarVillages",615.)
	_terraces()
	_flush("VineyardRows",425.)
	_begin(MILL)
	_watermill()
	_flush("BellwoodMill",415.)
	_begin(SHELTER)
	_wayhouse()
	_flush("FrostWayhouse",405.)
	_begin(CARAVAN)
	_moon_gate()
	_flush("AmberCaravan",465.)
	_batch=null

func _process(dt:float) -> void:
	if is_instance_valid(_wheel): _wheel.rotation.z-=dt*.42

func floor_at(_x:float,_z:float,_y:float) -> float:
	# All paths and corridors are cut at the actual terrain height.
	return NONE

func _begin(p: Vector2,up := 0.) -> void:
	_center = Vector3(p.x,float(_land.height_at(p.x,p.y))+up,p.y)
	_batch = Panels.new()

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

func _ground(x: float,z: float) -> Vector3:
	return Vector3(x,float(_land.height_at(_center.x+x,_center.z+z))-_center.y,z)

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

func blocked(x: float,z: float,y: float) -> bool:
	# The headroom follows the opening; the middle is high enough for a broom.
	if absf(x-PASS.x)<1.81 and absf(z-PASS.y)<7.3 and y<_pass_y+12.6:
		var k:=clampf((z-PASS.y)/6.85,-1.,1.)
		var arch_low:=_pass_y+4.1548+5.8352*sqrt(1.-k*k)
		if y+1.63>arch_low: return true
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
	float glow=.015;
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
		c*=.84+.21*dab(uv*vec2(22.,1.1))+.06*stain;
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
		glow=.18;
	} else if(mode==7) {
		float flow=dab(vec2(uv.x*2.4,uv.y*.24+TIME*.8));
		c=mix(c,vec3(.97,1.,1.),smoothstep(.61,.91,flow)*.72);
		glow=.21;
	} else if(mode==8) {
		glow=.22;
	} else if(mode==9) {
		float d=abs(UV.x-.5);
		if(d>.425||abs(UV.y-.89)<.025||d+abs(UV.y-.54)*1.9<.21)c=vec3(.99,.81,.48);
		c*=.94+.11*cos(UV.x*12.);
	} else if(mode==11) {
		glow=.22;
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

func _flowers(p:Vector3,r:float,n:int,c:Color) -> void:
	for i in n:
		var q := p+_rad(_jitter(PI),r*_rng.randf())
		var peak := q+Y*(.27+_jitter(.09))
		var s := _rad(_jitter(PI),.12)
		_t(q-s,q+s,peak+s*.55,_tone(MOSS),LEAF)
		_t(q,peak*.5+q*.5+s*1.1,peak,IVY,LEAF)
		var d := Y.cross(s)*.74
		_q(peak-s,peak-d+Y*.06,peak+s,peak+d+Y*.04,_tone(c),GILT)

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


func _crest(p:Vector3,r:Vector3,c:Color,k:float) -> void:
	var f:=r.cross(Y)
	_pole(p,p+f*.13,k,k,DARK,12)
	var q:=p+f*.16
	_pole(q,q+f*.034,k*.91,k*.91,c,12)
	q+=f*.058
	# A carved bunch of grapes, lit like brass, not a painted UI decal.
	for row in 3:
		for col in 3-row:
			var center:=q+r*(col-1.+.5*row)*k*.34+Y*(.14-.31*row)*k
			_pole(center,center+f*k*.08,k*.155,k*.13,HONEY,7,GILT)
	_bar(q+Y*k*.26,q+Y*k*.65+r*k*.12,k*.067,BRASS)
	_t(q+Y*k*.34,q+Y*k*.43-r*k*.55,q+Y*k*.64-r*k*.39,CREAM,GILT)

func _hip(p:Vector3,r:Vector3,w:float,d:float,rise:float,tint:Color,ridge:=.46) -> void:
	# Hipped vineyard tiles. The hip and ridge seams have separate raised
	# terracotta half-pipes, with copper glaze on the end caps.
	var f:=r.cross(Y)
	var a:=r*w*.5
	var b:=f*d*.5
	var top:=p+Y*rise
	_box(p-Y*.082,w,.208,d,BEAM,TIMBER,r)
	for s:float in [-1.,1.]:
		var l:=p-a*s+b*s
		var v:=p+a*s+b*s
		var q:=top+a*ridge*s
		_q(l,v,q,top-a*ridge*s,tint,SHINGLE)
		_t(v,v-2.*b*s,q,tint*.91,SHINGLE)
		_bar(v,q,.156,tint*.79)
		_bar(v-2.*b*s,q,.156,tint*.79)
		_bar(l,v,.15,tint)
		_pole(q+Y*.1,q+Y*.41,.15,0.,BRASS,7)
	_bar(top+a*ridge,top-a*ridge,.225,tint*.76)

func _tiled_cap(p:Vector3,r:float,h:float,c:Color) -> void:
	_pole(p,p+Y*(h*.71),r,r*.43,c,12,SHINGLE)
	_pole(p+Y*h*.71,p+Y*h*.78,r*.43,r*.42,BRASS,12)
	_pole(p+Y*h*.78,p+Y*h,r*.42,.12,c,12,SHINGLE)
	_pole(p+Y*h,p+Y*(h+.84),.16,.0,BRASS,6,GILT)

func _border() -> void:
	# An uninterrupted north-south boundary with a 13-m wide opening.
	# Main road enters from the southwest and leaves towards the southeast.
	for s:float in [-1.,1.]:
		var drum:=Z*9.36*s
		_pole(drum-Y*.65,drum+Y*9.4,2.75,2.44,LIMESTONE,12,STONE)
		_pole(drum+Y*9.4,drum+Y*9.92,2.47,2.84,CREAM,12,STONE)
		_pole(drum+Y*9.92,drum+Y*11.57,2.84,2.83,RUIN_MID,12,STONE)
		_tiled_cap(drum+Y*11.55,3.23,3.18,TERRACOTTA)
		_solid(drum-Y*.58,2.7,2.7,14.6,true)
		for j in 12:
			var a:=TAU*(j+.5)/12.
			var n:=_rad(a)
			_panel(drum+n*2.79+Y*10.04,Y.cross(n),.59,1.27,DARK,PLAIN)
			if j%2: _panel(drum+n*2.57+Y*4.32,Y.cross(n),.27,1.81,DARK,PLAIN)
		for j in 7:
			var z:=s*(11.5+5.02*j)
			var center:=Z*(z+2.51*s)
			var base:=_ground(0.,center.z).y
			var high:=maxf(base+4.7,6.8-.23*j)
			var root:=minf(base-2.,-1.)
			_box(center+Y*(root+high)*.5,1.95,high-root,5.03,_tone(LIMESTONE,.033),STONE)
			_box(center+Y*(high+.07),2.14,.28,5.06,RUIN_LIGHT,STONE)
			_solid(center+Y*root,1.,2.53,high-root+.44)
			var pier:=Z*z
			_box(pier+Y*(root+high)*.5,2.52,high-root+.78,.92,ASH,STONE)
			_box(pier+Y*(high+.47),2.67,.23,1.04,CREAM,STONE)
			for k in 3:
				var post:=pier+Z*(k*1.67+.85)*s
				_box(post+Y*(high+.622),1.91,.82,.95,LIMESTONE,STONE)
				_box(post+Y*(high+1.07),1.99,.13,1.08,CREAM)
			if j%2==0:
				for f:float in [-1.,1.]:
					_pennant(center+X*1.17*f+Y*(high-.12),-Z*f,1.35,3.35,CLARET if f<0. else SAGE)
		var terminus:=Z*45.7*s
		_box(terminus+Y*2.9,4.4,8.3,4.4,LIMESTONE,STONE)
		_hip(terminus+Y*7.1,X,5.22,5.22,2.15,TERRACOTTA,.17)
		_solid(terminus-Y*1.25,2.2,2.2,9.64)
	_arch(-Z*7.23,Z*7.23,10.42,3.,LIMESTONE,15)
	_box(Y*10.52,3.7,.35,14.2,CREAM,STONE)
	_hip(Y*10.82,Z,15.,4.36,1.84,TERRACOTTA,.78)
	for s:float in [-1.,1.]:
		var r:Vector3=-Z*s
		var c:=CLARET if s<0. else SAGE
		_crest(X*1.59*s+Y*9.27,r,c,1.31)
		for dir:float in [-1.,1.]:
			_pennant(X*2.86*s+Z*9.32*dir+Y*9.12,r,1.53,4.73,c)
			_lantern(X*2.81*s+Z*7.84*dir+Y*3.45,.46)

func _lantern(p:Vector3,r:float) -> void:
	_pole(p,p+Y*r*1.38,r*.56,r*.69,Color("ffd17f"),6,GILT)
	_pole(p+Y*r*1.38,p+Y*r*1.94,r*.86,.0,IRON,6)
	_pole(p-Y*r*.29,p,r*.14,r*.72,IRON,6)

func _shutter(p:Vector3,r:Vector3,c:Color,blind:bool) -> void:
	var f:=r.cross(Y)
	var w:=1.16
	_panel(p+f*.056,r,w,1.47,Color("7e9096"),GLASS)
	for s:float in [-1.,1.]:
		var at:=p+r*(.275 if blind else .86)*s+f*.098
		_box(at+Y*.73,.53,1.49,.091,c,TIMBER,r)
		_box(at+Y*.24+f*.052,.54,.082,.075,c*.66,TIMBER,r)
		_box(at+Y*1.19+f*.052,.54,.082,.075,c*.66,TIMBER,r)
	_box(p+f*.087,w+.25,.14,.33,CREAM,STONE,r)
	_box(p+Y*1.51+f*.06,w+.22,.14,.21,BEAM,TIMBER,r)

func _house(p:Vector3,r:Vector3,style:int,west:bool) -> void:
	var f:=r.cross(Y)
	var wall:Color=[Color("ebc589"),Color("f2dbad"),Color("d49a70"),Color("f6dcbb"),Color("eab687")][style%5]
	var accent:=_tone(CLARET if west else SAGE)
	var roof:=_tone(TERRACOTTA if west else Color("b77b51"),.126)
	var w:=10.3+_jitter(1.)
	var d:=6.25+_jitter(.66)
	var height:=6.49 if style%3!=1 else 3.96
	var door:=p+f*(d*.5+.016)
	_box(p+Y*(height-1.5)*.5,w,height+1.5,d,wall,PLASTER,r)
	_box(p-Y*.22,w+.23,1.65,d+.23,Color("aa906f"),STONE,r)
	_solid(p-Y*1.5,w*.5,d*.5,height+3.,false,r)
	_hip(p+Y*height,r,w+1.14,d+1.08,1.9+_jitter(.34),roof,.50)
	var chimney:=p-r*(w*.27)+Y*(height+1.32)-f*.67
	_box(chimney,.82,3.26,.90,Color("c89f82"),STONE,r)
	_box(chimney+Y*1.64,1.03,.18,1.13,CREAM,STONE,r)
	_box(chimney+Y*1.90,.62,.45,.62,BRICK,STONE,r)
	for i in 4:
		var right:=r.rotated(Y,PI*.5*i)
		var front:=right.cross(Y)
		var base:=p+front*((d if i%2==0 else w)*.5+.022)
		var span:=w if i%2==0 else d
		for s:float in [-1.,1.]:
			var frame:=base+right*(span*.5-.157)*s
			_box(frame+Y*height*.5,.26,height,.13,LIMESTONE,STONE,right)
			var win:=base+right*span*(.306 if i%2==0 else .233)*s
			_shutter(win+Y*1.01,right,accent,i==2 and s<0.)
			if height>5.:
				_shutter(win+Y*4.12,right,accent,i==3)
		if height>5.:
			_box(base+Y*3.34,span+.17,.19,.24,BEAM,TIMBER,right)
			if i%2==0: _shutter(base+Y*4.12,right,accent,false)
	_box(door+Y*1.18+f*.094,1.67,2.36,.20,BEAM,TIMBER,r)
	for h:float in [.37,1.93]:
		_box(door+Y*h+f*.218,1.68,.135,.072,IRON,PLAIN,r)
	_crest(door+Y*1.42+f*.238,r,accent,.393)
	_lantern(door+r*1.29+Y*1.91+f*.187,.367)
	if style%2==0:
		for i in 4:
			var offset:=r*(i-1.5)*2.59
			var column:=door+offset+f*2.18
			_box(column+Y*1.47,.178,3.04,.18,BEAM,TIMBER,r)
			_bar(column+Y*2.04,column+Y*2.95-f*.87,.112,BEAM,TIMBER)
			_solid(column,.091,.091,3.,true)
		_box(door+f*2.17+Y*2.91,8.71,.187,.21,BEAM,TIMBER,r)
		_q(door-r*4.46+Y*2.86+f*2.47,door+r*4.46+Y*2.86+f*2.47,door+r*4.46+Y*3.64,door-r*4.46+Y*3.64,roof,SHINGLE)
		for j in 4:
			_vine(door+Y*2.99+f*2.51+r*(3.6-j*.57),.77+_jitter(.41),f)
	else:
		# A dyed linen canopy and scalloped tabs above the cellar door.
		for j in 9:
			var a:=door+r*(j-4.5)*.42
			var edge:=a+Y*2.51+f*1.73
			var dye:=CREAM if j%2 else accent
			_q(edge,edge+r*.42,a+r*.42+Y*3.16,a+Y*3.16,dye)
			_t(edge,edge+r*.42,edge+r*.21-Y*.32,dye)
	if style==0:
		var silo:=p+r*5.5-f*2.2
		_pole(silo-Y*1.2,silo+Y*8.22,2.51,2.51,wall,12,STONE)
		_pole(silo+Y*8.22,silo+Y*8.5,2.63,2.7,CREAM,12,STONE)
		_tiled_cap(silo+Y*8.5,2.91,2.63,roof)
		_solid(silo-Y*1.2,2.51,2.51,12.,true)
		for j in 8:
			var n:=_rad(j*TAU/8.)
			_panel(silo+n*2.53+Y*5.62,Y.cross(n),.7,1.67,DARK,GLASS)

func _barrel(p:Vector3,s:float,collide:=true) -> void:
	_pole(p,p+Y*s*.53,.357*s,.417*s,OAK,11,TIMBER,false)
	_pole(p+Y*s*.53,p+Y*s*1.06,.417*s,.357*s,PLANK,11,TIMBER)
	for h:float in [.13,.40,.69,.96]:
		var q:=p+Y*h*s
		var rad:float=(.441-.112*absf(h-.53))*s
		_pole(q-Y*.033*s,q+Y*.033*s,rad,rad,IRON,11,PLAIN,false)
	for j in 8:
		var d:=_rad(TAU*j/8.)
		var mid:=p+d*.419*s+Y*.53*s
		_bar(p+d*.36*s,mid,.016*s,BEAM)
		_bar(mid,p+d*.36*s+Y*1.049*s,.016*s,BEAM)
	_pole(p+Y*1.061*s,p+Y*1.094*s,.347*s,.336*s,OAK,11,TIMBER)
	if collide: _solid(p,.399*s,.399*s,s*1.01,true)

func _press(q:Vector3,c:Color) -> void:
	# A slatted press basket and a continuous hand-turned wooden screw.
	_box(q+Y*.13,3.76,.32,2.58,ASH,STONE)
	_solid(q,1.81,1.26,1.94)
	for s:float in [-1.,1.]:
		_box(q+X*1.58*s+Y*1.84,.31,3.34,.34,BEAM,TIMBER)
		_bar(q+X*s*1.58+Y*2.56,q+X*s*.91+Y*3.26,.15,PLANK,TIMBER)
	_box(q+Y*3.34,4.11,.34,.46,BEAM,TIMBER)
	_box(q+Y*.48,2.55,.21,2.42,OAK,TIMBER)
	for j in 22:
		var d:=_rad(j*TAU/22.)
		_box(q+d*1.05+Y*1.09,.24,1.09,.16,_tone(OAK),TIMBER,Y.cross(d))
	for h:float in [.73,1.41]:
		_pole(q+Y*h,q+Y*(h+.117),1.15,1.15,IRON,22,PLAIN,false)
	_pole(q+Y*1.33,q+Y*1.54,.99,.99,c,18)
	_pole(q+Y*1.58,q+Y*1.79,.92,.92,PLANK,18,TIMBER)
	_pole(q+Y*1.79,q+Y*4.05,.17,.17,BEAM,9)
	for j in 66:
		var v:=q+Y*(1.84+j*.031)
		_bar(v+_rad(j*.78,.173),v+_rad((j+1)*.78,.173)+Y*.031,.047,OAK)
	_bar(q-X*1.16+Y*3.89,q+X*1.16+Y*3.89,.14,IRON)
	_box(q+Y*.39+Z*1.57,.39,.22,1.59,BEAM,TIMBER)
	_pole(q+Z*2.47,q+Z*2.47+Y*.38,.37,.5,PLANK,12,TIMBER)
	_pole(q+Z*2.47+Y*.383,q+Z*2.47+Y*.39,.42,.42,c,12,WATER)

func _fruit(p:Vector3,kind:Color) -> void:
	for row in 3:
		for j in 3-row:
			var q:=p+X*(j-1.+row*.5)*.096-Y*row*.106
			var t:=_tone(kind,.15)
			var a:=q-X*.063
			var b:=q+Z*.066
			var c:=q+X*.063
			var d:=q-Z*.066
			var t1:=q+Y*.069
			var t2:=q-Y*.067
			_t(a,b,t1,t)
			_t(b,c,t1,t)
			_t(c,d,t1,t)
			_t(d,a,t1,t)
			_t(b,a,t2,t*.81)
			_t(c,b,t2,t*.81)
			_t(d,c,t2,t*.81)
			_t(a,d,t2,t*.81)

func _pergola(p:Vector3,dye:Color,fruit:Color) -> void:
	for side:float in [-1.,1.]:
		for v:float in [-1.,1.]:
			var post:=p+Vector3(3.77*side,0.,2.49*v)
			_box(post+Y*1.55,.22,3.3,.22,BEAM,TIMBER)
			_solid(post,.11,.11,3.23,true)
			_bar(post+Y*2.21,post+Y*3.05-X*.94*side,.13,PLANK,TIMBER)
		_box(p+Z*2.49*side+Y*3.12,8.49,.22,.24,BEAM,TIMBER)
	for j in 13:
		var b:=p+X*(j*.67-4.)
		_box(b+Y*3.34,.164,.23,5.71,PLANK,TIMBER)
		_q(b+Y*3.43-Z*2.53,b+Y*3.43+Z*2.53,b+Y*3.43+Z*2.53+X*.63,b+Y*3.43-Z*2.53+X*.63,CREAM if j%2 else dye)
		if j%2==0:
			_clump(b+Z*2.57+Y*3.44,Vector3(1.22,.37,.46),_tone(PINE))
			_vine(b+Z*2.68+Y*3.37,.82+_jitter(.38),Z)
			_fruit(b+Z*2.89+Y*2.94+X*.35,fruit)
	_box(p-Z*1.59+Y*.94,5.3,.14,1.04,OAK,TIMBER)
	for x:float in [-2.32,2.32]:
		_box(p+X*x-Z*1.59+Y*.46,.23,.95,.67,BEAM,TIMBER)
	_solid(p-Z*1.59,2.65,.5,1.)
	for j in 7:
		var q:=p-Z*(1.65+_jitter(.21))+X*(j*.6-1.7)+Y
		var tint:=SAGE if j%3 else CLARET
		_pole(q,q+Y*.44,.152,.16,tint,7)
		_pole(q+Y*.44,q+Y*.57,.16,.071,tint,7)
		_pole(q+Y*.57,q+Y*.72,.071,.071,tint,7)
		_pole(q+Y*.18,q+Y*.31,.17,.17,CREAM,7)

func _hamlets() -> void:
	# Houses face one another across irregular lanes. The east and west
	# roads remain entirely open between the village squares and the arch.
	for s:float in [-1.,1.]:
		var west:=s<0.
		var dye:=CLARET if west else SAGE
		var grapes:=GRAPE if west else STRAW
		var lots:=[Vector2(11,-15.4),Vector2(26,-12.),Vector2(42,1.),Vector2(46,-13.),Vector2(12.8,22.),Vector2(27.,28.),Vector2(43.,33.)]
		for k in lots.size():
			var lot:Vector2=lots[k]
			var axis:=X if k<4 else -X
			var skew:=_jitter(.085)+(s*.237 if k in [2,4,5,6] else 0.)
			var q:=_ground(lot.x*s,lot.y+(1.06 if not west and k%2 else 0.))
			_house(q,axis.rotated(Y,skew),k if west else [1,0,3,2,1,4,5][k],west)
		_press(_ground(13.2*s,-6.12),CLARET if west else Color("c88e36"))
		_pergola(_ground(28.2*s,-1.14),dye,grapes)
		for q:Vector2 in [Vector2(19.1,-7.),Vector2(35.,-10.8),Vector2(6.,16.),Vector2(36.,29.7)]:
			var p:=_ground(q.x*s,q.y)
			_barrel(p,1.08)
			_barrel(p+X*.98*s,1.04)
			_barrel(p+Z*.87+X*.47*s,.92)
		for k in 4:
			var x:float=[8.,24.,39.,49.][k]
			var p:=_ground(s*x,x*.451+(7.26 if k%2==0 else -7.4))
			_pole(p,p+Y*3.58,.105,.092,BEAM,7,TIMBER)
			_bar(p+Y*3.28-X*.12,p+Y*3.28+X*.74,.088,BEAM)
			_lantern(p+Y*2.53+X*.59,.407)
			_solid(p,.12,.12,3.6,true)

func _cypress(p:Vector3,h:float) -> void:
	_pole(p-Y*.51,p+Y*h*.52,.209,.155,PLANK,7,TIMBER)
	_clump(p+Y*h*.41,Vector3(h*.154,h*.38,h*.15),PINE,LEAF,8)
	_clump(p+Y*h*.69,Vector3(h*.103,h*.32,h*.105),IVY,LEAF,7)
	_solid(p,.197,.197,h*.79,true)

func _vine_row(x0:float,x1:float,z:float,dye:Color,fruit:Color) -> void:
	var n:=ceili(absf(x1-x0)/3.34)
	var last:=_ground(x0,z)
	for j in n+1:
		var q:=_ground(lerpf(x0,x1,float(j)/n),z)
		_box(q+Y*.74,.115,1.66,.134,PLANK,TIMBER)
		if j>0:
			for h:float in [.57,1.31]:
				_bar(last+Y*h,q+Y*h,.043,BEAM)
			var mid:=q.lerp(last,.5)
			_pole(mid,mid+Y*1.18,.087,.055,BEAM,5)
			for i in 3:
				var v:=q.lerp(last,(i+.5)/3.)
				_clump(v+Y*(1.16+_jitter(.18)),Vector3(.839,.57,.559),_tone(dye,.151),LEAF,6)
			_fruit(mid+Y*.854+Z*.341,fruit)
			_fruit(mid+Y*.778+X*.96-Z*.35,fruit)
			_q(last-X*.06-Z*.51+Y*.022,last-X*.06+Z*.51+Y*.022,q+Z*.51+Y*.022,q-Z*.51+Y*.022,Color("967449"),CLIFF)
			# Only the planted strip blocks, not the picking alleys.
			_solid(mid-Y*.18,absf(q.x-last.x)*.5,.28,1.51)
		last=q

func _terraces() -> void:
	for side:float in [-1.,1.]:
		for i in 7:
			var z:float=-42.+i*3.14
			var leaf:=GREEN if side>0. else Color("718d43")
			var fruit:=STRAW if side>0. else GRAPE
			_vine_row(side*4.7,side*17.1,z,leaf,fruit)
			_vine_row(side*20.8,side*49.1,z,leaf,fruit)
		for j in 3:
			_vine_row(6.3*side,29.7*side,37.2+j*3.1,Color("979b4c"),STRAW if side>0. else GRAPE)
		for pt:Vector2 in [Vector2(5,-22.),Vector2(19.7,-18.),Vector2(36.1,-13.),Vector2(5,26.),Vector2(21.,31.),Vector2(48.,-44.4),Vector2(38.,40.),Vector2(9.,-44.81)]:
			var p:=_ground(pt.x*side,pt.y)
			_cypress(p,6.46+_jitter(1.7))
			_flowers(p+Z*.57,1.94,28,Color("ffce7b") if side>0. else Color("d4acde"))

func _bench(p:Vector3,r:Vector3) -> void:
	var f:=r.cross(Y)
	for s:float in [-1.,1.]:
		_box(p+r*s*1.03+Y*.12,.19,.76,.47,BEAM,TIMBER,r)
	_box(p+Y*.49,2.64,.14,.55,PLANK,TIMBER,r)
	_box(p+Y*.81-f*.24,2.64,.48,.13,PLANK,TIMBER,r)
	_solid(p,1.25,.29,1.08,false,r)

func _rim(p:Vector3,right:Vector3,radius:float,width:float,depth:float,c:Color,n:int,sweep:=TAU) -> void:
	# Solid annular sections in a vertical plane, used for hoops and wheels.
	var f:=right.cross(Y)*depth*.5
	for i in n:
		var t:=sweep*i/n
		var u:=sweep*(i+1)/n
		var a:=right*cos(t)+Y*sin(t)
		var b:=right*cos(u)+Y*sin(u)
		var l:=p+a*radius
		var k:=p+b*radius
		var m:=p+a*(radius-width)
		var q:=p+b*(radius-width)
		_q(l+f,k+f,q+f,m+f,c)
		_q(k-f,l-f,m-f,q-f,c)
		_q(l-f,k-f,k+f,l+f,c*.9)
		_q(q-f,m-f,m+f,q+f,c*.7)

func _watermill() -> void:
	var center:=_center
	var pivot:=Vector3(-5.9,2.41,.33)
	# Only the balanced wheel assembly moves, in local space about its axle.
	_center+=pivot
	for side:float in [-1.,1.]:
		_rim(Z*side*.45,X,2.49,.191,.156,BEAM,24)
		_rim(Z*side*.543,X,2.45,.068,.04,IRON,24)
		for i in 6:
			var a:=TAU*i/6.
			var d:=X*cos(a)+Y*sin(a)
			_bar(Z*.45*side,d*2.39+Z*.45*side,.169,PLANK,TIMBER)
	for i in 24:
		var a:=TAU*(i+.5)/24.
		var d:=X*cos(a)+Y*sin(a)
		var t:Vector3=Z.cross(d)
		_block(d*2.413,t*.064,d*.231,Z*.682,_tone(OAK),TIMBER)
	_pole(-Z*.68,Z*.68,.455,.455,PLANK,12,TIMBER)
	_pole(Z*.68,Z*.78,.262,.262,IRON,9)
	_flush("TurningMillWheel",395.)
	_wheel=get_child(-1) as MeshInstance3D
	_center=center
	_solid(pivot-Y*2.46,2.52,.69,5.1)
	var house:=Vector3(-5.9,.05,-4.51)
	_box(house+Y*1.65,7.61,6.7,6.31,CREAM,PLASTER)
	_box(house-Y*.45,7.88,3.39,6.55,RUIN_SHADE,STONE)
	_box(house+Y*2.4,7.88,.29,6.56,BEAM,TIMBER)
	_solid(house-Y*1.8,3.83,3.15,9.42)
	var roof:=house+Y*5.
	for side:float in [-1.,1.]:
		var eave:=roof+Z*side*3.99
		_q(eave-X*4.46*side,eave+X*4.46*side,roof+X*4.46*side+Y*4.41,roof-X*4.46*side+Y*4.41,Color("476b62"),SHINGLE)
		_bar(eave-X*4.46,eave+X*4.46,.19,BEAM,TIMBER)
		var g:=roof+X*3.81*side
		_t(g-Z*3.18,g+Z*3.18,g+Y*4.41,OAK,TIMBER)
		_box(g-Y*2.33,.22,4.74,.23,BEAM,TIMBER)
		_shutter(g+Y*.59,-Z*side,SAGE,false)
		_shutter(house+X*2.61*side+Z*3.19+Y*2.71,X,SAGE,false)
		_vine(eave+X*2.93+Y*.03,2.7+_jitter(.41),Z)
	_box(house+X*3.94+Y*1.16,.22,2.37,1.51,BEAM,TIMBER)
	_lantern(house+X*4.19+Y*1.95-Z*1.11,.37)
	_bar(pivot-Z*1.84,pivot-Z*.43,.245,IRON)
	# Elevated wooden millrace, falling water, a shallow stone catch basin.
	var source:=Vector3(-10.66,5.45,-11.93)
	var corner:=Vector3(-10.66,5.07,.34)
	var lip:=Vector3(-7.53,4.86,.34)
	for a:Vector3 in [source,corner]:
		var b:=corner if a==source else lip
		var r:Vector3=Y.cross(b-a).normalized()
		_bar(a-Y*.17,b-Y*.17,.96,PLANK,TIMBER,.2)
		_q(a-r*.38,a+r*.38,b+r*.38,b-r*.38,Color("5cb5bf"),WATER)
		for sign_r:float in [-1.,1.]:
			_bar(a+r*sign_r*.46,b+r*sign_r*.46,.13,BEAM,TIMBER,.33)
		for i in 3:
			var p:=a.lerp(b,i/3.)
			var foot:=_ground(p.x,p.z)
			_bar(foot-Y*.23,p-Y*.17,.26,BEAM,TIMBER)
			_solid(foot,.124,.124,p.y-foot.y,true)
	_q(lip-Z*.37,lip+Z*.37,lip+Vector3(-.19,-1.36,.32),lip+Vector3(-.19,-1.36,-.32),AZURE,WATER)
	var basin:=Vector3(-5.89,.074,2.05)
	_box(basin-Y*.57,6.5,1.09,2.52,RUIN_SHADE,STONE)
	_box(basin,6.22,.056,2.27,Color("6abdc9"),WATER)
	for s:float in [-1.,1.]:
		_box(basin+X*3.17*s, .29,.48,2.58,LIMESTONE,STONE)
		_box(basin+Z*1.17+X*1.94*s,2.51,.52,.22,LIMESTONE,STONE)
	for j in 19:
		var z:=3.2+j*.45
		var q:=_ground(-5.9+.73*sin(j*.22),z)
		var b:=_ground(-5.9+.73*sin((j+1)*.22),z+.45)
		var w:=.67-.024*j
		_q(q-X*w+Y*.14,q+X*w+Y*.14,b+X*(w-.024)+Y*.14,b-X*(w-.024)+Y*.14,Color("82cdd8"),WATER)
		if j%2==0:_clump(q+X*w*1.36,Vector3(.48,.33,.56),RUIN_MID,CLIFF,6)
	_bench(_ground(3.8,-4.2),X)
	_barrel(_ground(-1.43,-7.1),1.21)
	_barrel(_ground(-1.51,-6.),.86)
	for i in 6:
		var p:=_ground(5.41+_jitter(1.43),-5.+i*1.39)
		_clump(p,Vector3(.85,.71,.72),GREEN)
		_flowers(p,1.29,18,CREAM)

func _wayhouse() -> void:
	# The actual trail runs diagonally; follow it with the opening of the arch.
	var track:=Vector3(41,0,-10).normalized()
	var r:=Vector3(-track.z,0.,track.x)
	var q:=Vector3(6.,3.62,3.21)
	for side:float in [-1.,1.]:
		var top:=q+r*side*4.86
		var foot:=_ground(top.x,top.z)-Y*.71
		var h:=top.y+7.4-foot.y
		_box(foot+Y*h*.5,1.06,h,1.69,Color("909da5"),STONE,r)
		_box(foot+Y*.93,1.47,1.86,2.01,ASH,STONE,r)
		_box(top+Y*7.61,1.61,.42,2.02,SNOW,PLAIN,r)
		_solid(foot,.58,.92,h+.4,false,r)
		_pennant(top+Y*6.6+track*.934,-r,.81,2.98,Color("6e5f92"))
	_arch(q-r*4.86,q+r*4.86,7.4,1.52,Color("9facb2"),12)
	_box(q+Y*7.64,9.99,.48,1.98,SNOW,PLAIN,r)
	for i in 9:
		var p:=q+Y*(6.32-.16*absf(i-4.))+r*(i-4)*.66
		_pole(p,p-Y*(.82+_jitter(.37)),.085,0.,Color("bfdeeb"),5,GILT)
	var house:=Vector3(-5.62,-.16,-3.03)
	_box(house-Z*2.02+Y*.88,7.73,5.23,.69,RUIN_SHADE,STONE)
	_solid(house-Z*2.02-Y*1.68,3.86,.35,5.23)
	for s:float in [-1.,1.]:
		var col:=house+X*3.54*s+Z*1.84
		_box(col+Y*.93,.34,5.35,.37,BEAM,TIMBER)
		_solid(col-Y*1.85,.17,.19,5.35,true)
		_bar(col+Y*2.14,col-X*1.2*s+Y*3.41,.188,BEAM,TIMBER)
		var peak:=house+Y*5.71
		var eave:=house+Z*2.99*s+Y*3.42
		var span:=X*4.37*s
		_q(eave-span,eave+span,peak+span,peak-span,BLUE,SHINGLE)
		_q(eave-span+Y*.19,eave+span+Y*.19,peak+span+Y*.19,peak-span+Y*.19,SNOW)
		_bar(eave-span,eave+span,.235,SNOW)
		_bar(eave+span,peak+span,.243,BEAM,TIMBER)
	_box(house+Z*1.84+Y*3.49,7.86,.33,.4,BEAM,TIMBER)
	var trough:=_ground(-6.47,-2.2)
	_bench(trough,X)
	_lantern(house+Z*1.99+Y*2.56,.48)
	for i in 6:
		var p:=_ground(-9.85,-1.89)+Y*(.19+.28*floorf(i/3.))+X*(i%3)*.31
		_pole(p-Z*1.21,p+Z*.91,.157,.157,BEAM,7,TIMBER)
		_pole(p+Z*.91,p+Z*.93,.135,.135,HONEY,7)

func _moon_gate() -> void:
	# An old caravan balance, a bronze lunar arc, and suspended brass bells.
	var base:=Y*4.17
	for s:float in [-1.,1.]:
		var a:=X*4.49*s
		_box(a+Y*1.37,1.42,5.62,1.42,Color("c48154"),STONE)
		_box(a+Y*.06,2.09,1.85,2.1,Color("a14e38"),STONE)
		_box(a+Y*4.02,2.14,.51,2.14,Color("edb974"),STONE)
		_solid(a-Y*.96,.81,.83,5.31)
		_pole(a+Y*4.28,a+Y*6.17,.713,.13,Color("a7543a"),6,STONE)
		_pennant(a+Y*3.79+Z*.79,X,1.,1.97,Color("407576"))
		_crest(a+Y*2.44-Z*.76,-X,CLARET,.49)
	_rim(base,X,4.37,.43,.47,Color("bc6545"),28,PI)
	_rim(base+Z*.31,X,4.39,.126,.14,BRASS,28,PI)
	_rim(base-Z*.31,X,4.39,.126,.14,BRASS,28,PI)
	# The semicircle leaves the path beneath clear; no floor slab.
	for j in 13:
		var angle:=.29+j*(PI-.58)/12.
		var rim:=base+(X*cos(angle)+Y*sin(angle))*4.26
		var end:=rim-Y*(.79+sin(j*.95)*.39)
		_bar(rim,end,.034,BRASS)
		_pole(end,end-Y*.38,.09,.22,BRASS,9,GILT)
		_pole(end-Y*.31,end-Y*.52,.053,.039,IRON,6)
	var caravan:=_ground(-9.69,-4.97)
	_box(caravan+Y*.91,3.82,.41,2.31,BEAM,TIMBER)
	_box(caravan+Y*1.43,3.77,.81,2.22,PLANK,TIMBER)
	_solid(caravan-Y*.53,2.,1.31,3.91)
	for s:float in [-1.,1.]:
		for k:float in [-1.,1.]:
			var p:=caravan+Vector3(1.23*s,.679,k*1.19)
			_rim(p,X,.754,.127,.162,BEAM,15)
			for j in 4:
				var arm:Vector3=(X*cos(j*PI/4.)+Y*sin(j*PI/4.))*.73
				_bar(p-arm,p+arm,.069,PLANK)
	for j in 12:
		var a:=j*PI/12.
		var b:=(j+1)*PI/12.
		var left:=caravan+Y*1.83+(Z*cos(a)+Y*sin(a))*1.26
		var right:=caravan+Y*1.83+(Z*cos(b)+Y*sin(b))*1.26
		for k in 7:
			var delta:=X*(k-3.5)*.571
			_q(left+delta,left+delta+X*.571,right+delta+X*.571,right+delta,CREAM if k%2 else BRICK)
	for j in 3:
		var p:=_ground(7.16+j*1.18,-1.67)
		_barrel(p,1.25-.13*j)
	for s:float in [-1.,1.]:
		for j in 4:
			var p:=_ground(s*(5.32+j*.66),1.35+_jitter(1.))
			_clump(p,Vector3(.81,.58,.64),IVY,LEAF)
			_flowers(p,1.35,24,Color("f4eacb"))
