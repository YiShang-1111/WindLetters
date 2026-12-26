extends "res://v13_wake.gd"
## Preserves the wake's shoreline/bridge tests and foam. New detached mesh
## sheets and drops travel in world space and never face the camera.
const SHEET_SHADER:=preload("res://v18_sheet.gdshader")
const DROP_SHADER:=preload("res://v18_drop.gdshader")
const JETS:=22
const BEADS:=238
const ECHOES:=18
const AIR_GRAV:=11.65

class Jet:
	var origin:=Vector3.ZERO
	var right:=Vector3.RIGHT
	var aft:=Vector3.BACK
	var life:=0.
	var t:=9.
	var height:=1.
	var width:=1.
	var seedv:=0.
	var power:=0.
	var speed:=0.
	var stream:=false
	var shed_at:=.24
	var did_shed:=true

class Bead:
	var p:=Vector3.ZERO
	var v:=Vector3.ZERO
	var surface:=0.
	var stream:=false
	var r:=.02
	var life:=0.
	var t:=9.
	var light:=0.
	var apex:=0.
	var hits:=true

class Echo:
	var p:=Vector3.ZERO
	var age:=9.
	var radius:=.3
	var force:=1.
	var seedv:=0.

var jets:Array[Jet]=[]
var beads:Array[Bead]=[]
var echoes:Array[Echo]=[]
var pool_jet:=0
var pool_drop:=0
var pool_echo:=0
var jet_mesh:MultiMesh
var drop_mesh:MultiMesh
var echo_mesh:MultiMesh
var jet_batch:MultiMeshInstance3D
var drop_batch:MultiMeshInstance3D
var echo_batch:MultiMeshInstance3D
var last:=Vector3.ZERO
var anchor:=Vector3(0.,-900.,0.)
var flow:=RandomNumberGenerator.new()
var gap_distance:=0.
var was_low:=false
var active_jets:=0
var active_beads:=0
var active_echoes:=0
var pulses:=0
var launches:=0
var landings:=0
var misses:=0
var top:=0.
var peak_beads:=0
var peak_wing_width:=0.
var peak_crest:=0.
var root_contact:=0.
var root_phase:=0.
var root_heading:=Vector3.FORWARD
var root_origin:=Vector3.ZERO
var root_stream:=false
var root_speed:=0.
var root_turn:=0.
var bow_count:=0
var rim_shed:=0
var _sheet_ink:ShaderMaterial
var _drop_ink:ShaderMaterial
var _painted_sun:=Vector3.ZERO
var _painted_hour:=-1

func _ready() -> void:
	super._ready()
	flow.seed=119071
	for i in JETS: jets.append(Jet.new())
	for i in BEADS: beads.append(Bead.new())
	for i in ECHOES: echoes.append(Echo.new())
	var skin:=ShaderMaterial.new()
	skin.shader=SHEET_SHADER
	skin.render_priority=-17
	_sheet_ink=skin
	jet_batch=_batch_mesh(_ribbon_mesh(),skin,JETS+2,"Water skim · world-space curling jets")
	jet_mesh=jet_batch.multimesh
	var bead:=SphereMesh.new()
	bead.radial_segments=8
	bead.rings=4
	bead.radius=.5
	bead.height=1.
	var glass:=ShaderMaterial.new()
	glass.shader=DROP_SHADER
	glass.render_priority=-16
	_drop_ink=glass
	drop_batch=_batch_mesh(bead,glass,BEADS,"Water skim · ballistic droplets")
	drop_mesh=drop_batch.multimesh
	echo_batch=_batch_mesh(QuadMesh.new(),_paint,ECHOES,"Water skim · droplet landing ripples")
	echo_mesh=echo_batch.multimesh

func _batch_mesh(mesh:Mesh,material:Material,n:int,label:String) -> MultiMeshInstance3D:
	var batch:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=n
	mm.visible_instance_count=0
	batch.name=label
	batch.multimesh=mm
	batch.material_override=material
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.top_level=true
	add_child(batch)
	batch.global_transform=Transform3D.IDENTITY
	batch.hide()
	return batch

