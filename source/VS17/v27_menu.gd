extends Control
const R312_NAMES := preload("res://r312_names.gd")
## The painted signposts and the hit regions always share the same transform.
const SCENE:="res://v27_world.tscn"
const ART:="res://title.webp"
const ART_HD:="res://title_hd.png"
const HD_DIGEST:="78c4ba2bccfb2c39b928aa9eae40b4a90a8b9d6d36b11e58c2ed4e46c53222c9"
const GLYPHS:="res://CreditsCJK.otf"
# Recover detail lost between adjacent texels at non-integer display sizes.
# The two axial corrections vanish at exact texel centers. No screen copy,
# intermediate 720p render target or 3D/HUD material is involved.
const PAPER_FILTER:="""
shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
    vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
    vec2 phase = fract(UV / TEXTURE_PIXEL_SIZE - vec2(0.5));
    vec2 w = 0.50 * phase * (vec2(1.0) - phase);
    vec3 c = texture(TEXTURE, UV).rgb;
    vec3 ax = 2.0 * c - texture(TEXTURE, UV - dx).rgb - texture(TEXTURE, UV + dx).rgb;
    vec3 ay = 2.0 * c - texture(TEXTURE, UV - dy).rgb - texture(TEXTURE, UV + dy).rgb;
    vec3 detail = w.x * ax + w.y * ay;
    COLOR = vec4(c + clamp(detail, vec3(-0.055), vec3(0.055)), 1.0);
}
"""
const SAVE:="user://wind_letters_robetta_r3_lab.cfg"
const LOOK:="user://wind_letters_visuals.cfg"
const PREF:="user://wind_letters_title.cfg"
const GALLERY:="user://wind_gallery"
const RECORD:="user://wind_letters_robetta_r3_lab_"
const CANVAS:=Vector2(1280.,720.)
const MAIN:=[Rect2(84,251,208,55),Rect2(84,310,208,53),Rect2(84,366,208,53),Rect2(84,421,208,53),Rect2(84,476,208,53),Rect2(84,531,208,53),Rect2(946,661,109,49),Rect2(1056,661,107,49),Rect2(1164,661,111,49)]
const ROWS:=["继续旅行","新的旅行","游戏设置","画廊鉴赏","旅行记录","结束游戏","操作说明","制作人员","关于本作"]
const SEA:=Color("162b45")
const INK:=Color("11263d")
const GOLD:=Color("f5deac")
const PAPER:=Color("f4f3ed")
const MIST:=Color("a9c9dd")
const WHITE:=Color.WHITE
const TIMEOUT:=90000
enum Page { HOME, SETTINGS, GALLERY, RECORDS, HELP, CREDITS, ABOUT, RESET, LEAVE, LOADING, PLAY, FAIL }

var page:=Page.HOME
var cursor:=0
var prev_item:=0
var paused_here:=false
var world:Variant
var title:Texture2D
var backing:TextureRect
var supplemental:FontFile
var body:Font
var serif:Font
var terrain:Variant
var requested:=false
var packed:PackedScene
var working:=false
var phase:=0.
var last_redraw:=-1.
var progress:=0.
var caption:="正在准备旅行"
var tip:=""
var tip_t:=0.
var can_resume:=false
var saved:=ConfigFile.new()
var prefs:=ConfigFile.new()
var gallery:=PackedStringArray()
var gallery_i:=0
var picture:Texture2D
var taking:=false
var light_cloud:=false
var painted:=true
var volume:=100
var full:=false
var started_at:=0
var menu_loaded_at:=0
var confirm_new:=false
var last_backup:=""
var serial:=0
var _tested:=false
var _stage:=0
var _phase_tick:=0
var _art_ok:=false
var _last_hover:=-1
var _key_focus:=true

func _font(path:String) -> Font:
	var f:=FontVariation.new()
	f.base_font=load("res://assets/"+path+".otf")
	var ext:=load("res://assets/EastCharacters.otf") as Font
	var sys:=SystemFont.new()
	sys.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei","PingFang SC"])
	f.fallbacks=[ext,supplemental,sys] if supplemental!=null else [ext,sys]
	return f

