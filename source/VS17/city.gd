extends Node3D
## 璃钟城 · the travelling city
## Authored street network, batched masonry and a shared set of surface paints.
## X east, -Z north. Building footprints, wall openings and player collision
## originate in the same construction functions. There are no cut-out façades
## standing in for streets, and the aerial view uses the same geometry.

const SQUARE := preload("res://v32_square.gd")
const OLD_TOWN := preload("res://v31_old_town.gd")
const ARRIVALS := preload("res://v30_capital.gd")
var world: Node3D
const CREAM := Color("e7d6b8")
const LIGHT := Color("f2e6d2")
const STONE := Color("c9bca6")
const ASH := Color("958779")
const SAND := Color("d5c2aa")
const INK := Color("3a3d45")
const WOOD := Color("6f5141")
const SLATE := Color("53657d")
const VERDIGRIS := Color("4f817f")
const GOLD := Color("ceac68")
const BURGUNDY := Color("984f4d")
const COPPER := Color("b16a53")
const GLASS := Color("52616a")
const SUN := Color("ffe2a2")
const WALLS := [Color("e7d5ba"),Color("d8c4af"),Color("eddbca"),Color("d9c7b8"),Color("e1c8a9"),Color("e9e4d2"),Color("cdbbaa"),Color("d6c3a2"),Color("c5c9c3"),Color("e0c6af"),Color("e6dfcc")]
const ROOFS := [Color("ac6351"),Color("ad6750"),Color("9c5843"),Color("b27756"),Color("bb745e"),Color("815457"),Color("67758a"),Color("59677e"),Color("54837a"),Color("517d81"),Color("7f7775")]
const AWNINGS := [Color("ae7067"),Color("576e79"),Color("547a72"),Color("b08857"),Color("7e5a76"),Color("735459")]
const DOWN := Vector3.DOWN
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
enum { TRIM, STUCCO, MASONRY, TILE, WINDOW, DOOR, PAVING, GLOW, CREST, POOL, CLOCK, SHUTTER, DRAPE, VINE, SHOP, FLAG, GLASS_BAY, SHOP_BAY, TRACERY }
var _rng := RandomNumberGenerator.new()
var _groups: Dictionary = {}
var _collision: Dictionary = {}
var _mat: ShaderMaterial
var city_counts := {"buildings":0,"towers":0,"arches":0,"windows":0,"batches":0,"triangles":0,"solids":0,"awnings":0,"balconies":0,"recessed":0,"landmarks":0}

class Section:
	var xyz := PackedVector3Array()
	var normals := PackedVector3Array()
	var paint := PackedColorArray()
	var uv := PackedVector2Array()
	var dims := PackedVector2Array()
	var triangles := PackedInt32Array()
	func push(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,style:int) -> void:
		var ab := b-a
		var ad := d-a
		var normal := ab.cross(ad).normalized()
		var wh := Vector2(ab.length(),ad.length())
		var k := xyz.size()
		tint.a = float(style)/31.0
		xyz.append(a)
		xyz.append(b)
		xyz.append(c)
		xyz.append(d)
		uv.append(Vector2.ZERO)
		uv.append(Vector2.RIGHT)
		uv.append(Vector2.ONE)
		uv.append(Vector2.DOWN)
		for i in 4:
			normals.append(normal)
			paint.append(tint)
			dims.append(wh)
		triangles.append(k)
		triangles.append(k+2)
		triangles.append(k+1)
		if not d.is_equal_approx(c):
			triangles.append(k)
			triangles.append(k+3)
			triangles.append(k+2)
	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = xyz
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = paint
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = dims
		a[Mesh.ARRAY_INDEX] = triangles
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

func _ready()->void:
	# Existing engine expects a city material handle; none of the old meshes
	# or collision stamps are created.
	_mat=ShaderMaterial.new()

func _material() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D paving : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roof : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 presence=vec3(0.0);
uniform vec3 paint_hour=vec3(1.,0.,0.);
uniform float paint_mix = 0.0;
varying vec3 loc;
varying vec3 v16_city_world;
varying vec3 face;
uniform sampler2D v16_sky_field : repeat_enable, filter_linear_mipmap;
uniform vec4 v16_weather = vec4(0.);
uniform vec3 v16_to_sun = vec3(-.58,.69,.44);
uniform float v16_clock = 0.;
float v16_shadow(vec3 p){
	if (v16_weather.x<.01) return 0.;
	vec2 slope = v16_to_sun.xz/max(.24,v16_to_sun.y);
	vec2 project_upper=p.xz+slope*clamp(218.-p.y,0.,240.);
	vec2 project_local=p.xz+slope*clamp(123.-p.y,0.,151.);
	vec2 move=vec2(.0034*v16_clock,-.0012*v16_clock);
	float bank=texture(v16_sky_field,project_upper*.0017-move).r;
	float edge=texture(v16_sky_field,project_upper*.0049+vec2(.16,.39)-.86*move).r;
	float th=.80*bank+.20*edge;
	float area=smoothstep(.57-v16_weather.x*.16,.72-v16_weather.x*.19,th);
	vec2 v=project_local-vec2(38.,-38.);
	vec2 q=project_local-vec2(-145.,-171.);
	float core=1.-smoothstep(.33,1.12,length(v/vec2(101.,93.))+(edge-.5)*.67);
	float wing=1.-smoothstep(.27,1.14,length(q/vec2(87.,73.))+(edge-.5)*.62);
	float near_bank=max(core,wing*.76)*(1.-smoothstep(85.,124.,p.y))*(.72+.28*v16_weather.x);
	float night_factor=1.-.78*v16_weather.w;
	return max(near_bank*.36,area*.33*v16_weather.x)*night_factor;
}

