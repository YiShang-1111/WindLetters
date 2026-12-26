extends "res://v36_game.gd"
## Optional local writing, isolated from equipment, dialogue and save data.
var truth_panel:PanelContainer
var truth_heading:Label
var truth_body:Label
var truth_foot:Label
var truth_place:=0
var truth_last:=0
var truth_opened:=[0,0,0]
var truth_replies:=0

func _ready()->void:
	super._ready()
	var layer:=CanvasLayer.new()
	layer.name="Truthful Country · Slate"
	layer.layer=12
	add_child(layer)
	truth_panel=PanelContainer.new()
	layer.add_child(truth_panel)
	truth_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	truth_panel.offset_left=-257.
	truth_panel.offset_right=257.
	truth_panel.offset_top=-222.
	truth_panel.offset_bottom=-62.
	truth_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color(.089,.131,.143,.963)
	skin.border_color=Color("ADAB90")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(8)
	skin.content_margin_left=19.
	skin.content_margin_right=19.
	skin.content_margin_top=13.
	skin.content_margin_bottom=13.
	truth_panel.add_theme_stylebox_override("panel",skin)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",9)
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	truth_panel.add_child(stack)
	truth_heading=_slate_text(21,Color("e4cf9e"))
	truth_body=_slate_text(16,Color("f3ebdb"))
	truth_foot=_slate_text(13,Color("c7d3c5"))
	stack.add_child(truth_heading)
	stack.add_child(truth_body)
	stack.add_child(truth_foot)
	truth_panel.hide()

func _slate_text(size:int,color:Color)->Label:
	var label:=Label.new()
	label.add_theme_font_override("font",load("res://assets/TypeSans.otf"))
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return label

func _near_slate()->int:
	if flying or inspection or not _can_walk():return 0
	if absf(pos.y-v7_ground(pos.x,pos.z,pos.y))>.30:return 0
	if pos.x>928.0 and pos.x<932.8 and absf(pos.z+250.)<4.4:return 1
	if pos.x>939.15 and pos.x<942.0 and absf(pos.z+271.76)<3.4:return 2
	if pos.x>939.30 and pos.x<943.08 and absf(pos.z+306.)<3.9:return 3
	return 0

func _refresh_slate(site:int,question:int)->void:
	truth_place=site
	truth_panel.show()
	truth_heading.text=["", "南门 · 入城板", "无声集市 · 摊主的写字板", "写字庭 · 桌上的纸"][site]
	match site:
		1:
			truth_body.text="写字板：进了这道门，谁都说不出假话。说不出口的事，也不一定非要说。进城后，可以在集市借纸。"
		2:
			match question:
				1: truth_body.text="你写：为什么不吆喝？\n摊主写：不吆喝，就不用夸大卖不出去的东西。日子反而轻松一点。"
				2: truth_body.text="你写：哪里能坐下来写信？\n摊主写：往北穿过连廊。水池在左边，纸墨在右边。"
				_: truth_body.text="摊主把笔轻轻推过来。你可以把想问的话写在板上。"
		3:
			truth_body.text="桌上有人留了半封信：有些话没法当面说。我不确定你会不会想看，所以先写在这里。"
	truth_foot.text="1  为什么不吆喝？     2  哪里能写信？     E / Esc  合上" if site==2 else "E / Esc  合上"

func truth_is_open()->bool:
	return truth_place>0 and is_instance_valid(truth_panel) and truth_panel.visible

func _close_slate()->void:
	truth_place=0
	if is_instance_valid(truth_panel):truth_panel.hide()

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key:Key=event.physical_keycode
		if truth_place>0:
			if key==KEY_ESCAPE or key==KEY_E:
				_close_slate()
				get_viewport().set_input_as_handled()
				return
			if truth_place==2 and key in [KEY_1,KEY_2]:
				truth_replies+=1
				_refresh_slate(2,1 if key==KEY_1 else 2)
				get_viewport().set_input_as_handled()
				return
		elif key==KEY_E:
			var near:=_near_slate()
			if near>0:
				truth_opened[near-1]+=1
				_refresh_slate(near,0)
				get_viewport().set_input_as_handled()
				return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or not is_instance_valid(truth_panel):return
	var near:=_near_slate()
	if truth_place>0 and near!=truth_place:_close_slate()
	if near==truth_last:return
	truth_last=near
	match near:
		1: _notify("诚实者之国 · E 看门房的入城板")
		2: _notify("无声集市 · E 和摊主笔谈")
		3: _notify("写字庭 · E 看桌上留下的信")
