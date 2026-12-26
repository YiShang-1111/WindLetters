extends Control
## Wind Letters • field atlas. +X east / -Z north, metres.
## This overlay owns no game state: only a deliberate click writes v7_pin.
## Set game, land, locations before showing; parent owns M, Escape and pausing.
const WORLD := 1360.0
const PAPER := Vector2(1112,680)
const MAP := Rect2(26,26,628,628)
const N := 340   # One 8 m sample per cell, including the new eastern shore.
const PAGE := 16
const INK := Color("263e3b")
const FADED := Color("5c6855")
const GOLD := Color("ab8147")
const VERMILION := Color("ae442b")
const GREEN := Color("1f6965")
const CREAM := Color("fff1cf")
const RULE := Color(0.46,0.33,0.14,0.42)
const PALE := Color("f2e3bc")
const SEA := Color("8cb9bc")
const MAP_UNIT := MAP.size.x / (2.0*WORLD)
const SCALE_METRES := 400.0
const PREVIOUS := Rect2(935,91,40,32)
const NEXT := Rect2(1040,91,40,32)
const BOX_LEFT := 687.0
const BOX_RIGHT := 1084.0

var game: Node
var land: Node
var locations: Array = []

var _sans: Font
var _serif: Font
var _active_land: Node
var _ground: Image
var _ink: ImageTexture
var _heights := PackedFloat32Array()
var _row := 0
var _noise := FastNoiseLite.new()
var _roads: Array[PackedVector2Array] = []
var _engraving: Array = []
var _rects: Array[Rect2] = []
var _badges: Array[Rect2] = []
var _pins := PackedVector2Array()
var _shown_names: Array[String] = []
var _hover := -1
var _page := 0
var _page_hover := 0
var _key_selection := false
var _scale := 1.0
var _origin := Vector2.ZERO
var _prev_pos := Vector3.INF
var _prev_heading := INF
var _prev_pin := -2
var _count := -1
var _first_show := true

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(game_node: Node, terrain_node: Node, points: Array) -> void:
	game = game_node
	land = terrain_node
	locations = points
	invalidate()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fallback := SystemFont.new()
	fallback.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Source Han Sans CN","PingFang SC","SimHei","WenQuanYi Micro Hei"])
	fallback.allow_system_fallback = true
	_sans = _font("res://assets/TypeSans.otf",fallback)
	_serif = _font("res://assets/TypeSerif.otf",fallback)
	_noise.seed = 719
	_noise.frequency = 0.075
	_noise.fractal_octaves = 3
	visibility_changed.connect(_visibility)
	mouse_exited.connect(_exit_hover)
	resized.connect(_resize_map)
	_resize_map()

func _font(path: String, fallback: Font) -> Font:
	if not ResourceLoader.exists(path):
		return fallback
	var source := load(path) as Font
	if source == null:
		return fallback
	# Don't change the font's shared resource, which is also used by V6.
	var wrapped := FontVariation.new()
	wrapped.base_font = source
	wrapped.fallbacks = [fallback]
	return wrapped

func _resize_map() -> void:
	_scale = maxf(0.01,minf(size.x/(PAPER.x+28.0),size.y/(PAPER.y+24.0)))
	_origin = ((size-PAPER*_scale)*0.5).round()
	queue_redraw()

func _visibility() -> void:
	_first_show = true
	_exit_hover()
	if is_visible_in_tree():
		queue_redraw()

func _exit_hover() -> void:
	if _hover != -1 or _page_hover != 0 or _key_selection:
		_hover = -1
		_page_hover = 0
		_key_selection = false
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		queue_redraw()

func invalidate() -> void:
	_active_land = null
	_ink = null
	_ground = null
	_row = 0
	_roads.clear()
	_engraving.clear()
	_count = -1
	_first_show = true
	_page = 0
	_exit_hover()
	queue_redraw()

func _usable() -> bool:
	return is_instance_valid(game) and is_instance_valid(land) and not locations.is_empty() and land.has_method("terrain_height")