func _frontispiece() -> void:
	var img:=Image.new()
	var png:=ART_HD
	if not FileAccess.file_exists(png):
		# Only the approved original is accepted in a split, offline package.
		png=OS.get_executable_path().get_base_dir().path_join("WindLetters_Title_HD.png")
	var ok:=false
	if FileAccess.file_exists(png):
		var f:=FileAccess.open(png,FileAccess.READ)
		if f and f.get_length()>0 and f.get_length()<=16*1024*1024:
			var bytes:=f.get_buffer(f.get_length())
			if png==ART_HD or _approved(bytes):
				ok=img.load_png_from_buffer(bytes)==OK
	if not ok and FileAccess.file_exists(ART):
		ok=img.load_webp_from_buffer(FileAccess.get_file_as_bytes(ART))==OK
	if not ok: return
	title=ImageTexture.create_from_image(img)
	_art_ok=true
	backing=TextureRect.new()
	backing.name="TitleArt"
	backing.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backing.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	backing.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	backing.texture=title
	backing.show_behind_parent=true
	var pass2d:=ShaderMaterial.new()
	pass2d.shader=Shader.new()
	pass2d.shader.code=PAPER_FILTER
	backing.material=pass2d
	add_child(backing)
	resized.connect(_fit_backing)
	_fit_backing()

func _approved(bytes:PackedByteArray)->bool:
	var digest:=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	return digest.finish().hex_encode()==HD_DIGEST

func _fit_backing()->void:
	backing.size=CANVAS*_factor()
	backing.position=(size-backing.size)*.5
	queue_redraw()

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--preview") or arg.ends_with("-smoke") or arg in ["--capture","--smoke","--east-walk"]:
			hide()
			page=Page.PLAY
			_direct.call_deferred()
			return
	if FileAccess.file_exists(GLYPHS):
		supplemental=FontFile.new()
		supplemental.data=FileAccess.get_file_as_bytes(GLYPHS)
	body=_font("TypeSans")
	serif=_font("TypeSerif")
	_frontispiece()
	var conf:=ConfigFile.new()
	if conf.load(LOOK)==OK: painted=bool(conf.get_value("image","painted_light",true))
	if prefs.load(PREF)==OK:
		light_cloud=bool(prefs.get_value("settings","light_cloud",false))
		volume=clampi(int(prefs.get_value("settings","volume",100)),0,100)
		full=bool(prefs.get_value("settings","full",false))
		if full: _window()
		_volume()
	_refresh()
	cursor=0 if can_resume else 1
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_viewport().disable_3d=true
	queue_redraw()
	menu_loaded_at=Time.get_ticks_msec()
	_prefetch.call_deferred()

func _direct()->void:
	world=load(SCENE).instantiate()
	get_tree().current_scene.add_child(world)

func _prefetch() -> void:
	if requested: return
	# Do not synchronously load the world (or even its script hierarchy)
	# before the frontispiece can be drawn.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree(): return
	if ResourceLoader.exists("res://v27_terrain.gd"):
		terrain=load("res://v27_terrain.gd")
		if terrain!=null: terrain.start()
	var err:=ResourceLoader.load_threaded_request(SCENE,"PackedScene",false)
	requested=true
	if err!=OK:
		requested=false
		_problem("无法读取旅行场景，请检查游戏文件。")

func _exit_tree() -> void:
	if terrain!=null: terrain.cancel()
	if requested and packed==null and ResourceLoader.load_threaded_get_status(SCENE) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
		packed=ResourceLoader.load_threaded_get(SCENE) as PackedScene

func _refresh() -> void:
	saved=ConfigFile.new()
	var readable:=saved.load(SAVE)==OK
	can_resume=paused_here or (readable and saved.has_section("progress"))
	if FileAccess.file_exists(SAVE) and not readable:
		_note("旧存档暂时无法读取，新的旅行会先保留旧文件。")

func _process(dt:float) -> void:
	if page==Page.PLAY: return
	phase=fmod(phase+minf(dt,.12),3600.)
	if tip_t>0.:
		tip_t=maxf(0.,tip_t-dt)
		if tip_t==0.: queue_redraw()
	if page==Page.LOADING and not working and requested:
		var state:=ResourceLoader.load_threaded_get_status(SCENE) if packed==null else ResourceLoader.THREAD_LOAD_LOADED
		if state in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
			requested=false
			_problem("旅行场景没有准备好，请重新打开游戏。")
			return
		if packed==null and state==ResourceLoader.THREAD_LOAD_LOADED:
			packed=ResourceLoader.load_threaded_get(SCENE) as PackedScene
			if packed==null:
				_problem("无法读取旅行场景。")
				return
		var amount:=clampf(float(terrain.progress()),0.,1.) if terrain!=null else 1.
		progress=maxf(progress,.035+amount*.69+(.075 if packed!=null else 0.))
		if packed!=null and amount>=1.:
			working=true
			caption="正在布置村镇、预热画面  ·  首次进入请稍候"
			progress=.82
			_launch.call_deferred()
		elif Time.get_ticks_msec()-started_at>TIMEOUT:
			_problem("准备时间过长，请退出游戏后重试。")
	if phase-last_redraw>=.033 or phase<last_redraw:
		last_redraw=phase
		queue_redraw()

