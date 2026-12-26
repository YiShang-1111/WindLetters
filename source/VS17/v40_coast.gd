extends RefCounted
const SPAWN:=Vector2(0.,239.)
const CANAL:=187.
const WALL:=224.
const PALACE_SHIFT:=53.
const INNER:=[65.,92.,120.,148.,168.,207.]

static func ring(radius:float,a:float)->Vector2:
	return Vector2(sin(a)*radius*1.22,cos(a)*radius*.97-12.)

static func radius(x:float,z:float)->float:
	return Vector2(x/1.22,(z+12.)/.97).length()

static func basin(x:float,z:float)->float:
	var r:=radius(x,z)
	var north:=smoothstep(-172.,-143.,z)
	return (1.-smoothstep(7.3,12.2,absf(r-CANAL)))*north

static func height(x:float,z:float,n:float,d:float)->float:
	var r:=radius(x,z)
	var city:=1.-smoothstep(223.,267.,r)
	var high:=smoothstep(-54.,-110.,z)*(1.-smoothstep(112.,149.,absf(x)))
	var shoulder:=smoothstep(-56.,-144.,z)*(1.-smoothstep(187.,229.,absf(x)))
	var h:=7.8+6.5*smoothstep(60.,-42.,z)+9.0*shoulder+47.*high
	var mask:=smoothstep(-235.,-218.,z)*smoothstep(-108.,-131.,z)*(1.-smoothstep(119.,136.,absf(x)))
	h=lerpf(h,70.,mask)
	var canal:=basin(x,z)
	h=lerpf(h,-5.7,canal)
	# A bay separates the city's high north terraces from the distant
	# green headlands. These are new landforms, not the former districts.
	var distance:=Vector2(x,z).length()
	var sw:=Vector2((x+470.)/460.,(z-263.)/467.)
	var east:=Vector2((x-545.)/380.,(z-125.)/470.)
	var nw:=Vector2((x+575.)/476.,(z+582.)/342.)
	var ne:=Vector2((x-648.)/474.,(z+651.)/369.)
	var left:=180.*exp(-nw.length_squared()*1.87)+84.*exp(-pow((x+813.)/394.,2.)-pow((z+758.)/221.,2.))
	var right:=203.*exp(-ne.length_squared()*1.62)+66.*exp(-pow((x-897.)/333.,2.)-pow((z+499.)/196.,2.))
	var outside:=maxf(maxf(76.*exp(-sw.length_squared()*1.57),122.*exp(-east.length_squared()*1.85)),maxf(left,right))-24.
	outside+=(18.*n+7.*d)*smoothstep(.5,32.,outside)+2.2*d
	outside-=22.*smoothstep(-17.,-163.,z)*(1.-smoothstep(125.,309.,absf(x)))*smoothstep(236.,307.,r)
	var mainland:=lerpf(outside,h,city)
	var gate_link:=1.-smoothstep(10.,29.,absf(x))
	gate_link*=smoothstep(176.,220.,z)*(1.-smoothstep(275.,353.,z))
	mainland=lerpf(mainland,7.8+3.*smoothstep(250.,346.,z),gate_link)
	# Keep the harbor throat open through the two lateral mouth sections.
	var mouth:=(1.-smoothstep(8.,16.,absf(absf(x)-201.)))*smoothstep(-132.,-183.,z)*(1.-smoothstep(-264.,-315.,z))
	mainland=lerpf(mainland,-6.8,mouth*.88)
	var shore:=blend_at(x,z,lerpf(mainland,-30.,smoothstep(1240.,1370.,distance)))
	# Falaises du Vent. The two wet shores, the whole playable city and its
	# gateways keep the original grid. Past the farms, draw a long west
	# spine and two separated ridges on the east rather than mirror cones.
	if z>440. and z<1300. and x> -565. and x<640.:
		return _lowlands(x,z,n,d,shore)
	if z>= -275. or absf(x)<=200. or shore<=6.:return shore
	var ring_dist:=Vector2(x/500.,z/410.).length()
	if ring_dist<=1.18:return shore
	var taper:=smoothstep(1.18,1.43,ring_dist)*smoothstep(275.,408.,-z)
	taper*=smoothstep(200.,327.,absf(x))*smoothstep(6.,18.,shore)
	var softened:=maxf(3.,shore-14.25*n-7.7*d)
	var spine:float
	if x<0.:
		var shelf:=Vector2((x+760.)/355.,(z+737.-.29*(x+760.)-12.*n)/126.)
		var spur:=Vector2((x+446.)/138.,(z+655.+.3*(x+452.))/91.)
		spine=.116+.346*exp(-shelf.length_squared())+.102*exp(-spur.length_squared())
	else:
		var point:=Vector2((x-858.)/254.,(z+522.-.26*(x-865.))/141.)
		var cape:=Vector2((x-491.)/224.,(z+797.-.17*(x-483.))/150.)
		spine=.104+.234*exp(-point.length_squared())+.123*exp(-cape.length_squared())
	var pasture:=2.4*sin(.023*x-.014*z+1.63*n)+1.73*sin(.027*z+.037*x+.54*n)
	var terraced:=6.+softened*spine+pasture+1.06*n+.56*d
	return lerpf(shore,clampf(terraced,3.,shore),taper)

