shader_type spatial;
render_mode specular_schlick_ggx;
uniform bool ace=false;
uniform float impact=0.0;
uniform float combat_rim=0.0;
uniform vec3 rim_tint : source_color = vec3(0.76, 0.90, 1.0);
varying vec3 object_p;
varying vec3 object_n;
void vertex(){
 object_p=VERTEX;
 object_n=NORMAL;
}
void fragment(){
 vec3 c=COLOR.rgb;
 bool lit=c.g>.54 && c.b>.56 && c.r<.09;
 float pearl=smoothstep(.35,.8,c.r)*smoothstep(.35,.8,c.b);
 if(ace && pearl>.1){c=mix(c,vec3(.68,.041,.026),pearl);}
 if(ace && c.b>c.r*2.0 && !lit){c=vec3(.042,.033,.065);}
 if(!lit){c=max(c,vec3(0.04,0.045,0.055));}
 float footprint=length(fwidth(object_p));
 float grain=fract(52.982*fract(dot(floor(object_p.xy*vec2(130.,750.)+object_p.z*190.),vec2(.06711,.00583))));
 grain=mix(grain,.5,smoothstep(.005,.021,footprint));
 float detail=1.0-smoothstep(0.010,0.038,footprint);
 vec3 on=normalize(object_n);
 vec3 w=on*on;
 vec3 q=(object_p+vec3(0.025,0.055,0.085))*vec3(3.6,4.4,3.2);
 vec3 dist=abs(fract(q+0.5)-0.5);
 vec3 aa=clamp(fwidth(q),vec3(0.002),vec3(0.22));
 vec3 groove=1.0-smoothstep(vec3(0.002),vec3(0.014)+aa,dist);
 float seam=dot(w,max(groove.yzx,groove.zxy))*detail;
 float base_ao=mix(0.78,1.0,smoothstep(0.0,0.34,max(object_p.y,0.0)));
 float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
 float rim=1.-ndv;
 float edge=rim*rim*rim;
 // Painted ceramic panels, brushed gunmetal and cool clearcoat at grazing angles.
 float steel=1.-pearl;
 float brush=grain-.5;
 float band=smoothstep(.24,.82,NORMAL.y+.27*NORMAL.x);
 float coat=band*band*(.038+.046*pearl);
 // Broad overhead softbox and a second, narrow lacquer reflection on curved bevels.
 vec3 ray=reflect(-VIEW,NORMAL);
 float strip=1.-smoothstep(.018,.13,abs(ray.y+.18*ray.x-.42));
 float sheen=strip*strip*(.041+.046*steel)*(.54+edge);
 coat+=sheen;
 vec3 hemi=vec3(0.026,0.036,0.050)*(0.45+0.55*clamp(NORMAL.y,-0.5,1.0))*mix(0.65,1.0,base_ao);
 // Only night and lava use the high-rim presets (0.72 and 0.74).
 if (combat_rim >= 0.70) { hemi *= (1.0 + 0.70 * combat_rim); }
 vec3 rim_dir=normalize(vec3(-0.62,0.42,-0.66));
 float rim_fres=pow(max(1.0-ndv,0.0001),2.4);
 float rim_mask=smoothstep(-0.15,0.72,dot(NORMAL,rim_dir));
 vec3 studio_rim=rim_tint*rim_fres*rim_mask*(0.42*combat_rim);
 ALBEDO=c*(.90+brush*(.045+.085*steel))*(1.-.24*pearl)*(1.0-0.14*seam)*base_ao;
 METALLIC=mix(.62,.16,pearl);
 ROUGHNESS=clamp(.285+.095*steel-.045*band+brush*(.045+.12*steel)+0.06*seam,0.18,0.72);
 EMISSION=vec3(0.14,0.28,0.43)*edge*0.36+vec3(.66,.85,1.)*coat+hemi+studio_rim+c*.042+vec3(.9,.35,.08)*impact;
 if(lit){
  ALBEDO=ace?vec3(0.55,0.10,0.01):vec3(0.01,0.30,0.42);
  float lens=pow(max(ndv,0.0001),1.8);
  EMISSION=ace?mix(vec3(1.15,0.16,0.01),vec3(1.55,0.46,0.04),lens):mix(vec3(0.0,0.62,0.96),vec3(0.18,0.92,1.12),lens);
 }
}
