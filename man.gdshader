shader_type spatial;
render_mode sss_mode_skin, cull_disabled;
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D rgh : filter_linear_mipmap_anisotropic; uniform sampler2D det : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool cloth = false; uniform bool gear = false; uniform float tile = 60.0; uniform float fine = .5; uniform float depth = 1.3;
void fragment(){
	vec3 a = texture(alb,UV).rgb; vec3 n = texture(nrm,UV).xyz; vec3 d = texture(det,UV*tile).xyz; n.xy += (d.xy-.5)*fine; float r = texture(rgh,UV).g;
	if(gear){ a *= mix(.88,1.06,d.x); r = clamp(r,.35,1.0); SPECULAR = .35; } else if(cloth){ a *= mix(.82,1.10,d.x); r = .92; SPECULAR = .22; } else { r = clamp(r*.72+.24+(d.x-.5)*.10,.42,1.0); SPECULAR = .36; SSS_STRENGTH = .16; }
	ALBEDO = a; ROUGHNESS = r; NORMAL_MAP = n; NORMAL_MAP_DEPTH = depth; if(!FRONT_FACING) ALBEDO *= .35;
}