func _process(_delta: float) -> void:
	if not _usable():
		return
	if land != _active_land:
		_start_sheet()
	# Sample a fixed number of rows per idle frame. No 3D nodes are created;
	# once baked, neither hovering nor toggling the atlas resamples any terrain.
	if _ink == null:
		_bake(24 if is_visible_in_tree() else 5)
	if not is_visible_in_tree():
		return
	var p: Vector3 = game.pos
	var angle := float(game.yaw)
	var pin := int(game.v7_pin)
	if _first_show or (pin != _prev_pin and pin >= 0):
		_show_page(floori(float(pin)/PAGE) if pin >= 0 and pin < locations.size() else 0)
	if _first_show or _count != locations.size() or p != _prev_pos or angle != _prev_heading or pin != _prev_pin:
		_prev_pos = p
		_prev_heading = angle
		_prev_pin = pin
		_first_show = false
		queue_redraw()

func _start_sheet() -> void:
	invalidate()
	_active_land = land
	if land.get("sheet_pixels") is PackedByteArray and land.sheet_pixels.size()==N*N*3 and land.sheet_relief.size()==N*N:
		_road_ink()
		_ground=Image.create_from_data(N,N,false,Image.FORMAT_RGB8,land.sheet_pixels)
		_heights=land.sheet_relief
		_ink=ImageTexture.create_from_image(_ground)
		_row=N
		_hatch()
		_heights=PackedFloat32Array()
		_ground=null
		queue_redraw()
		return
	_ground = Image.create(N,N,false,Image.FORMAT_RGB8)
	_heights.resize(N*N)
	_road_ink()

func _road_ink() -> void:
	_roads.clear()
	var network: Variant = land.get("travel_roads")
	if not network is Array:
		return
	for path in network:
		if not path is Array and not path is PackedVector2Array:
			continue
		var line := PackedVector2Array()
		for step in path:
			if step is Vector2:
				line.append(_project(step))
		if line.size() >= 2:
			_roads.append(line)

func _bake(budget: int) -> void:
	var stop := mini(N,_row+budget)
	var grid := 2.0*WORLD/float(N)
	var low := Color("d0d49f")
	var forest := Color("77a07d")
	var dunes := Color("dda66c")
	var upland := Color("b79870")
	var ridge := Color("928c78")
	var high := Color("f6efdb")
	var beach := Color("ead49e")
	var deep := Color("599299")
	for iz in range(_row,stop):
		var z := (float(iz)+0.5)*grid-WORLD
		var line := iz*N
		for ix in N:
			var x := (float(ix)+0.5)*grid-WORLD
			var idx := line+ix
			var h := float(land.terrain_height(x,z))
			_heights[idx] = h
			var west := _heights[idx-1] if ix > 0 else h
			var north := _heights[idx-N] if iz > 0 else h
			var fiber := _noise.get_noise_2d(ix,iz)
			var pen := 0.019*sin(157.36*ix+107.42*iz)+fiber*0.055
			var c: Color
			if h < -0.30:
				c = SEA.lerp(deep,smoothstep(0.0,42.0,-h)).lerp(CREAM,0.12)
				if minf(west,north) < -0.30 and maxf(west,north) >= -0.30:
					c = Color("4e8586")
				elif h > -3.0:
					c = SEA.lerp(CREAM,0.40)
			else:
				var woodland := smoothstep(0.02,0.85,0.27+fiber*1.3+0.23*cos(x*0.013+z*0.007)-0.00046*x)
				c = low.lerp(forest,woodland)
				var warmth := smoothstep(40.0,360.0,x+70.0*fiber)*(1.0-smoothstep(290.0,650.0,absf(z)))
				c = c.lerp(dunes,warmth*0.80)
				c = c.lerp(upland,0.68*smoothstep(29.0,78.0,h))
				c = c.lerp(ridge,0.79*smoothstep(52.0,133.0,h))
				c = c.lerp(high,smoothstep(100.0,168.0,h+fiber*11.0))
				c = beach.lerp(c,smoothstep(0.0,7.5,h))
				if minf(west,north) < -0.30:
					c = Color("7b9076")
				elif h > 9.0 and (floori(h/16.0) != floori(west/16.0) or floori(h/16.0) != floori(north/16.0)):
					c = c.lerp(Color("6c5f44"),0.16)
				pen += clampf((2.0*h-west-north)*0.016,-0.15,0.15)
			var edge := mini(mini(ix,iz),mini(N-1-ix,N-1-iz))
			pen -= (1.0-smoothstep(0.0,19.0,edge))*0.075
			_ground.set_pixel(ix,iz,Color(c.r+pen,c.g+pen,c.b+pen))
	_row = stop
	if _row == N:
		_ink = ImageTexture.create_from_image(_ground)
		_ground = null
		_hatch()
		_heights.clear()
		queue_redraw()

