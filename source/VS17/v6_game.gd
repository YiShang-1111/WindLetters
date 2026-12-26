extends "res://main.gd"

const GroundMotion := preload("res://v6_motion.gd")
const GROUND_JUMP := &"elaina_ground_jump"
var gait := GroundMotion.new()
var step_meters := 0.0
var contact_speed := 0.0
var turning := 0.0
var motion_qa := false
var qa_tick := 0
var qa_launches := 0
var qa_landings := 0
var qa_prev := -1
var qa_peaks := [0.0,0.0,0.0]
var qa_walk_pos := Vector3.ZERO
var qa_started_pos := Vector3.ZERO
var qa_flight_y := 0.0
var qa_last_knee := Quaternion.IDENTITY

func _ready() -> void:
	if not InputMap.has_action(GROUND_JUMP):
		InputMap.add_action(GROUND_JUMP)
		var button := InputEventKey.new()
		button.physical_keycode = KEY_SPACE
		InputMap.action_add_event(GROUND_JUMP,button)
	super._ready()
	motion_qa = "--motion-smoke" in OS.get_cmdline_user_args()
	if motion_qa:
		_begin()
		qa_started_pos = pos

func _begin() -> void:
	super._begin()
	_notify("空格跳跃 · Shift 奔跑 · F 骑扫帚")

func _toggle_flight() -> void:
	var previous := flying
	super._toggle_flight()
	if previous != flying:
		gait.reset()
		if not flying:
			_notify("步行 · 空格跳跃 · Shift 奔跑 · E 交谈")

func _unhandled_input(event: InputEvent) -> void:
	if _can_walk() and not flying and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			gait.reset()
		if event.physical_keycode == KEY_C and not gait.grounded:
			return
	super._unhandled_input(event)

func _physics_process(dt: float) -> void:
	if motion_qa: qa_before()
	step_meters = 0.0
	contact_speed = 0.0
	turning = 0.0
	super._physics_process(dt)
	if not flying and is_instance_valid(avatar):
		gait.animate(avatar,dt,step_meters,contact_speed,turning)
	if motion_qa: qa_after()

func _move(dt: float) -> void:
	if flying:
		super._move(dt)
		return
	var f := float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	var s := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var raw := Vector2(s,-f).limit_length()
	var direction := Vector3(raw.x,0.,raw.y).rotated(Vector3.UP,yaw)
	var rush := Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := 4.35 if rush else 2.02
	var blend := 7.8 if direction.length_squared()>.01 else 11.8
	if not gait.grounded: blend = 3.8
	planar = planar.lerp(direction*speed,1.-exp(-dt*blend))
	if direction.is_zero_approx() and planar.length()<.04: planar = Vector3.ZERO
	var before := pos
	pos += planar*dt
	pos = land.resolve_solids(pos)
	pos = capital.resolve_city(pos,.29)
	if landmarks.has_method("resolve_scenery"):
		pos = landmarks.resolve_scenery(pos)
	if float(land.terrain_height(pos.x,pos.z)) < -.30:
		pos.x = before.x
		pos.z = before.z
		planar *= .38
	pos.x = clampf(pos.x,-LIMIT,LIMIT)
	pos.z = clampf(pos.z,-LIMIT,LIMIT)
	var delta := Vector2(pos.x-before.x,pos.z-before.z)
	# Use actual displacement for gait; an obstruction doesn't keep feet cycling.
	step_meters = minf(delta.length(),planar.length()*dt)
	contact_speed = step_meters/dt
	if direction.length_squared() > .015:
		var heading := atan2(-direction.x,-direction.z)
		var old := avatar.rotation.y
		avatar.rotation.y = lerp_angle(old,heading,1.-exp(-dt*(11. if gait.grounded else 6.)))
		turning = angle_difference(old,avatar.rotation.y)/dt
	var base := float(land.height_at(pos.x,pos.z))+.035
	pos.y = gait.step(before.y,base,dt,Input.is_action_just_pressed(GROUND_JUMP),Input.is_action_pressed(GROUND_JUMP),contact_speed)
	vertical = gait.y_velocity
	bank = lerpf(bank,0.,1.-exp(-dt*6.0))

func qa_key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)

func qa_before() -> void:
	qa_tick += 1
	match qa_tick:
		8: qa_key(KEY_SPACE,true)
		10: qa_key(KEY_SPACE,false)
		78: qa_key(KEY_SPACE,true)
		117: qa_key(KEY_SPACE,false)
		149:
			qa_walk_pos = pos
			qa_key(KEY_W,true)
		176: qa_key(KEY_SHIFT,true)
		189: qa_key(KEY_SPACE,true)
		213: qa_key(KEY_SPACE,false)
		235:
			qa_key(KEY_W,false)
			qa_key(KEY_SHIFT,false)
		246:
			qa_flight_y = pos.y
			_toggle_flight()
		270: qa_key(KEY_SPACE,true)
		290: qa_key(KEY_SPACE,false)
		295: _start_inspection()
		301: _finish_inspection()
		307: _toggle_journal()
		309: qa_key(KEY_SPACE,true)
		312: qa_key(KEY_SPACE,false)
		320: _toggle_journal()

func qa_after() -> void:
	var sk := avatar.get("skeleton") as Skeleton3D
	if gait.state == GroundMotion.RISE and qa_prev != GroundMotion.RISE: qa_launches += 1
	if gait.state == GroundMotion.LAND and qa_prev != GroundMotion.LAND: qa_landings += 1
	qa_prev = gait.state
	if qa_launches>0 and qa_launches<=3 and not flying:
		var gap: float = pos.y-float(land.height_at(pos.x,pos.z))-.035
		qa_peaks[qa_launches-1] = maxf(qa_peaks[qa_launches-1],gap)
	if qa_tick == 150:
		qa_last_knee = sk.get_bone_pose_rotation(sk.find_bone("ShinR"))
	if qa_tick == 172:
		assert(pos.distance_to(qa_walk_pos)>.35,"WASD was not exercised")
		assert(qa_last_knee.angle_to(sk.get_bone_pose_rotation(sk.find_bone("ShinR")))>.06,"Knees did not animate")
	if qa_tick == 292:
		assert(flying and pos.y>qa_flight_y+2.1,"Space must still climb while mounted")
	if qa_tick == 330:
		assert(qa_launches==3 and qa_landings==3,"Expected tap, held and running jumps, no extra jump")
		assert(qa_peaks[0]>.55 and qa_peaks[1]>qa_peaks[0]+.17 and qa_peaks[2]>.75,"Unexpected jump height")
		print("MOTION_OK: three keyboard jumps, hold height, WASD gait, landing, climb, and inspect; peaks=",qa_peaks)
		get_tree().quit()
