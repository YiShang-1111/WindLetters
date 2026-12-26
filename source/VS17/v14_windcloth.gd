extends RefCounted
## Passing air on the source model's two textile surfaces only.
## A tiny vertex-ID lookup holds rest coordinates and pinned falloffs. Skin,
## bones, morphs, mesh buffers, expressions and authored textures stay intact.
const MASK_WIDTH := 256
const EFFECT := """
uniform sampler2D cloth_pins : filter_nearest, repeat_disable;
uniform vec3 trailing10=vec3(0.);
uniform vec3 elastic10=vec3(0.);
uniform vec4 air_hem = vec4(0.);
uniform vec3 air_hat = vec3(0.);
uniform vec2 cloth_wind = vec2(0.0);
uniform vec4 cloth_step = vec4(0.0);
uniform float brim_hold = 0.;
uniform vec2 brim_anchor = vec2(0.);
uniform sampler2D fit_rest : filter_nearest, repeat_disable;
uniform vec4 fit_joints[14];
uniform mat4 fit_broom = mat4(1.);
uniform mat4 fit_inv_broom = mat4(1.);
uniform float fit_mount = 0.;
uniform float ground_fabric = 0.;
uniform vec4 skirt_contact = vec4(0.);
uniform vec4 coat_swing = vec4(0.);

vec3 leg_release(vec3 p, vec3 a, vec3 b, float r0, float r1, float lift) {
	vec3 ab=b-a;
	float t=clamp(dot(p-a,ab)/max(dot(ab,ab),.000001),0.,1.);
	vec3 radial=p-a-ab*t;
	float d=length(radial);
	float r=mix(r0,r1,t);
	// A small feather outside the soft contact surface prevents a sharp fold.
	float gap=max(0.,r-d);
	vec3 outwards=radial/ max(d,.001);
	vec3 above=vec3(radial.x*.66,max(.024,radial.y+.048),radial.z*.66);
	vec3 dir=normalize(mix(outwards,normalize(above),lift*smoothstep(.004,.034,gap))+vec3(0.,.0001,0.));
	return dir*gap*(.70+.30*smoothstep(0.,.013,gap));
}

// Pose-space support envelope for the original layered skirt. Radial
// support rather than point repulsion keeps the pleat on the proper side
// of the thigh even when a large stride crosses the old cloth completely.
float skirt_leg_profile(vec3 a,vec3 b,vec3 p,vec2 out_dir){
	float slope=b.y-a.y;
	float t=abs(slope)>.011 ? clamp((p.y-a.y)/slope,0.,1.) : .38;
	vec3 joint=mix(a,b,t);
	float r=mix(.094,.064,t);
	float y_gap=abs(p.y-joint.y);
	float range=r+.041;
	if(y_gap>range){return -.40;}
	float pad=sqrt(max(0.,r*r-y_gap*y_gap))+.018;
	pad*=1.-smoothstep(r*.73,range,y_gap);
	// Height-distance fade also attenuates the centre of a limb beyond
	// the hem; the cloth doesn't chase a lifted knee on another layer.
	float support=dot(joint.xz-p.xz,out_dir)+pad;
	return mix(support,-.26,smoothstep(r*.80,range,y_gap));
}
vec3 v24_skirt_wrap(vec3 p,vec3 bind,float kind){
	vec3 left=fit_joints[2].xyz;
	vec3 right=fit_joints[5].xyz;
	vec2 across=normalize((right-left).xz+vec2(.0002,0.));
	vec2 facing=vec2(-across.y,across.x);
	vec2 rest=vec2(bind.x,bind.z+.009);
	vec2 dir_local=normalize(rest+vec2(.00002,.00002));
	vec2 outward=across*dir_local.x+facing*dir_local.y;
	float l=skirt_leg_profile(left,fit_joints[3].xyz,p,outward);
	float r=skirt_leg_profile(right,fit_joints[6].xyz,p,outward);
	float against=max(l,r);
	float rim=1.-smoothstep(.877,.952,bind.y);
	float moving=clamp(ground_fabric,0.,1.);
	if(kind<2.5){
		// Loose outer coat panels are not a closed shell. Let side
		// folds trail on their own, with only nearby overlaps guarded.
		vec2 off=p.xz-(left.xz+right.xz)*.5;
		float radial=dot(off,outward);
		float near_leg=(1.-smoothstep(.16,.255,length(off)))*smoothstep(-.012,.049,radial);
		rim*=near_leg*.78*(1.-smoothstep(.235,.37,abs(bind.x)))*smoothstep(.37,.63,bind.y);
	}
	float z_pull=max(0.,-dir_local.y)*skirt_contact.x+max(dir_local.y,0.)*skirt_contact.y;
	float x_pull=max(0.,-dir_local.x)*skirt_contact.z+max(dir_local.x,0.)*skirt_contact.w;
	float lag= (z_pull+x_pull)*(1.-smoothstep(.78,.939,bind.y));
	float recovery=kind>2.5 ? .26*lag*(1.-smoothstep(.009,.057,against)) : 0.;
	float safe_push=max(0.,against)*smoothstep(-.003,.012,against);
	if(kind>2.5){
		// Drive the complete pleat, not just its deepest vertices. A
		// shared radial offset keeps neighbouring ridges from flattening
		// onto the same support plane and popping through their lining.
		vec2 off=p.xz-(left.xz+right.xz)*.5;
		float nominal=mix(.112,.148,abs(dir_local.x));
		float shell=max(0.,against+dot(off,outward)-nominal);
		float extra=max(0.,safe_push-shell);
		safe_push=shell+.86*extra;
	}
	float retreat=clamp(safe_push+recovery,0.,.243)*rim*moving;
	// Treat the hem like a suspended panel: arcing out also raises
	// its edge a few millimetres, while the waistband stays put.
	return p+vec3(outward.x*retreat,retreat*.11,outward.y*retreat);
}


// Long bell sleeves have a broad inside fold in rest space. When arms
// drop for the walk that fold would otherwise rotate into the ribcage.
vec3 v24_sleeve(vec3 p,vec3 bind){
	bool left=bind.x<0.;
	vec3 shoulder=fit_joints[left?12:13].xyz;
	vec3 elbow=fit_joints[left?8:9].xyz;
	vec3 wrist=fit_joints[left?0:1].xyz;
	vec3 mid=fit_joints[11].xyz;
	vec3 chest=fit_joints[10].xyz;
	vec3 out_dir=normalize(fit_joints[13].xyz-fit_joints[12].xyz)*(left?-1.:1.);
	// The same bind-space roll coordinates on the trim and the coat keep
	// their adjoining edges together. Pin the actual shoulder attachment.
	vec2 rest=vec2(abs(bind.x)-.287874,bind.y-1.149912);
	float along=dot(rest,vec2(.819152,-.573576));
	float fold=dot(rest,vec2(-.573576,-.819152));
	float seam=smoothstep(-.218,-.09,along)*smoothstep(.105,.176,abs(bind.x));
	float lower=smoothstep(-.07,.072,along);
	vec3 axis=normalize(mix(normalize(elbow-shoulder),normalize(wrist-elbow),lower));
	vec3 normal=normalize(out_dir-axis*dot(axis,out_dir));
	float drape=max(0.,fold-.024)*smoothstep(.018,.065,fold);
	float front=smoothstep(.104,.294,abs(p.z-mid.z));
	float tuck=drape*mix(.872,.684,front);
	p+=normal*tuck*seam;
	p.y-=tuck*.071*seam;
	// Keep free cloth outside the waist and breast. Use a sideways plane
	// as well as a radial guard so a vertex never flips to the other side.
	vec3 waist=(fit_joints[2].xyz+fit_joints[5].xyz)*.5;
	vec3 spine=mix(waist,mid,smoothstep(waist.y,mid.y,p.y));
	spine=mix(spine,chest,smoothstep(mid.y,chest.y,p.y));
	float back=abs(p.z-spine.z);
	float body=mix(.157,.118,smoothstep(.833,1.132,p.y));
	float clearance=body*(1.-smoothstep(.048,.187,back));
	float shift=max(0.,clearance-dot(p-spine,out_dir));
	p+=out_dir*shift*seam;
	// A soft tapered capsule at each link; repeat contact after torso
	// projection so the inner seam cannot dive through the swinging arm.
	p+=seam*leg_release(p,shoulder,elbow,.059,.052,0.);
	p+=seam*leg_release(p,elbow,wrist,.053,.045,0.);
	return p;
}

vec3 fit_fabric(vec3 p,vec4 local_rest){
	float kind=local_rest.w;
	vec3 bind=local_rest.xyz;
	if(kind>1.5 && kind<3.5){
		if(ground_fabric>.001 && fit_mount<.085){
			p=v24_skirt_wrap(p,bind,kind);
		}
		float flow=kind>2.5 ? 1. : (1.-smoothstep(.72,.94,bind.y))*.93;
		float sit=fit_mount;
		// Baste the pleats to the thigh line as the character sits down:
		// following the joint for just the loose hem, not the belt.
		if(kind>2.5 && sit>.001) {
			vec3 line=(fit_joints[3].xyz+fit_joints[6].xyz-fit_joints[2].xyz-fit_joints[5].xyz)*.5;
			vec3 dir=normalize(vec3(line.x,0.,line.z-.001));
			// The forward fold means negative Z in the bind pose, even for side saddle.
			float hem=(1.-smoothstep(.70,.946,bind.y));
			float reach=smoothstep(.13,.26,length(line.xz));
			float side=smoothstep(.32,.90,abs(dir.x));
			float front_fold=1.-smoothstep(-.112,.05,bind.z);
			p+=dir*(.095*front_fold+.025)*hem*sit*reach*mix(1.,.57,side);
			p.y+=(.052+.025*front_fold)*hem*sit*reach*mix(1.,.58,side);
		}
		float hold=1.-smoothstep(.881,.965,bind.y);
		float strength=flow*hold*(kind>2.5 ? 1.-ground_fabric*.975 : 1.);
		if(strength>.001){
			vec3 correction=vec3(0.);
			correction+=leg_release(p,fit_joints[2].xyz,fit_joints[3].xyz,.092,.057,(kind>2.5 ? .74 : .12)*sit);
			correction+=leg_release(p,fit_joints[5].xyz,fit_joints[6].xyz,.092,.057,(kind>2.5 ? .74 : .12)*sit);
			correction+=leg_release(p,fit_joints[3].xyz,fit_joints[4].xyz,.058,.048,0.);
			correction+=leg_release(p,fit_joints[6].xyz,fit_joints[7].xyz,.058,.048,0.);
			p+=correction*strength;
		}
		if (sit>.001 && kind<2.5) {
			vec3 q=(fit_inv_broom*vec4(p,1.)).xyz;
			// Rear shell only; front grip and the saddle contact are never moved.
			float behind=smoothstep(.095,.265,q.z)*(1.-smoothstep(.89,1.06,q.z));
			float brim=smoothstep(.28,.72,q.z);
			float width=mix(.048,.21,brim);
			float lane=1.-smoothstep(width,width+.115,abs(q.x+.019*brim));
			float hem=1.-smoothstep(.755,.912,bind.y);
			float shaft=-.031;
			float brush=-mix(.072,.171,smoothstep(.30,.72,q.z));
			float underside=mix(shaft,brush,smoothstep(.24,.32,q.z));
			float gap=clamp(q.y-underside,0.,.38);
			float yguard=1.-smoothstep(.205,.35,q.y);
			q.y-=gap*behind*lane*hem*yguard*sit;
			p=(fit_broom*vec4(q,1.)).xyz;
		}
	}
	if(kind>3.5){
		// Sleeve hems cannot flutter through the forearm or drift into the wrist.
		bool left=bind.x<0.;
		vec3 start=fit_joints[left ? 8 : 9].xyz;
		vec3 end=fit_joints[left ? 0 : 1].xyz;
		vec3 along=end-start;
		float t=dot(p-start,along)/max(dot(along,along),.0001);
		float mask=smoothstep(.09,.28,t)*(1.-smoothstep(.75,1.12,t));
		float seam=smoothstep(.254,.315,abs(bind.x))*smoothstep(.796,.84,bind.y)
			*(1.-smoothstep(1.108,1.165,bind.y));
		p+=leg_release(p,start,end,.051,.041,0.)*mask*seam;
		vec3 chest=fit_joints[10].xyz;
		vec3 mid=fit_joints[11].xyz;
		p+=leg_release(p,mid,chest,.123,.126,0.)*seam*.72;
	}
	return p;
}


// V27. Support of a tapered thigh in the horizontal slice of a loose
// garment. Solve the tangency on the projected capsule; a high knee must
// lift the near panel too, not simply disappear below an old height test.
float v27_crossing(vec3 a,vec3 b,float y,vec2 axis,vec2 centre){
	vec3 line=b-a;
	float slope=dot(line.xz,axis);
	float rise=y-a.y;
	float r=.106, dr=-.031;
	float h=max(.000001,line.y*line.y-dr*dr);
	float middle=(rise*line.y+r*dr)/h;
	float peak=r*r-rise*rise+h*middle*middle;
	float t=clamp(middle+slope*sqrt(max(0.,peak)/(h*(h+slope*slope))),0.,1.);
	float radius=r+t*dr;
	float delta=rise-line.y*t;
	float d2=radius*radius-delta*delta;
	float face=dot(a.xz-centre,axis)+t*slope+sqrt(max(0.,d2));
	return max(0.,face*(1.-smoothstep(-.001,.012,-d2)));
}

vec3 v27_walking_panels(vec3 p,vec4 rest,float tag){
	vec3 l=fit_joints[2].xyz, r=fit_joints[5].xyz;
	vec2 across=normalize(r.xz-l.xz+vec2(.0002,0.));
	vec2 rear=vec2(-across.y,across.x);
	vec2 centre=(l.xz+r.xz)*.5;
	float mask=clamp(ground_fabric,0.,1.);
	float shell=step(.31,tag);
	float pleat=1.-step(.18,tag);
	if(pleat<.5){
		// Left and right hems trail their own knee. Smoothly interpolate
		// across the centre seam and let the bottom respond last.
		float fall=1.-smoothstep(.59,.951,rest.y);
		float side=smoothstep(-.092,.092,rest.x);
		float front=1.-smoothstep(-.134,.207,rest.z);
		vec2 leg=clamp(-vec2(dot(fit_joints[3].xz-l.xz,rear),dot(fit_joints[6].xz-r.xz,rear))-.085,vec2(-.184),vec2(.229));
		float close=mix(leg.x,leg.y,side);
		float trail=mix(coat_swing.x,coat_swing.y,side);
		float tail=mix(coat_swing.z,coat_swing.w,side);
		float arc=mix(mix(close,trail,.58),tail,smoothstep(.30,.72,1.-rest.y));
		float span=(.085+.086*front)*arc*(2.*side-1.)+.110*(coat_swing.z-coat_swing.w)+.031*cloth_step.w;
		float reach=-arc*(.31+.42*front);
		p.xz+=(across*span+rear*reach)*(fall*mask);
		p.y+=(.096*abs(arc)+.009*abs(cloth_step.w)+.030*arc)*(fall*mask);
	}
	vec2 v=p.xz-centre;
	float radial=max(.0001,length(v));
	vec2 axis=v/radial;
	float guard=max(v27_crossing(l,fit_joints[3].xyz,p.y,axis,centre),v27_crossing(r,fit_joints[6].xyz,p.y,axis,centre));
	float taper=smoothstep(.719,.941,p.y);
	float profile=(.141+.061*abs(dot(axis,across)))*(1.-.28*taper);
	float line=max(profile,guard+.006);
	if(pleat>.5){
		// Limit only excess inflation at the liner, retaining narrow
		// ridges between the two original skirt shells.
		float fitted=max(guard+.008,min(radial,line+.012-.014*step(.07,tag)));
		p.xz+=axis*((fitted-radial)*(1.-smoothstep(.878,.949,rest.y))*mask);
	}else{
		float ease=1.-smoothstep(.88,.967,rest.y);
		float gap=(.028+.008*shell+.006*cloth_step.z)*ease;
		float target=max(line+gap,guard+.016);
		float shift=max(0.,target-radial)*(1.-smoothstep(.881,.972,rest.y));
		p.xz+=axis*(shift*mask);
	}
	// Lifted knees can reach the belt on the steepest hill. Keep the
	// lower panels draped beyond the knee, without arcing the hem upwards.
	float peak=max(fit_joints[3].y,fit_joints[6].y);
	float climb=smoothstep(.685,.83,peak);
	if(climb>.001){
		float forward=smoothstep(.05,.82,-dot(axis,rear));
		float extent=max(dot(fit_joints[3].xz-centre,axis),dot(fit_joints[6].xz-centre,axis));
		float margin=mix(.045+.010*shell,.006*(1.-step(.07,tag)),pleat);
		float panel=1.-smoothstep(.884,.978,rest.y);
		float reach=max(0.,extent+.099+margin-length(p.xz-centre));
		float hem=(1.-smoothstep(.717,.878,rest.y))*climb*mask*forward;
		p.xz+=axis*(reach*panel*climb*mask*forward);
		p.y-=max(0.,p.y-rest.y+.015)*hem;
	}
	return p;
}

void vertex(){
	vec4 shaped = texelFetch(fit_rest,ivec2(VERTEX_ID % 256,VERTEX_ID / 256),0);
	vec3 before = VERTEX;
	vec4 panel = vec4(0.);
	if (cloth_wind.x > .0001 || cloth_step.x > .0001 || air_hem.w > .00001 || length(air_hat)>0. || dot(trailing10,trailing10)>.00001) {
		panel = texelFetch(cloth_pins,ivec2(VERTEX_ID % 256,VERTEX_ID / 256),0);
	}
	// Brim, crown band and attached tip bend together, leaving the
	// head and the inner edge pinned. Preserve the seated hand contact.
	if (panel.x>.0001) {
		float grip=brim_hold*(1.-smoothstep(.041,.111,length(panel.zw-brim_anchor)));
		float rise=-dot(air_hat.xy,panel.zw)*.028+.009*air_hat.z;
		// The loaded side bends first. Hold the hand patch and inner band.
		float flex10=-.060*panel.z*elastic10.x+.052*panel.w*elastic10.z;
		flex10+=.019*elastic10.y*(.74+.26*cos(8.*panel.z));
		VERTEX.y+=(rise+clamp(flex10,-.042,.042)*panel.x)*panel.x*(1.-.96*grip);
	}
	if (panel.y<0.) {
		VERTEX.xz+=air_hat.xy*(-panel.y*.0032);
	}
	if (panel.y>.0001) {
		float weight=panel.y;
		float ripple=air_hem.z*cos(3.6*panel.w+panel.z*4.1);
		float moving=1.-.54*max(cloth_step.x,cloth_wind.x);
		vec3 bend=vec3(air_hem.x*.039+.022*ripple,
			air_hem.w*.032+.014*ripple,air_hem.y*.033+.014*ripple);
		VERTEX+=bend*(weight*moving);
		// Accelerations twist the two loose panels in opposite directions.
		float tail10=weight*smoothstep(.09,.86,weight);
		float spread10=clamp(panel.z*3.6,-1.,1.);
		vec3 sail10=vec3(.095*trailing10.x,
			.085*trailing10.y+.047*trailing10.x*spread10,
			.080*trailing10.z+.026*trailing10.x*spread10);
		// Ease the centre seam around the broom before the existing shaft constraint.
		float flap10=smoothstep(.071,.246,abs(panel.z));
		float free10=mix(1.,.27+.73*flap10,fit_mount);
		float ripple10=(elastic10.y-trailing10.y)*(.27+.73*flap10);
		sail10.y+=.044*ripple10*(1.-weight);
		sail10.x+=.042*(elastic10.x-trailing10.x)*(1.-weight);
		VERTEX+=sail10*(tail10*free10);
	}
	if (cloth_wind.x > .0001) {
		float beat=cloth_wind.y;
		float x=panel.z;
		float seam=panel.w;
		if (panel.x > .0001) {
			// Soft brim: a broad pressure wave followed by a smaller edge
			// wrinkle. Its inner band, crown, chain and head never move.
			float crest=beat*.80-6.0*seam;
			float lift=.023*sin(crest+.74*x)+.011*sin(1.65*beat-11.4*seam+5.7*x+.67);
			lift+=.006*sin(2.05*beat+9.2*x-8.0*seam)+.008-.025*seam;
			vec3 wave=vec3(.005*sin(crest-1.4*x),lift,.005+.004*cos(crest));
			float held=clamp(brim_hold,0.,1.)*(1.-smoothstep(.041,.111,length(vec2(x,seam)-brim_anchor)));
			VERTEX+=wave*(panel.x*cloth_wind.x*(1.-.91*held));
		} else if (panel.y > .0001) {
			// The fold propagates towards the hem. Two sides share a swell
			// but the small cross ripples arrive at slightly different times.
			float sweep=beat-5.38*seam+.88*x;
			float fold=sin(sweep)+.31*sin(1.37*beat-6.22*seam+4.84*x+.79);
			float edge=sin(1.93*beat-8.70*seam-7.3*x+.62*sin(sweep));
			float crosswind=sin(.72*beat-3.95*seam+1.4);
			vec3 wave=vec3(.039*crosswind+.015*edge+.024*x,
			               .044+.063*fold+.016*edge,.036+.028*cos(sweep)-.011*edge);
			VERTEX+=wave*(panel.y*cloth_wind.x);
		}
	}
	if (cloth_step.x > .0001) {
		float running = cloth_step.z;
		float cadence = cloth_step.y;
		float x = panel.z;
		float hem = panel.w;
		float steer = cloth_step.w;
		if (panel.x > .0001) {
			// Head and inner hat stay anchored; the soft outer brim
			// lags behind alternating heel contacts and nods subtly.
			float lag = cadence-.44-1.9*hem;
			float bend = (.014+.036*running)*x*sin(lag)
				+ (.014+.024*running)*cos(2.*cadence-1.52-3.8*hem)
				+ .012*x*steer;
			vec3 drift = vec3(.002*sin(lag),bend,(.003+.006*running)*cos(lag));
			VERTEX+=drift*(panel.x*cloth_step.x);
		} else if (panel.y > .0001) {
			// The hem follows the body with a beat of lag and settles
			// alongside the old skeletal pose, rather than along a wind axis.
			float lag = cadence-.59-4.1*hem;
			float toss = sin(lag+.95*x);
			float heel = cos(2.*cadence-1.25-3.25*hem);
			float fold = sin(2.*lag+3.6*x-.37);
			vec3 drift=vec3((.031+.032*running)*toss+.023*steer,
				(.014+.028*running)*heel+(.010+.015*running)*fold,
				(.019+.039*running)*sin(lag-.88)+.010*running+.007*fold);
			VERTEX+=drift*(panel.y*cloth_step.x);
		}
	}
		if (shaped.w > 3.5) {
			float cuff=smoothstep(.254,.315,abs(shaped.x))*smoothstep(.796,.84,shaped.y)*(1.-smoothstep(1.108,1.165,shaped.y));
			VERTEX=mix(VERTEX,before,.46*cuff);
		} else if (shaped.w > 2.5) VERTEX = mix(VERTEX,before,.32);
		vec3 pre_contact=VERTEX;
		if (shaped.w > 1.5) VERTEX = fit_fabric(VERTEX,shaped);
		float gait=smoothstep(.018,.40,cloth_step.x)*(1.-smoothstep(.001,.25,fit_mount));
		float panel_tag=fract(shaped.w);
		if(gait>.0001 && panel_tag>.09 && panel_tag<.19){
			VERTEX=mix(VERTEX,v24_sleeve(pre_contact,shaped.xyz),gait);
		} else if(gait>.0001 && panel_tag>.20){
			// Fold only the loose outer panel back beside the cuff. The
			// front lapel, waist, and closed pleat shells stay untouched.
			vec3 wrist=fit_joints[shaped.x<0.?0:1].xyz;
			vec3 spine=fit_joints[11].xyz;
			float side=smoothstep(.108,.24,abs(shaped.x));
			float cover=smoothstep(.525,.768,shaped.y)*(1.-smoothstep(.889,1.047,shaped.y));
			float edge=smoothstep(.0,.16,spine.z-wrist.z);
			float depth=clamp(wrist.z+.137-VERTEX.z,0.,.138);
			VERTEX.z+=depth*side*cover*edge*gait;
		}
		// A sub-tag in the existing rest mask avoids another draw call
		// or texture. Never change active riding, airborne or idle poses.
		float walk_tag=fract(shaped.w*8.);
		if(ground_fabric>.001 && fit_mount<.001 && walk_tag>.02){
			VERTEX=v27_walking_panels(VERTEX,shaped,walk_tag);
		}
"""

