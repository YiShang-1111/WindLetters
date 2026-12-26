extends Control
var game: Node3D
var limits: Array
var face: Font
var backdrop: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = load("res://assets/v8_ui.otf") as Font
	if not face: face = ThemeDB.fallback_font
	backdrop = StyleBoxFlat.new()
	backdrop.bg_color = Color(.04,.09,.14,.86)
	backdrop.border_color = Color(.65,.80,.82,.28)
	backdrop.set_border_width_all(1)
	backdrop.set_corner_radius_all(12)

func _draw() -> void:
	if not is_instance_valid(game): return
	var sel := int(game.boost_gear)
	var active := bool(game.boost_held)
	var flight_speed: float = game.planar.length()
	var pale := Color("e7f2ef")
	var mint := Color("94d9cd")
	var gold := Color("f2cc85")
	var ink := Color("162e33")
	var edge := Color(.25,.43,.49,.68)
	var tint := gold if active else mint
	draw_style_box(backdrop,Rect2(0.,0.,258.,60.))
	draw_string(face,Vector2(13,20),"Q  切档",HORIZONTAL_ALIGNMENT_LEFT,-1,14,pale)
	var state := "加速" if active else "巡航"
	draw_string(face,Vector2(135,20),"%s   %.1f m/s" % [state,flight_speed],HORIZONTAL_ALIGNMENT_LEFT,112,14,tint)
	for j in 3:
		var tile := Rect2(12.+j*79.,30.,75.,23.)
		var paint := (tint if j==sel else edge)
		draw_rect(tile,paint,true)
		draw_string(face,tile.position+Vector2(8.,16.),"%d档  %d" % [j+1,int(limits[j])],HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink if j==sel else pale)
