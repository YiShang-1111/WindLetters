extends RefCounted
const R312_NAMES := preload("res://r312_names.gd")
## Regional lighting for Wind Letters. The probe never moves or steers the
## player. Areas select the broad neighbourhood; region_at resolves the map's
## winding borders, ellipses and stacked sky city using its original priority.
## All entries are deltas relative to this frame's weather + global treatment.
const LAYER := 1 << 29
const DURATION := 3.0
# 0: box (centre X,Z, half-width, half-depth), 1: sun (RGB, energy fraction),
# 2: ambient (RGB, energy fraction), 3: depth fog (RGB, aerial perspective),
# 4: depth begin/end fractions, solar pitch/yaw offsets in local degrees.
const DISTRICTS := {
	R312_NAMES.OLD_LIGHT_ID: [Vector4(0,0,320,286),
		Vector4(.056,.025,-.002,-.019),Vector4(-.009,-.018,.049,-.073),
		Vector4(-.052,.009,.040,-.067),Vector4(.33,.34,-.52,1.44)],
	"旅人刻下的墙": [Vector4(957,-509,88,132),
		Vector4(.023,.002,-.042,.051),Vector4(.015,.038,.027,.043),
		Vector4(.025,.032,.053,.072),Vector4(-.044,.091,-.47,.41)],
	"诚实者之国": [Vector4(935,-274,94,92),
		Vector4(-.037,-.024,.030,-.090),Vector4(-.044,.012,.036,.040),
		Vector4(-.051,.011,.053,.082),Vector4(-.101,-.068,-.47,.81)],
	"王立塞莱斯特利亚": [Vector4(778,-492,114,120),
		Vector4(.023,.036,.061,.041),Vector4(-.047,.045,.051,.065),
		Vector4(-.048,.057,.041,.071),Vector4(.099,.071,-.70,1.01)],
	"废墟之国": [Vector4(411,-553,122,106),
		Vector4(-.102,-.050,.093,-.22),Vector4(-.051,-.026,.087,-.036),
		Vector4(-.051,-.018,.078,.16),Vector4(-.29,-.154,-1.2,1.05)],
	"魔法使之国": [Vector4(20,-45,203,211),
		Vector4(.00,.008,.025,.064), Vector4(.025,.006,.025,.043),
		Vector4(-.022,.013,.033,.095), Vector4(.17,.075,-.90,1.30)],
	"银松山谷": [Vector4(0,884,437,456),
		Vector4(-.014,.008,.027,.038), Vector4(-.010,.027,.030,.050),
		Vector4(.014,.032,.026,.056), Vector4(.105,.045,-.57,-.78)],
	"回声古环": [Vector4(-565,357,175,147),
		Vector4(-.092,-.047,.070,-.135), Vector4(-.037,-.051,.025,-.058),
		Vector4(.052,-.069,-.020,-.138), Vector4(-.245,-.168,.95,-1.45)],
	"琥珀峡": [Vector4(255,-230,217,237),
		Vector4(.0,-.043,-.090,.052), Vector4(.062,-.006,-.048,.005),
		Vector4(.086,-.012,-.091,-.123), Vector4(-.090,-.067,.83,1.13)],
	"潮汐港": [Vector4(255,200,220,267),
		Vector4(-.032,.014,.045,.044), Vector4(-.027,.046,.016,.057),
		Vector4(-.042,.047,.014,.074), Vector4(-.14,-.068,-.92,-1.24)],
	"岚湾水城": [Vector4(1174,159,158,112),
		Vector4(-.015,.019,.049,.035), Vector4(-.010,.035,.019,.052),
		Vector4(-.019,.047,.027,.060), Vector4(-.110,-.062,-.83,-1.04)],
	"绯樱庭": [Vector4(-160,255,305,215),
		Vector4(.00,-.022,.018,.029), Vector4(.054,-.023,.007,.035),
		Vector4(.078,-.027,.002,-.063), Vector4(-.090,-.045,.67,-.94)],
	"雾铃森": [Vector4(-280,-105,180,294),
		Vector4(-.035,-.005,.019,-.090), Vector4(-.029,.024,.001,-.025),
		Vector4(-.038,.025,-.013,-.036), Vector4(-.219,-.133,.47,.96)],
	"白昼岭": [Vector4(-155,-290,315,176),
		Vector4(-.031,.017,.061,.030), Vector4(.014,.035,.030,.055),
		Vector4(.031,.048,.032,.091), Vector4(.127,.053,-.62,-1.11)],
	"暮金高原": [Vector4(455,251,155,148),
		Vector4(.0,-.026,-.077,.040), Vector4(.047,.002,-.039,.013),
		Vector4(.060,-.009,-.068,-.081), Vector4(.125,.043,.89,1.00)],
	"月雾断崖": [Vector4(-850,-840,497,510),
		Vector4(-.054,-.015,.067,-.051), Vector4(-.011,-.015,.050,.017),
		Vector4(.017,-.028,.048,.055), Vector4(.08,.052,.69,-1.17)],
	"天穹古城": [Vector4(-545,-575,72,72),
		Vector4(-.014,.015,.060,.061), Vector4(.036,.045,.028,.063),
		Vector4(.030,.045,.037,.104), Vector4(.13,.075,-.62,.86)],
	"双醺葡萄乡": [Vector4(972,-748,213,157),
		Vector4(.0,-.022,-.042,.032), Vector4(.032,.007,-.016,.025),
		Vector4(.062,.001,-.037,-.059), Vector4(.061,.029,.74,1.15)],
}
var probe: Area3D
var current_zone := ""
var mix_time := DURATION
var _areas := {}
var _mix: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _from: Array[Vector4] = []
var _sky := 0.0
var _from_sky := 0.0
var _awaiting := -1