class Outfit:
	var cloth: Array[ShaderMaterial] = []
	var brim := 0
	var cape := 0
	var trim := 0
	var bind_us := 0
	var lod := ""
	var body: MeshInstance3D
	var joints := PackedInt32Array()
	var buffers := 0

var strength := 0.
var phase := 0.
var _bound := {}
var _active: Outfit
var _last_id := -1
var _cut: Shader
var fit_detached:=false
const FIT_BONES := ["WristL","WristR","ThighL","ShinL","BootL","ThighR","ShinR","BootR","ForeL","ForeR","Chest","Mid","UpperL","UpperR"]
var stride_strength:=0.
var stride_run:=0.
var stride_phase:=0.
var stride_turn:=0.
var _stride_lod_id:=-1
var _stride_last:=Vector4(-1.,0.,0.,0.)
var ground_fabric:=0.
var skirt_memory:=Vector4.ZERO
var _skirt_rate:=Vector4.ZERO
var _skirt_write:=Vector4(-1.,-1.,-1.,-1.)
var _ground_write:=-1.
var _skirt_lod:=-1
var _ground_rig:Skeleton3D
var skirt_peak:=0.
var coat_swing:=Vector4.ZERO
var _v27_speed:=Vector4.ZERO
var _v27_weight:=Vector4.ZERO

