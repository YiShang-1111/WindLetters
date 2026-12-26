extends "res://v29_game.gd"
const ATLAS_WORKSHOP:=preload("res://r39_atlas_room.gd")
const REBUILT_SAVE:="user://wind_letters_robetta_r3_lab.cfg"

func _begin()->void:
	super._begin()
	_notify("R3 白盒 · " + R312_NAMES.GATE + " · M 地图 / F 骑扫帚")
func _make_rings()->void:
	pass
func _make_stage_points()->void:
	pass
func _load_game()->void:
	var f:=ConfigFile.new()
	if f.load(REBUILT_SAVE)==OK:
		var log:Variant=f.get_value("progress","letters",{})
		if log is Dictionary:letters=R312_NAMES.letters_for_display(log)
func _write_game()->void:
	var file:=ConfigFile.new()
	file.set_value("progress","letters",R312_NAMES.letters_for_save(letters))
	file.set_value("progress","route","robetta_r3_whitebox")
	file.save(REBUILT_SAVE)

const F4_TRIP:=preload("res://r35_trip.gd")
var f4_trip:=F4_TRIP.new()
var f4_prompt:Label
var f4_ready:=false
var pad_ready:=false
var roof_trip:=preload("res://r36_transfer.gd").new()
var f4_guide_layer:CanvasLayer

func _ready()->void:
	super._ready()
	_call_r321_districts()
	_build_r323_districts()
	var r324_core_node:Node3D=preload("res://r324_core.gd").new()
	add_child(r324_core_node)
	r324_core_node.build(self)
	var r324_art_node:Node3D=preload("res://r324_art.gd").new()
	add_child(r324_art_node)
	r324_art_node.build(self)
	var promenade:=preload("res://promenade.gd").new()
	add_child(promenade)
	promenade.build(self)
	# Register the manuscript as a proper journal index entry, not merely
	# a one-time overlay. The old markers were already created by _ready.
	if is_instance_valid(v7_wonders) and is_instance_valid(v7_wonders.r39_room.mount):
		sites=sites.duplicate()
		var atlas_desk:Vector3=v7_wonders.r39_room.place(.9,.22,20.98)
		sites.append({"name":ATLAS_WORKSHOP.NOTE_TITLE,"x":atlas_desk.x,"z":atlas_desk.z,"note":ATLAS_WORKSHOP.NOTE})
	f4_ready=f4_trip.load_route()
	pad_ready=roof_trip.load_paths()
	if pad_ready:
		for r in roof_trip.routes:_roof_beacons(r)
	if not f4_ready:return
	for i in [0,1]:
		var s:float=0. if i==0 else f4_trip.length
		var p:Vector3=f4_trip.sample(s)
		var q:Vector3=f4_trip.sample(s+(7. if i==0 else -7.))
		_f4_gate(p,q,i)
	f4_guide_layer=CanvasLayer.new()
	f4_guide_layer.layer=7
	add_child(f4_guide_layer)
	f4_prompt=Label.new()
	f4_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	f4_prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	f4_prompt.add_theme_font_override("font",load("res://assets/TypeSans.otf"))
	f4_prompt.add_theme_font_size_override("font_size",14)
	f4_prompt.add_theme_color_override("font_color",Color("f7eccd"))
	f4_prompt.add_theme_color_override("font_outline_color",Color("27334d"))
	f4_prompt.add_theme_constant_override("outline_size",6)
	f4_guide_layer.add_child(f4_prompt)
	f4_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	f4_prompt.offset_left=-390.
	f4_prompt.offset_right=390.
	f4_prompt.offset_top=62.
	f4_prompt.offset_bottom=87.
	f4_prompt.hide()

