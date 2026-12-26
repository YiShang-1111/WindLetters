extends Node
## The private outfit is a whole alternate skin, never combined with the
## original coat. Native animation, collider, camera and broom stay live.
const MODEL_PATH:="res://private_wardrobe/elaina_swim.glb"
const CFG:="user://wardrobe.cfg"
const PAINT:="""
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform bool cutouts = false;
uniform bool face = false;
varying vec3 world_n;
void vertex(){
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec4 color=texture(color_map,UV);
	if(cutouts && color.a<.33){ discard; }
	vec3 normal=normalize(world_n)*(FRONT_FACING?1.:-1.);
	float w=smoothstep(-.29,.36,dot(normal,normalize(vec3(-.46,.82,-.34))));
	float edge=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),3.);
	vec3 tint=mix(vec3(.76,.79,.87),vec3(1.035,1.02,1.),w)+.050*edge;
	if(face){tint=mix(tint,vec3(.99),.66);}
	if(OUTPUT_IS_SRGB){tint=sqrt(tint);}
	ALBEDO=color.rgb*tint;
}
"""
var chosen:=0
var loaded:=false
var model:Node3D
var rig:Skeleton3D
var source:Skeleton3D
var link:=PackedInt32Array()
var material:Shader
var saved_error:=OK

func read_preference() -> int:
	var f:=ConfigFile.new()
	if f.load(CFG)!=OK: return 0
	return 1 if f.get_value("wardrobe","outfit","traveller")=="summer" else 0

func select(which:int,avatar:Node3D,save:=true) -> bool:
	if which==1:
		if not _load(avatar): return false
	else:
		which=0
	chosen=which
	apply_pose(avatar)
	if save:
		var f:=ConfigFile.new()
		f.set_value("wardrobe","outfit","summer" if chosen==1 else "traveller")
		saved_error=f.save(CFG)
	return true

func _load(avatar:Node3D) -> bool:
	if loaded: return true
	var original:=avatar.get("model") as Node3D
	if not is_instance_valid(original) or not avatar.get("using_external"): return false
	var raw:=FileAccess.get_file_as_bytes(MODEL_PATH)
	if raw.is_empty() or raw.size()>16000000: return false
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(raw,"res://private_wardrobe/",state)!=OK: return false
	var candidate:=doc.generate_scene(state) as Node3D
	if not is_instance_valid(candidate): return false
	var skeleton:=candidate.find_child("Skeleton3D",true,false) as Skeleton3D
	var clothes:=candidate.find_child("Swimwear",true,false) as MeshInstance3D
	if not skeleton or not clothes or skeleton.get_bone_count()!=28 or not clothes.mesh or clothes.mesh.get_surface_count()!=4:
		candidate.free()
		return false
	material=Shader.new()
	material.code=PAINT
	for i in clothes.mesh.get_surface_count():
		var src:=clothes.mesh.surface_get_material(i) as StandardMaterial3D
		if not src or not src.albedo_texture:
			candidate.free()
			return false
		var mat:=ShaderMaterial.new()
		mat.shader=material
		mat.set_shader_parameter("color_map",src.albedo_texture)
		mat.set_shader_parameter("cutouts",src.resource_name in ["Costume","Hair"])
		mat.set_shader_parameter("face",src.resource_name=="Face")
		clothes.set_surface_override_material(i,mat)
	clothes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	candidate.name="ElainaSummer"
	candidate.visible=false
	original.get_parent().add_child(candidate)
	model=candidate
	rig=skeleton
	rig.force_update_all_bone_transforms()
	loaded=true
	return true

func apply_pose(avatar:Node3D) -> void:
	if not loaded: return
	var original:=avatar.get("model") as Node3D
	if not is_instance_valid(original): return
	if chosen!=1:
		original.visible=true
		model.visible=false
		return
	var sk:=avatar.get("skeleton") as Skeleton3D
	if not is_instance_valid(sk): return
	if sk!=source:
		link.resize(rig.get_bone_count())
		for i in link.size(): link[i]=sk.find_bone(rig.get_bone_name(i))
		source=sk
	model.transform=original.transform
	for i in link.size():
		var from:=link[i]
		if from<0: continue
		rig.set_bone_pose_position(i,sk.get_bone_pose_position(from))
		rig.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(from))
		rig.set_bone_pose_scale(i,sk.get_bone_pose_scale(from))
	original.visible=false
	model.visible=true
