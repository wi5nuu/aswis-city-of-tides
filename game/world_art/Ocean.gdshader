shader_type spatial;
render_mode cull_disabled;
varying vec3 local_world;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	VERTEX.y+=sin(p.x*.13+p.z*.18+TIME*.9)*.115+sin(p.z*.28-TIME*1.15)*.08;
	local_world=p;
}
void fragment(){
	vec2 p=local_world.xz;
	float t=TIME;
	float wave=sin(p.x*.19+p.y*.31+t)+.57*sin(p.y*.77-t*1.4)+.24*sin(p.x*1.15+p.y*.62+t*2.1);
	float ripple=sin(p.x*2.6+p.y*1.2+t*2.3)*.10;
	vec3 n=normalize(vec3(.085*cos(p.x*.19+p.y*.31+t)+ripple,1.,.14*cos(p.y*.77-t*1.4)));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float depth=smoothstep(-156.,-240.,p.y);
	vec3 base=mix(vec3(.07,.30,.29),vec3(.025,.15,.20),depth);
	ALBEDO=base*(.96+wave*.07);
	METALLIC=.28;ROUGHNESS=.18+.10*ripple;
}