func _f4_gate(p:Vector3,q:Vector3,i:int)->void:
	var n:=Node3D.new()
	n.name="F4 景观入口 "+str(i)
	add_child(n)
	n.position=p
	n.look_at(Vector3(q.x,p.y,q.z))
	var mi:=MeshInstance3D.new()
	var tor:=TorusMesh.new()
	tor.outer_radius=4.88
	tor.inner_radius=4.7
	tor.rings=44
	tor.ring_segments=6
	mi.mesh=tor
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.88,.77,1.,.46)
	tor.material=mat
	mi.rotation.x=PI*.5
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var label:=Label3D.new()
	label.text="F4 · 北宫环飞"
	label.font=load("res://assets/TypeSans.otf")
	label.font_size=62
	label.pixel_size=.016
	label.modulate=Color("f9e7b8")
	label.outline_size=12
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=Vector3(0.,6.05,0.)
	n.add_child(label)

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and started and _can_walk() and not flying and is_instance_valid(v7_wonders):
		var room=v7_wonders.r39_room
		if event.physical_keycode==KEY_F and room.inside(pos):
			_notify("出了星图工坊再骑扫帚")
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode==KEY_E and room.at_note(pos):
			if not letters.has(ATLAS_WORKSHOP.NOTE_TITLE):
				letters[ATLAS_WORKSHOP.NOTE_TITLE]=ATLAS_WORKSHOP.NOTE
				_chime()
				_write_game()
			opened_story=ATLAS_WORKSHOP.NOTE_TITLE
			_toggle_journal()
			get_viewport().set_input_as_handled()
			return
	if pad_ready and event is InputEventMouseMotion and roof_trip.active and event.relative.length()>.15:
		roof_trip.camera_free=5.2
	if pad_ready and event is InputEventKey and event.pressed and not event.echo and started and _can_walk():
		if event.physical_keycode==KEY_U:
			if f4_trip.active:
				_notify("请先按 J 退出北宫观景巡航")
			elif roof_trip.active:
				roof_trip.end(self,"manual","已接回扫帚 · 自由飞行")
			elif not flying:
				_notify("先按 F 骑扫帚，再到 P05 / P07 的接驳光标附近按 U")
			elif not roof_trip.launch(self):
				_notify("请靠近 P05 或 P07 光标中央 · 两个入口可在地图上找到")
			else:
				_notify("屋顶接驳 · 松开方向键，按 U 随时接回")
			get_viewport().set_input_as_handled()
			return
		if roof_trip.active and event.physical_keycode==KEY_J:
			_notify("请先按 U 退出屋顶接驳")
			get_viewport().set_input_as_handled()
			return
		if roof_trip.active and event.physical_keycode==KEY_F:roof_trip.end(self,"manual","")
	if f4_ready and event is InputEventMouseMotion and f4_trip.active and event.relative.length()>.15:
		f4_trip.camera_free=5.2
	if f4_ready and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_J and started and _can_walk():
		if f4_trip.active:
			f4_trip.cancel(self,"manual","已接回扫帚 · 自由飞行")
		elif not flying:
			_notify("先骑上扫帚，再靠近 F4 东或西入口")
		elif not f4_trip.launch(self):
			_notify("靠近 F4 光环中央后按 J · 地图可查看两处入口")
		else:
			_notify("北宫观景巡航 · J 或方向键可接回扫帚")
		get_viewport().set_input_as_handled()
		return
	if f4_ready and f4_trip.active and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F:
		f4_trip.cancel(self,"manual","")
	super._unhandled_input(event)

func _move(dt:float)->void:
	if f4_ready and f4_trip.active:
		f4_trip.step(self,dt)
	elif pad_ready and roof_trip.active:
		roof_trip.step(self,dt)
	else:
		super._move(dt)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not is_instance_valid(f4_prompt):return
	if pad_ready and not f4_trip.active and started and _can_walk() and not inspection:
		if roof_trip.active:
			f4_prompt.text="%s  ·  %s    /    U 或方向键接管" % [roof_trip.active_row.id,"屋顶进场" if roof_trip.into_pad else "离场并回 "+String(roof_trip.active_row.approach_from)]
			f4_prompt.show()
			return
		var possible:Dictionary=roof_trip.nearby(pos,flying)
		if not possible.is_empty():
			f4_prompt.text=("U  ·  %s  %s" % [possible.row.id,"屋顶进场" if possible.into else "离场并回 "+String(possible.row.approach_from)]) if flying else ("F 骑上扫帚，再按 U 离开 %s" % possible.row.id)
			f4_prompt.show()
			return
	if started and _can_walk() and not flying and not inspection and is_instance_valid(v7_wonders) and v7_wonders.r39_room.inside(pos):
		f4_prompt.text="E  ·  阅读测风手记" if v7_wonders.r39_room.at_note(pos) else "星图工坊  ·  木桌上有测风手记"
		f4_prompt.show()
		return
	var show:bool=f4_ready and started and _can_walk() and flying and not inspection
	if not show:
		f4_prompt.hide()
		return
	if f4_trip.active:
		var phase:String="沿渠缓升" if pos.y<f4_trip.view_y-6. and (f4_trip.direction>0. and f4_trip.distance<f4_trip.high_in or f4_trip.direction<0. and f4_trip.distance>f4_trip.high_out) else "北宫观景" if pos.y>=f4_trip.view_y-6. else "向另一侧缓降"
		f4_prompt.text="F4  ·  %s    标高 %d 米    /    J 或方向键接管" % [phase,roundi(pos.y)]
		f4_prompt.show()
	elif f4_trip.nearest_gate(pos)>=0:
		f4_prompt.text="J  ·  开始北宫观景巡航"
		f4_prompt.show()
	else:
		f4_prompt.hide()

