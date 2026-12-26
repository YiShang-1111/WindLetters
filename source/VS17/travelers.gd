extends Node3D
## Original resident meshes and acting, remapped to six verified R3 anchors.
## The immutable route anchors remain available as entry(i).anchor; the live position
## is always returned separately so the map and the conversation prompt can agree.
var world: Node3D
var city: Node3D
const RESIDENTS := [
	{"id":"watch","name":"奥德","role":"南门巡夜人","xz":Vector2(91.,379.),"yaw":1.12,"size":1.045,
	 "dialogue":["昨夜又在门边捡到一顶帽子。客人穿过石拱就加速，帽子没跟上。","广场在北边。地上走，先看钟楼；想骑扫帚，出了门洞再抬升。"],
	 "repeat":["嗯，这顶帽子我认得。今天可得把它带回去。"]},
	{"id":"pilot","name":"蕾汀","role":"扫帚试飞员","xz":Vector2(75.3,65.9),"yaw":-1.56,"size":.97,
	 "dialogue":["听，刷毛是不是有点响？这把扫帚一兴奋就唱歌。","东街的拱桥有一条大主拱。飞进去前先看准出口，别让屋檐替你刹车。"],
	 "repeat":["我在试着不碰屋檐绕城一圈。你刚才看见我碰了吗？"]},
	{"id":"baker","name":"索芙","role":"晨钟面包房掌柜","xz":Vector2(83.85,83.80),"yaw":-2.45,"size":.955,
	 "dialogue":["试试这块，刚出炉的。面包上这道弯，不是月亮，是风。","每天头一炉都要留一块给信使。她总是跑到南门，才想起自己没吃早饭。"],
	 "repeat":["今天多烤了两个。一个等风来，一个等风停。"]},
	{"id":"atlas_keeper","name":"弥夏","role":"暂歇的送信人","xz":Vector2(162.6301,49.605),"y":17.720,"yaw":1.65,"size":.99,
	 "dialogue":["信送完了，我常来这里借张桌子核对路线。紫穹顶在城东，从空中也认得出来。","靠里那张木桌上有本测风手记，你可以翻翻。"],
	 "repeat":["要是风太大，就把地图先折好再出门。"]},
	{"id":"square_guide","name":"榛叶","role":"广场引路人","xz":Vector2(46.,91.),"y":16.255,"yaw":-.88,"size":1.007,
	 "patrol":Vector2(.33,1.45),"dialogue":["往东是飞行商街，往西能见到水车。两边走起来的感觉完全不同。","如果不赶路，从广场往北顺大石阶走，能看见宫殿越来越近。"],
	 "repeat":["你想认方向，先回头找钟楼。"]},
	{"id":"ferryman","name":"托比","role":"西渠缆工","xz":Vector2(-376.3,24.64),"y":1.280,"yaw":2.26,"size":1.047,
	 "dialogue":["借过一下，我把缆绳收好。上次起大风，绳头在水里打了个结。","要贴水飞就走大石桥中间，小舟系在岸边。往上走，石阶接回工坊街。"],
	 "repeat":["今天水很平。你从天上过去，水里也照得见。"]}
]
const INK:=Color("303245")
const IVORY:=Color("f4e5c8")
const LEATHER:=Color("72473a")
const BOOT:=Color("493843")
const GOLD:=Color("dda85c")
const FLAME:=Color("ffdc89")
const WINE:=Color("9e535a")
const SEA:=Color("316572")
const PEACH:=Color("efbe99")
const HONEY:=Color("bc7849")
const RED:=Color("ce654d")
const DARK:=Color("2d2533")
const MOSS:=Color("406558")
const BLUE:=Color("41516d")
const ICE:=Color("a7c9d7")
const OCHRE:=Color("e8a344")
const COATS:=[BLUE,Color("6c4a71"),Color("a45b49"),SEA,MOSS,Color("466977"),Color("47527c")]
const ACCENTS:=[WINE,Color("d88778"),IVORY,OCHRE,Color("cfab5e"),Color("efdcb5"),ICE]
const HAIR:=[Color("6a473a"),Color("b6442e"),Color("815749"),Color("713e2d"),Color("b58051"),Color("5d5350"),Color("52475c")]
const SKIN:=[Color("dba27f"),Color("f6c29e"),Color("be8868"),Color("e8b08d"),Color("ce976e"),Color("ac745c"),Color("ffcfb2")]

