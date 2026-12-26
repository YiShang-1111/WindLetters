extends "res://v7_game.gd"

const GEAR_LIMITS := [32.0,46.0,64.0]
const CRUISE := 17.5
const CONTACT_STEP := .23
const STAR := preload("res://v8_gear_hud.gd")
var boost_gear := 0
var boost_held := false
var gear_widget: Control
var contact_patch: MeshInstance3D
var contact_dye: ShaderMaterial
var v8_fov_offset := 0.0
var gear_qa := false
var gear_tick := 0
var measured := PackedFloat32Array()
var gear_start := Vector3.ZERO
var qa_start_cloud := false

func _ready() -> void:
	super._ready()
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	gear_widget = STAR.new()
	gear_widget.game = self
	gear_widget.limits = GEAR_LIMITS
	hud.add_child(gear_widget)
	gear_widget.anchor_left = 1.0
	gear_widget.anchor_right = 1.0
	gear_widget.anchor_top = 1.0
	gear_widget.anchor_bottom = 1.0
	gear_widget.offset_left = -278.
	gear_widget.offset_right = -20.
	gear_widget.offset_top = -119.
	gear_widget.offset_bottom = -59.
	gear_widget.hide()
	_create_contact_patch()
	gear_qa = "--gear-smoke" in OS.get_cmdline_user_args()
	if gear_qa:
		_begin()
		flying = true
		pos = Vector3(187.,310.,532.)
		gear_start = pos
		planar = Vector3.ZERO
		vertical = 0.
		yaw = 0.
		pitch = 0.

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			if flying and _can_walk() and not inspection:
				boost_gear = (boost_gear+1)%GEAR_LIMITS.size()
				get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_V and _can_walk():
			var lite := bool(weather.change_quality())
			if is_instance_valid(v7_cloud): v7_cloud.tick(elapsed,int(day),lite)
			_notify("云层 · 轻量" if lite else "云层 · 细致")
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

func _toggle_flight() -> void:
	var old := flying
	super._toggle_flight()
	if old != flying:
		boost_held = false
		if flying:
			_notify("骑乘 · Shift 加速 · Q 切档 · 空格 / Ctrl 升降")

func _physics_process(dt:float) -> void:
	if gear_qa: _gear_input_qa()
	super._physics_process(dt)
	if not flying or not _can_walk() or inspection:
		boost_held = false
	if flying and is_instance_valid(air_audio):
		air_audio.pitch_scale += .13*smoothstep(31.5,64.,planar.length())
	if is_instance_valid(gear_widget):
		gear_widget.visible = started and flying and _can_walk() and not inspection
		if gear_widget.visible: gear_widget.queue_redraw()
	_update_contact_patch()
	if gear_qa: _gear_result_qa()

func _setup_camera(dt:float,snap := false) -> void:
	if is_instance_valid(cam):
		cam.fov -= v8_fov_offset
	super._setup_camera(dt,snap)
	if not is_instance_valid(cam):
		v8_fov_offset = 0.
		return
	var target := 6.0*smoothstep(30.,GEAR_LIMITS[2],planar.length()) if started and flying and _can_walk() and not inspection else 0.
	v8_fov_offset = target if snap else lerpf(v8_fov_offset,target,1.-exp(-dt*5.0))
	cam.fov += v8_fov_offset