func setup(game: Variant) -> void:
	if is_instance_valid(probe):
		return
	var volumes := Node3D.new()
	volumes.name = "V29 Atmospheres"
	game.add_child(volumes)
	for label: String in DISTRICTS:
		var bounds: Vector4 = DISTRICTS[label][0]
		var area := Area3D.new()
		area.name = label
		area.monitorable = false
		area.collision_layer = 0
		area.collision_mask = LAYER
		area.position = Vector3(bounds.x, 185.0, bounds.y)
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0 * bounds.z, 534.0, 2.0 * bounds.w)
		collider.shape = box
		area.add_child(collider)
		volumes.add_child(area)
		_areas[label] = area
	# The existing traveller is a Node3D, not a PhysicsBody3D. A tiny sensor
	# on a private layer adds no movement collision, body mass or input hooks.
	probe = Area3D.new()
	probe.name = "V29 Weather probe"
	probe.monitoring = false
	probe.monitorable = true
	probe.collision_layer = LAYER
	probe.collision_mask = 0
	var sensor := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = .24
	sensor.shape = sphere
	probe.add_child(sensor)
	game.avatar.add_child(probe)


func _district(game: Variant) -> String:
	var p: Vector3 = game.pos
	var label := str(game.land.region_at(p.x, p.z))
	# Select the R3 lighting volume, not the older V29 volume of the same name.
	if label == R312_NAMES.COUNTRY:
		label = R312_NAMES.OLD_LIGHT_ID
	if not _areas.has(label):
		_awaiting = -1
		return ""
	var area: Area3D = _areas[label]
	if area.overlaps_area(probe):
		_awaiting = -1
		return label
	# A teleport changes pos before the broad phase has published contacts.
	# Keep the previous mixture briefly rather than starting a spurious exit.
	var tick := Engine.get_physics_frames()
	if _awaiting < 0:
		_awaiting = tick
	return current_zone if tick - _awaiting <= 2 else ""


func is_blending() -> bool:
	return mix_time < DURATION


func _advance(label: String, dt: float) -> void:
	if label != current_zone:
		_from = _mix.duplicate()
		_from_sky = _sky
		current_zone = label
		mix_time = 0.0
	if not is_blending():
		return
	mix_time = minf(DURATION, mix_time + maxf(0.0, dt))
	# Evaluate Tween directly, in the existing light frame. A background
	# property tween would race the day, weather and L-toggle restoration.
	var t: float = Tween.interpolate_value(0.0, 1.0, mix_time, DURATION, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	for i in 4:
		var goal: Vector4 = DISTRICTS[label][i+1] if not label.is_empty() else Vector4.ZERO
		_mix[i] = _from[i].lerp(goal, t)
	_sky = lerpf(_from_sky, 1.0 if label == "天穹古城" else 0.0, t)


func _tint(base: Color, tone: Vector4, weight: float) -> Color:
	return Color(clampf(base.r + weight*tone.x, 0.0, 1.0),
		clampf(base.g + weight*tone.y, 0.0, 1.0),
		clampf(base.b + weight*tone.z, 0.0, 1.0), base.a)


func apply(game: Variant, dt: float) -> void:
	if not is_instance_valid(probe):
		return
	_advance(_district(game), dt)
	if not game.painted_light or (current_zone.is_empty() and not is_blending()):
		return
	var hours: Vector3 = game.visual_mix
	var rain := clampf(float(game.v16_climate.climate.y), 0.0, 1.0)
	var cloud := maxf(float(game.v16_cloud.camera_density), float(game.v16_cloud.player_density))
	var visible := (1.0 - smoothstep(.04, .34, cloud)) * (1.0 - smoothstep(.14, .75, float(game.local_veil)))
	# Climbing out of a district removes its warm/cool cast. The flying
	# island is itself high up and keeps its separate clear-air profile.
	var altitude := 1.0 - (1.0 - _sky) * smoothstep(139.0, 237.0, float(game.pos.y))
	var influence := visible * altitude * (1.0 - .77 * rain)
	var light := influence * (hours.x + .64 * hours.y + .23 * hours.z)
	if light < .00001:
		return
	var sun: DirectionalLight3D = game.sun
	var env: Environment = game.env
	var direct := _mix[0]
	var bounce := _mix[1]
	var fog := _mix[2]
	var depth := _mix[3]
	sun.light_color = _tint(sun.light_color, direct, light)
	sun.light_energy *= 1.0 + direct.w * light
	# Only a small tilt (<2 degrees). Solar shafts, spray and clouds keep
	# the native solar track, including at dusk and during the night.
	var tilt := Vector3(depth.z, depth.w, 0.0) * (PI / 180.0) * influence * hours.x
	if tilt.length_squared() > .0000000001:
		sun.quaternion = (sun.quaternion * Quaternion.from_euler(tilt)).normalized()
	env.ambient_light_color = _tint(env.ambient_light_color, bounce, light)
	env.ambient_light_energy *= 1.0 + bounce.w * light
	env.fog_light_color = _tint(env.fog_light_color, fog, light)
	env.fog_aerial_perspective = clampf(env.fog_aerial_perspective + fog.w * light, 0.0, 1.0)
	# V28 uses DEPTH, not the lab's exponential fog. Never replace either
	# fog mode or density. Heavy rain and dense cloud stay authoritative.
	if env.fog_mode == Environment.FOG_MODE_DEPTH:
		var distance_weight := light * (1.0 - .60 * rain)
		env.fog_depth_begin *= 1.0 + depth.x * distance_weight
		env.fog_depth_end *= 1.0 + depth.y * distance_weight
