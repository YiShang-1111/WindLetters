extends "res://v6_game.gd"
const R312_NAMES := preload("res://r312_names.gd")

const V7_EDGE := 1330.0
const VALLEY_HOME := Vector2(87.,445.)
const CITY_WONDERS := preload("res://v7_wonders.gd")
const WORLD_ATLAS := preload("res://v7_atlas.gd")
const CLOUD_BANKS := preload("res://v7_clouds.gd")
const V7_PLACES := [
	{"name":R312_NAMES.GATE,"x":87.,"z":403.75,"group":R312_NAMES.COUNTRY,"desc":"新世界起点。穿过南侧城门和运河桥，北行进入中央喷泉广场。"},
	{"name":"中央喷泉广场","x":0.,"z":66.,"group":R312_NAMES.COUNTRY,"desc":"西北钟楼与喷泉构成双地标。"},
	{"name":"西水巷","x":-278.,"z":33.,"group":R312_NAMES.COUNTRY,"desc":"环城水道连接各坊，拱桥和阶岸都可以步行抵达。"},
	{"name":"西渠水车与亲水栈道","x":-359.85,"z":50.3,"group":R312_NAMES.COUNTRY,"desc":"西渠 BR17 东端。沿新石阶下到水车栈道，或从桥中主拱贴水飞过。"},
	{"name":"东侧飞行商业街","x":195.,"z":55.,"group":R312_NAMES.COUNTRY,"desc":"沿街飞行，可从拱桥下穿行。"},
	{"name":"星图工坊","x":166.123,"z":52.179,"group":R312_NAMES.COUNTRY,"desc":"东街紫穹顶正下方。下扫帚步行进门，在木桌旁按 E 读测风手记。"},
	{"name":"北庭学院","x":-29.,"z":-126.,"y":24.,"group":"魔法使之国","desc":"北宫第一层台地。中央石阶继续通向花园，两侧分别可走到图书馆和讲堂。"},
	{"name":"北庭花园","x":-53.,"z":-190.,"y":35.,"group":"魔法使之国","desc":"北宫第二层。西庭喷泉、几何花圃与东侧拱廊沿台地展开。"},
	{"name":"山顶王宫","x":0.,"z":-268.,"y":46.,"group":R312_NAMES.COUNTRY,"desc":"北侧高台，广场正轴对着钟塔，宫殿室内未开放。"},
	{"name":"F4 北宫环飞 · 东入口","x":375.,"z":-42.,"y":21.4,"group":"观景航线","desc":"东街紫金光环处，骑扫帚靠近后按 J 开始可选巡航。"},
	{"name":"F4 北宫环飞 · 西入口","x":-397.,"z":-82.,"y":20.5,"group":"观景航线","desc":"西渠光环处，骑扫帚靠近后按 J 也可反向环飞。"},
	{"name":"P05 接驳入口 · F3","x":-382.41,"y":1.9,"z":40,"group":"屋顶接驳","desc":"骑扫帚靠近光环后按 U 开始双向接驳。"},
	{"name":"P05 · 西渠工坊屋顶","x":-253.785,"y":21.37,"z":4.327,"group":"屋顶接驳","desc":"抵达后在平台中心悬停。按 F 下扫帚；骑乘时按 U 原路离场。"},
	{"name":"P07 接驳入口 · F2","x":-96,"y":22,"z":48,"group":"屋顶接驳","desc":"骑扫帚靠近光环后按 U 开始双向接驳。"},
	{"name":"P07 · 西侧街坊屋顶","x":-146.294,"y":22.44,"z":114.868,"group":"屋顶接驳","desc":"抵达后在平台中心悬停。按 F 下扫帚；骑乘时按 U 原路离场。"}
]
var v7_pin := -1
var v7_atlas: Control
var v7_wonders: Node3D
var v7_cloud: Node3D
var v7_hint: Label
var v7_jump_eaten := false
var night_mix := 0.0
var dusk_mix := 0.0

func _ready() -> void:
	super._ready()
	cam.far = 2830.
	v7_wonders = CITY_WONDERS.new()
	add_child(v7_wonders)
	v7_wonders.build(land)
	v7_cloud = CLOUD_BANKS.new()
	add_child(v7_cloud)