var _folk: Array[Dictionary] = []
var _attention := -1
var _locked := -1
var _focus := Vector3.ZERO
var _recent := 0.0
var _mat: ShaderMaterial
var _iconmat: StandardMaterial3D
var _marker_mesh: ArrayMesh
var _clock := 0.0

func count() -> int:
	return RESIDENTS.size()

func entry(index: int) -> Dictionary:
	if index < 0 or index >= count(): return {}
	var raw: Dictionary = RESIDENTS[index]
	var result := raw.duplicate()
	var lines: Array[String] = []
	var again: Array[String] = []
	lines.assign(raw.dialogue)
	again.assign(raw["repeat"])
	result.dialogue = lines
	result["repeat"] = again
	var p: Vector2 = raw.xz
	var origin := Vector3(p.x,0,p.y)
	if index < _folk.size():
		origin = _folk[index].anchor
		result["position"] = _folk[index].actor.global_position
	else:
		if is_instance_valid(world): origin.y = float(world.height_at(p.x,p.y))
		result["position"] = origin
	result["anchor"] = origin
	return result

func nearest(p: Vector3, max_distance: float=4.0) -> int:
	var best := maxf(max_distance,0.0)
	var who := -1
	for i in _folk.size():
		var actor: Node3D = _folk[i].actor
		var d := actor.global_position.distance_to(p)
		if d <= best:
			best = d
			who = i
	if max_distance <= 6.0:
		_attention = who
		_focus = p
		_recent = .32
	return who

func set_active(index: int) -> void:
	_locked = index if index >= 0 and index < _folk.size() else -1