func stats() -> Dictionary:
	return {
		"strength":strength,"phase":phase,"bound_lods":_bound.size(),
		"stride_strength":stride_strength,"stride_phase":stride_phase,"stride_run":stride_run,
		"lod":_active.lod if _active else "",
		"brim_vertices":_active.brim if _active else 0,
		"cape_vertices":_active.cape if _active else 0,
		"trim_vertices":_active.trim if _active else 0,
		"bound_surfaces":_active.cloth.size() if _active else 0,
		"bind_us":_active.bind_us if _active else 0,
		"ground_fabric":ground_fabric,"skirt_relief":skirt_memory,"skirt_peak":skirt_peak
	}

func tick(actor:Node3D,speed:float,flying:bool,dt:float) -> void:
	if not is_instance_valid(actor) or not actor.get("using_external"): return
	var sk:=actor.get("skeleton") as Skeleton3D
	if not sk: return
	var id:=sk.get_instance_id()
	var changed:=id!=_last_id
	if changed:
		if not _bound.has(id): _bound[id]=_bind(sk,str(actor.get("active_detail")))
		_active=_bound[id]
		_last_id=id
	var elapsed:=clampf(dt,0.,.12)
	var flow:=clampf((speed-.60)/63.4,0.,1.) if flying else 0.
	var target:=pow(flow,.84)*smoothstep(0.,.83,float(actor.get("_lift")))
	var previous:=strength
	strength=lerpf(strength,target,1.-exp(-elapsed*(9.7 if target>strength else 6.9)))
	if strength<.0001 or (not flying and float(actor.get("_lift"))<.01): strength=0.
	_fit_frame(sk,actor)
	if not changed and previous==0. and strength==0.: return
	# Integrate frequency. Recomputing time*speed would pop when changing gear.
	phase=fposmod(phase+elapsed*TAU*(1.02+1.55*strength),TAU*100.)
	var wind:=Vector2(strength,phase)
	for mat:ShaderMaterial in _active.cloth:
		mat.set_shader_parameter("cloth_wind",wind)