# Legacy landmarks and vortex are intentionally not instantiated.
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	v7_atlas = WORLD_ATLAS.new()
	layer.add_child(v7_atlas)
	v7_atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v7_atlas.setup(self,land,V7_PLACES)
	v7_atlas.hide()
	v7_hint = Label.new()
	v7_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v7_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v7_hint.add_theme_color_override("font_color",Color("fff2d1"))
	v7_hint.add_theme_color_override("font_outline_color",Color(0.08,.11,.15,.8))
	v7_hint.add_theme_constant_override("outline_size",5)
	v7_hint.add_theme_font_override("font",load("res://assets/TypeSans.otf"))
	v7_hint.add_theme_font_size_override("font_size",14)
	layer.add_child(v7_hint)
	v7_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	v7_hint.offset_left=-214.
	v7_hint.offset_right=214.
	v7_hint.offset_top=14.
	v7_hint.offset_bottom=39.
	v7_hint.hide()
	if OS.get_cmdline_user_args().is_empty():
		v7_start_valley()
	elif "--world-smoke" in OS.get_cmdline_user_args():
		v7_world_checks.call_deferred()

func v7_start_valley() -> void:
	pos = Vector3(VALLEY_HOME.x,v7_ground(VALLEY_HOME.x,VALLEY_HOME.y,11.)+.04,VALLEY_HOME.y)
	# Independent R3 entrance; the old V40 spawn and save remain untouched.
	avatar.position = pos
	yaw = .10
	pitch = -.10
	flying = false
	vertical = 0.0
	planar = Vector3.ZERO
	gait.reset()
	_setup_camera(1.,true)

func _begin() -> void:
	super._begin()
	_notify("空格跳跃 · F 骑扫帚 · M 打开大地图")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE and not _can_walk():
			v7_jump_eaten = true
		if event.physical_keycode == KEY_G and _can_walk():
			if inspection: _finish_inspection()
			v7_start_valley()
			_notify("返回" + R312_NAMES.GATE + " · 存档保留")
			return
	super._unhandled_input(event)

func _toggle_map() -> void:
	super._toggle_map()
	if v7_atlas: v7_atlas.visible = map_open

func _toggle_journal() -> void:
	super._toggle_journal()
	if v7_atlas: v7_atlas.visible = map_open

func _physics_process(dt:float) -> void:
	land.set("traveler_y",pos.y)
	super._physics_process(dt)
	v7_jump_eaten = false
	if not v7_hint: return
	v7_hint.visible = started and v7_pin>=0 and _can_walk()
	if v7_hint.visible:
		var row: Dictionary = V7_PLACES[v7_pin]
		var target := Vector2(row.x,row.z)
		var t := Vector2(pos.x,pos.z)
		var step := target-t
		var look := Vector2(-sin(yaw),-cos(yaw))
		var bearing := rad_to_deg(look.angle_to(step)) if step.length()>2. else 0.
		var pointer := "↑"
		if bearing < -25.: pointer = "←"
		elif bearing > 25.: pointer = "→"
		if absf(bearing)>150.: pointer = "↓"
		var heights := " · 高度 %d m" % int(row.y) if row.has("y") else ""
		v7_hint.text="%s  %s  ·  %d m%s" % [pointer,row.name,roundi(step.length()),heights]
		if step.length()<8. and absf(pos.y-float(row.get("y",pos.y)))<8.:
			v7_hint.text="已抵达 · "+str(row.name)