func _hatch() -> void:
	# Sparse engraved trees, peaks and ripples use actual sampled altitudes.
	var rng := RandomNumberGenerator.new()
	rng.seed = 71529
	for i in 325:
		var u := rng.randi_range(7,N-8)
		var v := rng.randi_range(7,N-8)
		var h := _heights[u+N*v]
		var a := MAP.position+MAP.size*Vector2((u+0.5)/N,(v+0.5)/N)
		var t := 0
		if h < -2.0:
			t = 1
		elif h > 55.0:
			t = 2
		elif h > 5.0 and _noise.get_noise_2d(u,v) > -0.04:
			t = 3
		if t == 0:
			continue
		_engraving.append([a,t,rng.randf_range(3.0,7.0)])

func _project(v: Vector2) -> Vector2:
	return MAP.get_center()+v.clamp(Vector2(-WORLD,-WORLD),Vector2(WORLD,WORLD))*MAP_UNIT

func _xz(i: int) -> Vector2:
	var item: Dictionary = locations[i]
	return Vector2(float(item.x),float(item.z))

func _distance(i: int) -> float:
	var p: Vector3 = game.pos
	return _xz(i).distance_to(Vector2(p.x,p.z))

func _measure(msg: String, fs: int, face: Font) -> float:
	return face.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1.0,fs).x

func _crop(msg: String, fs: int, width: float, face: Font) -> String:
	if _measure(msg,fs,face)<=width:
		return msg
	var a := ""
	for ch in msg:
		if _measure(a+ch+"…",fs,face)>width:
			break
		a += ch
	return a+"…"

func _text(msg: String, pos: Vector2, fs: int, col: Color, serif := false, align := 0, halo := false) -> void:
	var face := _serif if serif else _sans
	if align != 0:
		pos.x -= _measure(msg,fs,face)*(0.5 if align == 1 else 1.0)
	if halo:
		draw_string_outline(face,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1.0,fs,4,Color(1.0,0.946,0.78,0.95))
	draw_string(face,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1.0,fs,col)

func _rule(x1: float, x2: float, y: float) -> void:
	draw_line(Vector2(x1,y),Vector2(x2,y),RULE,1.0,true)

func _diamond(p: Vector2, r: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*0.78,p+Vector2.DOWN*r,p+Vector2.LEFT*r*0.78]),c)