func _start(as_new:bool) -> void:
	if page==Page.LOADING: return
	if not as_new and paused_here and is_instance_valid(world):
		_resume()
		return
	if not as_new and not can_resume:
		_note("还没有旅程记录，请选择「新的旅行」。")
		cursor=1
		return
	if as_new and (can_resume or FileAccess.file_exists(SAVE)) and page!=Page.RESET:
		_page(Page.RESET)
		return
	if not requested and page==Page.FAIL:
		get_tree().quit()
		return
	confirm_new=as_new
	if terrain!=null: terrain.start()
	progress=.02
	working=false
	started_at=Time.get_ticks_msec()
	caption="正在绘制山川与道路"
	tip_t=0.
	_page(Page.LOADING)

func _backup() -> bool:
	if not FileAccess.file_exists(SAVE): return true
	var stamp:=Time.get_datetime_string_from_system().replace(":","").replace("-","").replace("T","_")
	var path:=RECORD+"backup_"+stamp+".cfg"
	var n:=0
	while FileAccess.file_exists(path):
		n+=1
		path=RECORD+"backup_"+stamp+"_"+str(n)+".cfg"
	var ok:=DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE),ProjectSettings.globalize_path(path))==OK
	if ok: last_backup=path
	return ok

func _launch() -> void:
	# Draw the real work stage before entering the legacy synchronous node setup.
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if page!=Page.LOADING: return
	var instance:=packed.instantiate()
	if not is_instance_valid(instance):
		_problem("无法启动旅行，旧记录已保留。")
		return
	if confirm_new and not _backup():
		instance.free()
		_problem("无法备份旧记录。已取消新的旅行。")
		return
	if is_instance_valid(world):
		# Only after explicit confirmation and a successful archive.
		world.free()
	paused_here=false
	world=instance
	get_tree().current_scene.add_child(world)
	if not is_instance_valid(world.get("avatar")) or not is_instance_valid(world.get("land")):
		world.free()
		world=null
		if last_backup!="" and not FileAccess.file_exists(SAVE):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(last_backup),ProjectSettings.globalize_path(SAVE))
		_problem("无法启动旅行，请检查游戏文件。")
		return
	if not OS.get_cmdline_user_args().is_empty(): world.v7_start_valley()
	_apply_game()
	get_viewport().disable_3d=false
	caption="正在整理行装"
	progress=.92
	# Enter only after the renderer has seen the actual starting valley,
	# its materials and cloud layers. Hold interaction until it is warm.
	for i in 3:
		await get_tree().process_frame
		progress=.93+.025*i
		queue_redraw()
	if confirm_new and not FileAccess.file_exists(SAVE): world._write_game()
	world._begin()
	world.set("fade",0.)
	working=false
	page=Page.PLAY
	hide()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	set_process(false)

func _resume() -> void:
	get_viewport().disable_3d=false
	page=Page.PLAY
	hide()
	paused_here=false
	world.process_mode=Node.PROCESS_MODE_INHERIT
	world._capture()
	set_process(false)

func _suspend() -> void:
	paused_here=true
	world.process_mode=Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	painted=world.painted_light
	light_cloud=world.weather.simple
	_refresh()
	prev_item=0
	_page(Page.HOME)
	show()
	set_process(true)

func _page(to:int) -> void:
	page=to
	_key_focus=true
	_last_hover=-1
	cursor=0
	mouse_default_cursor_shape=Control.CURSOR_ARROW
	if page==Page.HOME:
		cursor=prev_item
		picture=null
		if not can_resume and cursor==0: cursor=1
	if page==Page.GALLERY:
		gallery.clear()
		gallery_i=0
		var dir:=DirAccess.open(GALLERY)
		if dir:
			for filename in dir.get_files():
				if filename.begins_with("Wind_") and filename.ends_with(".jpg"): gallery.append(filename)
		gallery.sort()
		gallery.reverse()
		_pick_picture()
	queue_redraw()

func _problem(message:String) -> void:
	working=false
	caption=message
	_page(Page.FAIL)

func _note(message:String) -> void:
	tip=message
	tip_t=3.
	queue_redraw()

func _window() -> void:
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)