func _update_light(dt:float) -> void:
	super._update_light(dt)
	var sky_dim := local_veil*local_veil
	var eye := Vector2(cam.position.x,cam.position.z)
	if (eye.distance_to(Vector2(370.,230.))<59. and cam.position.y>58.) or (eye.distance_to(Vector2(-460.,-425.))<55. and cam.position.y>90.):
		sky_dim *= .19
	env.fog_depth_end = lerpf(1780.,167.,sky_dim)
	env.fog_depth_begin = lerpf(155.,19.,sky_dim)
	night_mix = lerpf(night_mix,1. if int(day)==2 else 0.,clampf(dt*1.17,0.,1.))
	dusk_mix = lerpf(dusk_mix,1. if int(day)==1 else 0.,clampf(dt*1.17,0.,1.))
	sky_mat.set_shader_parameter("atlas_night",night_mix)
	sky_mat.set_shader_parameter("atlas_dusk",dusk_mix)
	var light_rot := Vector3(-43.,-53.,0.).lerp(Vector3(-13.,-68.,0.),dusk_mix).lerp(Vector3(-28.,38.,0.),night_mix)
	sun.rotation_degrees = light_rot
	if v7_cloud:
		v7_cloud.tick(elapsed,int(day),bool(weather.simple))

func v7_special_floor(x:float,z:float,y:float) -> float:
	return float(v7_wonders.floor_at(x,z,y)) if is_instance_valid(v7_wonders) else -1000000.

func v7_ground(x:float,z:float,y:float) -> float:
	return maxf(float(land.height_at(x,z)),v7_special_floor(x,z,y))

func v7_wall(p:Vector3) -> bool:
	return is_instance_valid(v7_wonders) and v7_wonders.blocked(p.x,p.z,p.y)

func _toggle_flight() -> void:
	var floor_y := v7_ground(pos.x,pos.z,pos.y)
	var upper := v7_special_floor(pos.x,pos.z,pos.y)
	if flying and float(land.terrain_height(pos.x,pos.z)) < -.30 and upper < .33:
		_notify("水面不能降落 · 请靠近陆地或观景台")
		return
	if flying and pos.y-floor_y > 4.8:
		_notify("按 Ctrl 降至近地，再按 F 下扫帚")
		return
	flying = not flying
	gait.reset()
	vertical = 5.2 if flying else 0.
	if not flying: pos.y = floor_y+.035
	_notify("骑乘 · 空格上升 / Ctrl 下降 / Shift 加速" if flying else "步行 · 空格跳跃 · Shift 奔跑")
	_chime()

