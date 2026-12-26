extends Node3D
## Selene, a travelling astronomer. Completely original articulated, vertex-painted GLB.
## Coordinates are in metres. The character looks along negative Z and stands on Y=0.
const ASSET := "res://assets/selene.glb"
var parts := {}
var model: Node3D
var particles: CPUParticles3D
var mount := 0.0
var cycle := 0.0
var age := 0.0
var glide := 0.0
var stride := 0.0
var tilt := 0.0
var _rest := {}
var _dress: MeshInstance3D
var _ready_ok := false

func _ready() -> void:
	if ResourceLoader.exists(ASSET):
		var packed := load(ASSET) as PackedScene
		if packed:
			model = packed.instantiate() as Node3D
	if not model and FileAccess.file_exists(ASSET):
		var document := GLTFDocument.new()
		var data := GLTFState.new()
		if document.append_from_buffer(FileAccess.get_file_as_bytes(ASSET),"res://assets/",data)==OK:
			model = document.generate_scene(data) as Node3D
	if not model:
		push_error("Selene: import the included assets/selene.glb.")
		return
	add_child(model)
	var cloth := ShaderMaterial.new()
	cloth.shader = Shader.new()
	# Low-contrast cel shading and a narrow sky rim; no plastic highlights.
	cloth.shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