func _volume() -> void:
	var i:=AudioServer.get_bus_index("Master")
	if i>=0:
		AudioServer.set_bus_volume_db(i,linear_to_db(maxf(.0001,volume*.01)))
		AudioServer.set_bus_mute(i,volume==0)

func _apply_game() -> void:
	if not is_instance_valid(world): return
	if bool(world.weather.simple)!=light_cloud:
		world.weather.change_quality()
		world.v7_cloud.tick(world.elapsed,int(world.day),light_cloud)
	if bool(world.painted_light)!=painted:
		world.painted_light=painted
		world._relight(1.,true)

func _setting(row:int,sign_dir:int) -> void:
	match row:
		0: light_cloud=not light_cloud
		1:
			painted=not painted
			var conf:=ConfigFile.new()
			conf.load(LOOK)
			conf.set_value("image","painted_light",painted)
			if conf.save(LOOK)!=OK: _note("未能保存光色设置")
		2:
			volume=clampi(volume+sign_dir*10,0,100)
			_volume()
		3:
			full=not full
			_window()
		4:
			_page(Page.HOME)
			return
	prefs.set_value("settings","light_cloud",light_cloud)
	prefs.set_value("settings","volume",volume)
	prefs.set_value("settings","full",full)
	if prefs.save(PREF)!=OK: _note("设置已应用，但未能保存。")
	_apply_game()

func _pick_picture() -> void:
	picture=null
	if gallery_i<gallery.size():
		var path:=GALLERY+"/"+gallery[gallery_i]
		var img:=Image.new()
		var f:=FileAccess.open(path,FileAccess.READ)
		if f and f.get_length()<24*1024*1024 and img.load_jpg_from_buffer(f.get_buffer(f.get_length()))==OK:
			picture=ImageTexture.create_from_image(img)
		else: _note("未能读取这张画面")
	elif title: picture=title
	queue_redraw()

func _turn(step:int) -> void:
	gallery_i=posmod(gallery_i+step,gallery.size()+1)
	_pick_picture()

func _photo() -> void:
	if taking or DisplayServer.get_name()=="headless": return
	taking=true
	await RenderingServer.frame_post_draw
	if page==Page.PLAY:
		var image:=get_viewport().get_texture().get_image()
		if not image or image.is_empty():
			world._notify("当前画面无法保存")
		else:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GALLERY))
			var key:=Time.get_datetime_string_from_system().replace(":","").replace("-","").replace("T","_")
			var path:=GALLERY+"/Wind_"+key+"_%04d.jpg" % (Time.get_ticks_msec()%10000)
			var ok:=not FileAccess.file_exists(path) and image.save_jpg(path,.92)==OK
			world._notify("已收入画廊 · 按 Esc 返回主页查看" if ok else "未能保存画面")
	taking=false

func _count() -> int:
	match page:
		Page.HOME: return 9
		Page.SETTINGS: return 5
		Page.GALLERY: return 3 if gallery.size()>0 else 1
		Page.RESET,Page.LEAVE: return 2
		Page.LOADING: return 0
	return 1

func _region(i:int) -> Rect2:
	match page:
		Page.HOME: return MAIN[i]
		Page.SETTINGS: return Rect2(358,235+i*68,564,52) if i<4 else Rect2(552,537,176,48)
		Page.GALLERY:
			if i==0: return Rect2(1004,587,154,48)
			return Rect2(121 if i==1 else 295,587,150,48)
		Page.RESET,Page.LEAVE: return Rect2(402+i*261,444,213,52)
	return Rect2(552,537,176,48)

func _activate(i:int,adjust:=1) -> void:
	if i<0: return
	match page:
		Page.HOME:
			prev_item=i
			match i:
				0: _start(false)
				1: _start(true)
				2: _page(Page.SETTINGS)
				3: _page(Page.GALLERY)
				4: _page(Page.RECORDS)
				5: _page(Page.LEAVE)
				6: _page(Page.HELP)
				7: _page(Page.CREDITS)
				8: _page(Page.ABOUT)
		Page.SETTINGS: _setting(i,adjust)
		Page.GALLERY:
			if i==0: _page(Page.HOME)
			else: _turn(-1 if i==1 else 1)
		Page.LEAVE:
			if i==1: get_tree().quit()
			else: _page(Page.HOME)
		Page.RESET:
			if i==1: _start(true)
			else: _page(Page.HOME)
		Page.FAIL:
			_refresh()
			_page(Page.HOME)
			if not requested: _prefetch.call_deferred()
		_: _page(Page.HOME)
	queue_redraw()

