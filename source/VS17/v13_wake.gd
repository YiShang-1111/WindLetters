extends Node3D
## Low-flight surface response. No physics bodies or viewports. The port and
## creek checks use the V12 water/harbour geometry; no change to their shader.
## Call sample() once after resolving movement, with the player's feet in metres.

const WAKE := preload("res://v13_wake.gdshader")
const COUNT := 56                       # circular track; fixed at startup
const MAX_DROPS := 46
const MAX_RINGS := 14
const CAP := COUNT*2 + MAX_DROPS + MAX_RINGS
const DRY := -10000.
const CUT := 3.85
const SMOOTH := .83
const PORT_BOATS := [Vector3(1052.,150.9,8.2),Vector3(1121.,159.7,10.4),
	Vector3(1206.,150.2,9.6),Vector3(1279.,155.88,12.5)]
const SAILS := [Vector2(248.,223.),Vector2(293.,239.),Vector2(338.,206.),
	Vector2(213.,249.),Vector2(313.,276.)]

class Mark:
	var foot := Vector3.ZERO
	var side := Vector3.RIGHT
	var speed := 0.
	var power := 0.
	var age := 0.
	var roll := .5
	var wave := 0.
	var stream := false
	var chain := 0

var _marks: Array[Mark] = []
var _batch:MultiMeshInstance3D
var _mm:MultiMesh
var _paint:ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _channel := PackedVector3Array()
var _sea_level := 0.
var _key := 0
var _water_ok := false
var _head := 0
var _size := 0
var _lane := 0
var _continuing := false
var _rip_gap := 0.
var _last_pos := Vector3.ZERO
var _intensity := 0.
var _issued := 0
var _probes := 0
var _segments := 0
var _drops := 0
var _rings := 0
var _used := 0
var _bounds := Vector3(0.,-500.,0.)
var _eye := Basis.IDENTITY

func _ready() -> void:
	_rng.seed=191379
	for i in COUNT:
		_marks.append(Mark.new())
	_paint=ShaderMaterial.new()
	_paint.shader=WAKE
	_paint.render_priority=-19 # V11 surface is -24; airborne haze follows us.
	_mm=MultiMesh.new()
	_mm.transform_format=MultiMesh.TRANSFORM_3D
	_mm.use_custom_data=true
	_mm.mesh=QuadMesh.new()
	_mm.instance_count=CAP
	_mm.visible_instance_count=0
	_batch=MultiMeshInstance3D.new()
	_batch.name="Skim · paired bow ripples"
	_batch.multimesh=_mm
	_batch.material_override=_paint
	_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.top_level=true
	_batch.hide()
	add_child(_batch)
	_batch.global_transform=Transform3D.IDENTITY

func _bind(land:Node3D) -> void:
	_key=land.get_instance_id()
	_channel.clear()
	var sea:=land.find_child("Tide · wavelets",false,false) as MeshInstance3D
	_water_ok=is_instance_valid(sea) and is_instance_valid(sea.mesh)
	if not _water_ok: return
	_sea_level=sea.global_position.y
	# Reuse the exact small mipmapped current field, not a new texture.
	var main:=sea.material_override as ShaderMaterial
	if main: _paint.set_shader_parameter("current",main.get_shader_parameter("current"))
	var creek:=land.find_child("Silver Creek · south snowmelt",false,false) as MeshInstance3D
	if not is_instance_valid(creek) or not creek.mesh: return
	# Read the baked six-vertex sections once. The tapered ribbon has varying
	# width and elevation, so a simple centreline test here would hit dry banks.
	var strip:PackedVector3Array=creek.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if strip.size()<6 or strip.size()%6!=0: return
	for i in range(0,strip.size(),6):
		var l:=creek.global_transform*strip[i]
		var r:=creek.global_transform*strip[i+1]
		if absf(l.z-r.z)>.001 or l.x>r.x+.001: return
		_channel.append(Vector3(l.x,l.y,r.x))
	var n:=strip.size()
	var left:=creek.global_transform*strip[n-1]
	var right:=creek.global_transform*strip[n-2]
	_channel.append(Vector3(left.x,left.y,right.x))

func _height(x:float,z:float) -> float:
	if _channel.size()<2 or z<=464. or z>=826.: return DRY
	var s:float=(z-464.)*((_channel.size()-1)/362.)
	var k:=mini(floori(s),_channel.size()-2)
	var edges:=_channel[k].lerp(_channel[k+1],s-k)
	return edges.y if x>edges.x+.055 and x<edges.z-.055 else DRY

