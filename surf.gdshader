shader_type spatial;
// Photographed brick, concrete and timber, dirtied and wetted by where it is in the street.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orh : filter_linear_mipmap_anisotropic, repeat_enable; // height, roughness, occlusion
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform int kind = 0; // 0 wall, 1 ground, 2 timber, 3 loose brick and stone
uniform vec3 tint : source_color = vec3(1.0);
uniform float depth = 1.2;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 a = texture(alb,UV).rgb * tint; vec3 o = vec3(.5,.75,1.0); if(kind != 2) o = texture(orh,UV).rgb; vec3 n = texture(nrm,UV).rgb; float r = o.g; float d = depth; float sp = .5;
	vec2 q = abs(wn.y) > .6 ? wp.xz : vec2(wp.z + wp.x, wp.y); vec4 m = texture(noi,q*.21); vec4 f = texture(noi,q*.93+.37); float g = dot(a,vec3(.3,.59,.11));
	if(kind == 0 || kind == 3){
		a = mix(a,vec3(g)*vec3(1.0,.93,.85),.22); a *= mix(.55,1.12,smoothstep(.25,.75,m.r));
		float run = smoothstep(.50,.78,texture(noi,vec2(q.x*.9,q.y*.05+.3)).g) * smoothstep(.2,1.4,wp.y); a *= mix(1.0,.42,run*.8); // water has come down here for years
		float low = 1.0 - smoothstep(.05,.75 + .7*(m.g-.5),wp.y); a = mix(a,a*vec3(.40,.38,.34),low); r = mix(r,.42,low*.8*smoothstep(.45,.6,f.g)); r = mix(r,.30,run*.55);
		float lime = smoothstep(.62,.80,f.r*.6+m.b*.5)*smoothstep(.45,.75,o.r+.2)*smoothstep(1.2,2.4,wp.y); a = mix(a,vec3(.36,.34,.30),lime*.40);
		float soot = smoothstep(2.0,2.75,wp.y); a *= 1.0-.55*soot;
	} else if(kind == 1){
		a *= mix(.45,.95,smoothstep(.3,.7,m.r)); float w = smoothstep(.50,.60,m.r*.55+m.a*.55+(.5-o.r)*.22+(f.r-.5)*.10); float wet = smoothstep(.34,.56,m.r*.55+m.a*.55);
		a *= mix(1.0,.55,wet); r = mix(r,.38,wet*.8); a *= mix(1.0,.42,w); r = mix(r,.035,w); d *= 1.0-.97*w; o.b = mix(o.b,1.0,w); float edge = smoothstep(.72,1.16,abs(wp.x)); a = mix(a,a*vec3(.5,.45,.40),edge);
	} else if(kind == 4){ float wet = smoothstep(.58,.70,m.r*.55+m.a*.55+(.5-o.r)*.2); a *= mix(.55,1.0,smoothstep(.3,.7,m.g)); a *= mix(1.0,.55,wet); r = mix(.92,.10,wet); d *= 1.0-.9*wet;
	} else { a *= mix(.45,1.15,smoothstep(.3,.7,f.r)); r = mix(.66,.90,f.g); float low = 1.0-smoothstep(.0,.5,wp.y); a *= 1.0-.6*low; r = mix(r,.45,low*.6); }
	ALBEDO = a; ROUGHNESS = r; SPECULAR = sp; NORMAL_MAP = n; NORMAL_MAP_DEPTH = d; AO = mix(1.0,o.b,.9); AO_LIGHT_AFFECT = .55;
}
