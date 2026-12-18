shader_type canvas_item;
render_mode unshaded;

// A small patch aligned to the rail. Refract the fins below the surface
// and break up the reflection of the rider in the short ripples below it.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform float run;
uniform float proximity;

void fragment() {
	vec2 at = UV * vec2(288.,126.) - vec2(144.,6.);
	vec2 uv = vec2((at.x+run)*.003,at.y*.01);
	vec3 rough = texture(ripples, uv).rgb-.5;
	vec3 small = texture(ripples, uv*2.35+rough.xy*.07).rgb-.5;
	vec3 field = rough + .48*small;
	float sub = at.y - 2.3 + field.b*4.4 + field.g*1.9;
	float lateral = 1.-smoothstep(50.,110.,abs(at.x+3.));
	// Invert the UV derivatives to stay aligned even in a letterboxed view.
	vec2 dx = dFdx(at), dy = dFdy(at);
	mat2 pixel = mat2(vec2(dy.y,-dx.y),vec2(-dy.x,dx.x)) / (dx.x*dy.y-dx.y*dy.x);
	vec2 wobble = vec2(field.r*1.45,field.g)*min(62.,3.+1.16*max(sub,0.));
	vec2 ray = pixel * (wobble-vec2(0.,max(0.,sub)*2.30));
	vec3 reflect_col = texture(scene, SCREEN_UV + SCREEN_PIXEL_SIZE*ray).rgb;
	vec3 tint = mix(vec3(.016,.16,.20),vec3(.11,.35,.37),field.b+.45);
	float shade = .41 * (1.-smoothstep(0.,25.,sub));
	float film = .34*(1.-smoothstep(0.,96.,sub))*(1.+field.g);
	float limit = smoothstep(-1.,1.4,sub)*lateral*proximity;
	float rail = (1.-smoothstep(.0,3.8,abs(sub)))*smoothstep(-.25,.25,field.g+small.b);
	vec3 color = mix(reflect_col, tint, shade);
	color = mix(color,vec3(.94,.99,.96),rail);
	COLOR=vec4(color,clamp((film+shade+rail)*limit,0.,.94));
}
