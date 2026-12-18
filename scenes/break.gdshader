shader_type canvas_item;
render_mode unshaded;

// Sample in virtual pixels so a live ride and a paused replay have identical
// lighting and spray regardless of window size or frame rate.
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam : repeat_enable, filter_linear_mipmap;
uniform float seconds;
uniform vec2 peak;
uniform float tube;
uniform float swell;
uniform vec2 board;
uniform float pitch;
uniform float power;
uniform float speed;
uniform float magnify;
uniform float heading;
uniform float travel;
uniform bool fallen;

float sat(float v) { return clamp(v, 0.0, 1.0); }
float sq(float v) { return v * v; }
float bell(float v) { return exp(-v * v); }

void fragment() {
	vec2 p = UV * vec2(1280.0, 720.0);
	float t = seconds;
	float x = p.x - peak.x;
	float shoulder = max(0.0, x + 85.0);
	float top = peak.y + (162.0 - 57.0*tube) * (1.0 - exp(-sq(shoulder / 680.0)));
	top += 3.2*sin(x*.016+t*1.6)+1.8*sin(x*.038+t*3.1)+.72*sin(x*.091+t*5.2);
	float depth = p.y - top;
	float d = p.y - peak.y;
	float H = 514.0 - peak.y + 23.0 * tube;
	float y = d / H;
	float face = depth / (550.0 - top);
	float sun = bell((p.x-850.0)/228.0);
	float phase = travel;
	vec2 horizon_uv = UV * .976 + vec2(.012+.009*sin(t*.24), .005+.005*cos(t*.81));
	// A slight parallax shift separates the distant sea from the headland.
	vec2 far_ripple = texture(surface,vec2(p.x+t*32.0,p.y+t*9.0)/vec2(330.0,98.0)).rg-.5;
	horizon_uv += far_ripple*vec2(.007,.009)*smoothstep(.335,.39,horizon_uv.y);
	vec3 col = texture(TEXTURE, horizon_uv).rgb;
	vec3 large = texture(foam, (p+vec2(phase*.61,-t*51.0))/vec2(547.0, 390.0)).rgb;
	vec3 fine = texture(foam, (p+vec2(t*128.0,t*44.0))/vec2(181.0, 165.0)).rgb;
	float fluff = large.x * .58 + fine.x * .42 - .5;
	// Backlit spindrift, carried up and offshore by wind along the ridge.
	float breaking = 1.0-smoothstep(-60.0,355.0,x);
	float plume = (16.0 + 92.0 * breaking) * (.8+.2*sin(t*2.7+p.x*.018));
	float air = sat(-depth/plume);
	vec3 mist = texture(foam, vec2(p.x+air*43.0+t*138.0,p.y+t*71.0)/vec2(350.0,210.0)).rgb;
	float wind = mist.x*.41 + fine.x*.28 + large.b*.17 + fine.b*.14;
	float veil = (1.0-smoothstep(.02,.91,air+.35-wind)) * (.16+breaking*.63);
	vec3 light = mix(vec3(.86,.95,.98),vec3(1.0,.944,.804),.42+.58*sun);
	col = mix(col, light, veil * smoothstep(-5.0,7.0,-depth));

	// The underside of the pitching lip follows an open, asymmetric ellipse.
	// Drape the water along it and compress ripples towards the trough.
	float radius = (75.0 + 122.0*tube + 28.0*swell);
	float curve = 1.0 - sq((y-.52)/.457);
	float arc = sqrt(.5 * (curve + sqrt(curve*curve + .0049)));
	float rim = 27.0 + 95.0*tube - radius*arc - (54.0+95.0*tube)*y;
	float inside = x - rim;
	float shell = (1.0-smoothstep(0.03,.22,abs(y-.51)-.417));
	float pocket = (1.0-smoothstep(-40.0,310.0,inside)) * shell;
	float hollow = bell((y-.54)/.35) * bell((inside-30.0)/212.0);
	float along = x + phase;
	float bend = 107.0*sq(face-.61) * (1.0+1.6*pocket);
	float trough = smoothstep(.44,1.37,face);
	vec2 water = vec2(along + bend, depth*(.45+.49*trough) + 52.0*face*face + 45.0*face*cos(x*.004+t));
	vec3 ripple = texture(surface, water/vec2(685.0,460.0) + vec2(0,t*.045)).rgb - .5;
	vec3 capillary = texture(surface, (water + vec2(-t*48.0, t*57.0) + 11.0*ripple.xy)/vec2(355.0,286.0)).rgb - .5;
	vec3 ripples = ripple + capillary*.52;
	float roll = face + (.032+.037*trough)*ripples.b;
	// Shallow, translucent lip over a deep blue-green wall. Sunlight is
	// attenuated with depth, with a second layer of shade inside the tube.
	float transmission = exp(-max(0.0,roll)*3.95) * (.67+.64*sun);
	vec3 watercol = mix(vec3(.012,.148,.208),vec3(.008,.392,.418),bell((roll-.26)/.46));
	watercol += vec3(.227,.437,.328)*transmission;
	watercol += vec3(.024,.077,.061)*sun*bell((roll-.3)/.32);
	watercol *= 1.0 - (.45+.26*tube)*hollow - .24*pocket*bell((y-.28)/.29);
	watercol += vec3(.01,.025,.04)*hollow;
	// Curl striations and the dark space below the overhang.
	float barrel_uv = x + radius * sqrt(max(.01, 1.0-sq((y-.52)/.53))) + 100.0*y;
	vec3 silk = texture(surface, vec2(y*.57-t*.45,(barrel_uv+t*87.0)/285.0)).rgb;
	watercol += vec3(.045,.126,.118)*(silk.z-.49)*pocket;
	float fall = bell((inside-7.0)/32.0) * shell;
	watercol += vec3(.11,.34,.29) * fall * (.55 + silk.g*.8);
	watercol *= 1.0-.33*bell((y-.095)/.047)*bell((x+15.0)/135.0);
	// A soft wave-normal field drives sky and sun reflections. Below the
	// face the view becomes grazing, and horizontal facets mirror the sky.
	float slope = ripples.g*.43 + ripples.b*.13;
	float grazing = smoothstep(.55, 1.07, roll + slope);
	vec3 reflection = mix(vec3(.27,.53,.61),vec3(.87,.75,.58),sun*.87);
	watercol = mix(watercol, reflection, grazing * (.23+.48*sat(.5+2.7*slope)));
	watercol += vec3(.10,.18,.17) * (slope+.21*ripples.r) * (1.0 + grazing);
	float glint = bell((ripples.r*.40+(p.x-850.0)*.00057)/.086);
	float shine = smoothstep(.145,.245, slope+.057*capillary.r) * glint;
	shine *= (.39+.86*grazing+.74*transmission) * (1.0-hollow);
	watercol += vec3(1.0,.87,.64)*shine;
	watercol += vec3(.16,.27,.25)*smoothstep(.24,.37, slope)*(.4+grazing);
	// Long receding traces of bubbles caught in the rip currents.
	vec3 lace = texture(foam, vec2(water.x,water.y+ripple.b*10.0+t*35.0)/vec2(655.0,153.0)).rgb;
	float patches = smoothstep(.44,.9,lace.r+.15*ripples.g)*smoothstep(.53,1.23,roll);
	watercol = mix(watercol,vec3(.72,.89,.87),patches*(.12+lace.b*.82));
	// Broken curtain left of the pocket. Downward, vertical flow transitions
	// to churning bubbles and then to a broad wash at the impact point.
	float drift = 65.0*y*y;
	vec2 film_uv = vec2(x+drift+t*71.0+17.0*fluff,d-t*265.0);
	vec3 film = texture(foam,film_uv/vec2(197.0,752.0)).rgb;
	vec3 blur = texture(surface,film_uv.yx/vec2(590.0,206.0)).rgb;
	float stream = inside + 27.0*fluff + (film.r-.5)*24.0;
	float curtain = 1.0-smoothstep(-7.0,9.0,stream);
	float falloff = smoothstep(.026,.092,y+fluff*.022)*(1.0-smoothstep(.9,1.01,y));
	curtain *= falloff;
	float sunlight = sat(.76-y*.76+.36*film.r+.34*(blur.y-.5));
	vec3 silkcol = mix(vec3(.028,.247,.302),vec3(.60,.864,.805),sunlight);
	silkcol += vec3(.28,.275,.24)*film.b*sunlight + .18*(film.g-.5);
	watercol = mix(watercol, silkcol, curtain);
	watercol += vec3(.24,.25,.21)*bell((stream+8.0)/17.0)*falloff*(.63+film.b);
	float impact = (1.0-smoothstep(-45.0,205.0,x+116.0))*bell((y-.97)/.257);
	vec2 br = vec2(x+t*106.0+d*.17, p.y-t*82.0 + sin(x*.025+t)*10.0);
	vec3 cloud = texture(foam, br/vec2(658.0,580.0)+.033*(fine.rg-.5)).rgb;
	vec3 cloudlet = texture(foam, (br+vec2(t*142.0,t*94.0))/vec2(231.0,170.0)).rgb;
	float density = .58*cloud.x + .26*cloudlet.r + .16*fine.r;
	float shade = .47*cloud.g+.34*cloudlet.g+.19*fine.g;
	float froth = (1.0-smoothstep(-360.0,-62.0,inside+54.0*y)) * (.75+.25*shell);
	froth = max(froth,impact);
	froth = max(froth, (1.0-smoothstep(-380.0,-120.0,x)) * (1.0-smoothstep(.98,1.30,y)));
	float froth_volume = density + froth*1.18 - .97;
	float aerated = smoothstep(-.086,.16,froth_volume);
	aerated *= 1.0-smoothstep(1.0,1.38,y - .19*fluff);
	float sunward = sat(.42+.45*shade+.34*(shade-.5)+.43*(density-.5)-.23*y+.15*impact);
	vec3 whitewater = mix(vec3(.065,.276,.341),light,smoothstep(.08,.89,sunward));
	whitewater += (fine.b*.08+cloudlet.b*.064)*sat(1.0-y);
	whitewater += .21*bell(froth_volume/.16);
	watercol = mix(watercol,whitewater,aerated);
	float apron = y - 1.0 + .085*sin(x*.017+t*3.2) + (lace.r-.5)*.24;
	float wash = (1.0-smoothstep(.1,.53,apron)) * smoothstep(-.22,.19,apron)
			* (1.0-smoothstep(-200.0,130.0,x+220.0*apron));
	watercol = mix(watercol,vec3(.70,.85,.85),sat(wash*(.24+.56*lace.b+.28*cloudlet.r)));
	// Wind tears the translucent edge into fine whitecaps.
	float fringe = depth + (wind-.39)*(5.0+breaking*109.0);
	float start = smoothstep(-.86-breaking*21.0,1.0+breaking*17.0,fringe);
	start = max(start,smoothstep(-2.0,10.0,depth+6.0*fluff));
	float head = (1.0-smoothstep(-1.0,6.0+breaking*(39.0+40.0*fluff),depth+6.0*fluff));
	float feather = sat(.26+breaking*.51+fine.b*.33+fluff*.49);
	watercol = mix(watercol,light,head*feather);
	watercol += vec3(1.0,.76,.44)*sun*.21*bell(depth/18.0);
	col = mix(col,watercol,start);
	// The rail cuts a disturbed trail. Its slope is the recorded pitch of
	// the shortboard, including climb/drop and the current manoeuvre.
	vec2 rel = (p-board)/magnify;
	float r = -rel.x*cos(pitch)-rel.y*sin(pitch);
	float h = rel.y*cos(pitch)-rel.x*sin(pitch);
	float wake_age = max(0.0, r-52.0);
	float path = h + .0013*heading*sq(wake_age) - .035*wake_age + 8.0*fluff;
	float width = 3.4+wake_age*(.096+.082*power);
	vec3 wake_texture = texture(foam,vec2(r-t*323.0,h+9.0*fluff)/vec2(309.0,79.0)).rgb;
	float trail = bell(path / (width*(.69+wake_texture.r))) * smoothstep(13.0,67.0,r)
		* (1.0-smoothstep(47.0,425.0+speed, r));
	float shadow = bell((h-7.0)/9.0)*bell((r-5.0)/69.0);
	col *= 1.0 - .44*shadow;
	col = mix(col,light,sat(trail*(.18+.75*wake_texture.b+.46*wake_texture.g)));
	// A fan of suspended spray against the dark face, with a ballistic upper rim.
	float launch = max(r-43.0,0.0);
	float spray_h = (27.0+power*130.0+speed*.22) * sin(3.14159*sat(launch/306.0));
	float rise = -path / (1.0+spray_h);
	float fan = smoothstep(-.1,.3,rise)*(1.0-smoothstep(.33,1.03,rise-.68*fluff))
		* smoothstep(42.0,78.0,r) * (1.0-smoothstep(87.0,325.0,r));
	col = mix(col,light,sat(fan*(.27+.94*fluff+.41*wake_texture.b+.18*power)));
	if (fallen) {
		float eruption = length((rel+vec2(58.0,31.0))/vec2(140.0,98.0))-.6*fluff;
		col = mix(col,light*(.67+.55*shade),.95*(1.0-smoothstep(.26,1.02,eruption)));
	}
	// Very light falloff in the corners to retain the sun's warmth.
	col *= 1.0-.21*dot(UV-.5,UV-.5);
	COLOR=vec4(col,1.0);
}