func _occupied(x:float,z:float,foot:float) -> bool:
	# Exact V10 canal limits: the space below the barrel vault is navigable,
	# while the stone deck, steps, submerged quay piers and moorings aren't.
	if x>1030. and x<1294. and absf(z-155.)<14.:
		var v:=absf(z-155.)
		if x<1032.8 or v>8.32: return true
		if x>1247.6 and x<1270.3 and z>159.35: return true
		if x>1269.7 and x<1291.9 and z>158.35: return true
		if absf(x-1080.)<4.27 or absf(x-1160.)<5.02 or absf(x-1240.)<3.67:
			if v>7.13 or foot+1.62>1.58+4.98*sqrt(maxf(0.,1.-v*v/73.2736)): return true
		for boat:Vector3 in PORT_BOATS:
			if absf(x-boat.x)<boat.z*.5+.16 and absf(z-boat.y)<boat.z*.161+.16: return true
	elif x>206. and x<345. and z>173. and z<280.:
		if absf(x-270.)<3.07 and z<225.54: return true
		for boat:Vector2 in SAILS:
			if absf(x-boat.x)<4.78 and absf(z-boat.y)<2.32: return true
	return false

func _surface(land:Node3D,x:float,z:float,stream:bool,foot:=0.) -> float:
	_probes+=1
	var y:=_height(x,z) if stream else _sea_level
	if y==DRY or y<_sea_level or (not stream and _occupied(x,z,foot)): return DRY
	if float(land.terrain_height(x,z))>=y-.052: return DRY
	return y

func _water_below(land:Node3D,at:Vector3) -> float:
	if not _water_ok: return DRY
	if at.z>464. and at.z<826. and at.x> -175. and at.x< -38.:
		var y:=_surface(land,at.x,at.z,true)
		if y!=DRY: return y
	if at.y>_sea_level+CUT: return DRY
	return _surface(land,at.x,at.z,false,at.y)

func _ring_radius(land:Node3D,p:Vector3,r:float) -> float:
	# Ripple fronts are optional; keep the whole circle away from dry edges.
	for j in 8:
		var a:=float(j)*PI*.25
		if _surface(land,p.x+cos(a)*r*1.12,p.z+sin(a)*r*1.12,false)==DRY: return 0.
	return r

func _mark(land:Node3D,p:Vector3,dir:Vector3,speed:float,weight:float,age:float,step:float) -> void:
	_head=(_head+1)%COUNT
	_size=mini(_size+1,COUNT)
	var m:=_marks[_head]
	m.foot=p
	m.age=age
	m.side=Vector3(-dir.z,0.,dir.x)
	m.speed=speed
	m.power=weight
	m.roll=_rng.randf()
	m.chain=_lane
	m.stream=p.y>_sea_level+.001
	m.wave=0.
	_rip_gap-=step
	if _rip_gap<=0. and not m.stream:
		m.wave=_ring_radius(land,p,.91+.36*m.roll)
		_rip_gap=1.45+1.53*m.roll+.015*speed
	_issued+=1

func _emit(land:Node3D,source:Vector3,velocity:Vector3,dt:float) -> float:
	var dir:=Vector3(velocity.x,0.,velocity.z)
	var speed:=dir.length()
	if speed<=3.4: return 0.
	var surface:=_water_below(land,source)
	var gap:=source.y-surface
	if surface==DRY or gap>=CUT or gap<.055: return 0.
	var weight:=smoothstep(3.4,12.5,speed)*(.72+.28*smoothstep(12.,55.,speed))*(1.-smoothstep(1.76,CUT,gap))
	if weight<.012: return 0.
	dir/=speed
	var prior:=_marks[_head]
	var dxz:=Vector3(source.x-prior.foot.x,0.,source.z-prior.foot.z)
	var step:=dxz.length()
	var valid:=_continuing and _size>0 and prior.stream==(surface>_sea_level+.001) and step<4.8
	if valid and step<.018: return 0.
	if valid and dir.dot(dxz)<0.: valid=false
	if not valid:
		_lane+=1
		_rip_gap=.75
		step=0.
	# A short substep at high gear prevents connecting across a dry or covered
	# patch. Segments are broken, never extrapolated, when the pilot teleports.
	var parts:=clampi(ceili(step/1.10),1,4)
	if valid and parts>1:
		for i in range(1,parts):
			var u:=float(i)/parts
			var q:=_last_pos.lerp(source,u)
			var h:=_water_below(land,q)
			if h==DRY or absf(q.y-h)>CUT or q.y<h+.055:
				_lane+=1
				continue
			_mark(land,Vector3(q.x,h,q.z),dir,speed,weight,dt*(1.-u),step/parts)
	_mark(land,Vector3(source.x,surface,source.z),dir,speed,weight,0.,step/parts)
	return weight

func _draw(t:Transform3D,kind:float,opacity:float,age:float,phase:float) -> void:
	_mm.set_instance_transform(_used,t)
	_mm.set_instance_custom_data(_used,Color(kind,clampf(opacity,0.,1.),age,phase))
	_used+=1

func _wing(land:Node3D,m:Mark,side:float) -> Vector3:
	# A pair of bow fronts spreading out with age, on the *recorded* path.
	# Faster passes start wider, but the fans never exceed the canal's width.
	var w:=.062+2.48*(1.-exp(-m.age*(1.73+.089*m.speed)))
	var p:=m.foot+m.side*(side*w)
	var h:=_surface(land,p.x,p.z,m.stream)
	p.y=h if h==DRY else h+.016
	return p