func footfall(speed:float,phase_of_gait:float,steering:float,ground_contact:bool,dt:float) -> void:
	if not _active: return
	var elapsed:=clampf(dt,0.,.12)
	var pace:=clampf(speed,0.,4.6) if ground_contact else 0.
	_tick_skirt(pace,ground_contact,elapsed)
	var run:=smoothstep(2.10,4.12,pace)
	var target:=.59*smoothstep(.115,1.92,pace)+.41*run
	stride_strength=lerpf(stride_strength,target,1.-exp(-elapsed*(13.2 if target>stride_strength else 9.4)))
	stride_run=lerpf(stride_run,run,1.-exp(-elapsed*(10.5 if target>.05 else 4.8)))
	stride_phase=fposmod(phase_of_gait,TAU)
	var target_turn:=clampf(steering/6.,-1.,1.) if target>.001 else 0.
	stride_turn=lerpf(stride_turn,target_turn,1.-exp(-elapsed*11.))
	if stride_strength<.002: stride_strength=0.
	var tune:=Vector4(stride_strength,stride_phase,stride_run,stride_turn) if stride_strength>0. else Vector4.ZERO
	if _stride_lod_id==_last_id and _stride_last.is_equal_approx(tune): return
	_stride_last=tune
	_stride_lod_id=_last_id
	for mat:ShaderMaterial in _active.cloth:
		mat.set_shader_parameter("cloth_step",tune)

