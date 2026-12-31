shader_type spatial;
render_mode blend_add, depth_draw_never, shadows_disabled, ambient_light_disabled;
uniform sampler2D t : source_color;
void fragment(){ if(texture(t,UV).a > .5) discard; ALBEDO = vec3(0.0); ROUGHNESS = .06; SPECULAR = .6; ALPHA = 1.0; }