func _move(dt:float) -> void:
	if not flying:
		super._move(dt)
		return
	boost_held = Input.is_physical_key_pressed(KEY_SHIFT)
	var f := float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	var s := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var raw := Vector2(s,-f).limit_length()
	var direction := Vector3(raw.x,0.,raw.y).rotated(Vector3.UP,yaw)
	var goal: float = float(GEAR_LIMITS[boost_gear]) if boost_held else CRUISE
	var ease := 4.4
	if direction.is_zero_approx() or planar.length() > goal+1.:
		ease = 6.3
	elif boost_held and boost_gear>0:
		ease = 3.8
	planar = planar.lerp(direction*goal,1.-exp(-dt*ease))
	if direction.is_zero_approx() and planar.length()<.04:
		planar = Vector3.ZERO
	var rise := float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
	var lift := float(airstream.lift_at(pos)) if rise>=0. else 0.
	var to_sky := Vector2(pos.x+515.,pos.z+502.).length()
	if rise>=0. and pos.y>86. and pos.y<238.:
		lift += (1.-smoothstep(27.,96.,to_sky))*4.9
	vertical = lerpf(vertical,rise*(17. if boost_held else 10.)+lift,1.-exp(-dt*4.))
	_sweep_flight(dt)
	if direction.length_squared() > .015:
		var smooth_turn := lerpf(9.0,7.15,smoothstep(32.,64.,planar.length()))
		var heading := atan2(-direction.x,-direction.z)
		var before := avatar.rotation.y
		avatar.rotation.y = lerp_angle(before,heading,1.-exp(-dt*smooth_turn))
		turning = angle_difference(before,avatar.rotation.y)/dt
	bank = lerpf(bank,-s,1.-exp(-dt*6.))

func _touch_horizontal(p: Vector3) -> Vector3:
	p = land.resolve_solids(p)
	p = capital.resolve_city(p,.29)
	if landmarks.has_method("resolve_scenery"):
		p = landmarks.resolve_scenery(p)
	p.x = clampf(p.x,-V7_EDGE,V7_EDGE)
	p.z = clampf(p.z,-V7_EDGE,V7_EDGE)
	return p

func _sweep_flight(dt:float) -> void:
	# Gear 3 covers >1m per physics tick. Sweep in short increments through the
	# existing city, landscape and landmark queries, including when diving.
	var n := maxi(1,ceili(Vector2(planar.length(),vertical).length()*dt/CONTACT_STEP))
	var h := dt/float(n)
	var contact := false
	var starting := pos
	for i in range(n):
		var old := pos
		var nominal := old+planar*h
		var candidate := _touch_horizontal(nominal)
		if candidate.distance_squared_to(nominal)>.000003:
			contact = true
		if v7_wall(candidate):
			contact = true
			var side_a := Vector3(old.x,old.y,candidate.z)
			var side_b := Vector3(candidate.x,old.y,old.z)
			if not v7_wall(side_a): candidate = _touch_horizontal(side_a)
			elif not v7_wall(side_b): candidate = _touch_horizontal(side_b)
			else: candidate = old
			if v7_wall(candidate): candidate = old
		var ground := v7_ground(candidate.x,candidate.z,old.y-.15)
		if ground+1.65 > old.y+maxf(.38,absf(vertical)*h+.12) and candidate.distance_squared_to(old)>.00001:
			contact = true
			candidate = old
			ground = v7_ground(old.x,old.z,old.y-.15)
		var next_y := clampf(old.y+vertical*h,ground+1.65,maxf(352.,ground+10.))
		var below_pad := old.y < 204.40 and next_y >= 204.40 and Vector2(candidate.x+545.,candidate.z+575.).length_squared()<51.97*51.97
		if below_pad or v7_wall(Vector3(candidate.x,next_y,candidate.z)):
			next_y=old.y
			vertical=0.
		candidate.y = next_y
		pos = candidate
		if pos.y <= ground+1.655:
			vertical = maxf(0.,vertical)
	if contact:
		var observed := (pos-starting)/maxf(dt,.001)
		observed.y=0.
		if observed.dot(planar) <= 0.:
			planar = Vector3.ZERO
		else:
			planar = observed.limit_length(planar.length())

func _gear_input_qa() -> void:
	gear_tick += 1
	match gear_tick:
		6: qa_key(KEY_W,true)
		89: qa_key(KEY_SHIFT,true)
		172: qa_key(KEY_Q,true)
		174: qa_key(KEY_Q,false)
		255: qa_key(KEY_Q,true)
		257: qa_key(KEY_Q,false)
		352: qa_key(KEY_SHIFT,false)
		423: qa_key(KEY_Q,true)
		425: qa_key(KEY_Q,false)
		428: qa_key(KEY_W,false)
		429: qa_key(KEY_SPACE,true)
		448: qa_key(KEY_SPACE,false)
		453: qa_key(KEY_V,true)
		455: qa_key(KEY_V,false)