func _bind(sk:Skeleton3D,lod:String) -> Outfit:
	var start:=Time.get_ticks_usec()
	var outfit:=Outfit.new()
	outfit.lod=lod
	var body:=sk.get_node_or_null("Traveller") as MeshInstance3D
	if not body or not body.mesh is ArrayMesh or body.mesh.get_blend_shape_count()!=0: return outfit
	outfit.body=body
	for name in FIT_BONES: outfit.joints.append(sk.find_bone(name))
	var surface_mesh:=body.mesh as ArrayMesh
	for s in surface_mesh.get_surface_count():
		var original:=surface_mesh.surface_get_material(s)
		if not original or original.resource_name not in ["Silk","Mantle"]: continue
		var mat:=body.get_surface_override_material(s) as ShaderMaterial
		if not mat or not mat.shader or not mat.shader.code.contains("void vertex(){"): continue
		if not _cut:
			_cut=Shader.new()
			_cut.code=mat.shader.code.replace("void vertex(){",EFFECT)
		var added:=ShaderMaterial.new()
		added.shader=_cut
		for key:StringName in [&"painted",&"flatness",&"lined"]:
			added.set_shader_parameter(key,mat.get_shader_parameter(key))
		var points:PackedVector3Array=surface_mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		added.set_shader_parameter("cloth_pins",_pins(points,original.resource_name=="Silk",outfit))
		var surface_arrays:=surface_mesh.surface_get_arrays(s)
		added.set_shader_parameter("fit_rest",_fit_map(points,surface_arrays[Mesh.ARRAY_INDEX],original.resource_name=="Silk",_sleeve_panels(surface_arrays,body.skin,sk)))
		outfit.buffers+=1
		body.set_surface_override_material(s,added)
		outfit.cloth.append(added)
	outfit.bind_us=Time.get_ticks_usec()-start
	return outfit

