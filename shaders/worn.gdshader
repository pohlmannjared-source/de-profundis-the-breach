shader_type spatial;
// Layered paint / rust / bare metal. Vertex colour: R = edge wear, G = baked occlusion, B = per-part variation.
render_mode diffuse_burley;
uniform vec3 paint : source_color = vec3(0.4);
uniform vec3 stripe : source_color = vec3(0.02);
uniform float stripe_scale = 0.0;
uniform float rust = 0.4;
uniform float wear = 1.0;
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float scale = 1.0;
uniform float bump = 0.6;
uniform float grime = 0.6;
uniform vec3 edge_col : source_color = vec3(0.6,0.57,0.53);
uniform float edge_metal = 0.95;
uniform float clean = 0.0; // 1 = fresh even paint (the station itself)
uniform sampler2D noisepack : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 op; varying vec3 on;
void vertex(){ op = VERTEX; on = NORMAL; }
vec4 tri(sampler2D t, vec3 p, vec3 w){ return texture(t, vec2(p.z,-p.y))*w.x + texture(t, p.xz)*w.y + texture(t, vec2(p.x,-p.y))*w.z; }
void fragment(){
	vec3 n = normalize(on); vec3 w = pow(abs(n), vec3(5.0)); w /= w.x+w.y+w.z;
	vec3 p = op*scale;
	vec4 a = tri(noisepack, p*0.33, w); vec4 b = tri(noisepack, p*1.7, w);
	float e = COLOR.r; float ao = COLOR.g; float rnd = COLOR.b;
	float m = a.r*0.46 + b.g*0.26 + a.b*0.28 + e*0.13*wear + (1.0-ao)*0.10 + (rnd-0.5)*0.05;
	float th = 0.86 - 0.34*rust;
	float ru = smoothstep(th, th+0.022, m) * step(0.001, rust);
	float halo = smoothstep(th-0.09, th, m) * step(0.001, rust);
	vec3 base = paint;
	if(stripe_scale > 0.0){ float s = abs(fract((op.x+op.z+op.y)*stripe_scale)-0.5); base = mix(paint, stripe, smoothstep(0.245,0.255,s)); }
	base *= mix(0.80 + 0.42*b.r*0.8 + (rnd-0.5)*0.22, 0.97 + (rnd-0.5)*0.10, clean);
	float gr = clamp(smoothstep(0.45,0.80,a.b*0.6+a.r*0.4) + (1.0-ao)*0.9, 0.0, 1.0)*grime;
	base = mix(base, base*0.28 + vec3(0.006,0.004,0.002), gr);
	base = mix(base, vec3(0.10,0.038,0.014), halo*0.5);
	vec3 rc = mix(vec3(0.050,0.017,0.007), vec3(0.26,0.085,0.024), smoothstep(0.3,0.72,b.g));
	vec3 c = mix(base, rc, ru);
	float bare = clamp(smoothstep(0.50,0.86, e*0.78*wear + b.g*0.42), 0.0, 1.0)*(1.0-ru*0.6)*step(0.001,wear)*(1.0-clean*0.75);
	c = mix(c, edge_col, bare*0.75);
	ALBEDO = c * mix(0.45,1.0,ao);
	METALLIC = mix(mix(metal, 0.0, max(ru, gr*0.4)), edge_metal, bare);
	float r = rough + (b.r-0.5)*0.22 + gr*0.18;
	ROUGHNESS = clamp(mix(mix(r, 0.90, ru), 0.34, bare), 0.06, 1.0);
	AO = ao; AO_LIGHT_AFFECT = 0.35;
	// triplanar detail normal, whiteout blend, object space
	vec3 q = p*2.3; float k = bump*(0.25+ru*1.1);
	vec2 nx = (texture(detail_n, vec2(q.z,-q.y)).xy*2.0-1.0)*k; vec2 ny = (texture(detail_n, q.xz).xy*2.0-1.0)*k; vec2 nz = (texture(detail_n, vec2(q.x,-q.y)).xy*2.0-1.0)*k;
	vec3 pn = normalize(n + vec3(0.0,nx.y,nx.x)*w.x + vec3(ny.x,0.0,ny.y)*w.y + vec3(nz.x,nz.y,0.0)*w.z);
	if(!FRONT_FACING) pn = -pn;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(pn,0.0)).xyz);
}