const NX:=513
const NZ:=417
static var r3_bytes:PackedFloat32Array=FileAccess.get_file_as_bytes("res://r3_grade.bin").to_float32_array()

static func blend_at(x:float,z:float,default_y:float)->float:
	if absf(x)>=639.9 or absf(z)>=519.9 or r3_bytes.size()!=NX*NZ*2:
		return default_y
	var u:float=(x+640.)/2.5
	var v:float=(z+520.)/2.5
	var i:int=int(u)*2+int(v)*NX*2
	var tx:float=u-floorf(u)
	var tz:float=v-floorf(v)
	var a:float=lerpf(r3_bytes[i],r3_bytes[i+2],tx)
	var b:float=lerpf(r3_bytes[i+NX*2],r3_bytes[i+NX*2+2],tx)
	var f:float=lerpf(lerpf(r3_bytes[i+1],r3_bytes[i+3],tx),lerpf(r3_bytes[i+NX*2+1],r3_bytes[i+NX*2+3],tx),tz)
	return lerpf(default_y,lerpf(a,b,tz),f)


# A low, windward saddle leading to two ridges and a headland. This is
# the actual elevation source used to build the triangle mesh, not a card.
static func _soft_min(a:float,b:float,k:float)->float:
	var h:=maxf(k-absf(a-b),0.)
	return minf(a,b)-h*h*.25/k

static func _lowlands(x:float,z:float,n:float,d:float,shore:float)->float:
	var dx:=absf(x-87.)
	# No changes to the ramp, its landing or channel under the bridge.
	if z<=470. and dx<=11.:return shore
	var away:=smoothstep(470.,580.,z)
	var fringe:=smoothstep(13.,110.,dx)
	var near:=441.+fringe*(17.+6.*sin(.029*x)+6.6*n)+147.*smoothstep(172.,489.,dx)
	var foot:=.314*(z-near)+3.98*(1.-smoothstep(9.,37.,dx))
	# Deep notches and low coves on the two sides; the eventual seaward
	# falloff finishes well before the bounds on every axis.
	# The outer moat still empties between the two existing easterly
	# headlands. A low saddle closes three small drowned hollows west.
	foot+=6.5*(1.-smoothstep(37.,77.,x))*smoothstep(-225.,-102.,x)
	var estuary:=176.+367.*smoothstep(465.,670.,z)+7.7*sin(z*.063)+5.*n
	var a:=551.+32.*sin(.015*z-.55)+32.*sin(.025*z)+17.*n
	var b:=457.+38.*cos(.014*z)+14.*sin(.027*z)+11.*n
	b+=36.*exp(-pow((z-656.)/33.,2.))
	var side:=minf(minf(a,estuary)-x,b+x)-.00108*pow(maxf(0.,z-805.),2.)
	side-=55.*exp(-pow((z-846.)/64.,2.))*smoothstep(130.,330.,x)
	var back:=1191.+32.*sin(.023*x)+34.*sin(.012*x+.93)+12.*n-z
	var edge:=minf(minf(640.-x,x+565.),1300.-z)
	var inlet:=_soft_min(side,back,55.)*.635
	inlet=minf(inlet,minf(foot,1.12*(edge-48.)))
	if inlet<shore-6.:return shore
	var wide:=smoothstep(4.,95.,dx)
	var soft:=maxf(away,wide*smoothstep(452.,505.,z))
	var w:=x+.065*(z-641.)+6.4*n
	var t:=z+8.7*sin(.014*x)+6.1*n
	var y:=7.+smoothstep(463.,744.,z)*10.8+smoothstep(691.,1006.,z)*17.2
	var west:=Vector2((w+124.)/226.,(t-921.+.41*w)/112.)
	var east:=Vector2((w-306.)/167.,(t-1018.-.18*(w-281.))/109.)
	var spur:=Vector2((w+310.)/143.,(t-677.-.37*(w+260.))/145.)
	var hill:=Vector2((w-275.)/129.,(t-626.+.15*(w-212.))/118.)
	var fold:=Vector2((w+51.)/120.,(t-569.+.12*w)/83.)
	var low:=Vector2((w-65.)/89.,(t-712.)/158.)
	var swell:=Vector2((w-63.)/114.,(t-1121.+.31*w)/77.)
	var hills:=82.*exp(-west.length_squared())+99.*exp(-east.length_squared())+42.*exp(-spur.length_squared())
	hills+=27.*exp(-hill.length_squared())+14.*exp(-fold.length_squared())-4.*exp(-low.length_squared())+39.*exp(-swell.length_squared())
	var roll:=3.6*sin(.024*x-.008*z+1.4)+2.35*sin(.031*z+.013*x)+1.02*sin(.047*z-.034*x)
	y+=soft*(hills+roll+2.38*n+.53*d+(11.6*n+2.15*d)*smoothstep(26.,97.,hills))
	var candidate:=_soft_min(y,inlet,6.1)
	var fade:=smoothstep(440.,447.+4.*smoothstep(57.,84.,x),z)
	# Blend only within the existing seabed. Exposed old high land stays
	# above the heath wherever a natural point already projects through.
	return lerpf(shore,-_soft_min(-shore,-candidate,1.61*fringe+.01),fade)