void vertex(){
	loc=VERTEX;
	v16_city_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
}
float seed(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float wash(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(seed(i),seed(i+vec2(1.,0.)),f.x),mix(seed(i+vec2(0.,1.)),seed(i+1.),f.x),f.y);
}
float mortar(vec2 st,float thickness){
	vec2 cell=abs(fract(st)-0.5);
	vec2 aa=clamp(fwidth(st),vec2(.005),vec2(.25));
	vec2 line=smoothstep(.50-thickness-aa,.5-thickness+aa,cell);
	return max(line.x,line.y)*(1.-smoothstep(.3,1.6,max(aa.x,aa.y)*3.0));
}
// Recover a stable window center from the existing geometric pane UVs.
// A single building may have lit or dark rooms; the pattern cannot swim.
vec3 pane_center(vec3 world,vec2 uv){
	vec2 a=dFdx(uv),b=dFdy(uv),d=vec2(.5)-uv;
	float det=a.x*b.y-a.y*b.x;
	if(abs(det)<.0000001) return world;
	vec2 from=vec2(d.x*b.y-d.y*b.x,a.x*d.y-a.y*d.x)/det;
	return world+dFdx(world)*from.x+dFdy(world)*from.y;
}
float detail_tex(vec3 tex,float present){
	return mix(1.,clamp(.48+dot(tex,vec3(.229,.499,.178)),.71,1.27),present);
}
void fragment(){
	int mode=int(round(COLOR.a*31.0));
	vec3 col=COLOR.rgb;
	vec2 p=UV*UV2;
	vec2 q=(abs(face.y)>.68)?loc.xz:vec2(loc.x+loc.z,loc.y);
	float diffuse=wash(q*.53);
	float grain=wash(q*4.4);
	float glow=0.;
	vec2 d=abs(UV-.5);
	if(mode==1){
		float t=detail_tex(texture(plaster,q*.26).rgb,presence.y);
		float edge=.85;
		col*=t*(.81+.135*diffuse+.06*grain+.06*edge);
		col*=.98;
		col*=mix(vec3(.82,.78,.74),vec3(1.),smoothstep(.18,1.76,loc.y-17.+(loc.z+62.)*.02));
	}else if(mode==2){
		vec2 st=q*vec2(1.03,2.05);
		st.x+=.49*mod(floor(st.y),2.);
		float edge=mortar(st,.018);
		col*=.85+.11*seed(floor(st))+.055*grain+.064*diffuse-.18*edge;
		col*=detail_tex(texture(plaster,q*.32).rgb,presence.y);
	}else if(mode==3){
		vec2 roofuv=vec2(p.x,-p.y);
		float t=detail_tex(texture(roof,roofuv*vec2(.42,.38)).rgb,presence.z);
		vec2 st=p*vec2(3.93,3.0);
		st.x+=.5*mod(floor(st.y),2.);
		float fluting=cos(TAU*st.x)*.045-.083*pow(fract(st.y),3.);
		float fade=1.0-smoothstep(.16,.9,max(fwidth(st.x),fwidth(st.y)));
		col*=t*(.89+.13*diffuse+.063*grain+fade*(fluting+.095*seed(floor(st))-.22*mortar(st,.037)));
		col*=.83+.17*smoothstep(0.,.15,UV.y);
	}else if(mode==4 || mode==14){
		float edge=max(d.x,d.y);
		float head=length(vec2((UV.x-.5)*1.03,max(UV.y-.70,0.)*1.68));
		float k=max(max(d.x, .50-UV.y), head);
		vec3 c=mix(col*.69,col*1.20+vec3(.025,.038,.059),UV.y);
		float band=smoothstep(.39,.42,fract(UV.y*.8+UV.x*.18));
		c+=vec3(.04,.055,.065)*band;
		vec2 panes=UV*(mode==14 ? vec2(4.,3.) : vec2(2.,3.));
		c=mix(c,vec3(.18,.17,.17),mortar(panes,.026)*.92);
		c=mix(c,vec3(.24,.195,.155),smoothstep(.377,.40,k));
		c=mix(c,vec3(.63,.555,.436),smoothstep(.41,.451,k));
		c=mix(c,vec3(.78,.696,.57),smoothstep(.456,.47,k));
		c=mix(c,vec3(.52,.46,.385),smoothstep(.48,.50,k));
		c*=.87+.13*grain;
		col=c;
		}else if(mode==16 || mode==17){
		// Frame and splayed jambs are geometry; only the lead panes and
		// changing reflected light are paint on the recessed glass itself.
		vec2 lead=UV*vec2(mode==17?4.:2.,3.);
		float shine=.53+.47*abs(dot(normalize(VIEW),normalize(NORMAL)));
		float stripe=smoothstep(.31,.35,UV.y-.23*UV.x);
		col=col*(.61+.47*UV.y+.16*stripe)+vec3(.038,.071,.102)*(1.06-shine);
		col+=vec3(.035,.053,.072)*smoothstep(.68,.72,UV.x*.38+UV.y*.6);
		col*=.91+.17*diffuse;
		float room_light=0.;
		if(paint_mix>.01){
			vec3 center=pane_center(loc,UV);
			float clock=seed(round(center.xz*2.3+vec2(center.y*4.9,center.y*2.1)));
			float shade=smoothstep(.20,.84,UV.y);
			vec3 reflec=mix(vec3(.107,.196,.245),vec3(.31,.43,.52),shade);
			reflec=mix(reflec,vec3(.27,.22,.29),paint_hour.y*.62);
			col=mix(col,reflec,.46*paint_mix*(1.-paint_hour.z*.52));
			float evening=paint_hour.y*.46+paint_hour.z*.98;
			room_light=evening*paint_mix*smoothstep(.60,.68,clock);
			float curtain=wash(UV*vec2(8.,2.)+clock);
			vec3 warm=mix(vec3(.82,.49,.25),vec3(1.,.79,.49),curtain*.65+.30*UV.y);
			col=mix(col,warm,room_light*.88);
			glow=.96*room_light;
		}
		col=mix(col,vec3(.26,.21,.18),mortar(lead,.024)*.90);
		glow*=1.-.86*mortar(lead,.024);
		col=mix(col,vec3(.23,.19,.17),smoothstep(.435,.48,max(d.x,d.y)));
	}else if(mode==18){
		vec2 v=(UV-.5)*2.;
		float r=length(v);
		float a=atan(v.y,v.x);
		float vein=pow(abs(cos(a*6.)),15.);
		vec3 jade=mix(vec3(.12,.25,.36),vec3(.30,.55,.6),.5+.5*cos(23.*r+sin(a*12.)));
		col=mix(jade,vec3(.62,.235,.225),step(.5,cos(a*12.+3.14)));
		col=mix(col,vec3(.94,.79,.50),smoothstep(.51,.91,vein));
		if(abs(r-.88)<.04||abs(r-.52)<.033||abs(r-.19)<.033){col=vec3(.85,.755,.52);}
		if(r>.945){col=vec3(.40,.43,.38);}
		if(r>1.){col=vec3(.866,.819,.693);}
		glow=.16;
	}else if(mode==5){
		vec2 frame=abs(UV-.5);
		float seam=mortar(UV*vec2(12.,1.),.034);
		col*=.82+.22*grain+.12*wash(p*vec2(9.,.8))-.24*seam;
		if(abs(UV.x-.5)<.009 || abs(UV.x-.5)>.46 || UV.y>.965 || UV.y<.057){col*=.47;}
		if(fract(UV.y*3.0)<.04){col*=.6;}
		if(UV.y>.71){col=vec3(.21,.24,.25)*(1.0-.51*mortar(vec2(UV.x*5.,UV.y*9.),.08));}
	}else if(mode==6){
		vec2 s=q*vec2(1.78,2.7);
		s.x+=mod(floor(s.y),2.)*.50;
		float t=detail_tex(texture(paving,q*.32).rgb,presence.x);
		float blur=1.-smoothstep(.19,.91,max(fwidth(s.x),fwidth(s.y)));
		col*=t*(.84+.12*diffuse+.064*grain+blur*(.09*seed(floor(s))-.15*mortar(s,.029)));
		// Extended pavers follow the wheel track, rather than a checkerboard.
		col*=1.0-.069*smoothstep(.79,1.,sin(q.x*2.04+diffuse))*(1.-smoothstep(2.,7.,abs(q.x)));
	}else if(mode==7){
		glow=.32+paint_mix*(paint_hour.y*.39+paint_hour.z*.62);
		col=mix(col,vec3(.99,.71,.37),paint_mix*(paint_hour.y*.42+paint_hour.z*.63));
		col*=1.0-.22*max(d.x,d.y);
	}else if(mode==8 || mode==10){
		vec2 a=UV-.5;
		float r=length(a);
		float st=atan(a.y,a.x);
		vec3 gilt=vec3(.89,.71,.413);
		col=vec3(.19,.264,.29);
		if(abs(r-.435)<.022 || abs(r-.353)<.007){col=gilt;}
		if(mode==10) {
			if(r<.344){col=vec3(.91,.831,.688);}
			if((abs(cos(st*6.))>.961 && r>.267 && r<.34) || (abs(cos(st*30.))>.969 && r>.32 && r<.35)){col=vec3(.192,.164,.134);}
			if((abs(a.x+.41*a.y)<.014 && a.y>.0 && a.y<.248)||(abs(a.y-.54*a.x)<.012 && a.x>0. && a.x<.26) || r<.043){col=vec3(.16,.17,.21);}
		}else{
			if(r<.104 + pow(abs(cos(st*4.)),9.)*.202) {col=gilt;}
			if(r<.044){col=vec3(.16,.275,.27);}
		}
	}else if(mode==9){
		float ph=sin(loc.z*8.+sin(loc.x*6.+TIME)+TIME);
		col*=.92+.11*ph+.1*grain;
		glow=.11;
	}else if(mode==11){
		col*=.78+.25*grain+.14*fract(UV.y*14.)-.24*mortar(UV*vec2(1.,14.),.06);
		if(max(d.x,d.y)>.41){col*=.72;}
	}else if(mode==12){
		float stripe=step(.5,fract(UV.x*5.0));
		col=mix(col,vec3(.90,.814,.655),stripe*.87);
		col*=.9+.1*sin(UV.x*TAU*10.)+.08*grain;
	}else if(mode==13){
		col*=.76+.20*diffuse+.18*grain+.11*wash(q*13.);
	}else if(mode==15){
		col*=.78+.18*sin(UV.x*13.0)+.095*grain;
		if(abs(UV.x-.5)>.411 || UV.y<.044 || abs(UV.y-.87)<.014){col=vec3(.83,.665,.375);}
	}else{
		col*=.94+.042*diffuse+.048*grain;
	}
	col=max(vec3(.001),col);
	col*=mix(vec3(1.),vec3(.67,.76,.88),v16_shadow(v16_city_world)*1.3*(1.-glow*.36));
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
	EMISSION=ALBEDO*glow;
	ROUGHNESS=.94;
}
"""
	var flags := Vector3.ZERO
	for j in 3:
		var which: String = ["paving","plaster","roof"][j]
		var path := "res://assets/city_surface/"+which+".jpg"
		if ResourceLoader.exists(path):
			_mat.set_shader_parameter(which,load(path))
			flags[j] = 1.0
	_mat.set_shader_parameter("presence",flags)

func _r(lo:float,hi:float) -> float:
	return _rng.randf_range(lo,hi)

func _pick(colors:Array) -> Color:
	return colors[_rng.randi_range(0,colors.size()-1)]

func _at(x:float,z:float) -> Vector3:
	return Vector3(x,float(world.height_at(x,z)),z)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,style:int=TRIM) -> void:
	var key := Vector2i(floori((a.x+c.x)*.014),floori((a.z+c.z)*.014))
	var part: Section = _groups.get(key)
	if part==null:
		part = Section.new()
		_groups[key] = part
	part.push(a,b,c,d,tint,style)

func _finish() -> void:
	for component: Vector2i in _groups:
		var part: Section = _groups[component]
		var mi := MeshInstance3D.new()
		mi.name = "Quarter_%d_%d" % [component.x,component.y]
		mi.mesh = part.mesh()
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(mi)
		city_counts.batches += 1
		city_counts.triangles += int(part.triangles.size()/3.0)
	_groups.clear()

# Local facade convention: u increases to the right as seen from outside;
# the front vector is therefore +Z on the south-facing elevation.
func _panel(at:Vector3,u:Vector3,w:float,h:float,c:Color,mode:int=TRIM) -> void:
	var l := u*w*.5
	_quad(at-l,at+l,at+l+UP*h,at-l+UP*h,c,mode)

func _slab(center: Vector3, u: Vector3, width: float, height: float, depth: float, c: Color, style: int=TRIM) -> void:
	var across := u*width*.5
	var out := u.cross(UP)*depth*.5
	var a := center-across+out
	var b := center+across+out
	var d := center-across-out
	var e := center+across-out
	var y := UP*height
	_quad(a,b,b+y,a+y,c,style)
	_quad(b,e,e+y,b+y,c.darkened(.023),style)
	_quad(e,d,d+y,e+y,c,style)
	_quad(d,a,a+y,d+y,c.darkened(.023),style)
	_quad(a+y,b+y,e+y,d+y,c.lightened(.039),style)
	if height<1.8:
		_quad(d,e,b,a,c.darkened(.17),style)

func _box(feet:Vector3,width:float,h:float,depth:float,c:Color,tag:int=TRIM) -> void:
	_slab(feet,X,width,h,depth,c,tag)

func _round(base: Vector3, r0: float, r1: float, h:float,c:Color,mode:int=TRIM,steps:int=16,cap:bool=true) -> void:
	var peak := base+UP*h
	for j in steps:
		var a := TAU*j/steps
		var b := TAU*(j+1)/steps
		var u := Vector3(sin(a),0,cos(a))
		var v := Vector3(sin(b),0,cos(b))
		_quad(base+u*r0,base+v*r0,peak+v*r1,peak+u*r1,c,mode)
		if cap and r1>0.001: _quad(peak+u*r1,peak+v*r1,peak,peak,c.lightened(.05),mode)

func _leaf(p:Vector3,r:float,h:float,c:Color) -> void:
	var profiles := [Vector2(.02,0),Vector2(.76,.12),Vector2(1,.42),Vector2(.84,.73),Vector2(.47,.91),Vector2(.02,1)]
	for i in 5:
		var lo: Vector2 = profiles[i]
		var hi: Vector2 = profiles[i+1]
		_round(p+UP*h*lo.y,r*lo.x,r*hi.x,h*(hi.y-lo.y),c.lightened(.034*i),VINE,8,false)

func _solid(base:Vector3,w:float,h:float,d:float) -> void:
	var rect := AABB(base-Vector3(w*.5,0,d*.5),Vector3(w,h,d))
	for ix in range(floori((rect.position.x-1.2)/12.0),floori((rect.end.x+1.2)/12.0)+1):
		for iz in range(floori((rect.position.z-1.2)/12.0),floori((rect.end.z+1.2)/12.0)+1):
			var key := Vector2i(ix,iz)
			if not _collision.has(key): _collision[key] = []
			_collision[key].append(rect)
	city_counts.solids += 1

func _contact(p:Vector3,r:float,body:float) -> Vector3:
	if p.x < -102 or p.x > 186 or p.z < -157 or p.z > 55: return p
	var cell := Vector2i(floori(p.x/12.0),floori(p.z/12.0))
	if not _collision.has(cell): return p
	for rect:AABB in _collision[cell]:
		if p.y+body<=rect.position.y or p.y>=rect.end.y: continue
		var lo := rect.position
		var hi := rect.end
		var gap_x := minf(p.x-lo.x+r,hi.x-p.x+r)
		var gap_z := minf(p.z-lo.z+r,hi.z-p.z+r)
		if gap_x<=0 or gap_z<=0: continue
		if gap_x<gap_z:
			p.x += gap_x if p.x>(lo.x+hi.x)*.5 else -gap_x
		else:
			p.z += gap_z if p.z>(lo.z+hi.z)*.5 else -gap_z
	return p

func resolve_city(p:Vector3,radius:float=0.3) -> Vector3:
	var q := _contact(p,radius,1.88)
	if not q.is_equal_approx(p): q=_contact(q,radius,1.88)
	return q

func camera_clear(target:Vector3,wanted:Vector3) -> Vector3:
	if target.z>74 or target.z< -178 or target.x< -122 or target.x>205: return wanted
	var delta := wanted-target
	var n := maxi(1,ceili(delta.length()/.32))
	for j in range(1,n+1):
		var p := target+delta*(float(j)/n)
		if not p.is_equal_approx(_contact(p,.27,.26)):
			return target+delta*(float(maxi(1,j-1))/n)
	return wanted

func _paving(x1:float,x2:float,z1:float,z2:float,paint:Color,height:float=0.035,tag:int=PAVING) -> void:
	_quad(_at(x1,z2)+UP*height,_at(x2,z2)+UP*height,_at(x2,z1)+UP*height,_at(x1,z1)+UP*height,paint,tag)

func _pavement() -> void:
	_paving(-91.8,98.9,-147.8,-19.4,Color("c8b9a4"),.023)
	_paving(-5.9,5.9,-148.0,-13.5,Color("d8cbb6"),.036)
	_paving(-91.0,98.0,-70.0,-60.0,Color("d9cdb9"),.043)
	_paving(-19.5,20.5,-83.2,-54.7,Color("e0d1b8"),.052)
	for x:float in [-84.5,-40.5,40.5,87.5]:
		_paving(x-2.7,x+2.7,-140,-26,Color("d1c5b4"),.041)
	for x:float in [-5.84,-4.65,4.65,5.84]:
		_paving(x-.09,x+.09,-54.7,-16.8,ASH,.062,MASONRY)
		_paving(x-.09,x+.09,-147.3,-84.8,ASH,.067,MASONRY)
	for z:float in [-61.1,-69.0]:
		_paving(-91.2,-19.85,z-.12,z+.12,ASH,.062,MASONRY)
		_paving(21,98,z-.12,z+.12,ASH,.062,MASONRY)
	# Narrow variegated stone edging around the civic square.
	for x:float in [-18.5,18.5]:
		_paving(x-.17,x+.17,-82,-55.7,Color("938274"),.072,MASONRY)
	for z:float in [-81.8,-55.8]:
		_paving(-18.6,18.6,z-.17,z+.17,Color("998979"),.072,MASONRY)

func _local_solid(at:Vector3,u:Vector3,w:float,h:float,d:float) -> void:
	if absf(u.x)>.8: _solid(at,w,h,d)
	else: _solid(at,d,h,w)

func _lantern(p:Vector3,u:Vector3) -> void:
	var n := u.cross(UP)
	_slab(p+n*.29+UP*.85,u,.093,.079,.7,INK)
	_slab(p+n*.57+UP*.59,u,.064,.31,.067,INK)
	_slab(p+n*.57,u,.40,.56,.40,INK)
	_slab(p+n*.57+UP*.09,u,.428,.38,.426,SUN,GLOW)
	_round(p+n*.57+UP*.55,.36,.06,.29,INK,TRIM,6,false)

func _banner(at:Vector3,u:Vector3,w:float,h:float,c:Color) -> void:
	var n := u.cross(UP)
	_slab(at+UP*h+n*.11,u,w+.46,.094,.18,GOLD)
	_panel(at+n*.14,u,w,h,c,FLAG)
	_panel(at+n*.152+UP*(h*.55-w*.29),u,w*.58,w*.58,INK,CREST)
	for s: float in [-1.,1.]:
		_quad(at+n*.14,at+n*.14+u*s*w*.5,at+n*.14+u*s*w*.5-DOWN*0.02-UP*w*.47,at+n*.14-UP*.17,c,TRIM)

func _vault(p:Vector3,u:Vector3,r:float,spring:float,depth:float,cap:float,segments:int=20) -> void:
	var out := u.cross(UP)
	# A true round opening: matching intrados, archivolt, voussoirs and spandrels.
	var center := p+UP*spring
	for i in segments:
		var a := PI*i/segments
		var b := PI*(i+1)/segments
		var da := u*cos(a)+UP*sin(a)
		var db := u*cos(b)+UP*sin(b)
		var A := center+da*r
		var B := center+db*r
		var thick := clampf(.135*r,.24,.82)
		var outer_a := center+da*(r+thick)
		var outer_b := center+db*(r+thick)
		for side:float in [-1.,1.]:
			var v := out*depth*.5*side
			var upper_a := p+u*r*cos(a)+UP*cap
			var upper_b := p+u*r*cos(b)+UP*cap
			_quad(B+v,A+v,upper_a+v,upper_b+v,CREAM,MASONRY)
			v += out*.123*side
			_quad(A+v,B+v,outer_b+v,outer_a+v,LIGHT.darkened((i%3)*.044))
		var dd := out*(.5*depth+.13)
		_quad(A-dd,B-dd,B+dd,A+dd,STONE.darkened(.1),MASONRY)
		_quad(outer_a-dd,outer_a+dd,outer_b+dd,outer_b-dd,STONE)
		var w := absf(cos(a)-cos(b))*r
		var y := minf(A.y,B.y)
		var tile := p+u*((cos(a)+cos(b))*r*.5)
		tile.y = y
		_local_solid(tile,u,w,p.y+cap-y,depth)
	_slab(p+UP*cap,u,r*2+.4,.43,depth+.63,LIGHT)
	_slab(p+UP*(cap-.25),u,r*2+.35,.19,depth+.4,ASH)
	city_counts.arches += 1

func _gate(x:float,z:float,u:Vector3,r:float,spring:float,hero:bool) -> void:
	var p := _at(x,z)
	var n := u.cross(UP)
	var height := spring+r+2.5
	var dep := 5.6 if hero else 4.8
	_vault(p,u,r,spring,dep,height,24)
	for side:float in [-1.,1.]:
		var q := p+u*side*(r+3.05)
		var h := height+2.15
		_slab(q-UP*.72,u,6.08,h+.72,dep+.84,CREAM,MASONRY)
		_local_solid(q-UP*.62,u,6.08,h+1.14,dep+.84)
		for mark: float in [.54,spring-.33,h-1.13,h]:
			_slab(q+UP*mark,u,6.56,.39,dep+1.31,LIGHT)
			_slab(q+UP*(mark-.12),u,6.21,.12,dep+1.14,ASH)
		for face:float in [-1.,1.]:
			var outer := q+n*face*(dep*.5+.45)
			_banner(outer+UP*(spring+.09),u*face,2.28,5.1,VERDIGRIS if hero else BURGUNDY)
			for j:float in [-1.,1.]:
				var pilaster := outer+u*j*2.44
				_slab(pilaster,u,.61,h-.33,.49,LIGHT,MASONRY)
				_slab(pilaster,u,.9,1.43,.79,STONE,MASONRY)
				_lantern(outer+u*j*1.64+UP*3.15,u*face)
				_panel(outer+u*j*1.19+UP*(h-5.2),u*face,.8,2.58,GLASS,WINDOW)
		_spire(q+UP*(h+.23),3.66,11.0 if hero else 7.0,SLATE if hero else VERDIGRIS)
		_local_solid(q+UP*h,u,4.15,8.7 if hero else 5.8,4.15)
		city_counts.towers += 1
	for face:float in [-1.,1.]:
		var v := n*face
		var lock := p+UP*(spring+r+.22)+v*(dep*.5+.22)
		_slab(lock,u,1.53,1.88,.55,LIGHT)
		_panel(lock+v*.29+UP*.31,u*face,1.23,1.23,INK,CREST)
		for i in range(-3,4):
			if i==0: continue
			_panel(p+v*(dep*.5+.05)+UP*(height-1.85)+u*i*r*.266,u*face,.52,1.27,GLASS,WINDOW)
	for j in range(-4,5):
		_slab(p+UP*(height+.43)+u*j*(2.0*r/9.),u,r*.134,1.07,dep+.04,SAND,MASONRY)

func _wall(x1:float,z1:float,x2:float,z2:float) -> void:
	var a := _at(x1,z1)
	var b := _at(x2,z2)
	var u := Vector3(x2-x1,0,z2-z1).normalized()
	var n := u.cross(UP)
	var num := ceili(a.distance_to(b)/11.)
	var width := Vector2(x1-x2,z1-z2).length()/num
	for j in num:
		var p := a.lerp(b,(float(j)+.5)/num)
		var h := 8.4+.48*sin(PI*j/num)
		_slab(p-UP*.8,u,width+.03,h+.85,2.72,STONE,MASONRY)
		_local_solid(p-UP*.79,u,width,h+1.5,2.95)
		_slab(p+UP*(h-.39),u,width+.03,.3,3.11,ASH)
		_slab(p+UP*h,u,width+.06,.32,3.37,LIGHT)
		for face:float in [-1.,1.]:
			var out := n*face
			var q := p+out*1.38
			_slab(q+UP*(h+.32),u,width,.68,.59,SAND,MASONRY)
			for k in 5:
				var offset := u*float(k-2)*width*.2
				_slab(q+offset+UP*(h+1.0),u,width*.109,.93,.64,LIGHT,MASONRY)
				_slab(q+offset+UP*(h+1.91),u,width*.117,.15,.77,CREAM)
			for k:float in [-.28,.28]:
				_panel(q+u*width*k+UP*(h-2.22),u*face,.4,1.08,GLASS,WINDOW)
			var pil := q+u*width*.48+out*.2
			_slab(pil-UP*.8,u,.95,h+.78,.85,CREAM,MASONRY)
			_slab(pil-UP*.8,u,1.42,3.36,1.24,STONE,MASONRY)
			_slab(pil+UP*2.48,u,1.59,.30,1.44,LIGHT)

func _spire(p:Vector3,r:float,h:float,c:Color) -> void:
	_round(p,r,r*.81,h*.08,c,TILE,12,false)
	_round(p+UP*h*.08,r*.82,r*.53,h*.113,c.lightened(.07),TILE,12,false)
	_round(p+UP*h*.19,r*.54,r*.095,h*.67,c,TILE,12,false)
	_round(p+UP*h*.85,r*.105,r*.04,h*.13,GOLD,TRIM,10,false)
	_round(p+UP*h*.96,r*.091,r*.082,h*.043,GOLD,TRIM,8)
	_round(p+UP*h,r*.041,0.0,h*.15,GOLD,TRIM,8,false)

func _tower(x:float,z:float,r:float,h:float,c:Color,need_clock:bool=false) -> void:
	var p := _at(x,z)
	_box(p-UP*.69,r*1.90,h+1.0,r*1.90,CREAM,MASONRY)
	_solid(p-UP*.69,r*1.99,h+1.1,r*1.99)
	_solid(p+UP*h,r*1.03,r*2.43,r*1.03)
	for y:float in [1.4,h*.45,h-7.12,h-5.37,h-.62,h]:
		_box(p+UP*y,r*2.08,.34,r*2.08,LIGHT)
		_box(p+UP*(y-.15),r*2.01,.15,r*2.01,ASH)
	for j in 4:
		var u := X.rotated(UP,j*PI*.5)
		var out := u.cross(UP)
		var q := p+out*r*.957
		_slab(q+u*r*.865-UP*.38,u,.48,h+.49,.4,STONE,MASONRY)
		for w:float in [-.42,0.,.42]:
			_panel(q+u*w*r+UP*(h-4.93)+out*.072,u,r*.314,3.82,Color("34404b"),WINDOW)
			_slab(q+u*w*r+UP*(h-5.03),u,r*.36,.15,.38,LIGHT)
		for k in maxi(0,int((h-12.)/4.2)):
			_panel(q+UP*(k*4.14+3.06),u,r*.30,2.53,GLASS,WINDOW)
		if need_clock:
			_panel(q+UP*(h-7.85-r*1.35)+out*.075,u,1.38*r,1.38*r,INK,CLOCK)
		elif h>19.0:
			_banner(q+UP*(h-13.0),u,r*.60,5.,BURGUNDY)
	_spire(p+UP*(h+.28),r*1.52,r*(4.05 if need_clock else 3.25),c)
	city_counts.towers += 1

func _curtain() -> void:
	_gate(0,-20,X,5.82,6.91,true)
	_gate(0,-147,-X,5.16,5.32,false)
	_gate(-91,-65,Z,5.23,5.80,false)
	_gate(98,-65,-Z,5.23,5.80,false)
	for z: float in [-20.,-147.]:
		_wall(-91,z,-11.47,z)
		_wall(11.47,z,98,z)
	for x: float in [-91.,98.]:
		_wall(x,-147,x,-76.16)
		_wall(x,-53.84,x,-20)
	for j:Vector3 in [Vector3(-91,14,-20),Vector3(-91,15,-147),Vector3(98,17,-147),Vector3(98,15,-20),Vector3(57,12,-20),Vector3(-56,13,-20),Vector3(98,14,-109),Vector3(-91,13,-111),Vector3(-46,14,-147),Vector3(52,15,-147)]:
		_tower(j.x,j.z,3.87,j.y,_pick([VERDIGRIS,SLATE,COPPER]))

func _roof(p:Vector3,u:Vector3,w:float,d:float,h:float,col:Color,hip:float) -> void:
	# Slopes share a roof ridge, each side is actually pitched geometry.
	var n := u.cross(UP)
	var dx := u*(w*.5+.46)
	var dz := n*(d*.5+.51)
	var ridge := u*(w*.5+.46-hip)
	var a := p-dx+dz
	var b := p+dx+dz
	var c := p+dx-dz
	var f := p-dx-dz
	var l := p-ridge+UP*h
	var r := p+ridge+UP*h
	_quad(a,b,r,l,col,TILE)
	_quad(c,f,l,r,col.darkened(.07),TILE)
	_quad(b,c,r,r,col.darkened(.03),TILE)
	_quad(f,a,l,l,col.lightened(.06),TILE)
	_slab(p-UP*.25,u,w+.95,.27,d+1.11,col.darkened(.23))
	_slab(p-UP*.59,u,w+.58,.36,d+.66,CREAM)
	_slab(p-UP*.71,u,w+.35,.14,d+.34,ASH)
	_slab(p+UP*(h-.08),u,ridge.length()*2.0+.28,.21,.33,col.lightened(.1))
	if w>7.8:
		var chim := p+u*w*_r(-.38,.34)-n*d*_r(.061,.26)
		_slab(chim,u,.85,h+.77,.73,STONE,MASONRY)
		_slab(chim+UP*(h+.68),u,1.02,.26,.89,CREAM)
		_slab(chim+UP*(h+.95),u,.77,.10,.61,INK)
	if w>8.9 and h>2.52 and _rng.randf()<.58:
		var dormer := p+n*d*.31+u*_r(-.15,.15)*w
		_slab(dormer,u,1.77,1.83,1.54,STONE,STUCCO)
		_panel(dormer+n*.78+UP*.51,u,1.03,1.23,GLASS,WINDOW)
		_slab(dormer+UP*1.81,u,2.03,.24,1.85,col.darkened(.14),TILE)
		_quad(dormer+UP*2.04+n*.96-u,dormer+UP*2.04+n*.96+u,dormer+UP*2.84+n*.96,dormer+UP*2.84+n*.96,col,TILE)
		for side: float in [-1.,1.]:
			var edge := dormer+UP*2.04+u*side
			var apex := dormer+UP*2.84
			_quad(edge+n*.96,edge-n*.96,apex-n*.96,apex+n*.96,col,TILE)

func _balcony(p:Vector3,u:Vector3,w:float) -> void:
	var n := u.cross(UP)
	_slab(p+n*.61,u,w,.23,1.32,STONE)
	_slab(p+n*1.23+UP*.98,u,w,.087,.077,INK)
	_slab(p+n*1.23+UP*.37,u,w,.066,.072,INK)
	var count := ceili(w/.27)
	for j in count+1:
		_slab(p+n*1.23+u*w*(float(j)/count-.5)+UP*.22,u,.042,.76,.046,INK)
	for sign_x:float in [-1.,1.]:
		var end := p+u*sign_x*w*.481
		_slab(end+n*.61+UP*.98,u,.07,.088,1.24,INK)
		_slab(end+n*.43-UP*.43,u,.29,.52,.79,ASH)
	_slab(p+n*1.21+UP*.45,u,w*.38,.28,.31,COPPER)
	_slab(p+n*1.19+UP*.71,u,w*.42,.27,.37,Color("516f44"),VINE)
	city_counts.balconies += 1

func _awning(p:Vector3,u:Vector3,w:float,depth:float,cloth:Color) -> void:
	var n := u.cross(UP)
	var a := p+n*depth
	var l := u*w*.5
	_quad(a-l,a+l,p+l+UP*.71,p-l+UP*.71,cloth,DRAPE)
	_panel(a-UP*.32,u,w,.32,cloth,DRAPE)
	_slab(a-UP*.34,u,w+.13,.078,.093,WOOD)
	for side:float in [-1.,1.]:
		_slab(p+u*side*w*.47+n*depth*.5,u,.074,.113,depth,WOOD)
	city_counts.awnings += 1

func _facade(a:Vector3,u:Vector3,w:float,floors:int,story:float,rich:bool,front:bool,shutter:Color,coat:Color=CREAM) -> void:
	var n := u.cross(UP)
	var p := a+n*.041
	var cols := maxi(2,roundi(w/2.94))
	var cell := w/cols
	var doorway := _rng.randi_range(0,cols-1)
	var merchants := rich and front
	_panel(a+UP*(floors*story),u,w,.74,coat,STUCCO)
	for j in cols:
		var q := p+u*(cell*(j+.5)-w*.5)
		for k in floors:
			var base := q+UP*(k*story)
			var width := clampf(cell*.48,1.06,1.68)
			if k==0 and front and j==doorway:
				_panel(base-n*.041,u,cell,story,coat,STUCCO)
				_slab(base+n*.003-u*.967,u,.24,2.93,.24,STONE,MASONRY)
				_slab(base+n*.003+u*.967,u,.24,2.93,.24,STONE,MASONRY)
				_slab(base+UP*2.84,u,2.29,.23,.35,LIGHT)
				_panel(base+UP*.13+n*.042,u,1.74,2.7,WOOD,DOOR)
				_slab(base+n*.27,u,2.18,.18,.67,SAND)
				_slab(base+n*.128+u*.13+UP*1.31,u,.078,.39,.13,GOLD)
				if rich:
					_lantern(base+UP*2.37-u*1.11,u)
				continue
			var shop := merchants and k==0
			var wh := 2.27 if shop else minf(2.12,story*.59)
			var ww := cell*.79 if shop else width
			var low := .67 if shop else .72
			var tint := _pick([GLASS,GLASS,GLASS,Color("6f7c85"),Color("7c7c74"),Color("847466")])
			_bay(base-n*.041,u,cell,story,low,ww,wh,coat,tint,shop,front or rich)
			_slab(base+UP*(low-.12)+n*.054,u,ww+.17,.14,.34,LIGHT)
			if rich:
				_slab(base+UP*(low+wh)+n*.059,u,ww+.21,.135,.29,CREAM)
				if k>0 and _rng.randf()<.46:
					for side:float in [-1.,1.]:
						_panel(base+UP*low+n*.01+u*side*(ww*.5+.218),u,.38,wh,shutter,SHUTTER)
				if k==1 and j==doorway and w>7 and _rng.randf()<.82:
					_balcony(base+UP*.32,u,cell*.98)
			city_counts.windows += 1
	if merchants and _rng.randf()<.76:
		var col := _pick(AWNINGS)
		var sign_side := -1.0 if doorway>cols*.5 else 1.0
		var size := minf(w*.55,5.2)
		_awning(p+UP*2.95+u*sign_side*(w-size-.59)*.5,u,size,1.66,col)
		var sign_at := p+u*(cell*(doorway+.5)-w*.5)+UP*3.93
		_slab(sign_at+n*.78,u,.093,.11,1.60,INK)
		_slab(sign_at+n*1.06-UP*.99,u,.18,1.,.91,WOOD)
		_panel(sign_at+n*1.06-UP*.94+u*.10,n,.84,.84,INK,CREST)
		_panel(sign_at+n*1.06-UP*.94-u*.10,-n,.84,.84,INK,CREST)

func _house(x:float,z:float,w:float,d:float,floors:int,u:Vector3=Vector3.RIGHT,rich:bool=false,forced_roof:Color=Color.TRANSPARENT) -> void:
	var p := _at(x,z)
	var n := u.cross(UP)
	var story := _r(3.22,3.56)
	var h := story*floors+.74
	var roof_h := minf(.37*d,_r(2.47,4.12))
	var tint := _pick(WALLS)
	var roof_color := _pick(ROOFS) if forced_roof.a<.5 else forced_roof
	var sill := tint.darkened(.13)
	var shutter := _pick([SLATE,WOOD,VERDIGRIS,Color("917262"),Color("5f756b")])
	# The elevations below are built as pierced walls. A backing box here
	# would occlude the glazing inside each real window reveal.
	var summit := p+UP*h
	_quad(summit-u*w*.5+n*d*.5,summit+u*w*.5+n*d*.5,summit+u*w*.5-n*d*.5,summit-u*w*.5-n*d*.5,tint,STUCCO)
	_local_solid(p-UP*.5,u,w+.33,h+.65,d+.33)
	_local_solid(p+UP*h,u,w*.90,roof_h*.86,d*.72)
	_slab(p-UP*.49,u,w+.17,1.04,d+.17,sill,MASONRY)
	_slab(p+UP*.49,u,w+.26,.16,d+.26,SAND)
	for i in range(1,floors):
		var y := i*story+.24
		_slab(p+UP*y,u,w+.16,.145,d+.16,CREAM)
		if rich:
			_slab(p+UP*(y-.116),u,w+.15,.081,d+.15,sill)
	for side:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			_slab(p+u*side*(w*.5-.11)+n*end*(d*.5-.13)-UP*.43,u,.47,h+.27,.53,sill,MASONRY)
	_facade(p+n*d*.5,u,w,floors,story,rich,true,shutter,tint)
	_facade(p-n*d*.5,-u,w,floors,story,false,false,shutter,tint)
	for side:float in [-1.,1.]:
		_facade(p+u*w*.5*side,-n*side,d,floors,story,rich and side>0,false,shutter,tint)
	_roof(p+UP*h,u,w,d,roof_h,roof_color,_r(.12,w*.372))
	city_counts.buildings += 1

func _row(x1:float,x2:float,z:float,depth:float,count:int,south:bool,rich:bool=false) -> void:
	var x := x1
	var target := (x2-x1)/float(count)
	for j in count:
		var edge := x2 if j==count-1 else x1+target*(j+1)+_r(-1.23,1.23)
		var levels := _rng.randi_range(2,4)
		if rich and levels==2: levels=3
		_house((x+edge)*.5,z+_r(-.45,.45),edge-x-.32,depth-_r(.12,.93),levels,X if south else -X,rich)
		x = edge

func _street_plan() -> void:
	# The south street is individually plotted; its canopy line opens onto a
	# transverse square. The other blocks step back by different amounts.
	for side:float in [-1.,1.]:
		var u := Z*side
		if side < 0:
			# Preserve the legacy random stream for every unmodified lot.
			var groups := _groups
			var boxes := _collision
			var counts := city_counts.duplicate()
			_groups = {}
			_collision = {}
			_house(-12.01,-32.55,11.34,10.32,3,u,true,COPPER)
			_groups = groups
			_collision = boxes
			city_counts = counts
			OLD_TOWN.new().shop(self)
		else:
			_house(12.01,-32.55,11.34,10.32,4,u,true,SLATE)
		_house(12.72*side,-49.62,11.77,11.65,4 if side<0 else 3,u,true,VERDIGRIS if side<0 else COPPER)
		_house(22.45*side,-49.84,11.58,7.40,3,u,true)
		_house(31.84*side,-49.66,11.73,10.35,2 if side>0 else 4,-u,true)
		_house(22.17*side,-33.17,11.15,9.05,2,u)
		_house(32.12*side,-33.22,11.65,10.21,3,-u,true)
		_house(25.23*side,-77.59,11.83,10.58,3,u,true)
		_house(34.04*side,-77.54,11.23,6.28,4,-u,true)
	for pair:Vector2 in [Vector2(-84.2,-43.9),Vector2(44.3,88.1)]:
		_row(pair.x,pair.y,-32.77,10.55,4,true)
		_row(pair.x,pair.y,-50.60,12.78,4,false,true)
		_row(pair.x,pair.y,-79.13,12.21,4,true,true)
		_row(pair.x,pair.y,-94.17,10.85,4,false)
	_row(-84.1,-43.93,-112.61,11.03,4,true)
	_row(-84.0,-61.82,-132.78,12.87,2,true)
	_row(-36.53,-6.16,-112.03,11.75,3,true,true)
	_row(-36.52,-5.80,-133.04,11.74,3,true)
	_row(54.6,87.11,-112.76,11.62,3,true)
	_row(55.71,87.33,-133.54,12.32,3,true)
	_row(7.71,37.18,-93.62,11.67,3,true,true)
	_house(-31.1,-93.0,11.83,11.53,3,-Z,true)
	_house(9.73,-131.8,11.08,8.16,3,Z,true)
	_house(10.71,-113.02,11.23,9.68,3,Z,true,VERDIGRIS)
	# The gallery over the west lane and a smaller covered passage in the east.
	for pt:Vector2 in [Vector2(-40.52,-50.44),Vector2(40.76,-77.91),Vector2(-40.48,-110.47),Vector2(39.81,-32.18)]:
		var p := _at(pt.x,pt.y)
		for s:float in [-1.,1.]:
			var pier := p+X*s*3.42
			_box(pier-UP*.34,1.33,7.1,2.58,CREAM,MASONRY)
			_solid(pier-UP*.4,1.33,7.25,2.58)
		_vault(p,X,2.77,3.42,2.42,6.74,12)
		_box(p+UP*7.1,8.86,2.91,2.70,LIGHT,STUCCO)
		_solid(p+UP*7.1,8.73,3.79,2.74)
		for ix in range(-1,2):
			_panel(p+X*ix*2.3+UP*7.56+Z*1.38,X,1.44,2.12,GLASS,WINDOW)
		_roof(p+UP*10.31,X,8.83,2.78,1.66,SLATE,1.5)

func _loggia(center:Vector3,u:Vector3,count:int,w:float,story:float) -> void:
	var n := u.cross(UP)
	var step := w/count
	for j in count+1:
		var p := center+u*(j*step-w*.5)
		_round(p-UP*.29,.53,.52,.84,STONE,MASONRY,10)
		_round(p+UP*.54,.34,.265,story-.54,LIGHT,TRIM,10)
		_round(p+UP*(story-.32),.32,.59,.33,CREAM,TRIM,10)
		_slab(p+UP*story,u,1.1,.22,1.1,LIGHT)
		_solid(p,.73,story+.18,.73)
		if j<count:
			_vault(p+u*step*.5,u,step*.50,story+.05,.74,story+step*.5+.61,10)
	_slab(center+UP*(story+step*.5+.96)-n*1.15,u,w+.89,.48,3.60,LIGHT)
	_local_solid(center+UP*(story+step*.5+.96)-n*1.15,u,w+.89,.51,3.60)
	_slab(center+UP*(story+step*.5+1.98)+n*.31,u,w+.66,.14,.22,ASH)
	for i in range(count*5+1):
		_slab(center+u*(i*w/(count*5)-w*.5)+UP*(story+step*.5+1.41)+n*.31,u,.15,.60,.15,CREAM)

func _dome(at:Vector3,r:float,c:Color) -> void:
	var drum := at+UP*.2
	_round(drum,r*.92,r*.92,r*.45,LIGHT,MASONRY,28)
	for j in 20:
		var a := j*TAU/20.
		var u := X.rotated(UP,a)
		var q := drum+u.cross(UP)*r*.922
		_panel(q+UP*.44,u,1.17,r*.35,GLASS,WINDOW)
		_slab(q+u*r*.139,u,.25,r*.47,.36,CREAM)
	var foot := drum+UP*r*.45
	_round(foot,r,r,.32,STONE,TRIM,32)
	for i in 11:
		var a := float(i)*PI/22.
		var b := float(i+1)*PI/22.
		_round(foot+UP*(sin(a)*r*.92+.32),cos(a)*r*.97,maxf(0.,cos(b)*r*.97),(sin(b)-sin(a))*r*.92,c.lightened(i*.009),TILE,32,false)
		if i==5 or i==1:
			_round(foot+UP*(sin(a)*r*.92+.31),cos(a)*r*.981,cos(a)*r*.975,.097,GOLD,TRIM,32,false)
	_round(foot+UP*(r*.90+.19),r*.184,r*.17,2.65,CREAM,MASONRY,12)
	_spire(foot+UP*(r*.90+2.64),r*.205,r*.69,SLATE)

func _civic_quarter() -> void:
	# Piazza clock hall, with its own arcaded porch and arched belfry.
	var hall := _at(-15,-93.34)
	# Preserve the original hall draw sequence so surrounding districts keep
	# their existing paint, roof selections and building layouts.
	var saved_groups := _groups
	var saved_collision := _collision
	var saved_counts := city_counts.duplicate()
	_groups = {}
	_collision = {}
	_house(-15,-93.34,18.92,12.79,4,X,true,SLATE)
	_groups = saved_groups
	_collision = saved_collision
	city_counts = saved_counts
	var square := SQUARE.new()
	square.hall(self,hall)
	_loggia(hall+Z*9.15,X,4,17.03,4.02)
	square.clock(self)
	square.plaza(self)
	_tower(-23.32,-95.31,2.81,20.3,SLATE)
	_banner(hall+Z*6.93+UP*6.6,X,1.88,6.18,VERDIGRIS)
	# The observatory occupies three wings, with a sheltered court and
	# a copper dome rising well above the southern line of eaves.
	_house(33.5,-131.55,32.2,12.51,4,X,true,SLATE)
	_house(22.48,-115.92,16.06,9.41,3,-Z,true,VERDIGRIS)
	_house(44.55,-116.0,16.28,9.45,3,Z,true,VERDIGRIS)
	_loggia(_at(33.61,-122.35),X,3,12.0,4.14)
	_dome(_at(33.65,-131.04)+UP*16.5,8.12,VERDIGRIS)
	_solid(_at(33.65,-131.04)+UP*16.04,14.29,11.25,13.4)
	_tower(18.45,-133.84,3.24,25.10,SLATE)
	_tower(48.27,-133.84,3.24,25.10,SLATE)
	_tower(47.84,-109.94,2.42,19.05,COPPER)
	_tower(19.28,-109.89,2.42,19.04,COPPER)
	_tower(-62.08,-49.9,2.43,17.28,SLATE)
	_tower(78.9,-92.45,2.55,19.4,COPPER)
	_tower(-74.5,-116.47,3.24,24.12,VERDIGRIS)
	_tower(-39.3,-137.97,2.50,20.75,SLATE)
	# Scale cue at the crossing, deliberately offset from the clear ring route.
	_fountain(8.0,-73.01,1.0)
	_fountain(-53.10,-129.91,.67)
	_avenue_lamps()

func _fountain(x:float,z:float,s:float) -> void:
	var p := _at(x,z)
	_round(p-UP*.16,3.42*s,3.42*s,.49,STONE,MASONRY,32)
	_round(p+UP*.31,3.25*s,3.25*s,.52,CREAM,MASONRY,32)
	_round(p+UP*.81,3.43*s,3.43*s,.22,LIGHT,TRIM,32)
	_round(p+UP*1.039,3.09*s,3.09*s,.012,Color("539b9e"),POOL,32)
	_round(p+UP*1.04,1.09*s,.47*s,1.35*s,VERDIGRIS,TRIM,16)
	_round(p+UP*(1.04+s*1.29),.36*s,1.67*s,.58*s,LIGHT,TRIM,24)
	_round(p+UP*(1.04+s*1.86),1.68*s,1.68*s,.14*s,GOLD,TRIM,24)
	_round(p+UP*(1.04+s*2.02),1.54*s,1.54*s,.02*s,Color("63a9b0"),POOL,20)
	_round(p+UP*(1.04+s*2.01),.42*s,.17*s,1.8*s,VERDIGRIS,TRIM,12)
	_round(p+UP*(1.04+s*3.7),.2*s,.5*s,.50*s,GOLD,TRIM,12)
	_round(p+UP*(1.04+s*4.2),.5*s,.02*s,.88*s,GOLD,TRIM,12)
	for i in 10:
		var v := X.rotated(UP,i*TAU/10.)
		for j in 5:
			var t := float(j)/5.
			var t1 := float(j+1)/5.
			var a := p+v*s*(1.6+t*.63)+UP*(1.04+(2.01-2.*t*t)*s)
			var b := p+v*s*(1.6+t1*.63)+UP*(1.04+(2.01-2.*t1*t1)*s)
			_quad(a-.041*X,a+.041*X,b+.041*X,b-.041*X,Color("99d8d7"),POOL)
	world.add_solid(p,3.3*s,1.15)
	_solid(p,2.89*s,2.7*s+.66,2.89*s)

func _avenue_lamps() -> void:
	for v:Vector2 in [Vector2(-5.21,-26.1),Vector2(5.18,-26.1),Vector2(-5.17,-55.2),Vector2(5.19,-55.2),Vector2(-5.08,-79.95),Vector2(5.02,-79.94),Vector2(-4.96,-105),Vector2(4.96,-105),Vector2(-4.88,-121),Vector2(4.88,-121),Vector2(-47,-60.12),Vector2(44,-59.99),Vector2(71,-59.76),Vector2(-76,-60.37)]:
		var p := _at(v.x,v.y)
		_round(p,.42,.31,.62,STONE,MASONRY,8)
		_round(p+UP*.61,.13,.073,3.54,INK,TRIM,8)
		_round(p+UP*4.06,.18,.04,.58,GOLD,TRIM,8)
		for side:float in [-1.,1.]:
			_lantern(p+UP*3.05,X*side)
		_solid(p,.42,4.13,.42)

func _cypress(x:float,z:float,h:float) -> void:
	var p := _at(x,z)
	_round(p,.63,.78,1.00,Color("bf8766"),MASONRY,10)
	_round(p+UP*.88,.84,.84,.18,Color("e0ab84"),TRIM,10)
	_round(p+UP*1.02,.18,.11,h*.44,WOOD,TRIM,8)
	_leaf(p+UP*1.28,h*.156,h,Color("45664d"))
	_solid(p,1.03,h*.87,1.03)

func _counter(x:float,z:float,front:float,cloth:Color) -> void:
	var p := _at(x,z)
	var u := X*front
	var n := u.cross(UP)
	_slab(p,u,4.31,1.01,1.55,WOOD,DOOR)
	_slab(p+UP*.99,u,4.47,.12,1.73,Color("a67d5a"))
	for side:float in [-1.,1.]:
		_slab(p+u*side*1.98-n*.68,u,.12,3.65,.12,WOOD)
		_slab(p+u*side*1.99+n*.74,u,.12,2.95,.12,WOOD)
	_awning(p-n*.79+UP*2.97,u,4.88,2.23,cloth)
	_solid(p,4.39,1.29,1.62)
	for i in 4:
		var q := p+u*(i-1.5)*1.02+UP*1.12
		_slab(q,u,.88,.17,1.18,Color("be9568"))
		var tint := _pick([Color("ba5841"),Color("a98658"),Color("e1b45d"),Color("91a264"),Color("ae6752")])
		for ix in 3:
			for iz in 4:
				var fruit := q+u*(ix-1)*.226+n*(iz-1.5)*.236+UP*.158
				_round(fruit,.127,.09,_r(.17,.32),tint.lightened(_r(0,.08)),TRIM,5)

func _markets() -> void:
	for i in 3:
		_counter(-15.47+i*5.73,-57.71,-1,_pick(AWNINGS))
	_counter(14.76,-57.91,-1,VERDIGRIS)
	_counter(15.62,-78.95,1,BURGUNDY)
	_counter(-66.3,-124.02,-1,SLATE)
	_counter(-59.3,-124.07,-1,BURGUNDY)
	for row:Array in [[-17.44,-73.33,5.25],[-17.26,-60.61,5.48],[17.22,-61.81,4.15],[17.08,-74.33,5.04],[30.81,-119.21,6.8],[36.67,-119.1,6.6],[-57.92,-134.5,6.5],[-47.57,-134.7,5.6],[-52.8,-121.29,5.75],[-28.75,-73.76,3.69],[56.64,-60.6,5.82],[-55.89,-60.65,5.2],[5.35,-122.0,4.5],[-5.37,-120.0,4.78]]:
		_cypress(row[0],row[1],row[2])
	for p2:Vector2 in [Vector2(15,-71.8),Vector2(-14.5,-71.23),Vector2(-47.42,-132.8),Vector2(33,-107.16)]:
		var p := _at(p2.x,p2.y)
		_box(p+UP*.53,2.74,.12,.65,WOOD)
		_box(p+UP*.83-Z*.29,2.74,.31,.12,WOOD)
		for sign_x:float in [-1.,1.]:
			_box(p+X*sign_x*.98,.15,.65,.49,INK)
			_box(p+X*sign_x*.98-Z*.29,.12,1.22,.12,INK)
		_solid(p,2.73,1.18,.72)

# Six-sided, chamfered stone casing. Every house is a shell of wall bays;
# the pane is genuinely behind the wall, with a raised bevel and deep return.
func _bay(p:Vector3,u:Vector3,w:float,h:float,y:float,b:float,t:float,wall:Color,glass:Color,shop:bool,rich:bool) -> void:
	var n := u.cross(UP)
	var edge := (w-b)*.5
	var q := p+UP*y
	var x := u*b*.5
	var top := q+UP*t
	var c := clampf(b*.162,.13,.245)
	_panel(p,u,w,y,wall,STUCCO)
	_panel(top,u,w,maxf(.01,h-y-t),wall,STUCCO)
	_panel(q-u*(w+b)*.25,u,edge,t,wall,STUCCO)
	_panel(q+u*(w+b)*.25,u,edge,t,wall,STUCCO)
	_quad(top+x-UP*c,top+x,top+x-u*c,top+x-u*c,wall,STUCCO)
	_quad(top-x,top-x-UP*c,top-x+u*c,top-x+u*c,wall,STUCCO)
	var rim := .098 if rich else .083
	var outer := [q-x,q+x,top+x-UP*c,top+x-u*c,top-x+u*c,top-x-UP*c]
	var step_x := u*rim
	var step_y := UP*rim
	var front := n*(.067 if rich else .048)
	var back := n*(.215 if shop else .163)
	var near := [q-x+step_x+step_y,q+x-step_x+step_y,top+x-UP*c-step_x-step_y*.42,top+x-u*c-step_y-step_x*.42,top-x+u*c-step_y+step_x*.42,top-x-UP*c+step_x-step_y*.42]
	for i in 6:
		var j := (i+1)%6
		var a:Vector3 = near[i]
		var d:Vector3 = near[j]
		_quad(outer[i],outer[j],d+front,a+front,LIGHT if i!=3 else CREAM)
		_quad(a+front,d+front,d-back,a-back,ASH if i in [2,3,4] else STONE)
	# Back panel overhangs the cutout so no light leaks at the chamfers.
	_panel(q-back+UP*(rim-.006),u,b-rim*1.87,t-rim*1.87,glass,SHOP_BAY if shop else GLASS_BAY)
	if rich or shop:
		var bar := q-back*.78+UP*rim
		_slab(bar,u,.046,t-2.*rim,.074,WOOD)
		_slab(bar+UP*(t-2.*rim)*.666,u,b-2.*rim,.051,.065,WOOD)
	city_counts.recessed += 1


# SOUTH BANK — cross the old gateway into the travelling fairs' quarter.
# Keep both centre lines clear for the existing tutorial and courier.
func _south_bank() -> void:
	_paving(-91.8,98.9,-19.4,48.,Color("d2c6aa"),.023)
	_paving(-9.4,9.4,-13.49,48.,Color("dfd2b8"),.048)
	_paving(-88.,93.,5.05,14.96,Color("dfd2bd"),.042)
	_paving(-72.,-37.,-2.04,33.64,Color("c2b9a7"),.05)
	_paving(24.84,65.,15.,30.65,Color("e2d4b9"),.048)
	for sign_x:float in [-1.,1.]:
		_paving(7.9*sign_x-.18,7.9*sign_x+.18,-14.,47.,ASH,.066,MASONRY)
		_paving(8.84*sign_x-.075,8.84*sign_x+.075,-14.,47.,STONE,.066,MASONRY)
	for z:float in [5.43,14.53]:
		_paving(9.4,93,z-.11,z+.11,ASH,.057,MASONRY)
		_paving(-89,-9.4,z-.11,z+.11,ASH,.058,MASONRY)
	_row(-87.,-39.,-7.2,11.5,4,true,true)
	_row(-34.,-13.,-7.2,11.4,2,true,true)
	_row(13.,42.5,-7.1,11.7,3,true,true)
	_row(48.,90.,-7.35,11.4,4,true,true)
	_row(-87.,-20.,40.54,10.9,6,false)
	_row(20.,92.,40.75,11.6,6,false)
	_house(-81.02,23.,13.33,10.,3,-Z,true,SLATE)
	_house(-26.5,24.1,13.5,14.,3,Z,true,COPPER)
	# Advance the same house RNG without committing its old geometry, so
	# later quarters and their authored texture colours are unchanged.
	var retained_groups := _groups
	var retained_boxes := _collision
	var retained_counts := city_counts.duplicate()
	_groups = {}
	_collision = {}
	_house(17.,24.,13.45,10.5,3,-Z,true,VERDIGRIS)
	_groups = retained_groups
	_collision = retained_boxes
	city_counts = retained_counts
	ARRIVALS.new().inn(self)
	_house(84.,24.,14.6,11.4,4,Z,true,SLATE)
	# Palazzo of the nine winds: open colonnade on the garden side.
	_house(68.7,23.85,14.1,11.61,3,Z,true,COPPER)
	_loggia(_at(60.34,23.85),Z,4,14.5,3.92)
	_tower(75.52,29.61,2.76,17.7,VERDIGRIS)
	_fountain(40.8,23.32,.98)
	for q:Vector2 in [Vector2(26.,18.),Vector2(26.,29.),Vector2(54.,18.),Vector2(54.,29.),Vector2(-36.,29.),Vector2(-36.,-.3),Vector2(-73.,28.),Vector2(-73.,1.)]:
		_cypress(q.x,q.y,5.78)
	for i in 3:
		_counter(31.+i*6.2,32.45,-1.,AWNINGS[i])
	for j:float in [-1.,1.]:
		for z:float in [-9.,3.,18.,29.]:
			_lamp(_at(j*9.,z))
	_iron_tower(_at(-55.,16.))
	ARRIVALS.new().arrival(self)

# EAST BANK — silk merchants' north lane, vaulted basilica and bell garden.
func _east_bank() -> void:
	_paving(98.9,178.0,-147.8,-19.4,Color("c7bdac"),.023)
	_paving(97.9,178.,-70.,-60.,Color("e5d7b9"),.044)
	_paving(118.,164.,-78.,-69.99,Color("ddcdb8"),.048)
	_paving(142.,150.,-133.,-49.,Color("e2d7c8"),.055)
	_paving(107.,171.,-47.5,-40.,Color("e2d7c8"),.041)
	for z:float in [-69.1,-60.9]:
		_paving(98,178,z-.10,z+.10,ASH,.063,MASONRY)
	for x:float in [141.77,150.23]:
		_paving(x-.10,x+.10,-132.,-70.1,ASH,.067,MASONRY)
	_row(107.,133.,-139.25,10.55,2,true)
	_row(156.,176.,-139.,10.5,2,true)
	for i in 4:
		var z := -80.6-i*13.1
		_house(110.7,z,12.37,10.62,2+i%2,-Z,true)
		_house(169.9,z,12.56,10.03,3+i%2,Z,true)
	_row(106.,136.,-53.85,10.32,3,true,true)
	_row(156.,176.,-53.85,10.32,2,true,true)
	_row(107.,153.,-29.,12.47,4,false,true)
	_house(166.,-30.,11.72,11.18,3,-X,true,SLATE)
	_loggia(_at(128.,-37.1),-X,6,24.,3.47)
	_fountain(146.,-54.,.70)
	_counter(117.84,-46.,1.,AWNINGS[2])
	_counter(125.,-46.,1.,AWNINGS[0])
	_counter(168.,-45.8,1.,AWNINGS[3])
	for q:Vector2 in [Vector2(115.,-73.),Vector2(125.,-73.),Vector2(132.,-74.),Vector2(160.,-74.),Vector2(137.,-129.),Vector2(156.,-129.)]:
		_cypress(q.x,q.y,5.51)
	for x:float in [106.,118.,135.,157.,171.]:
		_lamp(_at(x,-59.94))
		_lamp(_at(x,-70.16))
	_basilica(_at(146.,-105.))
	_campanile(_at(123.,-87.))
	_parterres()

func _lamp(p:Vector3) -> void:
	_round(p-UP*.28,.44,.32,.81,STONE,MASONRY,8)
	_round(p+UP*.5,.13,.089,3.23,INK,TRIM,8)
	_round(p+UP*3.67,.23,.035,.69,GOLD,TRIM,8)
	for s:float in [1.,-1.]: _lantern(p+UP*2.7,X*s)
	_solid(p,.46,3.8,.46)

# Small extruded rectangular beams form the open trusses, metal ornaments,
# dome ribs, and carved pediments. No texture masquerades as open lattice.
func _beam(a:Vector3,b:Vector3,w:float,tint:Color) -> void:
	var axis := (b-a).normalized()
	if axis.length_squared()<.5:return
	var side := axis.cross(X if absf(axis.x)<.92 else Z).normalized()*w*.5
	var v := side.cross(axis).normalized()*w*.5
	_quad(a+side+v,b+side+v,b-side+v,a-side+v,tint)
	_quad(a-side+v,b-side+v,b-side-v,a-side-v,tint.darkened(.09))
	_quad(a-side-v,b-side-v,b+side-v,a+side-v,tint)
	_quad(a+side-v,b+side-v,b+side+v,a+side+v,tint.lightened(.04))

func _hoop(at:Vector3,u:Vector3,v:Vector3,rad:float,width:float,tint:Color,steps:int=24) -> void:
	for j in steps:
		var a := j*TAU/steps
		var b := (j+1)*TAU/steps
		_beam(at+rad*(u*cos(a)+v*sin(a)),at+rad*(u*cos(b)+v*sin(b)),width,tint)

func _compass(p:Vector3,s:float=1.) -> void:
	_hoop(p,X,UP,2.29*s,.171*s,GOLD)
	_hoop(p,Z.rotated(X,.441),X,1.91*s,.134*s,VERDIGRIS)
	_hoop(p,Z,UP.rotated(Z,.72),1.55*s,.124*s,GOLD)
	_beam(p-(UP+X*.395)*3.*s,p+(UP+X*.395)*3.4*s,.145*s,GOLD)
	_round(p-UP*.71*s,.07*s,.63*s,.71*s,GOLD,TRIM,8,false)
	_round(p,.63*s,.03*s,.71*s,GOLD,TRIM,8,false)

# Formal parterres link the two newer wards. The open cross runs straight
# through from the old southern avenue to the lane facing the dome.
func _parterres() -> void:
	_paving(98.9,176.,5.05,14.96,Color("dfd2bd"),.042)
	_paving(141.7,150.3,-19.4,47.,Color("decfb5"),.053)
	_paving(99.,105.,-17.,47.,Color("cfc1a6"),.037)
	_paving(170.,176.,-17.,46.,Color("cfc1a6"),.037)
	for z:float in [-16.,32.,44.]:
		_paving(99.,176.,z-1.8,z+1.8,Color("d6cbb4"),.047)
	for z:float in [-5.3,23.3]:
		for x:float in [113.,131.5,160.]:
			# Boxwood frames with two-tone ribbons of flowering sage.
			for side:float in [-1.,1.]:
				_hedge(x,z+side*5.88,13.06,.79,.74)
				_hedge(x+side*6.15,z,.83,11.24,.81)
				_hedge(x+side*3.08,z,1.49,8.08,.49)
				for i in 10:
					var q:=_at(x+side*3.08+sin(i*2.3)*.23,z-3.48+i*.78)
					_leaf(q+UP*.31,.58,.53,Color("a98aaa") if side>0. else Color("dba198"))
			_cypress(x,z,4.54 if x<150. else 6.27)
			_paving(x-1.46,x+1.46,z-5.34,z+5.34,Color("c5ad8f"),.04)
		_paving(120.46,124.,z-8.,z+8.,Color("dcc9ae"),.045)
	for x:float in [107.,114.,121.,128.,135.,156.,163.,170.]:
		_cypress(x,38.,5.24)
	for x:float in [105.,138.,154.,170.]:
		_lamp(_at(x,4.04))
		_lamp(_at(x,15.81))
	for x:float in [119.,164.]:
		var p:=_at(x,10.)
		for i in 16:
			var a:=i*TAU/16.
			var b:=(i+1)*TAU/16.
			var v:=X*cos(a)+Z*sin(a)
			var w:=X*cos(b)+Z*sin(b)
			var q:=p+v*3.65
			var r:=p+w*3.65
			q.y=world.height_at(q.x,q.z)+.067
			r.y=world.height_at(r.x,r.z)+.067
			_quad(p+UP*.067,q,r,r,INLAY if i%2==0 else CREAM)

func _hedge(x:float,z:float,w:float,d:float,h:float) -> void:
	var q:=_at(x,z)
	_box(q-UP*.16,w+.14,.36,d+.14,STONE,MASONRY)
	_box(q+UP*.19,w,h-.14,d,Color("58744b"),VINE)
	_box(q+UP*(h+.02),w-.16,.115,d-.16,Color("849853"),VINE)
	_solid(q-UP*.14,w,h+.25,d)


func _iron_tower(p:Vector3) -> void:
	# The old surveyors' tower. Four splayed, curved lattices support three
	# galleries. All four axes are real walk-through openings under the legs.
	var steel := Color("4c5350")
	var bronze := Color("877054")
	var azur := Color("457370")
	var levels := [Vector3(0.,10.65,1.49),Vector3(4.,9.14,1.31),Vector3(8.,7.89,1.15),
		Vector3(12.,6.76,1.04),Vector3(15.,6.04,.92),Vector3(19.,5.26,.83),
		Vector3(23.,4.62,.75),Vector3(26.5,4.13,.69),Vector3(30.,3.62,.63),
		Vector3(34.,3.04,.57),Vector3(38.,2.66,.51),Vector3(42.,2.23,.47),
		Vector3(46.,1.86,.4),Vector3(50.,1.55,.36),Vector3(54.,1.29,.34)]
	for k in 4:
		var u := X.rotated(UP,k*PI*.5)
		var n := u.cross(UP)
		var corner := u+n
		var base := p+corner*10.66
		_box(base-UP*.75,4.19,2.03,4.19,STONE,MASONRY)
		_box(base+UP*1.17,4.58,.38,4.58,CREAM)
		_box(base+UP*1.51,3.67,.26,3.67,STEEL)
		_solid(base-UP*.75,4.38,2.52,4.38)
		for i in range(levels.size()-1):
			var lo:Vector3=levels[i]
			var hi:Vector3=levels[i+1]
			var a := p+UP*lo.x+corner*lo.y
			var b := p+UP*hi.x+corner*hi.y
			var y := hi.x-lo.x
			var s := maxf(.115,lo.z*.194)
			for col in 4:
				var direction := corner.rotated(UP,col*PI*.5)
				var next := corner.rotated(UP,(col+1)*PI*.5)
				var northwest := a+direction*lo.z
				var northeast := a+next*lo.z
				var southwest := b+direction*hi.z
				var southeast := b+next*hi.z
				_beam(northwest,southwest,s+.067,steel)
				_beam(southwest,southeast,s*.90,bronze)
				_beam(northwest,southeast,s*.57,steel)
				_beam(northeast,southwest,s*.57,bronze)
			# A platform level tie and crossed wind braces, above the access arches.
			if i>=4:
				var left := p+UP*lo.x+(n-u)*lo.y
				var top_left := p+UP*hi.x+(n-u)*hi.y
				_beam(a,left,s*.97,bronze)
				_beam(a,top_left,s,steel)
				_beam(left,b,s,steel)
				_solid(p+UP*lo.x+n*lerpf(lo.y,hi.y,.5),.49 if k%2==1 else 2.*lo.y,y,.49 if k%2==0 else 2.*lo.y)
			var pier := a.lerp(b,.5)-UP*y*.5
			var span := lo.z+hi.z+absf(lo.y-hi.y)
			_solid(pier,span,y+.07,span)
		# Curved spandrels carry a fine secondary web of steel.
		for i in 28:
			var a := float(i)*PI/28.
			var b := float(i+1)*PI/28.
			var q := p+u*8.99*cos(a)+n*(9.12-2.63*sin(a))+UP*(4.2+9.05*sin(a))
			var end := p+u*8.99*cos(b)+n*(9.12-2.63*sin(b))+UP*(4.2+9.05*sin(b))
			_beam(q,end,.35,bronze)
			_beam(q+UP*.5,end+UP*.5,.14,steel)
			var top := p+u*6.6*cos(a)+n*6.01+UP*14.9
			if i%2==0: _beam(q,top,.125,steel)
			if i%4==0: _beam(q,p+u*6.6*cos(b+.107)+n*6.01+UP*14.88,.112,bronze)
			if i>=4 and i<24:
				_local_solid(q,u,.99,15.02-q.y+p.y,.74)
	for ring:Vector2 in [Vector2(15.,16.6),Vector2(30.,10.44),Vector2(54.,5.37)]:
		var q := p+UP*(ring.x-.53)
		var w := ring.y
		_box(q,w,.72,w,steel)
		_box(q+UP*.65,w+.26,.19,w+.26,GOLD)
		_box(q+UP*.84,w+.17,.18,w+.17,azur)
		_solid(q,w+.16,2.03,w+.16)
		for k in 4:
			var u := X.rotated(UP,k*PI*.5)
			var t := q+u.cross(UP)*w*.5
			_slab(t+UP*1.91,u,w,.085,.123,bronze)
			var count := ceili(w/.62)
			for i in count+1:
				_slab(t+UP*.98+u*w*(i/float(count)-.5),u,.075,.98,.087,steel)
			if ring.x<40.:
				_panel(t+UP*.057+u.cross(UP)*.025,u,w*.39,.52,GOLD,GLOW)
	_round(p+UP*54.91,2.102,2.012,2.83,azur,TILE,12)
	_round(p+UP*57.71,2.76,.59,2.78,VERDIGRIS,TILE,12,false)
	_round(p+UP*60.39,.26,.092,8.3,GOLD,TRIM,8,false)
	_compass(p+UP*63.19,.925)
	_solid(p+UP*54.,4.02,5.44,4.02)
	_solid(p+UP*59.37,1.91,8.8,1.91)
	city_counts.towers+=1
	city_counts.landmarks+=1

const STEEL:=Color("4c5350")


func _triumph(p:Vector3) -> void:
	# White ceremonial crossing: a single broad passage under a triumphal
	# arch, fluted columns, an ochre frieze and a gilded armillary crest.
	_vault(p,X,6.24,5.78,6.78,13.72,28)
	for s:float in [-1.,1.]:
		var foot := p+X*s*10.13
		_box(foot-UP*.36,7.78,14.37,6.80,CREAM,MASONRY)
		_solid(foot-UP*.36,7.78,14.51,6.81)
		_box(foot-UP*.23,7.98,1.35,7.21,STONE,MASONRY)
		_box(foot+UP*1.1,8.21,.31,7.46,LIGHT)
		for side:float in [-1.,1.]:
			var face := foot+Z*side*3.41
			for ix:float in [-2.29,2.29]:
				var at := face+X*ix+Z*.68*side
				_round(at-UP*.28,1.18,1.14,1.72,STONE,MASONRY,12)
				_round(at+UP*1.42,1.28,.94,.69,LIGHT,TRIM,12)
				_round(at+UP*2.09,.789,.655,9.64,LIGHT,TRIM,16)
				for i in 12:
					var dir := X.rotated(UP,i*TAU/12.)
					_beam(at+UP*2.22+dir*.77,at+UP*11.63+dir*.642,.058,SAND)
				_round(at+UP*11.68,.74,1.12,.78,CREAM,MASONRY,12)
				_box(at+UP*12.42,2.46,.37,2.42,LIGHT)
				_solid(at,1.84,12.75,1.80)
			_banner(face+UP*4.71,X*side,1.85,5.17,BURGUNDY)
			_slab(face+Z*side*.64+UP*12.77,X,7.75,.41,2.47,LIGHT)
	for v:Vector3 in [Vector3(13.18,.57,7.94),Vector3(13.63,.37,8.75),Vector3(14.03,2.05,6.79),Vector3(16.05,.55,7.26)]:
		_box(p+UP*v.x,28.76,v.y,v.z,LIGHT if v.y<1. else STONE,MASONRY)
	_solid(p+UP*13.10,28.60,3.58,7.14)
	_box(p+UP*16.58,14.06,2.69,6.12,CREAM,MASONRY)
	_box(p+UP*19.24,14.39,.53,6.49,LIGHT)
	_solid(p+UP*16.52,14.41,3.25,6.56)
	for dir:float in [-1.,1.]:
		var n := Z*dir
		for i in 19:
			_slab(p+UP*14.16+n*3.488+X*(i-9)*1.45,X,.47,1.70,.31,LIGHT)
		_panel(p+n*3.13+UP*16.86,X*dir,2.11,2.11,INK,CREST)
		for s:float in [-1.,1.]:
			var peak := p+n*3.13+UP*18.66+X*s*5.93
			_beam(p+n*3.132+UP*17.37+X*s*1.39,peak,.29,GOLD)
			for i in 5:
				var q := peak-X*s*(.43+i*.694)-UP*i*.20
				_beam(q,q-X*s*1.01+UP*.42,.184,VERDIGRIS)
	for s:float in [-1.,1.]:
		var apex := p+UP*16.65+X*s*10.92
		_round(apex,1.38,.92,.84,CREAM,MASONRY,12)
		_round(apex+UP*.77,.61,1.13,1.24,COPPER,TRIM,12)
		_round(apex+UP*1.99,1.21,.075,1.42,GOLD,TRIM,12)
	_compass(p+UP*22.27)
	city_counts.landmarks+=1


const INLAY := Color("497571")
const MARBLE := Color("e7dec8")
const TERRA := Color("af5d40")

func _basilica(p:Vector3) -> void:
	# Red Lantern Hall. The bright drum and shell stand above a real nave:
	# the two opposite portals and the inner aisle can be traversed on foot.
	# The pavement follows the underlying street grade, even inside the hall.
	_paving(p.x-10.92,p.x+10.92,p.z-20.,p.z+20.,Color("c8c1b5"),.071)
	_paving(p.x-3.70,p.x+3.70,p.z-20.8,p.z+20.8,Color("dfd8c3"),.082)
	for s:float in [-1.,1.]:
		_paving(p.x+s*3.69-.136,p.x+s*3.69+.136,p.z-20.1,p.z+20.1,INLAY,.094,MASONRY)
		var col := p+X*s*10.69
		_box(col-UP*.79,1.26,16.91,41.21,MARBLE,MASONRY)
		_solid(col-UP*.8,1.31,17.21,41.22)
		for j:float in [1.09,3.13,12.5,14.06,16.04]:
			_box(col+UP*j,1.46,.27,41.42,INLAY)
			_box(col+UP*(j+.26),1.59,.165,41.53,CREAM)
		for i in 7:
			var t := col+Z*(i-3)*6.31
			_box(t-UP*.56,2.06,17.6,1.11,STONE,MASONRY)
			_box(t+UP*16.67,2.33,.38,1.53,LIGHT)
			_spire(t+UP*17.,.82,3.98,INLAY)
			_solid(t-UP*.62,2.08,18.35,1.14)
			if i>=6: continue
			var q := t+Z*3.155
			for side:float in [-1.,1.]:
				for offset:float in [-1.,1.]:
					var u := -Z*s*side
					var bay := q+X*s*side*.651+Z*offset*1.01+UP*4.34
					_panel(bay,u,1.68,6.94,Color("384d68"),WINDOW)
					for j:float in [-.826,.826]:
						_slab(bay+u*j,u,.153,7.11,.31,INLAY)
					_slab(bay+UP*7.08,u,1.97,.34,.46,LIGHT)
					_slab(bay+UP*3.84,u,1.68,.112,.29,SAND)
				var face := q+X*s*side*.658
				_panel(face+UP*12.91,-Z*s*side,.93,.93,INK,CREST)
		# The piers of the side aisles stand clear of the main walking route.
		for i in 7:
			var q := p+X*(s*6.90)+Z*((i-3)*6.25)
			_round(q-UP*.5,1.01,.96,1.36,STONE,MASONRY,12)
			_round(q+UP*.84,.77,.62,10.91,LIGHT,MASONRY,12)
			_round(q+UP*11.73,.69,1.09,.67,INLAY,TRIM,12)
			_solid(q-UP*.59,1.62,13.22,1.62)
			if i<6:
				_vault(q+Z*3.125,Z,3.125,12.24,.87,16.02,10)
			_lantern(q-X*s*.71+UP*3.33,Z*s)
		_basilica_entry(p+Z*20.22*s,X*s)
	# Transverse ceiling pieces leave a square oculus under the cupola.
	for s:float in [-1.,1.]:
		var y := p+UP*16.03+Z*s*15.39
		_box(y,22.65,.75,10.29,CREAM,MASONRY)
		_solid(y,22.64,3.95,10.36)
		_box(y-UP*.08,20.04,.20,9.8,INLAY)
		for j in 6:
			var q := y+X*(j-2.5)*3.0
			_box(q-UP*.25,.14,.21,10.06,GOLD)
		for sign_x:float in [-1.,1.]:
			var a := y+X*sign_x*11.51+UP*.69
			var b := y+UP*4.54
			_quad(a+Z*5.56*sign_x,a-Z*5.56*sign_x,b-Z*5.56*sign_x,b+Z*5.56*sign_x,TERRA,TILE)
		_box(y+UP*4.39,.49,.34,11.18,GOLD)
	_brick_dome(p+UP*15.93)
	city_counts.buildings+=1
	city_counts.landmarks+=1

func _basilica_entry(p:Vector3,u:Vector3) -> void:
	var n := u.cross(UP)
	_vault(p,u,3.52,5.12,1.98,10.23,18)
	_slab(p+UP*10.23,u,7.88,7.81,1.95,MARBLE,MASONRY)
	_local_solid(p+UP*10.22,u,8.07,8.33,2.01)
	for s:float in [-1.,1.]:
		var q := p+u*7.40*s
		_slab(q-UP*.84,u,7.76,17.54,2.01,MARBLE,MASONRY)
		_local_solid(q-UP*.78,u,7.81,17.73,2.14)
		for y:float in [.84,3.73,9.02,9.56,15.98]:
			_slab(q+UP*y,u,7.81,.24,2.27,INLAY)
		for i in 3:
			var buttress := p+u*(3.89+i*3.36)*s+n*.87
			_slab(buttress-UP*.87,u,.67,18.52,.89,CREAM,MASONRY)
			_slab(buttress-UP*.79,u,1.46,2.46,1.31,STONE,MASONRY)
			_slab(buttress+UP*1.65,u,1.56,.33,1.39,INLAY)
			_slab(buttress+UP*16.65,u,1.29,.43,1.35,INLAY)
			_local_solid(buttress-UP*.61,u,.98,17.74,1.12)
			if i==0:_spire(buttress+UP*17.23,1.02,6.45,VERDIGRIS)
			elif i==2:_spire(buttress+UP*17.1,1.05,4.13,TERRA)
			if i<2:
				var f := buttress+u*s*1.68+n*.25
				_panel(f+UP*4.45,u,1.69,3.88,Color("38515c"),WINDOW)
				_panel(f+UP*11.67,u,1.75,1.75,GOLD,TRACERY)
				_banner(f+UP*1.32,u,1.37,2.17,BURGUNDY)
		var crest := p+u*s*5.65+UP*16.79+n*1.14
		var point := p+UP*22.17+n*1.14
		_quad(crest-u*s*5.65,crest,point,point,MARBLE,MASONRY)
		_beam(crest,point,.45,INLAY)
		_beam(crest+UP*.43,point+UP*.43,.38,LIGHT)
		for side:float in [1.,-1.]:
			var r := p+n*side*1.13+u*s*3.53
			_round(r-UP*.75,.48,.38,5.96,INLAY,TRIM,12)
			_round(r+UP*5.12,.51,.55,.26,CREAM,TRIM,12)
	_slab(p+UP*10.5+n*1.24,u,8.35,.34,.72,INLAY)
	var center := p+UP*14.03+n*1.13
	for side:float in [-1.,1.]:
		var rose := center+n*(side-1.)*1.14
		_panel(rose-UP*2.86,u*side,5.72,5.72,INK,TRACERY)
		_hoop(rose+n*.138*side,u,UP,2.91,.32,INLAY,32)
		_hoop(rose+n*.145*side,u,UP,2.63,.17,GOLD,32)
		for j in 12:
			var ray := u*sin(j*TAU/12.)+UP*cos(j*TAU/12.)
			_beam(rose+ray*.46+n*.097*side,rose+ray*2.64+n*.097*side,.089,LIGHT)
	_hoop(p+UP*18.93+n*1.29,u,UP,1.08,.14,INLAY)
	_panel(p+UP*18.01+n*1.21,u,1.83,1.83,INK,CREST)

func _brick_dome(p:Vector3) -> void:
	# The eight ribs are actual raised arches. The interior has a distinct
	# cream-and-gold liner rather than showing the tiled exterior backwards.
	var r := 11.67
	var a := r*cos(PI/8.)
	for s:float in [-1.,1.]:
		_box(p+X*s*10.55,1.9,.88,21.9,CREAM,MASONRY)
		for sign_z:float in [-1.,1.]:
			var corner := p+X*s*11.36+Z*sign_z*10.36+UP*.25
			_quad(corner,corner-X*s*7.1,corner-Z*sign_z*6.6,corner-Z*sign_z*6.6,LIGHT,MASONRY)
	_round(p+UP*.08,r+.30,r+.35,.78,INLAY,TRIM,8,false)
	_round(p+UP*.82,r,r,6.05,CREAM,MASONRY,8,false)
	_round(p+UP*6.73,r+.22,r+.46,.49,INLAY,TRIM,8,false)
	_round(p+UP*7.21,r+.48,r+.44,.35,LIGHT,TRIM,8,false)
	_round(p+UP*7.53,r+.28,r+.32,.30,INLAY,TRIM,8,false)
	for i in 8:
		var angle := i*TAU/8.
		var ray := X.rotated(UP,angle)
		var u := X.rotated(UP,angle-PI*.375)
		var n := u.cross(UP)
		var q := p+n*(a+.073)
		_panel(q+UP*1.44,u,4.50,4.50,INK,TRACERY)
		_hoop(q+UP*3.69+n*.17,u,UP,2.29,.216,INLAY,20)
		_slab(p+ray*r+UP*.76,ray.rotated(UP,PI*.5),.78,6.21,.54,LIGHT,MASONRY)
		# Eight-sided wall collision uses small overlapping slices.
		for j in 5:
			_solid(q+u*(j-2)*1.81,1.93,7.72,1.93)
		for j in 10:
			var t := float(j)/10.
			var t1 := float(j+1)/10.
			var h := 15.61
			var r0 := r*(1.-.262*t-.564*t*t)
			var r1 := r*(1.-.262*t1-.564*t1*t1)
			var low := p+UP*(7.82+h*t)
			var high := p+UP*(7.82+h*t1)
			var v := ray.rotated(UP,PI*.25)
			_quad(low+ray*r0,low+v*r0,high+v*r1,high+ray*r1,TERRA.lightened(i%3*.026),TILE)
			_quad(low+v*(r0-.29),low+ray*(r0-.29),high+ray*(r1-.29),high+v*(r1-.29),CREAM,MASONRY)
			_beam(low+ray*(r0+.06),high+ray*(r1+.06),.49,LIGHT)
			_beam(low+ray*(r0-.32),high+ray*(r1-.32),.18,GOLD)
			var limit := (r0+r1)*.44
			for k in maxi(1,ceili(limit*.31)):
				var count := maxi(1,ceili(limit*.31))
				_solid(low+(ray.lerp(v,(k+.5)/count))*r0,2.89,1.69,2.89)
	var lantern := p+UP*23.33
	_round(lantern,2.67,2.74,.54,INLAY,TRIM,12)
	_round(lantern+UP*.45,2.36,2.14,4.19,LIGHT,MASONRY,12)
	for k in 8:
		var u := X.rotated(UP,k*PI*.25)
		var q := lantern+u.cross(UP)*2.31
		_panel(q+UP*1.03,u,.91,2.84,GLASS,WINDOW)
	_round(lantern+UP*4.58,2.69,2.64,.46,GOLD,TRIM,12)
	_spire(lantern+UP*4.94,2.54,5.5,VERDIGRIS)
	_compass(lantern+UP*11.27,.49)
	_solid(lantern,4.75,5.37,4.75)
	_solid(lantern+UP*5.21,1.92,7.13,1.92)


func _campanile(p:Vector3) -> void:
	# Brick campanile with recessed bays and a genuinely open bell chamber.
	var brick := Color("b76e54")
	_box(p-UP*.75,7.95,3.32,7.95,STONE,MASONRY)
	_box(p+UP*2.56,8.26,.41,8.26,LIGHT)
	_box(p+UP*2.95,7.49,24.31,7.49,brick,MASONRY)
	_solid(p-UP*.51,7.98,28.55,7.98)
	for i in 4:
		var u := X.rotated(UP,i*PI*.5)
		var n := u.cross(UP)
		var q := p+n*3.78
		for j in 5:
			var pilaster := q+u*(j-2)*1.75
			_slab(pilaster+UP*3.01,u,.38,23.89,.45,brick.lightened(.12),MASONRY)
			if j<4:
				var recess := pilaster+u*.875
				_panel(recess+UP*3.83,u,1.29,22.36,brick.darkened(.14),MASONRY)
				for y:float in [5.64,10.28,14.93,19.52,24.12]:
					if j==i%4 or j==(i+1)%4:
						_panel(recess+n*.039+UP*y,u,.73,1.64,GLASS,WINDOW)
						_slab(recess+UP*y,u,.89,.123,.46,LIGHT)
		var high := p+UP*28.69
		var offset := high+n*3.73
		for j in 4:
			var c := offset+u*(j-1.5)*2.49
			_round(c,.46,.33,4.13,MARBLE,TRIM,10)
			_round(c+UP*3.95,.39,.56,.29,LIGHT,TRIM,10)
			_solid(c,.79,4.36,.79)
			if j<3: _vault(c+u*1.245,u,1.245,4.07,.66,5.81,8)
		_panel(high+UP*6.55+n*4.08,u,2.68,2.68,INK,CLOCK)
		for j in 10:
			_slab(q+UP*27.02+u*(j-4.5)*.766,u,.37,.54,.66,LIGHT)
	for y:float in [26.94,27.95,28.39,34.49,37.93]:
		_box(p+UP*y,8.71,.52,8.71,LIGHT)
		_box(p+UP*(y-.18),8.41,.18,8.41,ASH)
	_box(p+UP*34.91,8.07,3.04,8.07,CREAM,MASONRY)
	_solid(p+UP*27.91,8.69,.84,8.69)
	_solid(p+UP*34.47,8.69,4.18,8.69)
	# The bell is visible between the white marble columns.
	_round(p+UP*29.49,1.52,.98,1.28,GOLD,TRIM,16)
	_round(p+UP*30.76,.99,.89,1.56,Color("a4803f"),TRIM,16)
	_round(p+UP*32.28,.91,.23,.69,GOLD,TRIM,16)
	_round(p+UP*32.91,.16,.16,1.65,WOOD,TRIM,8)
	_solid(p+UP*29.42,2.05,5.46,2.05)
	for i in 4:
		var v := X.rotated(UP,i*PI*.5)
		var n := v.cross(UP)
		var q := p+UP*38.42
		var top := q+UP*10.42
		_quad(q+(n-v)*4.60,q+(n+v)*4.60,top,top,VERDIGRIS.lightened(.018*i),TILE)
		_beam(q+(n-v)*4.60,top,.18,GOLD)
	_solid(p+UP*38.42,6.30,5.22,6.30)
	_solid(p+UP*43.62,3.27,4.81,3.27)
	_round(p+UP*48.54,.20,.077,3.62,GOLD,TRIM,8)
	_compass(p+UP*49.68,.50)
	city_counts.towers+=1
	city_counts.landmarks+=1

