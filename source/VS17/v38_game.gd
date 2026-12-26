extends "res://v37_game.gd"
## Reuses the established note panel but does not alter the older notes.
var wall_last:=0
var wall_reads:=[0,0,0]
var wall_open:=0

func _wall_near()->int:
	if flying or inspection or not _can_walk():return 0
	if absf(pos.y-v7_ground(pos.x,pos.z,pos.y))>.30:return 0
	if absf(pos.z+491.)<2.75:
		if pos.x>952.90 and pos.x<954.88:return 1
		if pos.x>959.12 and pos.x<961.10:return 2
	if absf(pos.x-957.)<2.63 and pos.z> -511.75 and pos.z< -508.9:return 3
	return 0

func _show_wall(site:int)->void:
	wall_open=site
	wall_reads[site-1]+=1
	truth_panel.show()
	truth_heading.text=["","旧墙西侧 · 官署旧铭","旧墙东侧 · 后来的刻痕","缺口 · 留给下一位旅人"][site]
	truth_body.text=[
		"",
		"褪了色的刻字夸赞西侧的风和麦田。旁边那道更浅的刻痕没有署名：你们那里，也听得见同一阵风吧？",
		"有人在朝东的一面刻了村庄和鸟。靠近地面的新字很浅：从墙头看下去，两边的炊烟原来都是一个颜色。",
		"这里曾经没有路。现在从缺口穿过去只要几步。两面墙上的字还能读，不用先决定站在哪一边。"][site]
	truth_foot.text="E / Esc  合上"

func truth_is_open()->bool:
	return wall_open>0 or super.truth_is_open()

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if wall_open>0 and event.physical_keycode in [KEY_E,KEY_ESCAPE]:
			wall_open=0
			_close_slate()
			get_viewport().set_input_as_handled()
			return
		if wall_open==0 and truth_place==0 and event.physical_keycode==KEY_E:
			var near:=_wall_near()
			if near>0:
				_show_wall(near)
				get_viewport().set_input_as_handled()
				return
	super._unhandled_input(event)

func _physics_process(dt:float)->void:
	super._physics_process(dt)
	if not started or not is_instance_valid(truth_panel):return
	var near:=_wall_near()
	if wall_open>0 and wall_open!=near:
		wall_open=0
		_close_slate()
	if near!=wall_last:
		wall_last=near
		if near>0:_notify(["","旧墙西侧 · E 读刻字","旧墙东侧 · E 读刻字","旧墙缺口 · E 看旅人留言"][near])
