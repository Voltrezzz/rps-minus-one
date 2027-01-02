shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 filament;
uniform float menu;
uniform bool grain;
uniform float trauma;
uniform float pulse;
uniform float fade;
uniform float awake = 1.;
uniform bool eyelids = true;

float droplets(vec2 p) {
    vec2 tile = floor(p);
    float r = fract(sin(dot(tile,vec2(37.27, 87.91)))*5181.);
    vec2 center = .23 + .54 * fract(vec2(43.17,18.51)*r);
    vec2 d = fract(p)-center;
    float shape = length(d*vec2(1.1,.76+r*.22));
    return (1.0-smoothstep(.035,.045+.14*fract(8.73*r),shape))*step(.74,r);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    vec3 source = textureLod(frame, uv, 0.0).rgb;
    vec2 p = uv - vec2(0.5,0.49);
    float radius2 = dot(p,p);
    float edge = smoothstep(0.04,0.48,radius2);
    float luma = dot(source,vec3(.299,.587,.114));
    vec3 col = mix(vec3(luma),source,0.87);
    // Cool the unlit concrete, keeping the practical's warm highlights.
    col *= mix(vec3(0.72,0.93,1.02),vec3(1.08,0.99,0.91),smoothstep(.08,.66,luma));
    col *= 1.0 - .78*edge;
    vec2 d = uv - filament;
    d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
    float distance2 = dot(d,d);
    col += vec3(1.0,0.66,0.30) * (.23*exp(-49.0*distance2)+.09*exp(-9.0*distance2));
    col *= 1.0 - menu * .82 * (1.0 - smoothstep(0.17,0.64,uv.x));
    if (grain) {
        vec3 seed = vec3(FRAGCOORD.xy, floor(TIME*19.0));
        float n = fract(52.982 * fract(dot(seed,vec3(0.06711,0.00583,0.0173))));
        col += (n-0.5)*.034;
    }
    if (pulse > 0.) {
        col = mix(col,textureLod(frame,uv+(uv-.5)*.024*pulse,0.).rgb,.28);
        col *= 1.-.37*pulse*edge;
    }
    if (trauma > 0.) {
        vec2 offset = (uv-.5)*.045*trauma;
        col = mix(col,textureLod(frame,uv+offset,0.).rgb,.34);
        float blood = droplets(uv*vec2(33.,17.)+vec2(sin(uv.y*18.),sin(uv.x*14.))) + droplets(uv*vec2(107.,65.));
        col = mix(col,vec3(.39,.008,.007),trauma*clamp(edge*1.25+.28+blood,0.,1.));
    }
    if (awake < 1.) {
        float aperture = abs(p.y + .065*p.x*p.x);
        float lid = 1.-smoothstep(.72*awake-.16,.72*awake,aperture);
        col *= awake * (eyelids ? lid : 1.);
    }
    COLOR = vec4(col*(1.-fade),1.0);
}
