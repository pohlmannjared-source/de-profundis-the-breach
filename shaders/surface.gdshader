shader_type spatial;
// World-space triplanar for rock, concrete, plaster and floors, with wetness and an optional ground layer.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D galb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gnrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gorh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noisepack : filter_linear_mipmap, repeat_enable;
uniform bool ground = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float scale = 0.42;
uniform float gscale = 0.6;
uniform float bump = 1.0;
uniform float wet = 0.5;
uniform float paint_amt = 0.0;
uniform vec3 paint : source_color = vec3(0.2);
uniform float clean = 0.0; // 1 = freshly painted and washed: no chips, no blotches (the station itself)
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 n = normalize(wn); vec3 w = pow(abs(n), vec3(6.0)); w /= w.x+w.y+w.z;
	vec3 p = wp*scale; vec2 ux = vec2(p.z,-p.y), uy = p.xz, uz = vec2(p.x,-p.y);
	vec3 o = texture(orh,ux).rgb*w.x + texture(orh,uy).rgb*w.y + texture(orh,uz).rgb*w.z;
	vec3 c = texture(alb,ux).rgb*w.x + texture(alb,uy).rgb*w.y + texture(alb,uz).rgb*w.z;
	vec2 nx = texture(nrm,ux).xy*2.0-1.0, ny = texture(nrm,uy).xy*2.0-1.0, nz = texture(nrm,uz).xy*2.0-1.0;
	vec3 pn = vec3(0.0,nx.y,nx.x*1.0)*w.x + vec3(ny.x,0.0,ny.y*-1.0)*w.y + vec3(nz.x,nz.y,0.0)*w.z;
	vec4 mac = texture(noisepack, wp.xz*0.043+wp.y*0.031); vec4 mb = texture(noisepack, wp.xy*0.11+wp.z*0.09);
	if(ground){
		float g = smoothstep(0.62,0.80,n.y + (o.b-0.5)*0.28);
		vec2 gu = wp.xz*gscale; vec3 go = texture(gorh,gu).rgb; vec2 gn = texture(gnrm,gu).xy*2.0-1.0;
		c = mix(c, texture(galb,gu).rgb, g); o = mix(o, go, g); pn = mix(pn, vec3(gn.x,0.0,-gn.y), g);
	}
	float ao = COLOR.g;
	c = mix(c, vec3(dot(c,vec3(0.333)))*0.35+vec3(0.36), clean*0.5); c *= tint*mix(0.72+0.56*mac.r, 1.0, clean*0.8);
	if(paint_amt > 0.0){ float chip = smoothstep(0.76,0.79, mb.r*0.50+o.b*0.14+mac.g*0.36+(1.0-ao)*0.12)*(1.0-clean); vec3 pc = paint*mix(0.8+0.4*mac.r, 1.0, clean*0.8); c = mix(c, mix(pc, c*0.8, chip), paint_amt); o.g = mix(o.g, mix(0.42+mac.g*0.2, o.g, chip), paint_amt); pn *= mix(1.0, 0.45+0.55*chip, paint_amt); }
	float we = smoothstep(0.66-0.42*wet, 0.80-0.36*wet, mac.r*0.65+mb.r*0.35 + (1.0-o.b)*0.10)*step(0.01,wet);
	if(ground){ float pud = smoothstep(0.55,0.62, mac.r+ (0.5-o.b)*0.12)*smoothstep(0.93,0.985,n.y)*wet; we = max(we, pud); pn *= 1.0-0.85*pud; }
	c = mix(c, c*0.42, we); c = mix(c, c*vec3(0.55,0.46,0.38), (1.0-ao)*mix(0.7,0.35,clean));
	c *= COLOR.a; // down a crawl hole the rock is black with whatever has been crawling through it
	ALBEDO = c; ROUGHNESS = mix(max(o.g,mix(0.55,0.36,clean)), 0.30+0.22*o.b, we); SPECULAR = mix(0.30,0.50,we);
	AO = ao*mix(o.r,1.0,clean*0.8); AO_LIGHT_AFFECT = 0.4;
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(n+pn*bump),0.0)).xyz);
}