func _pins(points:PackedVector3Array,silk:bool,outfit:Outfit) -> Texture2D:
	var rows:=ceili(points.size()/float(MASK_WIDTH))
	var data:=PackedFloat32Array()
	data.resize(MASK_WIDTH*rows*4)
	for j in points.size():
		var p:=points[j]
		var side:=absf(p.x)
		var brim:=0.
		var cloth:=0.
		if silk and p.y>1.423 and p.y<1.659:
			var r:=Vector2(p.x,p.z-.012).length()
			brim=smoothstep(.151,.374,r)*(1.-smoothstep(1.628,1.659,p.y))
			if brim>.0001: outfit.brim+=1
		elif not silk and p.y<.91:
			# Long outer panels get the broadest wave, the little centre
			# pleats stay close to the hips while sitting on the broom.
			var depth:=.92-p.y+.23*maxf(side-.16,0.)+.15*maxf(p.z,0.)
			cloth=smoothstep(.038,.809,depth)*smoothstep(.0,.14,.91-p.y)
			if cloth>.0001: outfit.cape+=1
		if side>.245 and p.y>.795 and p.y<1.215:
			# A short flutter on the loose cuffs of both textile layers.
			var cuff:=.115*smoothstep(.245,.426,side)*(1.-smoothstep(1.026,1.215,p.y))
			cuff*=smoothstep(.795,.855,p.y)
			if cuff>cloth and cuff>.0001: outfit.trim+=1
			cloth=maxf(cuff,cloth)
		if silk and p.y>1.55:
			cloth=-smoothstep(1.55,1.72,p.y)
		if brim==0. and cloth==0.: continue
		var at:=j*4
		data[at]=brim
		data[at+1]=cloth
		data[at+2]=p.x
		data[at+3]=p.z if brim>0. else p.z+(.93-p.y)*.65
	var image:=Image.create_from_data(MASK_WIDTH,rows,false,Image.FORMAT_RGBAF,data.to_byte_array())
	return ImageTexture.create_from_image(image)