varying vec3 v_normal;
void vertex() {
	v_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = normalize(v_normal);
	vec3 al = COLOR.rgb;
	float d = dot(n,normalize(vec3(-.48,.79,-.39)));
	float light = smoothstep(-.35,.33,d);
	float rim = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.0);
	vec3 painted = al * mix(vec3(.70,.72,.85),vec3(1.05,1.03,.995),light) + al*.10*rim;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(painted, vec3(.00001)),vec3(.454545)) : painted;
}
"""
	for child in model.find_children("*","Node3D",true,false):
		var part := child as Node3D
		parts[String(part.name)] = part
		_rest[String(part.name)] = part.position
		if child is MeshInstance3D:
			child.material_override = cloth
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for label in ["Motion","Spine","Head","Hat","Eyes","Dress","Panels","Pouch","Broom","ThighL","ThighR","BootL","BootR","FlowL","FlowR","UpperL","UpperR","LowerL","LowerR"]:
		if not parts.has(label):
			push_error("Missing articulated part: "+label)
			return
	_dress = parts.Dress
	particles = CPUParticles3D.new()
	particles.emitting = false
	parts.Broom.add_child(particles)
	particles.position = Vector3(0,.17,1.19)
	particles.local_coords = false
	particles.amount = 51
	particles.lifetime = .83
	particles.direction = Vector3.BACK
	particles.spread = 21.0
	particles.gravity = Vector3(0,.23,0)
	particles.initial_velocity_min = .27
	particles.initial_velocity_max = 1.7
	particles.scale_amount_min = .35
	particles.scale_amount_max = 1.18
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = .13
	var crystal := SphereMesh.new()
	crystal.radius = .014
	crystal.height = .045
	crystal.radial_segments = 5
	crystal.rings = 2
	var dust := StandardMaterial3D.new()
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.vertex_color_use_as_albedo = true
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	crystal.material = dust
	particles.mesh = crystal
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.color_ramp = Gradient.new()
	particles.color_ramp.colors = PackedColorArray([Color("fff1cf"),Color("f4c3ba"),Color(.76,.66,.92,0)])
	particles.color_ramp.offsets = PackedFloat32Array([0,.42,1])
	_ready_ok = true
	pose(0,0,false,0)

func pose(dt: float,speed: float,flying: bool,bank: float) -> void:
	if not _ready_ok:
		return
	var delta := clampf(dt,0,.14)
	age += delta
	var response := 1.0-exp(-11.0*delta)
	mount = move_toward(mount,1.0 if flying else 0.0,2.85*delta)
	var ride := smoothstep(0.0,1.0,mount)
	glide = lerpf(glide,clampf(speed/17.0,0,1),response)
	stride = lerpf(stride,clampf(speed/3.5,0,1),response)
	tilt = lerpf(tilt,clampf(bank,-1,1),response)
	cycle += delta*clampf(speed*1.94,2.0,13.2)
	var walk := stride*(1.0-ride)
	var wave := sin(cycle)
	var breath := sin(age*2.12)
	var flutter := sin(age*3.95)
	var root_offset := (.039*absf(wave)-.017)*walk+(.034*breath-.115)*ride
	parts.Motion.position = _rest.Motion + Vector3(.011*cos(cycle)*walk,root_offset,0)
	parts.Motion.rotation = Vector3(0,-.055*wave*walk,-.24*tilt*ride+.024*cos(cycle)*walk)
	parts.Spine.rotation = Vector3(-.065*walk-.008*breath-(.143+.223*glide)*ride,.116*wave*walk,-.105*tilt*ride)
	parts.Head.rotation = Vector3(-.76*parts.Spine.rotation.x+.012*flutter,-.044*wave*walk-.115*tilt+.035*breath,.031*tilt)
	parts.Hat.rotation.z = .009*flutter-.022*tilt
	var blink := fmod(age+1.6,4.71)
	parts.Eyes.scale.y = clampf(absf(blink-.093)*15.,.045,1.)
	if _dress.get_blend_shape_count():
		_dress.set_blend_shape_value(0,ride)
	parts.Dress.rotation.x = -.012*walk
	parts.Dress.rotation.y = .039*wave*walk
	parts.Panels.rotation = Vector3(-.15*walk-(.56+.49*glide)*ride-.021*flutter,-.06*wave*walk-.15*tilt,.036*wave*walk)
	parts.Pouch.rotation = Vector3(-.12*wave*walk-.24*ride,0,-.074*ride)
	parts.Broom.rotation.x = -.028*ride*glide + .008*breath
	parts.Broom.visible = ride>.018
	parts.Broom.scale = Vector3(1,1,maxf(.015,smoothstep(0,.88,ride)))
	for i in 2:
		var tag := "L" if i==0 else "R"
		var s := -1.0 if i==0 else 1.0
		var a := s*wave*walk
		parts["Flow"+tag].rotation = Vector3(-.04-.187*walk-(.34+.45*glide)*ride-.029*sin(age*3.45+s*.47),.047*flutter-.16*tilt,s*(.012*breath+.068*glide*ride)+.077*tilt)
		parts["Thigh"+tag].rotation = Vector3(.493*a + ride*(1.223+.071*s),0,s*(.019*walk+.184*ride))
		parts["Boot"+tag].rotation = Vector3(-.01-.693*maxf(0,-s*cos(cycle))*walk-ride*(1.48+.04*s),0,-s*.065*ride)
		var upper := parts["Upper"+tag] as Node3D
		var lower := parts["Lower"+tag] as Node3D
		upper.rotation = Vector3(-.415*a+.006+ride*.46,0,s*(.018+.097*walk-.207*ride))
		lower.rotation = Vector3(.036+.16*walk+ride*.41,0,-s*.097*ride)
		lower.scale.y = 1.0
		if ride>.01:
			_grip(upper,lower,s,smoothstep(.24,1.,ride))
	var emit := ride>.67 and flying
	if emit!=particles.emitting:
		particles.emitting = emit

func _grip(upper: Node3D,lower: Node3D,s: float,w: float) -> void:
	# Geometric two-bone solution in spine space. Both hands stay on the shaft.
	var spine := parts.Spine as Node3D
	var broom := parts.Broom as Node3D
	var handle := Vector3(.012*s,.044+.011*s,-.326-.046*s)
	var delta := spine.transform.affine_inverse()*(broom.transform*handle)-upper.position
	var length := maxf(.01,delta.length())
	var forward := delta/length
	var forearm := Vector3(.027*s,-.292,-.080)
	var base := lower.position.length()
	var reach := maxf(forearm.length(),length-base+.006)
	var x := (length*length+base*base-reach*reach)/(2.*length)
	var r := sqrt(maxf(0,base*base-x*x))
	var pole := Vector3(s*.59,-.53,.74).slide(forward).normalized()
	var elbow := x*forward+r*pole
	var uq := Quaternion(lower.position.normalized(),elbow.normalized())
	var stretch := sqrt(maxf(.001,reach*reach-forearm.x*forearm.x-forearm.z*forearm.z))/absf(forearm.y)
	forearm.y *= stretch
	var lq := Quaternion(forearm.normalized(),(uq.inverse()*(delta-elbow)).normalized())
	upper.quaternion = upper.quaternion.slerp(uq,w)
	lower.quaternion = lower.quaternion.slerp(lq,w)
	lower.scale.y = lerpf(1.0,stretch,w)
