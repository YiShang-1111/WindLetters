extends Node3D
## Layered meadow: shaded colour bands are always legible from the air;
## partitioned instanced petals fade into those bands at distance.
var land:Node3D
var next_tile:=0
var queue:Array[Vector2]=[]
var bloom_mesh:ArrayMesh
var blades:ShaderMaterial
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const START:=Vector2(405.,-380.)
const TILE:=30.
const SEED:=82633
const PAL:=[Color("fff0d9"),Color("efb9cb"),Color("d290b7"),Color("ab89ca"),Color("f3c9de"),Color("c4a7df"),Color("f6e8bb")]

func _ready()->void:
	name="Flower border · meadow"
	for zi in 8:
		for xi in 10:
			var p:=START+Vector2(xi,zi)*TILE
			if _boundary(p+Vector2(TILE*.5,TILE*.5))<1.43:
				queue.append(p)
	queue.sort_custom(func(a:Vector2,b:Vector2):return a.x<b.x)
	blades=_shader(BLOOM_CODE)
	bloom_mesh=_petal_mesh()

func _shader(src:String)->ShaderMaterial:
	var a:=ShaderMaterial.new()
	a.shader=Shader.new()
	a.shader.code=src
	return a

func advance()->void:
	if next_tile>=queue.size():return
	# A tile is created per frame only when approaching the eastern road.
	_build_tile(queue[next_tile],next_tile)
	next_tile+=1

func _trail(x:float)->float:
	return -261.+(1.-smoothstep(522.,566.,x))*(6.3+6.9*sin((x-420.)*.026))

func _boundary(p:Vector2)->float:
	var q:=p-Vector2(551.,-263.)
	q.y+=sin(q.x*.019)*12.3
	return (q/Vector2(131.,91.)).length()

func _build_tile(base:Vector2,index:int)->void:
	var origin:=Vector3(base.x,0.,base.y)
	var rnd:=RandomNumberGenerator.new()
	rnd.seed=SEED+index*5111
	var xf:Array[Transform3D]=[]
	var inks:Array[Color]=[]
	var heights:Array[float]=[]
	for i in 1140:
		var q:=base+Vector2(rnd.randf(),rnd.randf())*TILE
		var fade:=1.-smoothstep(.80,1.05,_boundary(q)+.038*cos(q.y*.31+q.x*.15))
		var near_path:=absf(q.y-_trail(q.x))
		if near_path<1.92 or rnd.randf()>fade or (q.x>605. and absf(q.y+261.)<5.1 and rnd.randf()<.80):
			continue
		if q.x>624. and q.y> -279. and q.y< -244.:continue
		var y:=float(land.height_at(q.x,q.y))
		var dx:float=land.height_at(q.x+1.3,q.y)-y
		var dz:float=land.height_at(q.x,q.y+1.3)-y
		if dx*dx+dz*dz>1.95 or y<6.:continue
		var size:=rnd.randf_range(.53,1.17)
		var scale:=Vector3(size,size*rnd.randf_range(.73,1.18),size)
		var basis:=Basis(Vector3.UP,rnd.randf()*TAU).scaled(scale)
		xf.append(Transform3D(basis,Vector3(q.x,y+.02,q.y)-origin))
		var ribbon:=sin(q.y*.032+sin(q.x*.023)*1.4)+.48*sin(q.x*.086+q.y*.045)
		var pick:=rnd.randi_range(0,6)
		if rnd.randf()<.68:
			pick=1 if ribbon>.34 else (3 if ribbon< -.36 else 0)
		var tone:Color=PAL[pick]
		tone=tone.lerp(Color("ae98af"),smoothstep(594.,637.,q.x)*.43)
		inks.append(tone)
		heights.append(rnd.randf())
	if xf.is_empty():return
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=bloom_mesh
	m.instance_count=xf.size()
	for i in xf.size():
		m.set_instance_transform(i,xf[i])
		var tone:=inks[i]
		m.set_instance_custom_data(i,Color(tone.r,tone.g,tone.b,heights[i]))
	var view:=MultiMeshInstance3D.new()
	view.name="Wildflower tufts tile %d"%index
	view.multimesh=m
	view.material_override=blades
	view.position=origin
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end=113.
	view.visibility_range_end_margin=14.
	add_child(view)

