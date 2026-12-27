shader_type spatial;
render_mode specular_schlick_ggx;
uniform bool ace=false;
uniform float eye_mask=-1.;
uniform float impact=0.0;
uniform float hangar_rim=0.0;
uniform float combat_rim=0.0;
uniform vec3 rim_tint : source_color = vec3(0.76, 0.90, 1.0);
varying vec3 object_p;
varying vec2 finish;
void vertex(){
 object_p=VERTEX;
 // Blender finish, packed per face into the existing RGBA8 stream.
 float code=floor(COLOR.a*255.+.5);
 float metal=floor(code/16.);
 finish=vec2(metal/15.,(code-16.*metal)*.05);
}
void fragment(){
 vec3 c=COLOR.rgb;
 bool lit=c.g>.54 && c.b>.56 && c.r<.09;
 float pearl=smoothstep(.35,.8,c.r)*smoothstep(.35,.8,c.b);
 if(!ace){c=mix(c,c*vec3(1.015,1.00,0.965),pearl*0.50);}
 if(ace && pearl>.1){c=mix(c,vec3(.68,.041,.026),pearl);}
 if(ace && c.b>c.r*2.0 && !lit){c=vec3(.042,.033,.065);}
 if(!lit){c=max(c,vec3(0.060,0.068,0.088));}
 // Fade subpixel brushing completely in distant combat views.
 float grain=fract(52.982*fract(dot(floor(object_p.xy*vec2(130.,750.)+object_p.z*190.),vec2(.06711,.00583))));
 float brush=(grain-.5)*(1.-smoothstep(.005,.021,length(fwidth(object_p))));
 float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
 float edge=1.-ndv;
 edge=edge*edge*edge;
 float gloss=1.-smoothstep(.30,.63,finish.y);
 float band=smoothstep(.24,.82,NORMAL.y+.27*NORMAL.x);
 vec3 ray=reflect(-VIEW,NORMAL);
 float strip=1.-smoothstep(.014,.115,abs(ray.y+.18*ray.x-.42));
 float coat=gloss*(band*band*(.032+.049*pearl)+strip*strip*(.065+.115*finish.x)*(.58+edge));
 vec3 bounce=vec3(.055,.091,.14)*smoothstep(.31,.8,-ray.y)*finish.x;
 vec3 hemi=vec3(0.065,0.075,0.095)*(0.45+0.55*clamp(NORMAL.y,-0.5,1.0));
 // Only night and lava use the high-rim presets (0.72 and 0.74).
 if (combat_rim >= 0.70) { hemi *= (1.0 + 0.55 * combat_rim); }
 vec3 rim_dir=normalize(vec3(-0.68,0.48,0.55));
 float rim_fres=pow(max(1.0-ndv,0.0001),2.15);
 float rim_mask=smoothstep(-0.25,0.72,dot(NORMAL,rim_dir));
 vec3 studio_rim=rim_tint*rim_fres*rim_mask*(0.52*hangar_rim+0.44*combat_rim);
 ALBEDO=c*(.91+brush*(.047+.09*finish.x))*(1.-.24*pearl);
 METALLIC=finish.x;
 ROUGHNESS=clamp(finish.y-.035*band+brush*(.046+.14*finish.x),.14,.83);
 EMISSION=vec3(0.14,0.28,0.43)*edge*(0.26+0.30*gloss)+vec3(.73,.87,1.)*coat+bounce+hemi+studio_rim+c*.085+vec3(.9,.35,.08)*impact;
 if(lit && object_p.y<eye_mask){ALBEDO=vec3(.003,.005,.012);EMISSION=vec3(0.);}
 else if(lit){
  ALBEDO=ace?vec3(0.55,0.10,0.01):vec3(0.01,0.30,0.42);
  float lens=pow(max(ndv,0.0001),1.8);
  EMISSION=ace?mix(vec3(1.15,0.16,0.01),vec3(1.55,0.46,0.04),lens):mix(vec3(0.0,0.62,0.96),vec3(0.18,0.92,1.12),lens);
 }
}