func _draw() -> void:
	if _sans == null or not _usable():
		return
	if _count != locations.size():
		_layout()
	var pin := int(game.v7_pin)
	if pin < 0 or pin >= locations.size():
		pin = -1
	if _hover >= locations.size():
		_hover = -1
	draw_rect(Rect2(Vector2.ZERO,size),Color("12272c"))
	draw_set_transform(_origin,0.0,Vector2.ONE*_scale)
	_draw_paper()
	_draw_landscape()
	_draw_trip(pin)
	_draw_index(pin)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _draw_paper() -> void:
	draw_rect(Rect2(Vector2(5,7),PAPER),Color(0.01,0.04,0.04,0.52))
	draw_rect(Rect2(Vector2.ZERO,PAPER),PALE)
	for i in 17:
		draw_rect(Rect2(Vector2(i,i),PAPER-Vector2(i,i)*2.0),Color(0.42,0.26,0.08,0.14*(1.0-i/18.0)),false,1.0)
	draw_rect(Rect2(10,10,PAPER.x-20,PAPER.y-20),RULE,false,1.0)
	draw_rect(Rect2(13,13,PAPER.x-26,PAPER.y-26),RULE,false,1.0)
	for p in [Vector2(11,11),Vector2(1101,11),Vector2(1101,669),Vector2(11,669)]:
		_diamond(p,5,GOLD)
	draw_line(Vector2(670,15),Vector2(670,665),RULE,1.0,true)
	draw_line(Vector2(674,15),Vector2(674,665),Color(1.0,0.95,0.80,0.65),2.0,true)

func _draw_landscape() -> void:
	draw_rect(MAP.grow(4),Color("b19a6b"),false,1.2)
	if _ink:
		draw_texture_rect(_ink,MAP,false)
	else:
		draw_rect(MAP,Color("c7ceaf"))
		_text("正在绘制地形",Vector2(MAP.get_center().x,MAP.end.y-42),14,FADED,false,1)
	draw_rect(MAP,Color("776d4c"),false,1.3)
	for i in range(1,8):
		var t := float(i)/8.0
		var grid := Color(0.25,0.32,0.23,0.12)
		var x := MAP.position.x+MAP.size.x*t
		var y := MAP.position.y+MAP.size.y*t
		draw_line(Vector2(x,MAP.position.y),Vector2(x,MAP.end.y),grid,1.0,true)
		draw_line(Vector2(MAP.position.x,y),Vector2(MAP.end.x,y),grid,1.0,true)
		for side in [MAP.position.y,MAP.end.y]:
			draw_line(Vector2(x,side-3),Vector2(x,side+3),INK,1.0,true)
	for etch in _engraving:
		var a: Vector2 = etch[0]
		var r: float = etch[2]
		var col := Color(0.14,0.28,0.19,0.27)
		match int(etch[1]):
			1:
				draw_polyline(PackedVector2Array([a+Vector2(-r,0),a+Vector2(-r*0.33,-1.2),a+Vector2(r*0.33,0.8),a+Vector2(r,-0.5)]),Color(0.99,0.96,0.77,0.44),0.95,true)
			2:
				draw_polyline(PackedVector2Array([a+Vector2(-r,r*0.4),a+Vector2(0,-r),a+Vector2(r,r*0.4)]),col,1.0,true)
				draw_line(a+Vector2(0,-r*0.4),a+Vector2(r*0.37,r*0.3),col,1.0,true)
			3:
				draw_line(a+Vector2(0,-r),a+Vector2(0,r*0.56),col,1.0,true)
				draw_polyline(PackedVector2Array([a+Vector2(-r*0.56,1),a+Vector2(0,-r*0.76),a+Vector2(r*0.56,1)]),col,1.0,true)
	for road in _roads:
		draw_polyline(road,Color(0.45,0.29,0.15,0.56),3.0,true)
		draw_polyline(road,Color(1.0,0.90,0.64,0.95),1.5,true)
	_rose(Vector2(592,90))
	var scale_bar := Vector2(54,622)
	var step_length := SCALE_METRES*MAP_UNIT/4.0
	_text("%d m" % int(SCALE_METRES),scale_bar+Vector2(step_length*2.0,-7),14,INK,false,1,true)
	for i in 4:
		var b := Rect2(scale_bar+Vector2(step_length*i,0),Vector2(step_length,4))
		draw_rect(b,INK if i%2 == 0 else CREAM)
		draw_rect(b,INK,false,1.0)