func _fit_frame(sk:Skeleton3D,actor:Node3D) -> void:
	if not is_instance_valid(_active.body) or _active.joints.has(-1):
		return
	_ground_rig=sk
	var mount:=0. if fit_detached else smoothstep(.30,.96,float(actor.get("_lift")))
	var joints:=PackedVector4Array()
	for b in _active.joints:
		var p:=sk.get_bone_global_pose(b).origin
		joints.append(Vector4(p.x,p.y,p.z,0.))
	var broom:=actor.get("broom") as Node3D
	var space:=Transform3D.IDENTITY
	var inv:=Transform3D.IDENTITY
	if is_instance_valid(broom) and mount>.001:
		space=_active.body.global_transform.affine_inverse()*broom.global_transform
		inv=space.affine_inverse()
	for m in _active.cloth:
		m.set_shader_parameter("fit_joints",joints)
		m.set_shader_parameter("fit_mount",mount)
		m.set_shader_parameter("fit_broom",space)
		m.set_shader_parameter("fit_inv_broom",inv)

func _fit_root(parent:PackedInt32Array,id:int) -> int:
	var node:=id
	while parent[node]!=node: node=parent[node]
	return node

# A quarter-metre X cutoff also selects cape triangles and misses the
# upper sleeves. Tag by authored bone ownership once per loaded LOD.
func _sleeve_panels(arrays:Array,skin:Skin,sk:Skeleton3D) -> PackedByteArray:
	var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var flags:=PackedByteArray()
	flags.resize(pts.size())
	if not skin or not arrays[Mesh.ARRAY_BONES] or not arrays[Mesh.ARRAY_WEIGHTS]: return flags
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var stride:=roundi(float(ids.size())/maxi(pts.size(),1))
	var arm:=PackedByteArray()
	arm.resize(skin.get_bind_count())
	for i in arm.size():
		var name:=skin.get_bind_name(i)
		if name==&"" and skin.get_bind_bone(i)>=0: name=sk.get_bone_name(skin.get_bind_bone(i))
		if name in [&"UpperL",&"UpperR",&"ForeL",&"ForeR",&"WristL",&"WristR"]: arm[i]=1
	for i in pts.size():
		var v:=pts[i]
		if absf(v.x)<.105 or v.y<.77 or v.y>1.365: continue
		var influence:=0.
		for j in stride:
			var at:=i*stride+j
			if ids[at]<arm.size() and arm[ids[at]]!=0: influence+=weights[at]
		if influence>.34: flags[i]=1
	return flags