func _ribbon_mesh() -> ArrayMesh:
	# Loft (not a billboard): u moves down the crest, v climbs from the foot
	# to the broken lip. Shader curls that lip in all three world dimensions.
	const U:=20
	const V:=7
	var vertex:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for v in V+1:
		for u in U+1:
			var p:=Vector2(float(u)/U,float(v)/V)
			vertex.append(Vector3(p.x,p.y,0.))
			uv.append(p)
	for v in V:
		for u in U:
			var j:=v*(U+1)+u
			indices.append_array([j,j+1,j+U+1,j+1,j+U+2,j+U+1])
	var a:Array=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertex
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

# The old implementation used small billboards for its droplets. Turn only
# those off; the familiar wake and water-rush foley remain unchanged.
func _spray(_land:Node3D,_m:Mark,_side:float,_u:float) -> void:
	pass

func sample(land:Node3D,source:Vector3,velocity:Vector3,mounted:bool,dt:float) -> float:
	var moved:=source.distance_squared_to(last)
	var strength:=super.sample(land,source,velocity,mounted,dt)
	if not is_instance_valid(jet_mesh) or not is_instance_valid(land): return strength
	if dt<=0.: return strength
	if dt>.16 or moved>81.:
		_reset_spray()
		last=source
		return strength
	root_contact=0.
	if _size>0 and strength>.025 and mounted:
		var speed:=Vector2(velocity.x,velocity.z).length()
		var from_mark:=_marks[_head]
		var altitude:=source.y-from_mark.foot.y
		# Lots of spray only while skimming. At the upper wake threshold
		# the water still stirs, but nothing jumps towards the rider.
		var power:=strength*(1.-smoothstep(1.15,2.65,altitude))
		if speed>5.4 and power>.033:
			var direction:=Vector3(velocity.x,0.,velocity.z)/speed
			root_contact=power
			root_turn=lerpf(root_turn,clampf(root_heading.cross(direction).y/maxf(dt,.001),-2.4,2.4),1.-exp(-dt*12.))
			root_phase=fposmod(root_phase+dt*(1.08+.018*speed),1.)
			root_heading=direction
			root_origin=from_mark.foot
			root_stream=from_mark.stream
			root_speed=speed
			var spacing:=clampf(speed*.083,.70,3.45)
			var delta:=Vector2(source.x-last.x,source.z-last.z).length()
			var joined:=was_low and delta>.012
			gap_distance+=(delta if joined else spacing)
			was_low=true
			if gap_distance>=spacing:
				gap_distance=fposmod(gap_distance,spacing)
				var origin:=from_mark.foot-direction*minf(.17,speed*.004)
				if joined:
					var miss:=minf(gap_distance,delta)
					origin-=direction*miss
					var level:=_surface(land,origin.x,origin.z,from_mark.stream,from_mark.foot.y)
					if level!=DRY: origin.y=level
					else: origin=from_mark.foot
				_pulse(land,origin,direction,speed,power,from_mark.stream)
		else:
			was_low=false
	else:
		was_low=false
	last=source
	if not was_low and active_beads==0 and active_jets==0 and active_echoes==0 and bow_count==0: return strength
	if source.distance_squared_to(anchor)>56.:
		anchor=source
		var a:=AABB(anchor-Vector3(96.,12.,96.),Vector3(192.,24.,192.))
		jet_batch.custom_aabb=a
		drop_batch.custom_aabb=a
		echo_batch.custom_aabb=a
	_step_3d(land,dt)
	return strength

