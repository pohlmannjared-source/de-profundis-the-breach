shader_type spatial;
render_mode depth_draw_always, cull_disabled;
uniform sampler2D water_n : hint_normal, repeat_enable, filter_linear_mipmap; uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture, repeat_disable;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 a=texture(water_n,wp.xz*0.32+TIME*vec2(0.012,0.008)).xyz*2.0-1.0, b=texture(water_n,wp.xz*0.71-TIME*vec2(0.010,0.016)).xyz*2.0-1.0; vec2 n=(a.xy+b.xy)*0.22;
	NORMAL=normalize((VIEW_MATRIX*vec4(n.x,1.0,n.y,0.0)).xyz); float d=texture(dep,SCREEN_UV).r; vec4 u=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0); float z=-u.z/u.w+VERTEX.z; float k=clamp(z,0.0,4.0);
	vec3 bg=textureLod(scr,SCREEN_UV+n*0.05*clamp(z*2.0,0.0,1.0),0.0).rgb; EMISSION=bg*exp(-k*vec3(1.9,1.5,1.7)); ALBEDO=vec3(0.010,0.013,0.010)*(1.0-exp(-k*2.0)); ROUGHNESS=0.05; SPECULAR=0.6; METALLIC=0.0;
}