func _rose(p: Vector2) -> void:
	draw_circle(p,27,Color(0.99,0.94,0.77,0.55),true,-1,true)
	draw_arc(p,25,0,TAU,64,FADED,1,true)
	draw_arc(p,21,0,TAU,64,FADED,0.8,true)
	for i in 8:
		var d := Vector2.UP.rotated(PI*0.25*i)
		var axis := d.orthogonal()
		var tip := p+d*(31.0 if i%2 == 0 else 17.0)
		draw_colored_polygon(PackedVector2Array([p,tip,p+axis*5.0]),VERMILION if i==0 else INK)
		draw_colored_polygon(PackedVector2Array([p,tip,p-axis*5.0]),CREAM)
	draw_circle(p,3.5,GOLD,true,-1,true)
	_text("北",p+Vector2(0,-34),15,INK,true,1,true)

func _layout() -> void:
	_count = locations.size()
	_badges.clear()
	_shown_names.clear()
	# Labels and the engraved rosettes have a minimum paper size. Spread
	# tightly grouped city marks, never the actual waypoint or route end.
	_pins.clear()
	for i in _count:
		_pins.append(_project(_xz(i)))
	for pass_id in 12:
		for i in _count:
			for j in range(i):
				var delta := _pins[i]-_pins[j]
				var gap := 25.0-delta.length()
				if gap > 0.0:
					var push := (Vector2.RIGHT if delta.is_zero_approx() else delta.normalized())*gap*0.5
					var pad := Vector2(15,15)
					_pins[i] = (_pins[i]+push).clamp(MAP.position+pad,MAP.end-pad)
					_pins[j] = (_pins[j]-push).clamp(MAP.position+pad,MAP.end-pad)
	var used: Array[Rect2] = [Rect2(550,34,86,95),Rect2(40,592,120,48)]
	for at in _pins:
		used.append(Rect2(at-Vector2(12,12),Vector2(24,24)))
	for i in _count:
		var p := _pins[i]
		var msg := _crop(str(locations[i].name),15,138.0,_serif)
		_shown_names.append(msg)
		var w := _measure(msg,15,_serif)+8.0
		var box := Vector2(w,22)
		var offsets: Array[Vector2] = []
		var left := Vector2(-w-14,-11)
		var right := Vector2(14,-11)
		# Keep the narrow street between the capital's two towers legible;
		# its buildings are only 5 paper pixels apart at this map scale.
		match str(locations[i].name):
			"魔法使之国": offsets.append(Vector2(-w*0.5,-36))
			"星象铁塔": offsets.append(left)
			"南风凯旋门": offsets.append(Vector2(-w*0.5,14))
			"赤穹礼堂": offsets.append(right)
			"海钟塔": offsets.append(Vector2(-w*0.5,16))
		for gap in [14.0,24.0,35.0,48.0,64.0,84.0]:
			offsets.append(Vector2(-w-gap,-11) if p.x < MAP.get_center().x else Vector2(gap,-11))
			offsets.append(Vector2(gap,-11) if p.x < MAP.get_center().x else Vector2(-w-gap,-11))
			offsets.append(Vector2(-w*0.5,gap))
			offsets.append(Vector2(-w*0.5,-gap-22))
			offsets.append(Vector2(gap,-gap-17))
			offsets.append(Vector2(-w-gap,-gap-17))
			offsets.append(Vector2(gap,gap-3))
			offsets.append(Vector2(-w-gap,gap-3))
		var win := Rect2()
		var best := INF
		for slot in offsets.size():
			var b := Rect2((p+offsets[slot]).clamp(MAP.position+Vector2(4,4),MAP.end-box-Vector2(4,4)),box)
			var cost := b.get_center().distance_to(p)*0.005+slot*1.5
			if cost >= best:
				continue
			var end := p.clamp(b.position,b.end)
			for other in used:
				cost += b.grow(2.5).intersection(other).get_area()*10.0
				if not other.has_point(p) and _crosses_box(other,p,end):
					cost += 64.0
				if cost >= best:
					break
			if cost < best:
				best = cost
				win = b
		_badges.append(win)
		used.append(win)