func _pulse(land:Node3D,at:Vector3,direction:Vector3,speed:float,force:float,stream:bool) -> void:
	var across:=Vector3(-direction.z,0.,direction.x)
	var pace:=smoothstep(6.,57.,speed)
	var wet:=false
	for side in [-1.,1.]:
		var out:Vector3=across*float(side)
		var origin:=at+out*flow.randf_range(.115,.226)
		var check:=_surface(land,origin.x,origin.z,stream,at.y)
		if check==DRY: continue
		origin.y=check+.021
		var width:=lerpf(1.14,3.42,pace)*(.55+.45*force)
		# A broad open-water plume must still fit narrow streams and docks.
		# Shave it down just on the bank-facing side; do not move its source.
		var safe:=1.
		for ratio:float in [1.,.74,.48]:
			var outward:=origin+out*width*ratio*.88-direction*.74
			if _surface(land,outward.x,outward.z,stream,at.y)!=DRY: break
			safe=ratio-.26
		width*=maxf(.24,safe)
		var jet:=jets[pool_jet]
		pool_jet=(pool_jet+1)%JETS
		jet.origin=origin
		jet.right=out
		jet.aft=-direction
		jet.life=flow.randf_range(.33,.46)*lerpf(.94,1.13,pace)
		jet.t=0.
		jet.width=width*flow.randf_range(.83,1.16)
		jet.height=lerpf(.91,2.24,pace)*(.49+.51*sqrt(force))*flow.randf_range(.86,1.18)*lerpf(.56,1.,safe)*(1.+.057*clampf(root_turn*float(side),-1.8,1.8))
		peak_wing_width=maxf(peak_wing_width,jet.width)
		peak_crest=maxf(peak_crest,jet.height)
		jet.seedv=flow.randf()
		jet.power=force
		jet.speed=speed
		jet.stream=stream
		jet.shed_at=lerpf(.31,.19,pace)+jet.seedv*.075
		jet.did_shed=false
		wet=true
		# A few droplets form immediately at contact; the larger beads
		# detach from the actual crest once it has rolled upward.
		var amount:=clampi(roundi(2.+pace*1.3),2,3)
		for j in amount:
			var lead:=float(j)/maxf(1.,amount-1)
			var crown:=j==1
			var loft:=lerpf(2.84,5.20,pace)*flow.randf_range(.81,1.16)*(.67+.33*force)
			loft*=lerpf(.74,1.,safe)*(1.075 if crown else .99)
			var kick:=out*flow.randf_range(1.63,2.64)*lerpf(.84,1.69,pace)*lerpf(.49,1.,safe)
			kick-=direction*flow.randf_range(.64,2.32)*lerpf(.97,1.68,pace)
			kick.y=loft*(.87+.21*lead)
			var start:=origin+out*flow.randf_range(0.,.27)-direction*flow.randf_range(0.,.41)
			start.y+=flow.randf_range(.048,.34)*(.54+.46*pace)*lerpf(.62,1.,safe)
			var radius:=flow.randf_range(.024,.063)*lerpf(.85,1.31,pace)*(.80+.20*force)
			if crown: radius*=1.12
			_spawn(start,kick,radius,check,stream,true,force)
	if wet: pulses+=1

func _spawn(p:Vector3,v:Vector3,r:float,h:float,stream:bool,hits:bool,force:float) -> bool:
	var found:=-1
	for i in BEADS:
		var slot:=(pool_drop+i)%BEADS
		if beads[slot].t>=beads[slot].life:
			found=slot
			break
	if found<0: return false
	var b:=beads[found]
	pool_drop=(found+1)%BEADS
	b.p=p
	b.v=v
	b.r=r
	b.surface=h
	b.stream=stream
	b.t=0.
	b.life=1.95
	b.light=lerpf(.30,1.,flow.randf())*lerpf(.70,1.,force)
	b.hits=hits
	b.apex=0.
	if hits: launches+=1
	return true

func _reset_spray() -> void:
	was_low=false
	gap_distance=0.
	active_beads=0
	active_jets=0
	active_echoes=0
	root_contact=0.
	root_turn=0.
	bow_count=0
	for jet in jets: jet.t=9.
	for b in beads: b.t=9.
	for e in echoes: e.age=9.
	for part in [jet_batch,drop_batch,echo_batch]:
		part.hide()
		part.multimesh.visible_instance_count=0