func _back() -> void:
	if page==Page.LOADING: return
	if page!=Page.HOME: _activate(0) if page==Page.FAIL else _page(Page.HOME)
	elif paused_here: _resume()
	else:
		prev_item=5
		_page(Page.LEAVE)

func _factor()->float:
	return minf(size.x/CANVAS.x,size.y/CANVAS.y)

func _hit(p:Vector2)->int:
	for i in _count():
		if _region(i).has_point(p): return i
	return -1

func _input(ev:InputEvent) -> void:
	var key:int=0
	if ev is InputEventKey and ev.pressed and not ev.echo:
		key=int(ev.physical_keycode if ev.physical_keycode else ev.keycode)
	if page==Page.PLAY:
		if not is_instance_valid(world) or not world.started or world.map_open or world.journal_open or world.talk_on or world.face_menu or world.wardrobe_open or world.inspection or world.paused: return
		if key==KEY_ESCAPE:
			if world.has_method("truth_is_open") and world.truth_is_open():return
			get_viewport().set_input_as_handled()
			_suspend()
		elif key==KEY_F8:
			get_viewport().set_input_as_handled()
			_photo()
		return
	if not visible: return
	if ev is InputEventMouse:
		var f:=_factor()
		if f<=.0001: return
		var p:Vector2=(ev.position-(size-CANVAS*f)*.5)/f
		var h:=_hit(p)
		if ev is InputEventMouseMotion:
			_last_hover=h
			_key_focus=false
			if h>=0:
				cursor=h
				queue_redraw()
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if h>=0 else Control.CURSOR_ARROW
		elif ev is InputEventMouseButton and ev.pressed:
			if ev.button_index==MOUSE_BUTTON_RIGHT: _back()
			elif ev.button_index==MOUSE_BUTTON_LEFT and h>=0:
				cursor=h
				_activate(h,-1 if page==Page.SETTINGS and h==2 and p.x<780. else 1)
			elif page==Page.GALLERY:
				if ev.button_index==MOUSE_BUTTON_WHEEL_UP: _turn(-1)
				if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN: _turn(1)
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey:
		get_viewport().set_input_as_handled()
		if key==0: return
		_key_focus=true
		if key==KEY_ESCAPE:
			_back()
			return
		if page==Page.LOADING: return
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_activate(cursor)
		elif key in [KEY_LEFT,KEY_RIGHT] and page==Page.GALLERY:
			_turn(1 if key==KEY_RIGHT else -1)
		elif key in [KEY_LEFT,KEY_RIGHT] and page==Page.SETTINGS and cursor<4:
			_setting(cursor,1 if key==KEY_RIGHT else -1)
		elif key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S,KEY_TAB]:
			var step:=-1 if key in [KEY_UP,KEY_LEFT,KEY_W] or (key==KEY_TAB and ev.shift_pressed) else 1
			cursor=posmod(cursor+step,_count())
			if page==Page.HOME and cursor==0 and not can_resume: cursor=posmod(cursor+step,_count())
		queue_redraw()

func _txt(at:Vector2,text:String,px:int=22,tint:Color=PAPER,alignment:int=HORIZONTAL_ALIGNMENT_LEFT,span:float=0.,book:=false) -> void:
	draw_string(serif if book else body,at,text,alignment,span if span>0. else -1.,px,tint)

func _line(a:Vector2,b:Vector2,tint:Color,weight:=1.) -> void:
	draw_line(a,b,tint,weight,true)

func _star(at:Vector2,r:float,c:Color)->void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(.24,-.21)*r,at+Vector2(.78,0)*r,at+Vector2(.24,.21)*r,at+Vector2(0,r),at+Vector2(-.24,.21)*r,at+Vector2(-.78,0)*r,at+Vector2(-.24,-.21)*r]),c)

func _ring(rect:Rect2,c:Color,picked:bool)->void:
	var at:=rect.position
	var z:=rect.size
	var t:=minf(16.,z.y*.34)
	var outline:=PackedVector2Array([at+Vector2(t,0.),at+Vector2(z.x-t,0.),at+Vector2(z.x,z.y*.5),at+Vector2(z.x-t,z.y),at+Vector2(t,z.y),at+Vector2(0.,z.y*.5),at+Vector2(t,0.)])
	draw_colored_polygon(outline.slice(0,6),Color(c,.18 if picked else .04))
	draw_polyline(outline,Color(c,.92 if picked else .38),1.7 if picked else 1.,true)
	if picked:
		var x:=at+Vector2(-8.-2.*sin(phase*3.),z.y*.5)
		_star(x,6.,c)
		_star(at+Vector2(z.x+8.+2.*sin(phase*3.),z.y*.5),6.,c)

