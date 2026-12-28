shader_type spatial;
render_mode specular_schlick_ggx;
uniform float hangar_rim=0.0;
uniform float combat_rim=0.0;
uniform vec3 rim_tint : source_color = vec3(0.76, 0.90, 1.0);
varying vec3 object_p;
varying vec3 object_n;
varying vec2 finish;
varying vec3 pigment;
void vertex(){
 object_p=VERTEX;
 object_n=NORMAL;
 float code=floor(COLOR.a*255.+.5);
 float metal=floor(code/16.);
 finish=vec2(metal/15.,(code-16.*metal)*.05);
 // SurfaceTool writes sRGB paint bytes. Compatibility shades in sRGB.
 pigment=COLOR.rgb;
 if(!OUTPUT_IS_SRGB){
  pigment=mix(pigment/12.92,pow((pigment+.055)/1.055,vec3(2.4)),step(vec3(.04045),pigment));
 }
}
float grain(vec2 cell){
 return fract(52.982*fract(dot(cell,vec2(.06711,.00583))));
}
void fragment(){
 vec3 n=normalize(object_n);
 vec3 weight=n*n;
 vec3 p=object_p;
 float footprint=length(fwidth(p));
 float detail=1.-smoothstep(0.012,0.045,footprint);
 float brushing=1.-smoothstep(0.005,0.022,footprint);
 float fine_detail=1.-smoothstep(0.007,0.026,footprint);
 // Groove coordinates on each plane. Long-stroke brushing runs down Z.
 vec3 q=(p+vec3(.034,.087,.124))*vec3(5.4,6.7,3.8);
 vec3 dist=abs(fract(q+.5)-.5);
 vec3 aa=clamp(fwidth(q),vec3(.002),vec3(.2));
 vec3 groove=1.-smoothstep(vec3(.002),vec3(.016)+aa,dist);
 float seam=dot(weight,max(groove.yzx,groove.zxy))*detail;
 float metal=finish.x;
 float shroud=1.0-smoothstep(0.28,0.55,metal);
 vec3 q2=(p+vec3(0.091,0.043,0.058))*vec3(11.6,13.4,8.2);
 vec3 dist2=abs(fract(q2+0.5)-0.5);
 vec3 aa2=clamp(fwidth(q2),vec3(0.003),vec3(0.25));
 vec3 groove2=1.0-smoothstep(vec3(0.002),vec3(0.012)+aa2,dist2);
 float seam2=dot(weight,max(groove2.yzx,groove2.zxy))*fine_detail*shroud;
 float total_seam=clamp(seam+seam2*0.55,0.0,1.0);
 float bevel_edge=clamp(length(fwidth(n))*1.15,0.0,1.0)*detail;
 float brush=0.;
 if(brushing>0.){
  vec3 cells=floor(p*vec3(315.,315.,27.));
  brush=(dot(weight,vec3(grain(cells.yz),grain(cells.xz),grain(cells.xy)))-.5)*brushing;
 }
 float gloss=1.-smoothstep(.25,.50,finish.y);
 float white=(1.-smoothstep(.22,.47,metal))*smoothstep(.55,.83,pigment.b);
 float gold=smoothstep(.72,.8,metal);
 float gunmetal=smoothstep(0.45,0.72,metal)*(1.0-gold);
 float shroud_side=(1.0-abs(n.y))*(1.0-smoothstep(0.12,0.30,abs(metal-0.58)))*abs(n.x)*(1.0-gold);
 // P3A-5 restrained PG/RG stepped panel recess, vent slits, and corner fasteners on side receivers.
 vec2 sp=vec2(p.z*4.6+0.15,p.y*5.0+0.42);
 // Compute derivatives in uniform control flow before masking receiver-only paint.
 vec2 sp_fw=fwidth(sp);
 float plate_recess=0.0;
 float side_sheen=0.0;
 if(shroud_side!=0.0 && detail>0.0){
  float step_aa=clamp(sp_fw.y+sp_fw.x*0.5,0.004,0.18);
  float slit_aa=clamp(length(vec2(sp_fw.x*9.5,sp_fw.y*3.8)),0.005,0.28);
  float rivet_aa=clamp(length(sp_fw),0.004,0.12);
  vec2 sl=fract(sp)-0.5;
  float tile_fade=(1.0-smoothstep(0.41,0.47,abs(sl.x)))*(1.0-smoothstep(0.41,0.47,abs(sl.y)));
  float step_profile=clamp((sl.x+0.04)*1.6,-0.11,0.11);
  float step_delta=sl.y-step_profile;
  float step_seam=(1.0-smoothstep(0.010,0.028+step_aa,abs(step_delta)))*tile_fade;
  float step_hi=(1.0-smoothstep(0.0,0.032+step_aa,abs(step_delta-0.030)))*smoothstep(-0.008,0.008,step_delta)*tile_fade;
  float in_vent_box=(1.0-smoothstep(0.17,0.22,abs(sl.x-0.04)))*(1.0-smoothstep(0.06,0.09,abs(sl.y+0.25)));
  float slit_coord=sl.x*9.5+sl.y*3.8;
  float vent_slit=(1.0-smoothstep(0.08,0.16+slit_aa,abs(fract(slit_coord)-0.5)))*in_vent_box*fine_detail;
  vec2 rivet_d=abs(sl)-vec2(0.34,0.30);
  float rivet_r=length(rivet_d);
  float rivet=(1.0-smoothstep(0.018,0.034+rivet_aa,rivet_r))*fine_detail;
  float rivet_ring=(1.0-smoothstep(0.0,0.018+rivet_aa,abs(rivet_r-0.042)))*fine_detail;
  plate_recess=clamp(step_seam*0.75+vent_slit*0.90+rivet*0.65,0.0,1.0)*shroud_side*detail;
  side_sheen=(step_hi*0.45+rivet_ring*0.30+bevel_edge*0.55)*shroud_side*detail;
 }
 float soot=smoothstep(.93,1.65,p.z)*smoothstep(.43,.5,finish.y)*.065;
 float value=1.+n.y*.054+clamp(p.y*.085,-.022,.022)-soot;
 vec3 paint=mix(pigment,vec3(0.93,0.92,0.89),white*0.50)*(1.0-0.25*white);
 paint=mix(paint,paint*0.86,gunmetal);
 paint=mix(paint,paint*vec3(1.12,0.98,0.78),gold);
 paint=max(paint,vec3(0.042,0.048,0.060));
 vec3 bevel_tint=mix(vec3(1.0),vec3(1.0,0.80,0.42),gold);
 ALBEDO=paint*value*(1.0-0.16*total_seam-0.18*plate_recess+0.095*brush)+bevel_tint*(bevel_edge*0.075)+paint*(side_sheen*0.14);
 METALLIC=metal;
 ROUGHNESS=clamp(finish.y+0.052*total_seam+0.072*plate_recess+0.105*brush-0.015*n.y-0.05*gold-0.06*bevel_edge-0.045*side_sheen,0.16,0.62);
 float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
 float edge=1.-ndv;
 edge=edge*edge*edge;
 vec3 ray=reflect(-VIEW,NORMAL);
 float band=1.-smoothstep(.012,.17,abs(ray.y+ray.x*.22-.37));
 float strip=1.-smoothstep(0.002,mix(0.036,0.024,gold),abs(ray.y+ray.x*.22-.46));
 vec3 tint=mix(vec3(.80,.92,1.),vec3(1.0,0.76,0.28),gold);
 vec3 soft=tint*(band*band*.094+strip*0.096)*(.28+.72*gloss)*mix(1.0,1.38,gold);
 vec3 hemi=vec3(0.028,0.038,0.052)*(0.45+0.55*clamp(NORMAL.y,-0.5,1.0));
 vec3 rim_dir=normalize(vec3(-0.62,0.42,-0.66));
 float rim_fres=pow(max(1.0-ndv,0.0001),2.4);
 float rim_mask=smoothstep(-0.15,0.72,dot(NORMAL,rim_dir));
 vec3 studio_rim=rim_tint*rim_fres*rim_mask*(0.58*hangar_rim+0.42*combat_rim);
 EMISSION=soft+vec3(0.14,0.28,0.43)*edge*(0.16+0.20*gloss)+hemi+studio_rim+bevel_tint*(bevel_edge*0.028)+vec3(0.76,0.88,1.0)*(side_sheen*0.032)+paint*.034;
}
