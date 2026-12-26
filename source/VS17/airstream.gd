extends Node3D

const STREAMS := [
	{"point":Vector2(-157,-85),"low":16.0,"high":62.0,"r":21.0,"label":"西坡上升风"},
	{"point":Vector2(-231,85),"low":14.0,"high":78.0,"r":18.0,"label":"瀑谷上升风"},
	{"point":Vector2(-103,-259),"low":40.0,"high":102.0,"r":19.0,"label":"雪脊上升风"}
]
var motes: Array[MultiMeshInstance3D] = []
var sim := 0.0
var show := true

func _ready() -> void:
	var shape := SphereMesh.new()
	shape.radial_segments = 5
	shape.rings = 3
	shape.radius = 0.05
	shape.height = 0.64
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.albedo_color = Color(0.84,0.96,1.0,0.47)
	shape.material = surface
	for def in STREAMS:
		var node := MultiMeshInstance3D.new()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = shape
		multi.instance_count = 46
		node.multimesh = multi
		var c: Vector2 = def.point
		var rad: float = def.r
		var low: float = def.low
		var high: float = def.high
		multi.custom_aabb = AABB(Vector3(c.x-rad-2,low,c.y-rad-2),Vector3((rad+2)*2,high-low,(rad+2)*2))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		motes.append(node)
	_tick(0.0)

func lift_at(p: Vector3) -> float:
	var gain := 0.0
	for def in STREAMS:
		var c: Vector2 = def.point
		var radius: float = def.r
		var d := Vector2(p.x,p.z).distance_to(c)
		var band := smoothstep(float(def.low)-6.0,float(def.low)+6.0,p.y) * (1.0-smoothstep(float(def.high)-9.0,float(def.high)+6.0,p.y))
		gain = maxf(gain,(1.0-smoothstep(radius*0.20,radius,d))*band)
	return gain*7.8

func _process(dt: float) -> void:
	_tick(dt)

func _tick(dt: float) -> void:
	sim += dt
	for j in range(motes.size()):
		var def: Dictionary = STREAMS[j]
		var c: Vector2 = def.point
		var bottom: float = def.low
		var extent := float(def.high)-bottom
		var multi: MultiMesh = motes[j].multimesh
		for i in range(multi.instance_count):
			var t := fposmod(float(i)*0.618034+sim*(0.10+0.012*float(i%4)),1.0)
			var a := sim*(0.29+0.016*i)+float(i)*2.399963
			var length_factor := sin(t*PI)
			var r := float(def.r)*(0.18+0.63*float(i%11)/10.0)*(0.80+0.20*t)
			var p := Vector3(c.x+cos(a)*r,bottom+extent*t,c.y+sin(a)*r)
			var tilt := Vector3(-sin(a)*0.29,0.93,cos(a)*0.29).normalized()
			var basis := Basis(Quaternion(Vector3.UP,tilt)).scaled(Vector3(1.0,0.6+1.4*length_factor,1.0)*maxf(0.08,length_factor))
			multi.set_instance_transform(i,Transform3D(basis,p))
