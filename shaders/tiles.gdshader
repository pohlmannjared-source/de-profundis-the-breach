shader_type spatial;
// Laid tiles in world space: vinyl on a corridor floor, glazed white on a kitchen wall, quarry red under it.
uniform sampler2D noisepack : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 size = vec2(0.3,0.3);
uniform float gap = 0.003;
uniform float stagger = 0.0;
uniform vec3 col : source_color = vec3(0.5);
uniform vec3 alt : source_color = vec3(0.45);
uniform vec3 fleck : source_color = vec3(0.2);
uniform vec3 grout : source_color = vec3(0.2);
uniform float flecks = 0.0;
uniform float vary = 0.12;
uniform float check = 0.0;
uniform float rough = 0.3;
uniform float bevel = 0.5;
uniform float grime = 0.5;
uniform float crack = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
float h21(vec2 p){ p = fract(p*vec2(0.1031,0.1137)+0.17); p += dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x*7.13); }
void fragment(){
	vec3 n = normalize(wn); vec3 a = abs(n); vec2 p; vec3 tx, ty;
	if(a.y > a.x && a.y > a.z){ p = wp.xz; tx = vec3(1,0,0); ty = vec3(0,0,1); } else if(a.x > a.z){ p = vec2(wp.z,wp.y); tx = vec3(0,0,1); ty = vec3(0,1,0); } else { p = vec2(wp.x,wp.y); tx = vec3(1,0,0); ty = vec3(0,1,0); }
	vec2 u = p/size; u.x += stagger*mod(floor(u.y),2.0); vec2 id = floor(u); vec2 f = fract(u); float h = h21(id), h2 = h21(id+3.7);
	vec4 ma = texture(noisepack, p*0.06+wp.y*0.02); vec4 mb = texture(noisepack, p*0.27+0.21); vec4 mc = texture(noisepack, p*4.2+h*3.0); vec4 md = texture(noisepack, p*11.0+h2*5.0);
	float ck = check*mod(id.x+id.y,2.0); vec3 c = mix(col, alt, clamp(ck+h*vary*3.0*(1.0-check),0.0,1.0)); c *= 1.0+(h2-0.5)*vary;
	float px = max(length(fwidth(p)),1e-4); float nearby = clamp(0.010/px,0.0,1.0);
	c = mix(c, fleck, smoothstep(0.60,0.66,mc.g)*flecks*nearby*0.8); c = mix(c, col*1.35, smoothstep(0.62,0.68,md.r)*flecks*nearby*0.55);
	vec2 e = min(f,1.0-f)*size; float m = min(e.x,e.y); float fade = clamp(gap*2.2/px,0.0,1.0); float g = (1.0-smoothstep(gap*0.5,gap*0.5+px*0.9+0.0006,m))*fade;
	float dirt = smoothstep(0.46,0.80,ma.r*0.55+mb.g*0.25+(1.0-COLOR.g)*0.30)*grime; vec3 r = vec3(0.0);
	float cr = crack*step(0.90,h)*(1.0-smoothstep(0.006,0.020,abs(mb.r-0.5+ (mc.r-0.5)*0.05)))*nearby; c = mix(c, vec3(0.05,0.045,0.04), cr*0.8);
	c = mix(c, c*vec3(0.55,0.48,0.38), dirt); c = mix(c, grout*(1.0-0.6*dirt), g);
	float edge = (1.0-smoothstep(gap*0.5,gap*0.5+0.006,m))*bevel*fade; vec3 nn = n;
	if(e.x < e.y) nn += tx*(f.x < 0.5 ? -1.0 : 1.0)*edge; else nn += ty*(f.y < 0.5 ? -1.0 : 1.0)*edge;
	nn += (tx*(h-0.5)+ty*(h2-0.5))*0.012; vec2 dn = texture(detail_n,p*1.7).xy*2.0-1.0; nn += (tx*dn.x+ty*dn.y)*0.05;
	float scuff = smoothstep(0.62,0.74,mb.b*0.6+mc.b*0.4); float ao = COLOR.g;
	ALBEDO = c*mix(0.6,1.0,ao); ROUGHNESS = clamp(mix(rough+0.16*mb.r+0.22*scuff+0.35*dirt,0.92,g),0.05,1.0); SPECULAR = 0.5; AO = ao; AO_LIGHT_AFFECT = 0.4;
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(nn),0.0)).xyz);
}