func _crest(a:Vector3,b:Vector3,m:Mark,left:bool,t:float) -> void:
	if a.y==DRY or b.y==DRY: return
	var run:=a-b
	var len:=run.length()
	if len<.012 or len>2.13: return
	var right:=Vector3(-run.z,0.,run.x).normalized()
	if right.length_squared()<.5: return
	var opacity:=m.power*(1.-smoothstep(.11,1.,t))
	var width:=.38+.65*t+.07*smoothstep(27.,55.,m.speed)
	var frame:=Basis(right*width,run*(1.+minf(.08,.009/len)),right.cross(run).normalized())
	_draw(Transform3D(frame,(a+b)*.5),.09 if left else .31,opacity,t,.5)
	_segments+=1

func _spray(land:Node3D,m:Mark,side:float,u:float) -> void:
	if u>.44+.45*m.power or _drops>=MAX_DROPS: return
	var lift:=(1.44+2.74*u)*(.79+.21*m.power)
	var t:=m.age
	var height:=t*(lift-9.3*t)
	if height<.015: return
	var out:=m.side*side
	var aft:=Vector3(-m.side.z,0.,m.side.x)
	var thrust:=out*(1.15+u*2.68)+aft*(.32+1.91*u)
	var p:=m.foot+out*.086+thrust*t
	var level:=_surface(land,p.x,p.z,m.stream)
	if level==DRY: return
	p.y=m.foot.y+.023+height
	if p.y<level+.012 or p.y>level+.93: return
	var shift:=_eye.transposed()*(thrust+Vector3.UP*(lift-18.6*t))
	var spin:=atan2(-shift.x,shift.y)
	var frame:=_eye.rotated(_eye.z,spin)
	var width:=(.021+.044*u)*(.84+.16*m.power)
	var opacity:=m.power*smoothstep(0.,.11,height)*.92
	_draw(Transform3D(Basis(frame.x*width,frame.y*width*(1.+.22*shift.length()),frame.z),p),.95,opacity,t/.47,u)
	_drops+=1

func _update(land:Node3D,source:Vector3) -> void:
	_segments=0
	_drops=0
	_rings=0
	_used=0
	var camera:=get_viewport().get_camera_3d()
	if camera: _eye=camera.global_basis.orthonormalized()
	var right:=Vector3.ZERO
	var left:=Vector3.ZERO
	var prev:Mark
	for i in _size:
		var m:=_marks[(_head+COUNT-i)%COUNT]
		var t:=m.age/SMOOTH
		var r:=_wing(land,m,1.)
		var l:=_wing(land,m,-1.)
		if i>0 and prev.chain==m.chain:
			_crest(left,l,m,true,t)
			_crest(right,r,m,false,t)
		if m.wave>0. and _rings<MAX_RINGS:
			var radius:=m.wave*(.16+.84*sqrt(t))
			var frame:=Basis(Vector3.RIGHT*radius*2.,Vector3.BACK*radius*2.,Vector3.DOWN)
			var p:=m.foot+Vector3.UP*.012
			_draw(Transform3D(frame,p),.60,m.power*(1.-smoothstep(.12,.98,t)),t,m.roll)
			_rings+=1
		if t<.56:
			_spray(land,m,1.,m.roll)
			_spray(land,m,-1.,fposmod(m.roll*13.47+.181,1.))
		left=l
		right=r
		prev=m
	_mm.visible_instance_count=_used
	if source.distance_squared_to(_bounds)>64.:
		_bounds=source
		_batch.custom_aabb=AABB(_bounds-Vector3.ONE*76.,Vector3.ONE*152.)
	_batch.visible=_used>0

func clear() -> void:
	_size=0
	_continuing=false
	_intensity=0.
	_segments=0
	_rings=0
	_drops=0
	_used=0
	if _batch:
		_batch.hide()
		_mm.visible_instance_count=0

func sample(land:Node3D,source:Vector3,velocity:Vector3,mounted:bool,dt:float) -> float:
	_probes=0
	if not mounted or not is_instance_valid(land) or dt>.22:
		if _size: clear()
		return 0.
	if dt<=0.: return _intensity
	if _size and source.distance_squared_to(_last_pos)>64.:
		clear()
	# Cheap altitude envelope. Cruise flight, interiors and high surveying pay
	# no mesh updates or terrain lookups once the last physical front has faded.
	var low:=source.y<CUT or (source.z>464. and source.z<826. and source.x> -175. and source.x< -38. and source.y<118.)
	if not low and _size==0: return 0.
	if _key!=land.get_instance_id():
		clear()
		_bind(land)
	for i in _size:
		var m:=_marks[(_head+COUNT-i)%COUNT]
		m.age+=dt
		if m.age>=SMOOTH:
			_size=i
			break
	_intensity=_emit(land,source,velocity,dt) if low else 0.
	_continuing=_intensity>0.
	_last_pos=source
	if _size>0:
		_update(land,source)
	elif _used>0:
		clear()
	return _intensity

func stats() -> Dictionary:
	return {"strength":_intensity,"knots":_size,"segments":_segments,"spray":_drops,
		"rings":_rings,"drawn":_used,"capacity":CAP,"emitted":_issued,"queries":_probes,
		"creek_sections":maxi(0,_channel.size()-1)}