func _petal_mesh()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stalk in 3:
		var angle:=TAU*float(stalk)/3.+.28
		var u:=Vector3(cos(angle),0.,sin(angle))
		var v:=u.cross(Y)
		var b:=u*(.071+.068*stalk)
		var h:=.39+.18*stalk
		var reach:=.17+.015*(2-stalk)
		var tip:=b+u*(.11+.024*stalk)+Y*h
		var axis:=Vector3(.26*u.x,.91,.26*u.z).normalized()
		var e0:=v
		var e1:=axis.cross(e0).normalized()
		for side:Vector3 in [u,v]:
			_tri(s,b-side*.012,b+side*.012,tip,0.,side.cross(Y))
		for k in 2:
			var q:=b+Y*(h*(.29+.25*k))
			_tri(s,q+v*.032,q-v*.033,q+u*(.20 if k%2==0 else -.17)+Y*.143,.14,Y)
		for i in 5:
			var a:=PI*.4*i
			var radial:=e0*cos(a)+e1*sin(a)
			var edge:=radial.cross(axis)
			var mid:=tip+radial*reach*.69+axis*.025
			var end:=tip+radial*reach*1.21+axis*.047
			var inner:=tip+radial*.023
			_tri(s,inner,mid+edge*reach*.49,end,.57,axis)
			_tri(s,inner,end,mid-edge*reach*.49,.76,axis)
			var end2:=end+axis*.020-radial*.026
			_tri(s,end,mid+edge*reach*.49,end2,.64,axis)
		for i in 5:
			var a:=TAU*i/5.
			var b1:=TAU*(i+1)/5.
			var d0:=e0*cos(a)+e1*sin(a)
			var d1:=e0*cos(b1)+e1*sin(b1)
			_tri(s,tip+axis*.035,tip+d0*.048+axis*.020,tip+d1*.048+axis*.020,.97,axis)
	return s.commit()

func _tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,paint_tag:float,normal:Vector3)->void:
	for p:Vector3 in [a,b,c]:
		s.set_normal(normal)
		s.set_uv(Vector2(paint_tag,p.y))
		s.add_vertex(p)

const BLOOM_CODE:="""
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying vec3 pigment;
varying float dist;
varying float seed;
varying float kind;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	dist=length(p-CAMERA_POSITION_WORLD);
	seed=INSTANCE_CUSTOM.a;
	kind=UV.x;
	pigment=INSTANCE_CUSTOM.rgb;
	float quiet=1.-smoothstep(572.,624.,p.x);
	float wave=sin(p.x*.176+p.z*.128-TIME*2.03);
	float tremble=sin(p.x*.51-p.z*.62+seed*18.1-TIME*4.2);
	float sway=(.055+.132*wave+.029*tremble)*quiet*UV.y*UV.y;
	VERTEX.x+=sway;
	VERTEX.z+=sway*.53;
}
void fragment() {
	float fade=1.-smoothstep(60.,111.,dist);
	if(seed>fade)discard;
	vec3 stem=mix(vec3(.224,.352,.149),vec3(.382,.493,.241),seed);
	vec3 color=kind>.40 ? pigment*(.86+.24*seed+.12*kind) : stem;
	if(kind>.91)color=mix(vec3(.72,.52,.218),vec3(.92,.768,.39),seed);
	vec3 display=OUTPUT_IS_SRGB?color:pow(max(color,vec3(.0001)),vec3(2.2));
	ALBEDO=display;
	// Pale edges remain legible in the cool shade; sunlight still does the work.
	EMISSION=display*(kind>.40?.08:.012);
	ROUGHNESS=.96;
}
"""