func _step_3d(land:Node3D,dt:float) -> void:
	active_jets=0
	active_beads=0
	active_echoes=0
	bow_count=0
	for jet in jets:
		jet.t+=dt
		if jet.t>=jet.life: continue
		var span:=lerpf(.98,1.84,clampf(jet.width/3.4,0.,1.))
		var axes:=Basis(jet.right*jet.width,Vector3.UP*jet.height,jet.aft*span)
		var u:=jet.t/jet.life
		jet_mesh.set_instance_transform(active_jets,Transform3D(axes,jet.origin))
		jet_mesh.set_instance_custom_data(active_jets,Color(u,jet.seedv,jet.power,0.))
		active_jets+=1
		if not jet.did_shed and u>=jet.shed_at:
			jet.did_shed=true
			_shed(land,jet,axes,u)
	if root_contact>.025:
		_draw_bow(land)
	var secondaries:Array[Vector3]=[]
	var secondary_water:=PackedByteArray()
	var wet_echoes:=0
	for e in echoes:
		if e.age+dt<=.46: wet_echoes+=1
	for b in beads:
		b.t+=dt
		if b.t>=b.life: continue
		var old:=b.p
		b.v.y-=AIR_GRAV*dt
		b.v.x*=exp(-.44*dt)
		b.v.z*=exp(-.44*dt)
		b.p+=b.v*dt
		b.apex=maxf(b.apex,b.p.y-b.surface)
		if b.hits: top=maxf(top,b.apex)
		# Detect the descending segment, not just its endpoint. Channel
		# heights slope; the ocean is fixed and doesn't need an early probe.
		if b.v.y<0. and b.p.y<b.surface+(.23 if b.stream else .017):
			var h:=_surface(land,b.p.x,b.p.z,b.stream,b.surface)
			if h==DRY:
				b.t=9.
				if b.hits: misses+=1
				continue
			if b.p.y<h+.012:
				if b.hits:
					landings+=1
					var u:=clampf((old.y-h)/maxf(.003,old.y-b.p.y),0.,1.)
					var point:=old.lerp(b.p,u)
					point.y=h+.015
					if b.apex>.34 and b.r>.039 and wet_echoes<12 and secondaries.size()<3:
						var impact:=smoothstep(2.8,8.5,-b.v.y)
						var rad:=.13+2.22*b.r+.12*impact
						var inland:=false
						# Reject rings that would cross a dry edge in any
						# quadrant; still count the drop touching the water.
						for d:Vector3 in [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]:
							var edge:=point+d*rad*1.16
							if _surface(land,edge.x,edge.z,b.stream,h)==DRY:
								inland=true
								break
						if not inland:
							for i in ECHOES:
								if echoes[pool_echo].age+dt>.46: break
								pool_echo=(pool_echo+1)%ECHOES
							var mark:=echoes[pool_echo]
							pool_echo=(pool_echo+1)%ECHOES
							mark.p=point
							mark.age=0.
							mark.radius=rad
							mark.force=.36+.22*b.light+.14*impact
							mark.seedv=flow.randf()
							wet_echoes+=1
							secondaries.append(point)
							secondary_water.append(1 if b.stream else 0)
				b.t=9.
				continue
		var long:=b.v.normalized() if b.v.length_squared()>.05 else Vector3.UP
		var wide:=long.cross(Vector3.FORWARD).normalized()
		if wide.length_squared()<.25: wide=long.cross(Vector3.RIGHT).normalized()
		var depth:=wide.cross(long).normalized()
		var stretch:=clampf(1.2+.165*b.v.length(),1.16,2.45)
		var r:=b.r*(.79+.21*smoothstep(.012,.06,b.t))
		var t:=Transform3D(Basis(wide*r,long*r*stretch,depth*r),b.p)
		drop_mesh.set_instance_transform(active_beads,t)
		drop_mesh.set_instance_custom_data(active_beads,Color(b.light,clampf(b.apex*.8,0.,1.),1. if b.hits else .59,0.))
		active_beads+=1
	for i in secondaries.size():
		var point:=secondaries[i]
		_spawn(point,Vector3(flow.randf_range(-.8,.8),flow.randf_range(1.03,1.83),flow.randf_range(-.8,.8)),.038,point.y-.015,secondary_water[i]!=0,false,.86)
	for e in echoes:
		e.age+=dt
		if e.age>.46: continue
		var u:=e.age/.46
		var d:=e.radius*(.55+2.0*sqrt(u))
		echo_mesh.set_instance_transform(active_echoes,Transform3D(Basis(Vector3.RIGHT*d,Vector3.BACK*d,Vector3.DOWN),e.p))
		echo_mesh.set_instance_custom_data(active_echoes,Color(.60,e.force*(1.-smoothstep(.04,1.,u)),u,e.seedv))
		active_echoes+=1
	peak_beads=maxi(peak_beads,active_beads)
	for entry in [[jet_batch,active_jets+bow_count],[drop_batch,active_beads],[echo_batch,active_echoes]]:
		entry[0].multimesh.visible_instance_count=entry[1]
		entry[0].visible=entry[1]>0

func stats() -> Dictionary:
	var info:=super.stats()
	info.merge({"jets3d":active_jets,"drops3d":active_beads,"land_rings":active_echoes,
		"bursts":pulses,"launches":launches,"landings":landings,"dry_hits":misses,
		"apex":top,"peak_drops":peak_beads,"wing_width":peak_wing_width,"crest_scale":peak_crest,
		"contact_bows":bow_count,"rim_shed":rim_shed})
	return info