func _move(dt:float) -> void:
	var f := float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
	var s := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var raw := Vector2(s,-f).limit_length()
	var direction := Vector3(raw.x,0.,raw.y).rotated(Vector3.UP,yaw)
	var rush := Input.is_physical_key_pressed(KEY_SHIFT)
	var pace := (31.5 if rush else 17.5) if flying else (4.90 if rush else 2.02)
	var blend := 4.4 if flying else (7.8 if direction.length_squared()>.01 else 11.8)
	if not flying and not gait.grounded: blend=3.8
	planar = planar.lerp(direction*pace,1.-exp(-dt*blend))
	if direction.is_zero_approx() and planar.length()<.04: planar=Vector3.ZERO
	var old := pos
	pos += planar*dt
	pos = land.resolve_solids(pos)
	pos = capital.resolve_city(pos,.29)
	if landmarks.has_method("resolve_scenery"): pos = landmarks.resolve_scenery(pos)
	pos.x = clampf(pos.x,-V7_EDGE,V7_EDGE)
	pos.z = clampf(pos.z,-V7_EDGE,V7_EDGE)
	if v7_wall(pos):
		# Keep tangential motion along facades and piers.
		var tx := Vector3(old.x,pos.y,pos.z)
		var tz := Vector3(pos.x,pos.y,old.z)
		if not v7_wall(tx): pos.x = old.x
		elif not v7_wall(tz): pos.z = old.z
		else: pos = old
	var ground_y := v7_ground(pos.x,pos.z,old.y-.15 if flying else old.y)
	if not flying:
		var slope_up := ground_y-old.y
		var delta := Vector2(pos.x-old.x,pos.z-old.z)
		var deck := v7_special_floor(pos.x,pos.z,old.y)
		var floor_base := float(land.height_at(pos.x,pos.z))
		var old_floor := v7_ground(old.x,old.z,old.y)
		var on_road := float(land._road_at(pos.x,pos.z))>.52
		var max_rise := .025+delta.length()*(1.92 if on_road else 1.16)
		if deck>floor_base+.04: max_rise = .34
		var slope_hit := delta.length()>.002 and (ground_y-old_floor > max_rise if gait.grounded else slope_up>.35)
		var xz_hit: bool = (land.terrain_height(pos.x,pos.z)<-.30 and deck<.33) or slope_hit
		if xz_hit:
			pos.x = old.x
			pos.z = old.z
			planar *= .38
			ground_y = v7_ground(old.x,old.z,old.y)
			step_meters=0.
		else:
			step_meters = minf(delta.length(),planar.length()*dt)
		contact_speed = step_meters/dt
		pos.y = gait.step(old.y,ground_y+.035,dt,Input.is_action_just_pressed(GROUND_JUMP) and not v7_jump_eaten,Input.is_action_pressed(GROUND_JUMP),contact_speed)
		vertical = gait.y_velocity
	else:
		var rise := float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL))
		var lift := float(airstream.lift_at(pos)) if rise>=0. else 0.
		var to_sky := Vector2(pos.x+515.,pos.z+502.).length()
		if rise>=0. and pos.y>86. and pos.y<238.:
			lift += (1.-smoothstep(27.,96.,to_sky))*4.9
		vertical = lerpf(vertical,rise*(17. if rush else 10.)+lift,1.-exp(-dt*4.))
		var next_y := clampf(old.y+vertical*dt,ground_y+1.65,maxf(352.,ground_y+10.))
		var ascending_from_under_deck := old.y < 204.40 and next_y >= 204.40 and Vector2(pos.x+545.,pos.z+575.).length_squared()<51.97*51.97
		if ascending_from_under_deck or v7_wall(Vector3(pos.x,next_y,pos.z)):
			next_y = old.y
			vertical=0.
		pos.y = next_y
		if pos.y <= ground_y+1.655: vertical = maxf(0.,vertical)
	if direction.length_squared() > .015:
		var heading := atan2(-direction.x,-direction.z)
		var before := avatar.rotation.y
		avatar.rotation.y = lerp_angle(before,heading,1.-exp(-dt*(9. if flying else (11. if gait.grounded else 6.))))
		turning = angle_difference(before,avatar.rotation.y)/dt
	bank = lerpf(bank,-s if flying else 0.,1.-exp(-dt*6.))

func _setup_camera(dt:float,snap := false) -> void:
	super._setup_camera(dt,snap)
	if not is_instance_valid(v7_wonders): return
	var target := pos+Vector3.UP*(.98 if flying or inspection else 1.18)
	var span := target.distance_to(cam.position)
	if span < .6: return
	var n := mini(27,maxi(2,ceili(span/.50)))
	for j in range(2,n+1):
		var f := float(j)/float(n)
		var probe := target.lerp(cam.position,f)
		if v7_wall(probe) or v7_special_floor(probe.x,probe.z,probe.y+.25)>probe.y-.23:
			var last := target.lerp(cam.position,maxf(.7/span,float(j-1)/float(n)))
			cam.position=last
			cam.look_at(target,Vector3.UP)
			break

	# When the actor is backed against a rail, the former .70 m minimum
	# swing-arm may end behind the wall. Contract only an already obstructed
	# eye, preserve orientation and keep the player's chosen orbit untouched.
	var palace:=pos.z < -90. and pos.z > -365. and absf(pos.x)<246. and pos.y>=22. and pos.y < 157.
	# The narrow quay between the mail pier and the buildings can also
	# put the minimum camera arm through a corner. Leave clear views alone.
	var quay:=not flying and not inspection and pos.x>70. and pos.x<170. and pos.z>320. and pos.z<365. and pos.y<16.
	# Cover the tight turn between the herb pier awning and the handrail.
	var herb_pier:=not flying and not inspection and pos.y<4. and Vector2(pos.x+267.75,pos.z-205.).length_squared()<37.
	if (palace or quay or herb_pier) and cam.position.distance_squared_to(pos) < 5.3 and v7_wall(cam.position):
		var eye:Vector3=cam.position
		var target25:Vector3=pos+Vector3.UP*(.98 if flying or inspection else 1.18)
		var lo25:=0.
		var hi25:=1.
		if v7_wall(target25):return
		for _step25 in 8:
			var mid:float=(lo25+hi25)*.5
			if v7_wall(target25.lerp(eye,mid)):hi25=mid
			else:lo25=mid
		var diff:Vector3=eye-target25
		var span25:=diff.length()
		if span25<.001:return
		var offset25:=diff*maxf(.0,lo25-.027/span25)
		var near25:=target25+offset25
		# For a rider or traveller pressed against the wall, prefer the
		# near shoulder over putting the eye inside the head. No yaw snap.
		var side25:=Vector3(-diff.z,0.,diff.x).normalized()
		var slip25:=sqrt(maxf(0.,.51*.51-offset25.length_squared()))
		if slip25>.01:
			for sign25 in [1.,-1.]:
				var edge25:Vector3=near25+sign25*slip25*side25
				if not v7_wall(edge25) and not v7_wall(near25.lerp(edge25,.54)):
					cam.position=edge25
					return
			if offset25.length_squared()<.1156:
				# Trapped corner: find a safe shoulder without forcing an orbit.
				for k25 in 8:
					var alt25:Vector3=target25+Vector3(.447,0.,0.).rotated(Vector3.UP,k25*TAU/8.)
					if not v7_wall(alt25) and not v7_wall(target25.lerp(alt25,.6)):
						cam.position=alt25
						return
		cam.position=near25