func _choice(i:int,label:String) -> void:
	var r:=_region(i)
	var active:=i==cursor
	_ring(r,GOLD if active else MIST,active)
	_txt(r.position+Vector2(0,r.size.y*.5+7),label,21,GOLD if active else PAPER,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,true)

func _panel(r:Rect2,title_text:String,tag:String) -> void:
	draw_rect(Rect2(Vector2.ZERO,CANVAS),Color(.034,.085,.16,.54))
	draw_rect(r.grow(5),Color("10243be8"))
	draw_rect(r,Color("132b43ed"))
	draw_rect(r,Color(GOLD,.47),false,1.,true)
	draw_rect(r.grow(-7.),Color(MIST,.22),false,1.,true)
	var x:=r.position+Vector2(46.,58.)
	_txt(x,title_text,33,GOLD,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
	_txt(x+Vector2(0.,-5.),tag,14,Color(MIST,.95),HORIZONTAL_ALIGNMENT_RIGHT,r.size.x-92.)
	_line(x+Vector2(0.,22.),x+Vector2(r.size.x-92.,22.),Color(MIST,.31))
	_star(x+Vector2(0.,22.),6.,GOLD)
	_star(x+Vector2(r.size.x-92.,22.),6.,GOLD)

func _draw() -> void:
	if page==Page.PLAY: return
	if not title: draw_rect(Rect2(Vector2.ZERO,size),INK)
	var k:=_factor()
	draw_set_transform((size-CANVAS*k)*.5,0.,Vector2.ONE*k)
	if not title:
		_txt(Vector2(74,123),"魔女之旅",52,GOLD,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
		_txt(Vector2(77,183),"风与来信",30,MIST,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
		for i in MAIN.size():
			var box:Rect2=MAIN[i]
			_txt(box.position+Vector2(0.,box.size.y*.5+7.),ROWS[i],22 if i<6 else 16,PAPER,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,true)
	if page==Page.HOME:
		for j in 16:
			var u:=float(j)
			var seed:=u*134.58
			var t:=fposmod(seed+phase*(.025+.002*(j%3)),1.)
			var xy:=Vector2(fposmod(18.+u*271.33+42.*t+7.*sin(u+t*5.),1180.),575.-510.*t)
			if xy.x<308. and xy.y>240.: continue
			var w:=sin(PI*t)*(.51+.21*sin(phase*1.7+u))
			_star(xy,2.2+3.*w,Color("fff4cb",w))
		if not can_resume or cursor!=0:
			# Fit the original six-sided ink border; never obscure its chain.
			var dim:=PackedVector2Array([Vector2(106,256),Vector2(267,256),Vector2(285,278),Vector2(268,301),Vector2(106,301),Vector2(88,278)])
			draw_colored_polygon(dim,Color(.094,.158,.30,.52 if not can_resume else .19))
			if not can_resume: _line(Vector2(106,301),Vector2(268,301),Color(.67,.81,.97,.29))
		if cursor>=0:
			var r:Rect2=MAIN[cursor]
			if cursor<6:
				if cursor!=0 or not title: _ring(r.grow(-3.),Color("fff3c9"),true)
				_star(Vector2(r.position.x-16.-4.*sin(phase*3.1),r.get_center().y),10.+2.*cos(phase*2.9),Color("fff1b1"))
			else:
				_line(r.position+Vector2(7.,42.),r.end-Vector2(8.,7.),GOLD,2.)
				_star(Vector2(r.get_center().x,r.position.y-2.),6.5,GOLD)
	elif page==Page.LOADING:
		draw_rect(Rect2(0,0,1280,720),Color("12254165"))
		draw_rect(Rect2(0,590,1280,130),Color("10243de9"))
		_txt(Vector2(88,639),caption,22,PAPER,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
		_txt(Vector2(88,639),"W I N D   /   L E T T E R S",14,MIST,HORIZONTAL_ALIGNMENT_RIGHT,1104.)
		var a:=Vector2(88.,674.)
		_line(a,Vector2(1192.,674.),Color(MIST,.36),2.)
		var b:=a+Vector2(1104.*progress,0.)
		_line(a,b,GOLD,2.5)
		_star(b,7.+sin(phase*3.),GOLD)
	elif page==Page.SETTINGS:
		_panel(Rect2(295,111,690,502),"游戏设置","P R E F E R E N C E S")
		var options:=["轻量" if light_cloud else "细致","绘卷" if painted else "原色","%d %%" % volume,"全屏" if full else "窗口"]
		for i in 4:
			var r:=_region(i)
			if cursor==i: _ring(r,GOLD,true)
			else: _line(r.position+Vector2(14.,53.),r.end-Vector2(14.,-1.),Color(MIST,.13))
			_txt(r.position+Vector2(31.,34.),["云层质量","光照色彩","游戏音量","显示模式"][i],22,PAPER)
			_txt(r.position+Vector2(325.,34.),"‹   "+options[i]+"   ›",22,GOLD,HORIZONTAL_ALIGNMENT_CENTER,214.)
		_txt(Vector2(359,517),"方向键切换 · 设置自动保存",16,MIST,HORIZONTAL_ALIGNMENT_CENTER,562.)
		_choice(4,"返回")
	elif page==Page.RECORDS:
		_panel(Rect2(268,111,744,502),"旅行记录","T R A V E L   L O G")
		var letter:=R312_NAMES.letters_for_display(_dict("progress","letters"))
		var people:=_dict("wanders","people")
		var views:=_dict("wanders","vistas")
		var rings:=_dict("progress","rings")
		var info:=[["旅途来信",str(letter.size())+" 封"],["穿过风环",str(rings.size())+" / 8"],["结识旅人",str(people.size())+" 人"],["记录风景",str(views.size())+" 处"]]
		for i in 4:
			var p:=Vector2(327.+335.*float(i%2),255.+91.*float(i/2))
			_txt(p,info[i][0],21,MIST)
			_txt(p+Vector2(0,37),info[i][1],25,PAPER,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
		_line(Vector2(326,419),Vector2(948,419),Color(MIST,.28))
		var note:="还没有旅程记录，第一封信正在等你。"
		if letter.size()>0: note="最近的来信  ·  "+str(letter.keys().back()).left(18)
		elif can_resume: note="旅途还在继续。从南门重新出发，按 M 看新地图。"
		_txt(Vector2(320,465),note,20,GOLD,HORIZONTAL_ALIGNMENT_CENTER,640.,true)
		_txt(Vector2(320,499),"记录来自本机存档",16,MIST,HORIZONTAL_ALIGNMENT_CENTER,640.)
		_choice(0,"返回")
	elif page==Page.HELP:
		_panel(Rect2(215,111,850,502),"操作说明","C O N T R O L S")
		var keys:=[["W A S D","移动"],["Shift","奔跑 / 骑乘加速"],["空格","跳跃 / 骑乘上升"],["Ctrl","骑乘下降"],["F","骑乘 / 离座 / 落地"],["Q  /  B","换档 / 换骑姿"],["C","环绕观察"],["K  /  X","衣橱 / 表情"],["M  /  J","地图 / 旅记"],["T  /  H","时刻 / 天气"],["F8","保存画面到画廊"],["Esc","返回主页 / 继续"]]
		for i in keys.size():
			var p:=Vector2(278.+382.*float(i/6),245.+43.*float(i%6))
			_txt(p,keys[i][0],19,GOLD)
			_txt(p+Vector2(115.,0.),keys[i][1],19,PAPER)
		_txt(Vector2(263.,506.),"主页可用鼠标、方向键与 Enter 操作，按 Esc 返回。",17,MIST,HORIZONTAL_ALIGNMENT_CENTER,754.)
		_choice(0,"返回")
	elif page==Page.CREDITS:
		_panel(Rect2(209,90,862,524),"制作人员","C R E D I T S")
		_txt(Vector2(260,215),"制作人员",18,MIST)
		_txt(Vector2(363,215),"亦觞",25,GOLD,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
		_txt(Vector2(672,215),"原作",18,MIST)
		_txt(Vector2(735,215),"白石定规《魔女之旅》",21,PAPER,HORIZONTAL_ALIGNMENT_RIGHT,283.,true)
		_line(Vector2(257,236),Vector2(1023,236),Color(MIST,.27))
		_txt(Vector2(260,267),"原版模型",17,MIST)
		_txt(Vector2(582,267),"游戏版本",17,MIST)
		_txt(Vector2(849,267),"模型作者",17,MIST,HORIZONTAL_ALIGNMENT_RIGHT,169.)
		var models:=[["伊蕾娜原装 MMD 模型","游戏适配"],["伊蕾娜泳装模型","游戏版（无形态键）"],["伊蕾娜的扫帚","游戏适配"]]
		for i in models.size():
			var y:=305.+38.*i
			_txt(Vector2(260,y),models[i][0],21,PAPER)
			_txt(Vector2(582,y),models[i][1],20,PAPER)
			_txt(Vector2(849,y),"残月孤生",21,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,169.,true)
		_line(Vector2(257,402),Vector2(1023,402),Color(MIST,.27))
		_txt(Vector2(260,437),"游戏适配",18,MIST)
		_txt(Vector2(363,437),"风与来信  ·  旅行地图、模型导出、骨骼与动作适配",20,PAPER)
		_txt(Vector2(260,471),"引擎  ·  Godot     /     字体  ·  Noto CJK",17,MIST)
		_txt(Vector2(260,507),"仅供个人离线游玩，请勿转发、拆取模型或商用。授权见 MODEL_CREDITS.txt 与 Licenses。",17,MIST)
		_choice(0,"返回")
	elif page==Page.ABOUT:
		_panel(Rect2(234,111,812,502),"关于本作","A B O U T")
		var a:=["《魔女之旅：风与来信》  ·  V37","骑上扫帚，穿过云海，遇见远方的城。","你可以一路送信，也可以只看风景。","个人离线游玩的非官方同人作品。","请保留作者署名，不要转发、拆取模型或商用。"]
		for i in a.size():
			_txt(Vector2(280,253+54*i),a[i],24 if i==0 else 21,GOLD if i==0 else PAPER,HORIZONTAL_ALIGNMENT_CENTER,720.,true)
		_choice(0,"返回")
	elif page==Page.RESET or page==Page.LEAVE:
		var fresh:=page==Page.RESET
		_panel(Rect2(302,185,676,353),"新的旅行" if fresh else "结束游戏","N E W   J O U R N E Y" if fresh else "F A R E W E L L")
		var txt:="从银松山谷重新出发？" if fresh else "要在这里结束今天的旅行吗？"
		_txt(Vector2(327,333),txt,25,PAPER,HORIZONTAL_ALIGNMENT_CENTER,626.,true)
		var info:="旧记录会先备份，衣橱和游戏设置不变。" if fresh else "已记录的来信、风环与旅途见闻会保留。"
		_txt(Vector2(325,385),info,18,MIST,HORIZONTAL_ALIGNMENT_CENTER,630.)
		_choice(0,"取消")
		_choice(1,"备份并出发" if fresh else "结束游戏")
	elif page==Page.GALLERY:
		draw_rect(Rect2(Vector2.ZERO,CANVAS),Color("09192aed"))
		_txt(Vector2(122,74),"画廊鉴赏",30,GOLD,HORIZONTAL_ALIGNMENT_LEFT,0.,true)
		_txt(Vector2(122,72),"%02d     /     %02d" % [gallery_i+1,gallery.size()+1],18,MIST,HORIZONTAL_ALIGNMENT_RIGHT,1036.)
		if picture:
			var dim:=picture.get_size()
			var fit:=dim*minf(1036./dim.x,471./dim.y)
			var r:=Rect2(Vector2(640.,333.)-fit*.5,fit)
			draw_texture_rect(picture,r,false)
			draw_rect(r.grow(4.),Color(GOLD,.54),false,1.)
		var desc:="主页原画" if gallery_i==gallery.size() else gallery[gallery_i].get_basename().trim_prefix("Wind_").left(15).replace("_","  ")
		_txt(Vector2(448,617),desc,20,PAPER,HORIZONTAL_ALIGNMENT_CENTER,384.,true)
		if gallery.size()>0:
			_choice(1,"上一张")
			_choice(2,"下一张")
		_choice(0,"返回")
		_txt(Vector2(122,678),"旅行时按 F8 保存当前画面，再回到这里翻阅。",17,MIST,HORIZONTAL_ALIGNMENT_CENTER,1036.)
	elif page==Page.FAIL:
		_panel(Rect2(248,111,784,502),"暂时无法出发","W I N D   /   L E T T E R S")
		_txt(Vector2(263,351),caption,21,PAPER,HORIZONTAL_ALIGNMENT_CENTER,754.)
		_choice(0,"返回")
	if tip_t>0.:
		draw_rect(Rect2(257.,637.,766.,50.),Color("0c2037ee"))
		_txt(Vector2(263.,670.),tip,19,GOLD,HORIZONTAL_ALIGNMENT_CENTER,754.)

func _dict(section:String,key:String)->Dictionary:
	var input:Variant=saved.get_value(section,key,{})
	return input if input is Dictionary else {}