# Garments and props are drawn into a single indexed mesh for each moving joint.
# No external skeleton, texture, or font is required.
class Tailor:
	var pos := PackedVector3Array()
	var norm := PackedVector3Array()
	var tint := PackedColorArray()
	var tris := PackedInt32Array()
	var offset := Vector3.ZERO
	func _init(pivot: Vector3=Vector3.ZERO):
		offset = pivot
	func sheet(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: Color) -> void:
		var k := pos.size()
		var n := (b-a).cross(d-a).normalized()
		for v:Vector3 in [a,b,c,d]:
			pos.push_back(v-offset)
			norm.push_back(n)
			tint.push_back(paint)
		tris.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	func block(center: Vector3, size: Vector3, paint: Color, rot:=Vector3.ZERO) -> void:
		var base := Basis.from_euler(rot).scaled_local(size*.5)
		for j in 3:
			var normal := base[j]
			var a := base[(j+1)%3]
			var b := base[(j+2)%3]
			var c := center+normal
			sheet(c-a-b,c+a-b,c+a+b,c-a+b,paint)
			c = center-normal
			sheet(c-a-b,c-a+b,c+a+b,c+a-b,paint)
	func band(a:Vector3,b:Vector3,r0:float,r1:float,paint:Color,segments:=9,depth:=1.0) -> void:
		var dir := (b-a).normalized()
		var u := Vector3.RIGHT.slide(dir).normalized()
		if u.length_squared() < .01: u = Vector3.UP.slide(dir).normalized()
		var v := dir.cross(u)
		var start := pos.size()
		var slant := (r0-r1)/maxf(.00001,a.distance_to(b))
		for i in segments:
			var theta := i*TAU/segments
			var section := u*cos(theta)+v*sin(theta)*depth
			var n := (u*cos(theta)+v*sin(theta)/depth+dir*slant).normalized()
			pos.push_back(a+section*r0-offset)
			pos.push_back(b+section*r1-offset)
			norm.push_back(n); norm.push_back(n)
			tint.push_back(paint); tint.push_back(paint)
			var j := start+i*2
			var k := start+((i+1)%segments)*2
			tris.append_array(PackedInt32Array([j,j+1,k,k,j+1,k+1]))
		# Close the ends with fans; avoid repeating an entire cap for zero-radius tips.
		for i in range(1,segments-1):
			var ix := start+2*i
			if r0>.0005: tris.append_array(PackedInt32Array([start,ix,ix+2]))
			if r1>.0005: tris.append_array(PackedInt32Array([start+1,ix+3,ix+1]))
	func skirt(y0:float,y1:float,rx:float,ry:float,c:Color,z:=.0,depth:=.82,steps:=12) -> void:
		band(Vector3(0,y0,z),Vector3(0,y1,z),rx,ry,c,steps,depth)
	func rod(a:Vector3,b:Vector3,r:float,paint:Color,n:=6) -> void:
		band(a,b,r,r,paint,n)
	func oval(p:Vector3,s:Vector3,c:Color,n:=10,layers:=6) -> void:
		var start := pos.size()
		for row in range(layers+1):
			var t := lerpf(.005,PI-.005,float(row)/layers)
			for j in n:
				var a := TAU*j/n
				var radius := Vector3(sin(t)*cos(a),cos(t),sin(t)*sin(a))
				pos.push_back(p+radius*s-offset)
				norm.push_back((radius/s).normalized())
				tint.push_back(c)
				if row==layers: continue
				var i := start+row*n+j
				var k := start+row*n+(j+1)%n
				tris.append_array(PackedInt32Array([i,i+n,k,k,i+n,k+n]))
	func hoop(p:Vector3,r:float,w:float,paint:Color,seg:=10) -> void:
		for i in seg:
			var a := i*TAU/seg
			var b := (i+1)*TAU/seg
			rod(p+Vector3(cos(a),sin(a),0)*r,p+Vector3(cos(b),sin(b),0)*r,w,paint,5)
	func bake() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = norm
		arrays[Mesh.ARRAY_COLOR] = tint
		arrays[Mesh.ARRAY_INDEX] = tris
		var baked := ArrayMesh.new()
		baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return baked

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
void fragment(){
	vec3 tint = COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	EMISSION = ALBEDO * 0.16;
	ROUGHNESS = 0.96;
}
"""
	_iconmat = StandardMaterial3D.new()
	_iconmat.vertex_color_use_as_albedo = true
	_iconmat.vertex_color_is_srgb = true
	_iconmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_iconmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_iconmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var icon := Tailor.new()
	icon.oval(Vector3.ZERO,Vector3(.136,.096,.017),INK,10,5)
	icon.oval(Vector3(0,0,.009),Vector3(.118,.078,.016),IVORY,10,5)
	icon.band(Vector3(-.044,-.038,0),Vector3(-.094,-.113,0),.045,0.001,IVORY,4,.25)
	for dx: float in [-.048,0,.048]:
		icon.oval(Vector3(dx,0,.03),Vector3(.014,.014,.008),INK,6,4)
	_marker_mesh = icon.bake()
	for id in count():
		_spawn(id)
	_process(0.0)

func _mesh(parent:Node3D, label:String, tailor:Tailor) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.position = tailor.offset
	item.mesh = tailor.bake()
	item.material_override = _mat
	item.visibility_range_end = 155.0
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(item)
	return item

func _floor_at(pos:Vector2,index:int)->float:
	var level := float(world.height_at(pos.x,pos.y)) if is_instance_valid(world) else 0.0
	if RESIDENTS[index].has("y"): level = maxf(level,float(RESIDENTS[index].y))
	if index==0: return level+.051
	if index in [1,2]: return level+.062
	return level+.012

func _spawn(index:int) -> void:
	var data:Dictionary = RESIDENTS[index]
	var at:Vector2 = data.xz
	var anchor := Vector3(at.x,_floor_at(at,index),at.y)
	var fashion := int(data.get("skin",index))
	var person := Node3D.new()
	person.name = "Resident_"+str(data.id)
	add_child(person)
	person.position = anchor
	person.rotation.y = float(data.yaw) + PI
	person.scale = Vector3.ONE*float(data.size)
	var body := Tailor.new(Vector3(0,.865,0))
	_outfit(body,fashion)
	var trunk := _mesh(person,"Coat",body)
	var face := Tailor.new(Vector3(0,1.345,0))
	_portrait(face,fashion)
	var head := _mesh(trunk,"Hat",face)
	head.position -= body.offset
	var arms:Array[Node3D] = []
	var legs:Array[Node3D] = []
	for hand:float in [-1.,1.]:
		var sleeve := Tailor.new(Vector3(hand*.165,1.276,0))
		_arm(sleeve,fashion,hand)
		var arm := _mesh(trunk,"Left" if hand<0 else "Right",sleeve)
		arm.position -= body.offset
		arms.append(arm)
		var trouser := Tailor.new(Vector3(hand*.091,.868,0))
		_boot(trouser,fashion,hand)
		legs.append(_mesh(person,"BootL" if hand<0 else "BootR",trouser))
	var bubble := MeshInstance3D.new()
	bubble.name = "Conversation"
	bubble.mesh = _marker_mesh
	bubble.visibility_range_end = 34.
	bubble.material_override = _iconmat
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	person.add_child(bubble)
	_folk.append({"actor":person,"anchor":anchor,"head":head,"body":trunk,"arms":arms,"legs":legs,
		"marker":bubble,"time":0.0,"heading":float(data.yaw)+PI,"turn":0.0})

func _outfit(m:Tailor,i:int)->void:
	var cloth:Color=COATS[i]
	var accent:Color=ACCENTS[i]
	var stout:=1.12 if i in [2,5] else 1.0
	m.skirt(.824,1.009,.159*stout,.117*stout,cloth)
	m.skirt(.989,1.263,.119*stout,.184*stout,cloth)
	m.skirt(1.26,1.333,.183*stout,.067,cloth)
	m.skirt(1.312,1.396,.051,.048,SKIN[i])
	m.skirt(.952,1.008,.148*stout,.137*stout,LEATHER)
	m.block(Vector3(0,.98,-.123*stout),Vector3(.068,.044,.014),GOLD)
	m.skirt(1.3,1.35,.113,.076,accent)
	for k in 4:
		m.oval(Vector3(0,1.226-.058*k,-(.146-.012*k)*stout),Vector3(.009,.009,.005),GOLD,6,4)
	match i:
		0:
			m.skirt(.683,.905,.226,.162,BLUE)
			m.skirt(.69,.706,.228,.224,GOLD)
			for side:float in [-1.,1.]:
				m.oval(Vector3(.163*side,1.29,0),Vector3(.083,.033,.094),GOLD,10,5)
				m.rod(Vector3(side*.125,1.30,-.113),Vector3(side*.044,1.02,-.117),.008,IVORY)
			m.rod(Vector3(-.14,1.264,.08),Vector3(.133,.949,.133),.025,LEATHER)
		1:
			m.skirt(.834,.97,.188,.14,cloth)
			m.skirt(1.238,1.336,.221,.088,accent)
			m.sheet(Vector3(-.165,1.308,.121),Vector3(.164,1.308,.121),Vector3(.259,.963,.672),Vector3(-.217,.952,.731),cloth)
			m.sheet(Vector3(-.217,.952,.731),Vector3(.259,.963,.672),Vector3(.261,.944,.703),Vector3(-.221,.932,.76),accent)
			m.rod(Vector3(0,1.01,-.843),Vector3(0,.79,.49),.019,LEATHER,9)
			m.oval(Vector3(0,.852,.12),Vector3(.14,.032,.118),LEATHER)
			m.band(Vector3(0,.784,.435),Vector3(0,.823,.944),.041,.106,HONEY)
			for k in 9:
				var d := Vector3(cos(k*TAU/9),sin(k*TAU/9),0)
				m.band(Vector3(0,.795,.559)+d*.054,Vector3(0,.854,.991+sin(k)*.066)+d*.107,.036,.007,GOLD if k%2==0 else HONEY,5)
			m.rod(Vector3(0,.794,.536),Vector3(0,.796,.602),.089,WINE,12)
			m.rod(Vector3(0,.796,.606),Vector3(0,.797,.629),.096,GOLD,12)
		2:
			m.skirt(.197,.971,.267,.161,cloth)
			m.skirt(.215,.234,.271,.267,IVORY)
			m.sheet(Vector3(-.13,.987,-.142),Vector3(.13,.987,-.142),Vector3(.188,.316,-.222),Vector3(-.188,.316,-.222),IVORY)
			m.block(Vector3(0,1.118,-.157),Vector3(.174,.247,.018),IVORY)
			for side:float in [-1.,1.]:
				m.rod(Vector3(.079*side,1.177,-.155),Vector3(side*.122,1.302,-.108),.016,IVORY)
			for z:float in [.374,.412]:
				m.block(Vector3(0,z,-.222),Vector3(.365,.012,.012),WINE)
			m.oval(Vector3(0,.963,.165),Vector3(.157,.055,.039),IVORY,12)
		3:
			m.skirt(.693,.937,.213,.148,SEA)
			m.skirt(.694,.705,.215,.211,GOLD)
			m.rod(Vector3(.144,1.301,-.092),Vector3(-.161,.938,-.123),.022,LEATHER,6)
			m.block(Vector3(-.18,.875,.041),Vector3(.124,.205,.212),LEATHER)
			m.block(Vector3(-.19,.928,.043),Vector3(.122,.099,.235),HONEY)
			m.block(Vector3(-.255,.889,.038),Vector3(.015,.041,.028),GOLD)
			m.oval(Vector3(0,1.301,-.078),Vector3(.154,.056,.091),OCHRE)
			m.sheet(Vector3(.029,1.32,.067),Vector3(.107,1.323,.067),Vector3(.207,1.106,.363),Vector3(.145,1.072,.365),OCHRE)
		4:
			m.skirt(.601,.972,.239,.148,Color("795944"))
			m.skirt(1.16,1.35,.24,.128,MOSS)
			m.skirt(1.155,1.18,.244,.232,accent)
			m.block(Vector3(0,1.053,.179),Vector3(.276,.331,.145),LEATHER)
			m.rod(Vector3(-.202,1.24,.203),Vector3(.202,1.24,.203),.071,accent,11)
			for s:float in [-1.,1.]:
				m.rod(Vector3(.111*s-.012,1.241,.203),Vector3(.111*s+.012,1.241,.203),.078,LEATHER,10)
			m.oval(Vector3(0,1.227,-.186),Vector3(.023,.049,.014),GOLD)
		5:
			m.skirt(1.006,1.268,.143,.215,IVORY)
			for j in 5:
				m.skirt(1.02+.049*j,1.042+.049*j,.15+.0134*j,.156+.0134*j,SEA)
			m.skirt(1.27,1.327,.219,.137,WINE)
			for s:float in [-1.,1.]:
				m.rod(Vector3(s*.143,1.29,-.107),Vector3(s*.095,.985,-.136),.018,HONEY)
		6:
			m.skirt(.411,.984,.241,.14,cloth)
			m.skirt(.413,.467,.246,.24,IVORY)
			m.oval(Vector3(0,1.283,.012),Vector3(.216,.076,.191),IVORY)
			m.oval(Vector3(0,1.323,.009),Vector3(.183,.05,.141),ICE)
			for j in 4:
				m.block(Vector3(0,1.19-j*.094,-.151+j*.007),Vector3(.1,.017,.02),GOLD)
			m.rod(Vector3(0,1.095,.136),Vector3(.126,1.062,.41),.032,ICE)
			m.oval(Vector3(.134,1.061,.43),Vector3(.032,.032,.036),IVORY)

func _portrait(m:Tailor,i:int)->void:
	var hair: Color = HAIR[i]
	var skin: Color = SKIN[i]
	m.oval(Vector3(0,1.465,-.015),Vector3(.098,.126,.102),skin,12,8)
	m.oval(Vector3(0,1.493,.032),Vector3(.114,.129,.107),hair,13,7)
	for s:float in [-1.,1.]:
		m.oval(Vector3(s*.089,1.475,-.024),Vector3(.022,.071,.061),hair,8,5)
		m.oval(Vector3(s*.039,1.451,-.108),Vector3(.0055,.009,.0046),DARK,6,4)
	for j in 4:
		var x := -.079+j*.052
		m.band(Vector3(x,1.553,-.069),Vector3(x+.015,1.495-.01*cos(j),-.108),.036,.003,hair,7)
	match i:
		0,3:
			var a:Color = WINE if i==0 else RED
			m.skirt(1.508,1.563,.12,.126,INK,.0,1.02)
			m.skirt(1.558,1.626,.115,.143,a,.0,.98)
			m.skirt(1.625,1.633,.144,.091,a,.0,.98)
			m.oval(Vector3(0,1.519,-.083),Vector3(.129,.014,.093),INK)
			m.oval(Vector3(0,1.569,-.122),Vector3(.02,.022,.008),GOLD,7)
			if i==3:
				m.oval(Vector3(0,1.388,.105),Vector3(.082,.096,.073),hair)
				m.rod(Vector3(.089,1.586,-.097),Vector3(.178,1.72,-.028),.011,IVORY)
		1:
			m.band(Vector3(0,1.534,0),Vector3(0,1.545,0),.254,.25,INK,16,.94)
			m.band(Vector3(0,1.545,0),Vector3(-.021,1.68,.012),.124,.078,COATS[i],13)
			m.band(Vector3(-.021,1.68,.012),Vector3(-.167,1.735,.056),.078,.001,COATS[i],13)
			m.skirt(1.551,1.581,.128,.118,ACCENTS[i],0,.98)
			m.band(Vector3(.003,1.493,.086),Vector3(.014,1.237,.357),.07,.036,hair)
			m.band(Vector3(.012,1.237,.357),Vector3(.02,1.229,.51),.036,.002,hair)
		2:
			m.oval(Vector3(0,1.571,.018),Vector3(.136,.093,.142),IVORY,12)
			for k in 6:
				m.oval(Vector3(.084*sin(k*PI/3),1.626,.018+.078*cos(k*PI/3)),Vector3(.061,.061,.055),IVORY,8,5)
			m.skirt(1.506,1.554,.118,.13,WINE,0,.98)
			m.oval(Vector3(-.089,1.55,.099),Vector3(.073,.049,.032),WINE)
		4:
			m.band(Vector3(0,1.377,.043),Vector3(0,1.57,.045),.149,.122,MOSS,13,.81)
			m.band(Vector3(0,1.564,.038),Vector3(0,1.604,.181),.124,.003,MOSS,12)
			m.oval(Vector3(0,1.542,-.053),Vector3(.133,.037,.094),MOSS)
			m.rod(Vector3(-.123,1.538,0),Vector3(-.19,1.685,.014),.013,ACCENTS[i])
		5:
			m.oval(Vector3(0,1.536,.02),Vector3(.123,.115,.126),OCHRE)
			m.skirt(1.495,1.552,.132,.137,HONEY,.0,1.0)
			m.oval(Vector3(0,1.39,-.064),Vector3(.091,.074,.069),hair,10)
		6:
			m.oval(Vector3(0,1.56,.009),Vector3(.141,.116,.148),COATS[i],11)
			m.skirt(1.508,1.563,.143,.148,IVORY,0,1.0)
			m.oval(Vector3(0,1.685,.018),Vector3(.044,.048,.048),ICE,8)
			for s:float in [-1.,1.]:
				m.band(Vector3(s*.104,1.539,.024),Vector3(s*.12,1.373,.052),.041,.032,IVORY)
				m.oval(Vector3(s*.129,1.364,.055),Vector3(.036,.035,.037),ICE,8,5)

func _arm(m:Tailor,i:int,s:float)->void:
	var sleeve:Color = COATS[i]
	var a := Vector3(s*.17,1.265,0)
	var b := Vector3(s*.215,1.035,-.003)
	var c := Vector3(s*.235,.805,-.075)
	var bent := false
	if i == 1:
		b = Vector3(s*.189,1.033,-.094)
		c = Vector3(s*.038,.897,-.402+.055*s)
		bent = true
	elif i == 2 or (s>0 and i in [0,3,4,5,6]):
		b = Vector3(s*.21,1.027,-.011)
		c = Vector3(s*.173,1.008,-.264)
		bent = true
		if i==3: c=Vector3(.153,1.129,-.229)
		if i==6:
			b=Vector3(.245,1.204,-.164)
			c=Vector3(.083,1.428,-.208)
	elif i==5: c=Vector3(-.246,.831,-.173)
	var tip := c+(c-b).normalized()*.036
	m.oval(a,Vector3(.067,.062,.076),sleeve,9,5)
	m.band(a,b,.07,.055,sleeve,9)
	m.oval(b,Vector3.ONE*.056,sleeve,7,4)
	var fringe := c.lerp(b,.21)
	m.band(b,fringe,.053,.068,sleeve,9)
	m.band(fringe,c,.069,.071,ACCENTS[i],9)
	m.oval(tip,Vector3(.035,.048,.036),SKIN[i] if i in [2,3,5] else LEATHER,8,5)
	if not bent: return
	if i==2:
		if s<0: return
		# Wooden paddle and three hand-scored loaves.
		m.block(Vector3(0,1.069,-.312),Vector3(.461,.026,.213),HONEY)
		for j in 3:
			var loaf:=Vector3((j-1)*.144,1.12,-.305)
			m.oval(loaf,Vector3(.064,.053,.093),OCHRE,9,6)
			for k in [-1.,1.]:
				m.rod(loaf+Vector3(-.032,.046,k*.035),loaf+Vector3(.032,.046,k*.029),.007,IVORY,5)
		return
	if s < 0: return
	match i:
		0:
			var lamp:=tip+Vector3(0,-.18,-.011)
			m.rod(tip,lamp,.009,INK)
			m.band(lamp-Vector3.UP*.083,lamp+Vector3.UP*.085,.069,.066,FLAME,6)
			m.band(lamp+Vector3.UP*.085,lamp+Vector3.UP*.148,.101,.027,BLUE,6)
			m.rod(lamp-Vector3.UP*.104,lamp-Vector3.UP*.082,.081,INK,6)
			for q:float in [-1.,1.]:
				m.rod(lamp+Vector3(q*.068,-.091,0),lamp+Vector3(q*.065,.093,0),.008,LEATHER)
		3:
			var page := tip+Vector3(-.032,.036,-.038)
			m.block(page,Vector3(.181,.118,.012),IVORY)
			for q:float in [-1.,1.]:
				m.rod(page+Vector3(q*.09,.056,-.006),page+Vector3(0,-.013,-.006),.003,METAL_TONE)
			m.oval(page+Vector3(0,-.01,-.009),Vector3(.018,.018,.006),WINE,7,5)
		4:
			var stick:=Vector3(.055,0,0)+tip
			m.rod(stick+Vector3(.002,-.986,.0),stick+Vector3(0,.647,0),.019,LEATHER)
			m.hoop(stick+Vector3(0,.683,0),.077,.012,GOLD,9)
			m.oval(stick+Vector3(0,.683,0),Vector3(.028,.036,.028),ICE,8,4)
		5:
			for j in 3:
				m.hoop(tip+Vector3(.018,-.12,-.02*j),.129,.014,Color("e4b574"),12)
			m.rod(tip-Vector3.UP*.11,tip-Vector3.UP*.353,.01,IVORY)
		6:
			var tube:=Vector3(.052,1.456,-.16)
			m.band(tube,tube+Vector3(.055,.065,-.356),.028,.045,LEATHER,10)
			for t:float in [0.,.37,.86,1.]:
				var p:=tube+Vector3(.055,.065,-.356)*t
				m.rod(p,p+Vector3(0,.003,-.018),.035+t*.017,GOLD,10)
			m.oval(tube+Vector3(.055,.069,-.38),Vector3(.043,.043,.011),SEA)
const METAL_TONE := Color("bd835e")

func _boot(m:Tailor,i:int,s:float)->void:
	var hip := Vector3(.091*s,.867,0)
	var knee := Vector3(.097*s,.471,-.012)
	var ankle := Vector3(.102*s,.092,.009)
	var cloth:Color = BOOT if i in [0,2,3,4] else INK
	if i==1:
		knee = Vector3(.16*s,.704,-.31+.04*s)
		ankle = knee+Vector3(0,-.351,.121)
	m.band(hip,knee,.081,.047,cloth,9)
	m.oval(knee,Vector3(.048,.051,.049),cloth,8,4)
	m.band(knee,ankle,.051,.034,cloth,9)
	var shaft := ankle.lerp(knee,.68)
	m.band(ankle,shaft,.044,.068,LEATHER,9)
	m.band(shaft,shaft.lerp(knee,.24),.07,.073,IVORY if i==6 else HONEY,9)
	m.oval(ankle+Vector3(0,-.032,-.046),Vector3(.059,.051,.105),LEATHER,9,6)
	m.oval(ankle+Vector3(0,-.069,-.043),Vector3(.058,.02,.11),DARK,9,5)

func _process(delta:float)->void:
	_clock += delta
	_recent = maxf(0,_recent-delta)
	for i in _folk.size():
		var state:Dictionary = _folk[i]
		var actor:Node3D = state.actor
		var active := i==_locked or (i==_attention and _recent>0.)
		var base:Vector3 = state.anchor
		var t:float = state.time
		if not active:
			t += delta
			state.time=t
		var heading:float = state.heading
		var step:=0.
		var h:=0.
		var wave:=sin(_clock*1.84+i*1.713)
		var lift:=sin(_clock*2.58+i)
		if i==0:
			var u:=sin(t*.49)
			base.z+=2.35*u
			base.y=_floor_at(Vector2(base.x,base.z),i)
			heading=PI if cos(t*.49)>.0 else .0
			step=sin(5.68*t)*smoothstep(.01,.39,absf(cos(t*.49)))*.43
		elif i==1:
			base.x+=2.25*sin(t*.425)
			base.z+=.66*cos(t*.425)
			base.y=_floor_at(Vector2(base.x,base.z),i)
			heading=atan2(-cos(t*.425),.293*sin(t*.425))
			h=.38+.19*(.5+.5*wave)
		elif RESIDENTS[i].has("patrol"):
			var route: Vector2 = RESIDENTS[i].patrol
			var wavepos := sin(t*.34)
			base.x += route.x*wavepos
			base.z += route.y*wavepos
			base.y = _floor_at(Vector2(base.x,base.z),i)
			heading = atan2(-route.x,-route.y) + (PI if cos(t*.34)<0. else 0.)
			step = sin(5.6*t)*absf(cos(t*.34))*.30
		else:
			heading+=.073*sin(t*.62)
		if active:
			var toward:=_focus-actor.global_position
			if toward.length_squared()>.037: heading=atan2(-toward.x,-toward.z)
			step=0.
		actor.rotation.y=lerp_angle(actor.rotation.y,heading,1.-exp(-delta*5.2))
		actor.position=base+Vector3.UP*h
		var body:Node3D=state.body
		body.position.y=.865+.01*wave+.016*absf(step)
		body.rotation.x=(-.089 if i==1 else 0.)+.018*lift
		body.rotation.z=.015*wave
		var head:Node3D=state.head
		head.rotation.y=.15*sin(t*.92+.7*i) if not active else 0.
		head.rotation.x=(.15 if i==6 else 0.)+.042*wave
		state.legs[0].rotation.x=-step
		state.legs[1].rotation.x=step
		state.arms[0].rotation.x=step+.04*wave
		state.arms[1].rotation.x=-step*.54+.06*lift
		match i:
			1: state.arms[1].rotation.x=.02*wave
			2:
				state.arms[0].rotation.x=.08*wave+.038
				state.arms[1].rotation.x=.08*wave+.038
			3: state.arms[1].rotation.x=.111*wave+(.31 if active else .01)
			4: state.arms[1].rotation.x=.021*wave
			5: state.arms[1].rotation.x=.26*wave
			6:
				state.arms[1].rotation.x=.06*wave+(-.51 if active else .0)
				head.rotation.y=.036*wave
		var icon:MeshInstance3D=state.marker
		icon.position.y=2.02+.051*lift
		icon.visible=i!=_locked
		icon.scale=Vector3.ONE*(1.23 if active else 1.)