func set_spray_ink(direction:Vector3,hour:int) -> void:
	if not _sheet_ink or not _drop_ink: return
	if hour==_painted_hour and direction.distance_squared_to(_painted_sun)<.0006: return
	_painted_hour=hour
	_painted_sun=direction
	var shine:=Vector3(1.,1.,1.) if hour==0 else (Vector3(.96,.84,.70) if hour==1 else Vector3(.55,.68,.82))
	for mat in [_sheet_ink,_drop_ink]:
		mat.set_shader_parameter("spray_sun",direction)
		mat.set_shader_parameter("spray_light",shine)

func _draw_bow(land:Node3D) -> void:
	# Two short, low travelling lips inside the bowed surface wake. These
	# remain near the broom's projection as the taller bursts drop behind.
	var speed:=smoothstep(7.,57.,root_speed)
	var across:=Vector3(-root_heading.z,0.,root_heading.x)
	for side in [-1.,1.]:
		var out:Vector3=across*float(side)
		var origin:=root_origin+out*.125+root_heading*.065
		var left:=origin+out*lerpf(.39,.82,speed)-root_heading*.36
		var level:=_surface(land,origin.x,origin.z,root_stream,root_origin.y)
		if level==DRY: continue
		var edge:=_surface(land,left.x,left.z,root_stream,root_origin.y)
		var bank:=1. if edge!=DRY else .44
		origin.y=level+.023
		var frame:=Basis(out*lerpf(.46,.89,speed)*bank,
			Vector3.UP*lerpf(.19,.49,speed)*sqrt(root_contact)*bank*(1.+.076*clampf(root_turn*float(side),-2.,2.)),
			-root_heading*lerpf(.78,1.34,speed))
		jet_mesh.set_instance_transform(active_jets+bow_count,Transform3D(frame,origin))
		var shuffle:=fposmod(root_phase+(.4 if side<0. else 0.),1.)
		jet_mesh.set_instance_custom_data(active_jets+bow_count,Color(.37,shuffle,root_contact,1.))
		bow_count+=1

func _crest_point(u:float,v:float,t:float,seedv:float) -> Vector3:
	# Matches the release shader's centreline, so big airborne beads come
	# from a visible curl rather than sprinkling out of a separate emitter.
	var s:=seedv*TAU
	var arch:=pow(maxf(0.,sin(PI*clampf(u+.18*sin(s)*sin(PI*u),0.,1.))),.67)*(.74+.26*u)
	arch*=.93+.075*sin(13.*u+s*1.7)+.095*cos(30.*u-s)
	var scallop:=.84+.113*sin(u*25.+s)+.092*sin(u*52.-1.67*s)+.067*cos(u*83.+s)
	var lift:=pow(maxf(0.,sin(PI*pow(t,.58))),.82)*1.15
	var curl:=pow(v,1.75)*(.17+.31*t)*(.74+.26*sin(12.*u+s))
	var turn:=sin(v*PI*.92)*(.20-.08*t)
	var x:=u*(.63+.16*t)+curl+turn+v*.077*sin(s+9.*u)
	var y:=v*arch*scallop*lift*(1.-.145*pow(v,5.)*(.52+.48*t))
	var z:=u*u*.86+(.24+.15*sin(8.*u+s))*v*v+t*.32*v+.068*sin(18.*u+s+4.*t)*v
	return Vector3(x,y,z)

func _shed(land:Node3D,jet:Jet,axes:Basis,t:float) -> void:
	var high:=smoothstep(9.,56.,jet.speed)
	var amount:=3 if high>.74 else 2
	for i in amount:
		var u:=lerpf(.28,.74,float(i)/maxf(1.,amount-1))+flow.randf_range(-.09,.095)
		var p:=jet.origin+axes*_crest_point(u,flow.randf_range(.79,.97),t,jet.seedv)
		var h:=_surface(land,p.x,p.z,jet.stream,jet.origin.y)
		if h==DRY: continue
		var v:=jet.right*flow.randf_range(1.13,2.67)*lerpf(.75,1.38,high)+jet.aft*flow.randf_range(.76,2.73)
		v.y=lerpf(1.45,4.46,high)*flow.randf_range(.74,1.11)
		var size:=flow.randf_range(.028,.079)*lerpf(.82,1.29,high)
		if _spawn(p,v,size,h,jet.stream,true,jet.power): rim_shed+=1
