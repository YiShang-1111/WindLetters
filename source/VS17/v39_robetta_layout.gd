extends RefCounted
const R312_NAMES := preload("res://r312_names.gd")
## City frame. X is east, negative Z is north, heights in metres.
const CORE:=Vector2(-942.,118.)
const SHORE:=9.0
const WATER:=2.8
const LIMIT:=Vector4(279.,304.,-302.,267.)

static func rect(x:float,z:float)->float:
	return pow(pow(absf(x)/279.,4.0)+pow(absf(z+16.)/290.,4.0),.25)

static func height(x:float,z:float,original:float)->float:
	var rim:=rect(x,z)
	var p:=1.-smoothstep(.93,1.14,rim)
	var south:=smoothstep(177.,108.,z)
	var upper:=smoothstep(-22.,-67.,z)
	var summit:=smoothstep(-103.,-154.,z)
	var h:=9.+31.*south+38.*upper+42.*summit
	# West bench must meet the harbor gates, docks and footbridges.
	var basin:=smoothstep(-89.,-113.,x)*smoothstep(-127.,-101.,z)
	h=lerpf(h,9.,basin)
	# A full-depth chalk shelf replaces tall isolated house plinths
	# on the west edge. Its rising terraces preserve the canal head.
	var shoulder:=smoothstep(-117.,-152.,x)*smoothstep(-100.,-132.,z)
	var steps:=9.+30.*smoothstep(-106.,-140.,z)+41.*smoothstep(-166.,-196.,z)+40.*smoothstep(-200.,-236.,z)
	h=lerpf(h,steps,shoulder)
	var canal:=1.-smoothstep(10.6,14.0,absf(x+158.))
	canal*=smoothstep(-112.,-101.,z)*(1.-smoothstep(235.,266.,z))
	h=lerpf(h,-2.1,canal)
	var outside:=smoothstep(217.,232.,z)*(1.-smoothstep(277.,299.,z))
	var flare:=smoothstep(219.,282.,z)
	var mouth:=1.-smoothstep(10.6+flare*18.9,14.2+flare*23.,absf(x+158.+flare*11.))
	h=lerpf(h,-3.1-flare*3.7,outside*mouth)
	p=maxf(p,outside*mouth)

	# Low peninsula passes into the sea; a gently climbing dry causeway
	# links the southern gate with the old inland travel world.
	var c:=smoothstep(-14.,9.,x)*smoothstep(254.,288.,z)*(1.-smoothstep(329.,376.,z))
	c*=1.-smoothstep(28.,57.,absf(x-(z-240.)*1.40))
	h=lerpf(h,12.+(z-270.)*.085,c)
	p=maxf(p,c)
	# North only: two asymmetric shoulders and a saddle behind the palace.
	var back:=smoothstep(-267.,-357.,z)
	var n:=Vector2((x+127.)/139.,(z+381.)/116.)
	var e:=Vector2((x-141.)/147.,(z+419.)/135.)
	var crags:=6.2*sin(x*.093+z*.036)+4.1*cos(x*.17-z*.082)
	var summit_w:=194.*exp(-n.length_squared()*1.09)
	var summit_e:=233.*exp(-e.length_squared()*1.21)
	var saddle:=19.*exp(-pow(x/205.,2.)-pow((z+382.)/105.,2.))
	var hang:=maxf(summit_w,summit_e)+saddle+crags+34.
	var lip:=1.-smoothstep(.49,1.0,Vector2(x/325.,(z+389.)/164.).length())
	return lerpf(lerpf(original,h,p),hang,lip*back*.98)

static func name_for(x:float,z:float)->String:
	if rect(x,z)>1.02:return ""
	return R312_NAMES.COUNTRY