func _draw_trip(pin: int) -> void:
	var actor: Vector3 = game.pos
	var p := _project(Vector2(actor.x,actor.z))
	if pin >= 0:
		var end := _project(_xz(pin))
		if p.distance_to(end)>1.0:
			draw_dashed_line(p,end,CREAM,4.5,7.0,true,true)
			draw_dashed_line(p,end,VERMILION,2.4,7.0,true,true)
	for i in locations.size():
		var site := _project(_xz(i))
		var a := _pins[i]
		if site.distance_to(a)>1.5:
			draw_line(site,a,INK,1.65,true)
			draw_circle(site,1.8,INK,true,-1,true)
		var window := _badges[i]
		var edge := a.clamp(window.position,window.end)
		if a.distance_to(edge)>21.0:
			draw_line(a,edge,FADED,1.0,true)
	for i in locations.size():
		var a := _pins[i]
		var active := i==pin or i==_hover
		var mark := VERMILION if i==pin else INK
		if active:
			draw_arc(a,13.5,0,TAU,36,CREAM,3.8,true)
			draw_arc(a,13.5,0,TAU,36,mark,1.6,true)
		draw_circle(a,9.4,CREAM,true,-1,true)
		draw_circle(a,7.8,mark,true,-1,true)
		if float(locations[i].get("y",0.0))>150.0:
			draw_polyline(PackedVector2Array([a+Vector2(-5,2),a+Vector2(0,-4),a+Vector2(5,2)]),CREAM,1.8,true)
		else:
			_diamond(a,4.8,CREAM)
	for i in locations.size():
		var active := i==pin or i==_hover
		var mark := VERMILION if i==pin else INK
		var b := _badges[i]
		if active:
			draw_rect(b.grow(1.0),mark)
		_text(_shown_names[i],b.get_center()+Vector2(0,5.4),15,CREAM if active else INK,true,1,not active)
	var d := Vector2(-sin(float(game.yaw)),-cos(float(game.yaw)))
	draw_circle(p,7.2,CREAM,true,-1,true)
	draw_circle(p,5.4,GREEN,true,-1,true)
	var tip := p+d*17.0
	var l := p+d*4.0+d.orthogonal()*5.8
	var r := p+d*4.0-d.orthogonal()*5.8
	draw_colored_polygon(PackedVector2Array([tip,l,r]),GREEN)
	draw_polyline(PackedVector2Array([l,tip,r]),CREAM,1.7,true)

func _crosses_box(box: Rect2, a: Vector2, b: Vector2) -> bool:
	if maxf(a.x,b.x)<box.position.x or minf(a.x,b.x)>box.end.x:
		return false
	if maxf(a.y,b.y)<box.position.y or minf(a.y,b.y)>box.end.y:
		return false
	var dir := b-a
	return 2.0*absf((box.get_center()-a).cross(dir)) <= box.size.x*absf(dir.y)+box.size.y*absf(dir.x)

func _pages() -> int:
	return maxi(1,ceili(float(locations.size())/PAGE))

func _rows() -> void:
	# Build hitboxes immediately when changing pages, not a frame later.
	_rects.clear()
	_rects.resize(locations.size())
	var start := _page*PAGE
	var span := mini(PAGE,locations.size()-start)
	var wide := span <= 8
	var left_rows := span if wide else ceili(span*0.5)
	for n in span:
		var row := n%left_rows
		var col := 0 if n < left_rows else 1
		_rects[start+n] = Rect2(BOX_LEFT+5.0+col*198.0,128.0+row*37.0,388.0 if wide else 190.0,34)

func _show_page(next: int) -> void:
	_page = posmod(next,_pages())
	_rows()
	queue_redraw()

func _turn(delta: int) -> void:
	if _pages() < 2:
		return
	_exit_hover()
	_show_page(_page+delta)

func _page_button(at: Vector2) -> int:
	if _pages()<2:
		return 0
	if PREVIOUS.has_point(at):
		return -1
	if NEXT.has_point(at):
		return 1
	return 0

