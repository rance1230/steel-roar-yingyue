shader_type spatial;
render_mode unshaded, depth_draw_opaque;

// Static theatre outside the playable boundary. One opaque surface per map.
uniform sampler2D ink_map : filter_linear_mipmap, repeat_disable;
uniform int biome = -1;
varying vec3 tone;
varying vec3 world;
varying flat int material_id;
varying vec3 facing_axis;
void vertex() {
    world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    facing_axis = MODEL_NORMAL_MATRIX*NORMAL;
    tone = COLOR.rgb;
    material_id = int(floor(COLOR.a * 255. + .5));
}
void fragment() {
    vec4 ink = texture(ink_map,UV);
    float height = world.y;
    float haze = 1. - smoothstep(-.5,6.2,height);
    vec3 c = tone;
    vec2 cell = vec2(world.x+world.z, height) * vec2(1.77,1.52);
    if (material_id==17) cell*=vec2(.71,1.28);
    if (material_id==18) cell*=vec2(1.19,.83);
    vec2 edge = clamp(fwidth(cell)*.54,vec2(.016),vec2(.32));
    if (material_id==15) {
        float flank = dot(facing_axis,vec3(-.692,.59,.411));
        float rock = ink.r*1.50-.97;
        float high = smoothstep(3.2,10.4,height);
        float relief = .876+.142*flank+.071*high;
        c *= relief + rock*.47;
        if (biome==4) {
            float line = height*.084 + rock*1.41 + facing_axis.y*.54 + flank*.15;
            float snow = smoothstep(.81,1.22,line);
            c = mix(c,vec3(.741,.829,.895)*(.92+.118*flank+rock*.19),snow*.81);
        } else if (biome==1) {
            c *= 1.-.17*smoothstep(.61,.76,ink.r)*(1.-high);
        } else if (biome==6) {
            c += vec3(.37,.082,.009)*ink.b;
            c += vec3(.18,.045,.014)*haze*haze;
        }
        c=mix(c,tone*1.12,.107+haze*.22);
    } else if (material_id==21) {
        c *= .694+.36*ink.r;
        if (biome==4) c+=vec3(.125,.162,.18)*smoothstep(.51,.81,ink.r);
    } else if (material_id==20) {
        c *= biome==5?1.31:.87;
    } else {
        float side = .95 + .11*facing_axis.x + .08*facing_axis.y;
        c *= side * (.84+.163*smoothstep(1.,10.,height));
        if (material_id!=19 && abs(facing_axis.y)<.4) {
            vec2 cell_id = floor(cell);
            vec2 f = abs(fract(cell)-.5);
            vec2 bounds = material_id==17?vec2(.406,.217):vec2(.291,.314);
            vec2 cut = 1.-smoothstep(bounds-edge,bounds+edge,f);
            float pane = cut.x*cut.y;
            float rand = fract(52.982*fract(dot(cell_id, vec2(.06711,.00583))));
            float recess = 1. - smoothstep(.0,.115,abs(fract((cell.x+.4)*.15)-.5));
            c *= 1.-.115*recess;
            vec3 glass = c*vec3(.61,.735,.831)+vec3(.028,.039,.065)*rand;
            if (biome==5) {
                vec3 lamp = mix(vec3(.202,.414,.552),vec3(.73,.484,.268),step(.89,rand));
                glass += lamp*.69*smoothstep(.756,.915,rand);
            } else if (biome==3) {
                glass = mix(glass,vec3(.9,.545,.334),smoothstep(.90,.99,rand)*.43);
            }
            c = mix(c,glass,pane*.94);
        }
        c = mix(c,tone*1.16,haze*.41);
    }
    if (!OUTPUT_IS_SRGB) c=mix(c/12.92,pow((c+.055)*(1./1.055),vec3(2.4)),step(vec3(.04045),c));
    ALBEDO = c;
}