func _fit_map(points:PackedVector3Array,indices:PackedInt32Array,silk:bool,sleeve_panels:PackedByteArray) -> Texture2D:
	var rows:=ceili(points.size()/float(MASK_WIDTH))
	var data:=PackedFloat32Array()
	data.resize(MASK_WIDTH*rows*4)
	var parent:=PackedInt32Array()
	var geom:=PackedInt32Array()
	var seen:Dictionary={}
	var bounds:Dictionary={}
	if not silk:
		# Weld coincident rest positions, including UV seams, before tagging
		# skirt shells. Cape panels that happen to overlap the skirt in rest
		# space retain a separate drape path.
		for j in points.size():
			var p:=points[j]
			var key:=Vector3i(roundi(p.x*10000.),roundi(p.y*10000.),roundi(p.z*10000.))
			if not seen.has(key):
				seen[key]=parent.size()
				parent.append(parent.size())
			geom.append(int(seen[key]))
		for z in range(0,indices.size()-2,3):
			var root:=_fit_root(parent,geom[indices[z]])
			for c in [1,2]:
				var target:=_fit_root(parent,geom[indices[z+c]])
				if target!=root:
					var low:=mini(root,target)
					parent[maxi(root,target)]=low
					root=low
		for j in points.size():
			var p:=points[j]
			var id:=_fit_root(parent,geom[j])
			geom[j]=id
			var box:AABB=bounds.get(id,AABB(p,Vector3.ZERO))
			bounds[id]=box.expand(p)
	for j in points.size():
		var p:=points[j]
		var kind:=0.
		if not silk:
			var box:AABB=bounds[geom[j]]
			if box.position.y>.63 and box.end.y<1.07 and box.size.x<.48 and box.size.x>.20:
				kind=3.
			elif p.y<.96 and absf(p.x)<.48:
				kind=2.
		if absf(p.x)>.254 and p.y>.796 and p.y<1.165:
			kind=4.
		var k:=j*4
		data[k]=p.x
		data[k+1]=p.y
		data[k+2]=p.z
		# Exact binary fraction, preserving all original kind thresholds.
		var extra:=int(sleeve_panels[j])
		if extra==0 and not silk and kind!=3. and absf(p.x)>.11 and p.y<1.048 and p.y>.52: extra=2
		# Reserve low fractional bits for the two split front panels,
		# lining, and pleat ridges separately. Retain the sleeve bits.
		var split:=0.
		if not silk and extra!=1 and p.y<1.008:
			var panel:AABB=bounds[geom[j]]
			if kind==3.:
				split=.015625 if panel.size.x<.404 else .0078125
			elif panel.position.y<.62 and panel.end.y>1.05:
				split=.046875 if panel.position.y<.22 else .03125
		data[k+3]=kind+.125*float(extra)+split
	return ImageTexture.create_from_image(Image.create_from_data(MASK_WIDTH,rows,false,Image.FORMAT_RGBAF,data.to_byte_array()))

func _tick_skirt(speed:float,on_ground:bool,dt:float) -> void:
	# Four small signed panels carry follow-through between frames.
	# Hard clearance comes from the current pose in the vertex pass.
	var target:=Vector4.ZERO
	var leg_aim:=Vector2.ZERO
	var fitter:=smoothstep(.06,.51,speed) if on_ground else 0.
	if fitter>.001 and is_instance_valid(_ground_rig) and _active.joints.size()>=12 and not _active.joints.has(-1):
		var l:=_ground_rig.get_bone_global_pose(_active.joints[2]).origin
		var r:=_ground_rig.get_bone_global_pose(_active.joints[5]).origin
		var origin:=(l+r)*.5
		var side:=Vector2(r.x-l.x,r.z-l.z).normalized()
		var rear:=Vector2(-side.y,side.x)
		var lk:=_ground_rig.get_bone_global_pose(_active.joints[3]).origin
		var rk:=_ground_rig.get_bone_global_pose(_active.joints[6]).origin
		leg_aim=Vector2(clampf(-Vector2(lk.x-l.x,lk.z-l.z).dot(rear)-.085,-.184,.229),
			clampf(-Vector2(rk.x-r.x,rk.z-r.z).dot(rear)-.085,-.184,.229))*fitter
		var f:=lerpf(.39,.51,smoothstep(1.8,4.2,speed))
		var c:=l.lerp(lk,f)-origin
		var j:=r.lerp(rk,f)-origin
		var a:=Vector2(c.x,c.z)
		var b:=Vector2(j.x,j.z)
		target.x=clampf(maxf(-a.dot(rear),-b.dot(rear))-.023,0.,.21)
		target.y=clampf(maxf(a.dot(rear),b.dot(rear))-.019,0.,.19)
		target.z=clampf(maxf(-a.dot(side),-b.dot(side))-.073,0.,.12)
		target.w=clampf(maxf(a.dot(side),b.dot(side))-.073,0.,.12)
		target*=fitter
	ground_fabric=fitter if not on_ground else lerpf(ground_fabric,fitter,1.-exp(-dt*19.))
	for i in 4:
		var rate:=18.4 if target[i]>skirt_memory[i] else 12.7
		var error:=skirt_memory[i]-target[i]
		var carry:=(_skirt_rate[i]+rate*error)*dt
		var damp:=exp(-rate*dt)
		_skirt_rate[i]=(_skirt_rate[i]-rate*carry)*damp
		skirt_memory[i]=maxf(0.,target[i]+(error+carry)*damp)
	skirt_peak=maxf(skirt_peak,maxf(skirt_memory.x,skirt_memory.y))
	# Separate critically damped hem and lining response. Independent of
	# render rate, direction reversals, and the absolute game clock.
	if not on_ground:
		coat_swing=Vector4.ZERO
		_v27_speed=Vector4.ZERO
	else:
		for j in 4:
			var rate:=27. if j<2 else 14.8
			var deviation:=coat_swing[j]-leg_aim[j%2]
			var delta:=(_v27_speed[j]+rate*deviation)*dt
			var decay:=exp(-rate*dt)
			_v27_speed[j]=(_v27_speed[j]-rate*delta)*decay
			coat_swing[j]=leg_aim[j%2]+(deviation+delta)*decay
	if _skirt_lod==_last_id and _skirt_write.is_equal_approx(skirt_memory) and is_equal_approx(_ground_write,ground_fabric) and _v27_weight.is_equal_approx(coat_swing): return
	_skirt_lod=_last_id
	_v27_weight=coat_swing
	_skirt_write=skirt_memory
	_ground_write=ground_fabric
	for m in _active.cloth:
		m.set_shader_parameter("ground_fabric",ground_fabric)
		m.set_shader_parameter("skirt_contact",skirt_memory)
		m.set_shader_parameter("coat_swing",coat_swing)