func _gear_result_qa() -> void:
	match gear_tick:
		85: measured.append(planar.length())
		167: measured.append(planar.length())
		250: measured.append(planar.length())
		338: measured.append(planar.length())
		420: measured.append(planar.length())
		427: assert(boost_gear==0,"Q should wrap the three gears")
		451:
			assert(gear_start.distance_to(pos)>205.,"Must fly a meaningful distance")
			assert(pos.y>gear_start.y+1.2,"Space should still ascend after changing gear")
			assert(absf(measured[0]-CRUISE)<.10 and absf(measured[4]-CRUISE)<.10,"Cruise and release must stay at 17.5")
			for j in range(3):
				assert(absf(measured[j+1]-GEAR_LIMITS[j])<.22,"Unexpected gear speed %d" % (j+1))
			_gear_collision_qa()
			qa_start_cloud = bool(weather.simple)
		458:
			assert(bool(weather.simple)!=qa_start_cloud,"V must provide lightweight clouds")
			assert(bool(v7_cloud.low_mode)==bool(weather.simple),"All volumetric banks must follow quality choice")
			print("GEAR_V8_OK cruise/1/2/3/release: ",measured,"; wall sweep, climb and V quality switch checked")
			get_tree().quit()

func _gear_collision_qa() -> void:
	# Real facade spans the avenue-side footprint, not a test fixture. Find a
	# wall-normal approach based on current city geometry and strike at 64 m/s.
	var wall_count := 0
	for x in range(10,79,4):
		for z in range(-143,-87,3):
			var y := float(land.height_at(x,z))+4.
			var mark := Vector3(x,y,z)
			if capital.resolve_city(mark,.29).distance_squared_to(mark)<.05: continue
			for direction: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				var start := mark-direction*3.15
				if capital.resolve_city(start,.29).distance_squared_to(start)>.000001: continue
				pos=start
				planar=direction*64.
				vertical=0.
				for k in 6: _sweep_flight(1./60.)
				assert((pos-mark).dot(direction)<.25,"Fast flight crossed a solid facade")
				wall_count+=1
				break
			if wall_count>=5: return
	assert(wall_count>=1,"No real building collisions tested")

func _create_contact_patch() -> void:
	contact_patch = MeshInstance3D.new()
	contact_patch.name = "Elaina foot contact shadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.17,1.40)
	contact_patch.mesh = plane
	contact_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact_patch.material_override = ShaderMaterial.new()
	contact_dye = contact_patch.material_override
	contact_dye.shader = preload("res://v8_contact.gdshader")
	contact_patch.hide()
	add_child(contact_patch)

func _update_contact_patch() -> void:
	if not is_instance_valid(contact_patch): return
	var floor_y := v7_ground(pos.x,pos.z,pos.y)
	var gap := maxf(0.,pos.y-floor_y-.038)
	contact_patch.visible = not flying and gap<1.42 and (floor_y>.12 or float(land.terrain_height(pos.x,pos.z))>=0.0)
	if not contact_patch.visible: return
	var delta := .22
	var dx := v7_ground(pos.x+delta,pos.z,pos.y)-v7_ground(pos.x-delta,pos.z,pos.y)
	var dz := v7_ground(pos.x,pos.z+delta,pos.y)-v7_ground(pos.x,pos.z-delta,pos.y)
	if absf(dx)>0.53 or absf(dz)>0.53:
		contact_patch.hide()
		return
	var n := Vector3(-dx,2.*delta,-dz).normalized()
	contact_patch.transform = Transform3D(Basis(Quaternion(Vector3.UP,n)).scaled_local(Vector3(1.,1.,1.+gap*.34)),Vector3(pos.x,floor_y+.073,pos.z+.035))
	contact_dye.set_shader_parameter("opacity",.31*(1.-smoothstep(.09,1.42,gap)))