func _roof_beacons(r:Dictionary)->void:
	var path:PackedVector3Array=r.path
	var tint:=Color(.52,.86,.84,.64) if r.id=="P05" else Color(.94,.77,.44,.68)
	for j in 2:
		var q:Vector3=path[0] if j==0 else path[-1]
		var N:=Node3D.new()
		N.name=String(r.id)+(" · 进场点" if j==0 else " · 屋顶落点")
		add_child(N)
		N.position=q
		var plate:=TorusMesh.new()
		plate.outer_radius=2.55 if j==0 else 2.21
		plate.inner_radius=plate.outer_radius-.103
		plate.rings=36
		plate.ring_segments=5
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=tint
		plate.material=mat
		var ring:=MeshInstance3D.new()
		ring.mesh=plate
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		N.add_child(ring)
		if j==0:
			ring.rotation.x=PI*.5
			var look:=path[mini(18,path.size()-1)]-q
			look.y=0.
			if look.length()>.01:N.look_at(q+look)
			ring.position.y=1.1
		else:
			ring.position.y=-1.98
		var signpost:=Label3D.new()
		signpost.text=String(r.id)+" 入口" if j==0 else String(r.id)+" 屋顶"
		signpost.font=load("res://assets/TypeSans.otf")
		signpost.font_size=54
		signpost.pixel_size=.0105
		signpost.modulate=tint.lightened(.24)
		signpost.outline_size=11
		signpost.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		signpost.position.y=4.20 if j==0 else 2.15
		N.add_child(signpost)

var tracking:=preload("res://t15_follow.gd").new()

func _setup_camera(dt:float,snap:=false)->void:
	tracking.before(cam)
	var dist:=orbit
	if not flying and is_instance_valid(v7_wonders) and v7_wonders.r39_room.inside(pos):
		orbit=minf(3.18,orbit)
	super._setup_camera(dt,snap)
	orbit=dist
	# Keep normal close-camera behaviour, but avoid loss of depth precision
	# between thin roof trims, quay masonry and their supports in a city view.
	# Terrain clearance and actor distance guard the near plane when descending.
	var wanted:=.05
	if flying and not inspection and is_instance_valid(v7_wonders) and pos.y>67.:
		var altitude:=pos.y-v7_ground(pos.x,pos.z,pos.y)
		var camera_arm:=cam.global_position.distance_to(pos+Vector3.UP*.98)
		wanted=minf(lerpf(.05,2.35,smoothstep(43.,170.,altitude)),maxf(.05,camera_arm*.46))
	cam.near=wanted if snap or inspection or not flying else lerpf(cam.near,wanted,1.-exp(-maxf(dt,0.)*10.))

	tracking.update(self,dt,snap)

func _call_r321_districts()->void:
	var r321_0:Node3D=preload("res://r321_west.gd").new()
	add_child(r321_0)
	r321_0.build(self)
	var r321_1:Node3D=preload("res://r321_bridge.gd").new()
	add_child(r321_1)
	r321_1.build(self)
	var r321_2:Node3D=preload("res://r321_lane.gd").new()
	add_child(r321_2)
	r321_2.build(self)

func _build_r323_districts()->void:
	var lab_postal:Node3D=preload("res://r322_mailbridge.gd").new()
	add_child(lab_postal)
	lab_postal.build(self)
	var lab_east:Node3D=preload("res://r323_east.gd").new()
	add_child(lab_east)
	lab_east.build(self)
	var lab_west:Node3D=preload("res://r323_west.gd").new()
	add_child(lab_west)
	lab_west.build(self)
	var lab_north:Node3D=preload("res://r323_north.gd").new()
	add_child(lab_north)
	lab_north.build(self)
	var lab_core:Node3D=preload("res://r323_core.gd").new()
	add_child(lab_core)
	lab_core.build(self)
	var lab_ring:Node3D=preload("res://r323_ring.gd").new()
	add_child(lab_ring)
	lab_ring.build(self)
	var lab_outside:Node3D=preload("res://r323_outside.gd").new()
	add_child(lab_outside)
	lab_outside.build(self)