func v7_world_checks() -> void:
	assert(land.terrain_height(0.,635.)>24.,"Alpine village ground")
	assert(land.terrain_height(-575.,360.)>35.,"Ruin court ground")
	assert(land.terrain_height(-460.,-425.)>86.,"Cliff terrace")
	assert(land.terrain_height(370.,230.)>57.,"Overlook ground")
	var center := Vector3(-545.,207.0,-575.)
	assert(v7_special_floor(center.x,center.z,center.y)>202.,"Sky landing pad")
	assert(v7_special_floor(center.x,center.z,116.)<170.,"Sky layer must not snap player upward")
	assert(not v7_wall(center),"Sky court must be open")
	pos = center
	flying = true
	_toggle_flight()
	assert(not flying and pos.y>203.,"Must be able to dismount on sky floor")
	_toggle_flight()
	assert(flying,"Must be able to take off again")
	for a: Vector2 in [Vector2(-55,16),Vector2(0,39),Vector2(146,-75),Vector2(123,-78)]:
		var p := Vector3(a.x,land.height_at(a.x,a.y)+.05,a.y)
		assert(p.distance_to(capital.resolve_city(p,.29))<.06,"Landmark approach obstructed")
	_toggle_map()
	assert(map_open and v7_atlas.visible,"New map not visible")
	_toggle_map()
	assert(not map_open and not v7_atlas.visible,"New map not closed")
	for i in range(67):
		var z := 674.-float(i)
		var y := float(land.height_at(0.,z))
		assert(not v7_wall(Vector3(0.,y,z)),"Valley start lane must be unobstructed")
	var previous_floor := 39.09
	for i in range(250):
		var angle := lerpf(-.54,.69,float(i)/249.)
		var at := Vector2(-575.,360.)+Vector2(sin(angle),cos(angle))*36.5
		var height := v7_special_floor(at.x,at.y,previous_floor)
		assert(height>=previous_floor-.02 and height<=previous_floor+.35,"First ramp must provide continuous steps")
		previous_floor=height
	assert(previous_floor>45.0,"First gallery must be accessible by stair")
	var checked := 0
	for route: Array in land.travel_roads:
		for j in range(1,route.size()):
			var a: Vector2 = route[j-1]
			var b: Vector2 = route[j]
			var count := ceili(a.distance_to(b)/2.5)
			for t in count+1:
				var at := a.lerp(b,float(t)/count)
				assert(land.terrain_height(at.x,at.y)>=-.29,"Authored roads must avoid open water")
				checked += 1
	print("WORLD_V7_OK: alpine, cliff, ring and sunset grounds; layered sky landing; city approaches; atlas; ",checked," dry route samples")
	get_tree().quit()
