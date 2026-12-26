extends "res://v16_game.gd"

const CLOSET:=preload("res://v20_wardrobe.gd")
const UI_FONT_PATH:="res://assets/TypeSans.otf"
var wardrobe:=CLOSET.new()
var wardrobe_open:=false
var wardrobe_layer:CanvasLayer
var wardrobe_status:Label
var wardrobe_choices:Array[Button]=[]

func _ready() -> void:
	super._ready()
	wardrobe.name="Private wardrobe"
	add_child(wardrobe)
	_wardrobe_ui()
	if wardrobe.read_preference()==1:
		wardrobe.select(1,avatar,false)

func _physics_process(dt:float) -> void:
	super._physics_process(dt)
	if is_instance_valid(wardrobe) and wardrobe.loaded:
		wardrobe.apply_pose(avatar)

func _can_walk() -> bool:
	return not wardrobe_open and super._can_walk()

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if wardrobe_open:
			if k==KEY_ESCAPE or k==KEY_K: _close_wardrobe()
			elif k in [KEY_1,KEY_KP_1]: _pick_outfit(0)
			elif k in [KEY_2,KEY_KP_2]: _pick_outfit(1)
			get_viewport().set_input_as_handled()
			return
		if k==KEY_X and wardrobe.chosen==1 and super._can_walk():
			_notify("泳装游戏版没有表情键；原造型仍可切换表情")
			get_viewport().set_input_as_handled()
			return
		if k==KEY_K and super._can_walk():
			_open_wardrobe()
			get_viewport().set_input_as_handled()
			return
	if wardrobe_open:
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func _open_wardrobe() -> void:
	if flying:
		_notify("先在陆地降落，再打开衣橱")
		return
	wardrobe_open=true
	wardrobe_layer.show()
	wardrobe_status.text="当前  ·  "+_outfit_name(wardrobe.chosen)
	for i in wardrobe_choices.size():
		wardrobe_choices[i].button_pressed=i==wardrobe.chosen
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _close_wardrobe() -> void:
	wardrobe_open=false
	wardrobe_layer.hide()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if super._can_walk() else Input.MOUSE_MODE_VISIBLE

func _pick_outfit(index:int) -> void:
	if not wardrobe.select(index,avatar):
		wardrobe_status.text="这个版本无法载入泳装，原造型保留。"
		for i in wardrobe_choices.size():
			wardrobe_choices[i].button_pressed=i==wardrobe.chosen
		return
	_close_wardrobe()
	_notify("已换上「"+_outfit_name(index)+"」" if wardrobe.saved_error==OK else "已换装，但没能保存选择")

func _outfit_name(index:int) -> String:
	return "伊蕾娜泳装" if index==1 else "灰之魔女"

func _wardrobe_ui() -> void:
	wardrobe_layer=CanvasLayer.new()
	wardrobe_layer.name="Wardrobe · K"
	wardrobe_layer.layer=12
	add_child(wardrobe_layer)
	var card:=PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	card.offset_left=-382.
	card.offset_right=-30.
	card.offset_top=-177.
	card.offset_bottom=177.
	var pad:=StyleBoxFlat.new()
	pad.bg_color=Color(.041,.088,.117,.96)
	pad.border_color=Color("7b918d")
	pad.set_border_width_all(1)
	pad.set_corner_radius_all(13)
	pad.content_margin_left=22.
	pad.content_margin_right=22.
	pad.content_margin_top=18.
	pad.content_margin_bottom=18.
	card.add_theme_stylebox_override("panel",pad)
	wardrobe_layer.add_child(card)
	var layout:=VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	card.add_child(layout)
	var font:=load(UI_FONT_PATH) as Font
	var head:=Label.new()
	head.text="旅行衣橱"
	head.add_theme_font_override("font",font)
	head.add_theme_font_size_override("font_size",26)
	head.add_theme_color_override("font_color",Color("f1e3c6"))
	layout.add_child(head)
	wardrobe_status=Label.new()
	wardrobe_status.add_theme_font_override("font",font)
	wardrobe_status.add_theme_font_size_override("font_size",14)
	wardrobe_status.add_theme_color_override("font_color",Color("a9c7c9"))
	layout.add_child(wardrobe_status)
	for i in 2:
		var button:=Button.new()
		button.text="  "+str(i+1)+"    "+_outfit_name(i)
		button.custom_minimum_size=Vector2(268.,45.)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode=true
		button.focus_mode=Control.FOCUS_NONE
		button.add_theme_font_override("font",font)
		button.add_theme_font_size_override("font_size",18)
		button.add_theme_color_override("font_pressed_color",Color("ffe1a1"))
		button.pressed.connect(_pick_outfit.bind(i))
		layout.add_child(button)
		wardrobe_choices.append(button)
	var tip:=Label.new()
	tip.text="鼠标或 1 / 2  换装   ·   K / Esc  关闭"
	tip.add_theme_font_override("font",font)
	tip.add_theme_font_size_override("font_size",13)
	tip.add_theme_color_override("font_color",Color("a9c7c9"))
	layout.add_child(tip)
	wardrobe_layer.hide()
