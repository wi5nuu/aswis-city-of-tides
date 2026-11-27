shader_type sky;
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform float daylight=1.0;
uniform float cloud=0.0;
void sky(){
	vec3 photo=texture(panorama,SKY_COORDS).rgb;
	float lum=dot(photo,vec3(.2126,.7152,.0722));
	photo=mix(photo,vec3(lum)*vec3(.77,.83,.86),cloud*.76);
	vec3 night=vec3(.013,.027,.055)+.035*clamp(photo,vec3(0.),vec3(.9));
	COLOR=mix(night,photo,daylight)*mix(1.,.69,cloud);
}