func _chevron(box: Rect2, direction: int) -> void:
	var hot := direction == _page_hover
	var center := box.get_center()
	draw_rect(box.grow(-1),GREEN if hot else Color(0.43,0.34,0.15,0.075))
	draw_rect(box.grow(-1),GREEN if hot else RULE,false,1.0)
	var offset := direction*3.2
	var line := PackedVector2Array([center+Vector2(-offset,-6.0),center+Vector2(offset,0.0),center+Vector2(-offset,6.0)])
	draw_polyline(line,CREAM if hot else INK,2.0,true)

func _draw_index(pin: int) -> void:
	var x := BOX_LEFT+5.0
	var xr := BOX_RIGHT-4.0
	_text("风笺大陆",Vector2(x,69),35,INK,true)
	_text("全 境 舆 图",Vector2(xr,65),16,FADED,true,2)
	_rule(x,xr,86)
	_diamond(Vector2((x+xr)*0.5,86),5,GOLD)
	_text("旅途地标  ·  %02d 处" % locations.size(),Vector2(x,113),15,INK,true)
	if _pages()>1:
		_text("滚轮翻页",Vector2(919,112),13,FADED,false,2)
		_chevron(PREVIOUS,-1)
		_chevron(NEXT,1)
		_text("%d / %d" % [_page+1,_pages()],Vector2(1007,113),15,INK,false,1)
	if _rects.size()!=locations.size():
		_page = clampi(_page,0,_pages()-1)
		_rows()
	for i in range(_page*PAGE,mini((_page+1)*PAGE,locations.size())):
		var b := _rects[i]
		var at := b.position
		var selected := i == pin
		var hovering := i == _hover
		if selected or hovering:
			draw_rect(b,VERMILION if selected else Color(0.62,0.50,0.24,0.17))
		else:
			draw_line(b.position+Vector2(0,34),b.end,Color(0.54,0.38,0.18,0.21),1.0)
		_text("%02d" % (i+1),at+Vector2(6,23),13,CREAM if selected else FADED)
		_text(_crop(str(locations[i].name),16,146,_serif),at+Vector2(32,23),16,CREAM if selected else INK,true)
		if b.size.x > 300.0:
			# A short last page fits a single-column field gazetteer.
			var district := _crop(str(locations[i].get("group","")),14,87.0,_sans)
			var tone := CREAM if selected else FADED
			_text(district,at+Vector2(202,23),14,tone)
			_text("%d m" % roundi(_distance(i)),at+Vector2(363,23),14,tone,false,2)
		if selected:
			_diamond(at+Vector2(b.size.x-10.0,17),5,CREAM)
	var idx := _hover if _hover>=0 else pin
	_rule(x,xr,439)
	if idx >= 0:
		var place: Dictionary = locations[idx]
		_text(_crop(str(place.name),23,247,_serif),Vector2(x,478),23,VERMILION if idx == pin else INK,true)
		_text(("已标记  ·  " if idx == pin else "")+"%d m" % roundi(_distance(idx)),Vector2(xr,476),15,FADED,false,2)
		var icon := str(place.get("group",""))
		if place.has("y") and float(place.y)>0:
			icon += ("    /    " if not icon.is_empty() else "")+"海拔 %d m" % roundi(float(place.y))
		_text(_crop(icon,14,xr-x,_sans),Vector2(x,504),14,FADED)
		_paragraph(str(place.get("desc",place.get("note",""))),Vector2(x,534),xr-x)
	else:
		_text("下一站，随你挑。",Vector2(x,478),23,INK,true)
		_text("点击地标设定航线，再次点击取消。",Vector2(x,515),16,INK)
		_text("左右键翻页，上下键选地标，回车标记。" if _pages()>1 else "上下键选地标，回车标记。",Vector2(x,544),16,INK)
		_text("朱红虚线指向目的地，沿途可自由绕行。",Vector2(x,573),16,INK)
	_rule(x,xr,600)
	_diamond(Vector2(x+6,628),7,GREEN)
	_text("你的位置",Vector2(x+19,634),14,INK)
	_diamond(Vector2(x+112,628),7,VERMILION)
	_text("目的地",Vector2(x+125,634),14,INK)
	_text("M / ESC   合上",Vector2(xr,634),15,FADED,false,2)

func _paragraph(msg: String, at: Vector2, width: float) -> void:
	var rest := msg
	for line in 3:
		if rest.is_empty():
			break
		var row := ""
		if line == 2:
			row = _crop(rest.replace("\n"," "),15,width,_sans)
		else:
			for ch in rest:
				if ch == "\n" or _measure(row+ch,15,_sans)>width:
					break
				row += ch
			rest = rest.substr(row.length()).trim_prefix("\n")
		_text(row,at+Vector2(0,line*24),15,INK)

func _hit(q: Vector2) -> int:
	# A point on the true map location, its displaced ink mark or the
	# engraved caption can all be used, even in a dense cluster of bridges.
	var nearest := -1
	var best := 14.0
	var actual := -1
	var actual_d := 4.5
	for i in locations.size():
		if i < _rects.size() and _rects[i].has_area() and _rects[i].has_point(q):
			return i
		var center := _project(_xz(i))
		var d := q.distance_to(center)
		if d < actual_d:
			actual = i
			actual_d = d
		var gap := q.distance_to(_pins[i] if i<_pins.size() else center)
		if gap < best:
			best = gap
			nearest = i
	if best < 4.0 and best <= actual_d:
		return nearest
	if actual >= 0:
		return actual
	if nearest >= 0:
		return nearest
	for i in mini(_badges.size(),locations.size()):
		if _badges[i].has_point(q):
			return i
	return -1

func _toggle_pin(i: int) -> void:
	if i < 0 or i >= locations.size():
		return
	game.v7_pin = -1 if int(game.v7_pin)==i else i
	_show_page(floori(float(i)/PAGE))

func click_map(at: Vector2) -> void:
	if not is_visible_in_tree() or not _usable():
		return
	var local := (at-_origin)/_scale
	var nav := _page_button(local)
	if nav != 0:
		_turn(nav)
		_page_hover = nav
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return
	_hover = _hit(local)
	_key_selection = false
	_page_hover = 0
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover>=0 else Control.CURSOR_ARROW
	_toggle_pin(_hover)
	queue_redraw()

func _keyboard_select(delta: int) -> void:
	var pin := int(game.v7_pin)
	var choice := _hover
	if choice < 0:
		if pin >= 0 and pin < locations.size() and floori(float(pin)/PAGE)==_page:
			choice = pin
		else:
			choice = _page*PAGE-1 if delta > 0 else mini((_page+1)*PAGE,locations.size())
	_hover = posmod(choice+delta,locations.size())
	_page_hover = 0
	_key_selection = true
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_show_page(floori(float(_hover)/PAGE))

func _input(event: InputEvent) -> void:
	# No focus grab: the parent still receives M, Escape and journal shortcuts.
	if not is_visible_in_tree() or not _usable() or not event is InputEventKey:
		return
	if not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return
	var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	match key:
		KEY_PAGEUP, KEY_LEFT:
			_turn(-1)
		KEY_PAGEDOWN, KEY_RIGHT:
			_turn(1)
		KEY_UP:
			_keyboard_select(-1)
		KEY_DOWN:
			_keyboard_select(1)
		KEY_ENTER, KEY_KP_ENTER:
			if _hover >= 0:
				_toggle_pin(_hover)
			elif int(game.v7_pin) >= 0:
				_show_page(floori(float(game.v7_pin)/PAGE))
		_:
			return
	get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _usable():
		return
	if event is InputEventMouseMotion:
		var local: Vector2 = (event.position-_origin)/_scale
		var nav := _page_button(local)
		var target := _hit(local) if nav == 0 else -1
		if target != _hover or nav != _page_hover or _key_selection:
			_hover = target
			_page_hover = nav
			_key_selection = false
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 or nav != 0 else Control.CURSOR_ARROW
			queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				click_map(event.position)
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				_turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()
