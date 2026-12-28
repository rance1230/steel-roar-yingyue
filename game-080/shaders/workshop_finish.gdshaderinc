// Full material in one opaque draw per rigid part. Alpha is data throughout.
uniform sampler2D ink_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D finish_map : filter_linear_mipmap, repeat_disable;
#ifdef FLEET_COAT
const bool vehicle=true;
#else
const bool vehicle=false;
#endif
uniform float combat_rim=0.0;
uniform vec3 rim_tint : source_color = vec3(.76,.90,1.0);
uniform float scene_dark_scale=1.0;
uniform vec3 scene_tint : source_color = vec3(1.);
uniform float stripe_gain=1.0;
uniform float impact=0.0;
#ifdef SITE_COAT
uniform int biome=-1;
#else
const int biome=-1;
#endif
varying vec3 pigment;
varying vec3 world;
varying vec3 axis;
varying flat int part;
void vertex(){
 pigment=COLOR.rgb;
 if(!OUTPUT_IS_SRGB){
  pigment=mix(pigment/12.92,pow((pigment+.055)/1.055,vec3(2.4)),step(vec3(.04045),pigment));
 }
 part=int(floor(COLOR.a*255.+.5));
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec4 ink=texture(ink_map,UV);
 vec4 finish=texture(finish_map,UV);
 float ao=clamp(finish.a,.20,1.);
 float rough=finish.b;
 float metal=.27;
 float depth=.76;
 float up=smoothstep(.31,.96,axis.y);
 float facing=clamp(dot(NORMAL,VIEW),0.,1.);
 float edge=1.-facing;
 edge=edge*edge*edge;
 vec3 c=pigment*ink.r*1.515;
 vec3 glow=vec3(0.);
 float heel=mix(vehicle?.74:.61,1.,smoothstep(.0,vehicle?.45:.84,world.y));
 bool organic=(part>=6&&part<=10)||part==13;
 bool luminous=part==4||part==14;
#ifdef SITE_COAT
 if(organic){
  metal=0.;
  rough=clamp(rough,.51,.96);
  depth=part==9?.62:1.04;
  c=mix(c,vec3(.77,.77,.73),ink.g);
  if(part==6){
   c=mix(c,c*vec3(1.45,1.38,.75),ink.b);
   float moss=smoothstep(.47,.84,axis.y+ink.r*.67-.37);
   if(biome==1)c=mix(c,vec3(.24,.36,.17)*ink.r*1.62,.65*moss);
  }else if(part==8){
   float embers=ink.b*(.56+.44*(1.-up));
   glow+=vec3(1.05,.19,.02)*embers;
   c*=1.-.38*embers;
  }else if(part==9){
   c*=.82+.31*up;
   glow+=c*.078;
  }
  if(part==7){
   c*=.88;
   depth=.49;
  }
  if(part==9)glow+=vec3(.015,.032,.020);
  if(biome==4 && part!=13){
   float frost=smoothstep(.26,.65,axis.y+.84*(ink.r-.66));
   c=mix(c,vec3(.518,.622,.704)*(.59+.52*ink.r),frost*(part==9?.73:.88));
   rough=mix(rough,.68,frost);
  }
 }else
#endif
#ifndef FLEET_COAT
 if(part==26){
  c=mix(vec3(.046,.069,.082),vec3(.831,.876,.865),ink.a);
  depth=.0;
  rough=.57;
  ao=.94;
  metal=.09;
 }else
#endif
#ifdef SITE_COAT
 if(part==22){
  // Wall and recessed windows share the actual facade geometry.
  vec2 st=vec2(world.x+world.z,world.y-.17)*vec2(1.55,.962);
  vec2 f=abs(fract(st)-.5);
  float glass=(1.-smoothstep(.30,.34,f.x))*(1.-smoothstep(.12,.18,f.y));
  glass*=smoothstep(.84,1.34,world.y)*(1.-smoothstep(.38,.43,abs(fract(st.x*.20)-.5)));
  float id=fract(52.982*fract(dot(floor(st), vec2(.06711,.00583))));
  c=mix(c,vec3(.091,.163,.198)+vec3(.064,.073,.087)*id,glass);
  if(biome==5)glow+=mix(vec3(.11,.25,.34),vec3(.73,.52,.285),step(.63,id))*glass*smoothstep(.36,.59,id);
  rough=mix(.78,.21,glass);
  depth=.61*(1.-glass);
  metal=.06+.32*glass;
 }else
#endif
 {
#ifdef FLEET_COAT
  if(part==23||part==24){
   bool steel=part==24;
   metal=steel?.735:.035;
   rough=steel?clamp(rough,.33,.52):max(.72,rough);
   depth=steel?.68:1.04;
   float grazing=1.-facing*facing;
   glow+=vec3(.052,.065,.077)*(steel?.87:.38)*(.6+.62*grazing+.44*combat_rim);
  }else
#endif
  if(part==1){
   metal=.80;
   rough=clamp(rough+.02,.24,.61);
  }else if(part==2||part==12){
   metal=.05;
   rough=max(.66,rough);
   c=max(c,vec3(.075,.086,.098));
  }else if(part==3){
   metal=.41;
   rough=.135;
   depth=.12;
   glow+=vec3(.045,.13,.17)*(.50+edge*1.5+ink.g);
  }else if(luminous){
   metal=.02;
   glow+=pigment*(part==14?.69:.81);
   rough=.21;
  }else if(part==5){
   metal=.018;
   rough=max(.62,rough);
   depth=.91;
  }else if(part==11){c*=stripe_gain;}
  float chipped=ink.a*(part==5?.25:.86);
  c=mix(c,vec3(.53,.59,.63),chipped);
  metal=mix(metal,.87,chipped);
  c=mix(c,vec3(.88,.915,.87),ink.g);
  c=mix(c,vec3(.99,.61,.095),ink.b);
  metal*=1.-.75*max(ink.g,ink.b);
  // Narrow sky reflection plus a softer bounce from the lower housing.
  vec3 ray=reflect(-VIEW,NORMAL);
  float lobe=1.-smoothstep(.025,.16,abs(ray.y+ray.x*.25-.42));
  float shine=(1.-smoothstep(.26,.7,rough))*(.4+.6*ao);
  float band=smoothstep(.21,.81,NORMAL.y+.27*NORMAL.x);
  glow+=vec3(.78,.89,1.)*shine*(.036*band*band+.135*lobe*lobe*(.64+edge));
  glow+=vec3(.064,.092,.12)*(edge*.45+metal*.42*smoothstep(.22,.68,-ray.y));
 }
 NORMAL_MAP=vec3(finish.rg,1.);
 NORMAL_MAP_DEPTH=depth;
 c*=heel*mix(.79,1.,ao);
#ifdef FLEET_COAT
 {
  if(!luminous){ c *= 1.-up*.11; }
  float key=smoothstep(-.23,.73,dot(NORMAL,vec3(-.63,.44,.61)));
  glow+=rim_tint*edge*key*(.10+.40*combat_rim);
  glow+=vec3(.045,.055,.073)*(.77+.23*up)*(1.+.55*combat_rim)*heel;
  glow+=vec3(.9,.35,.08)*impact;
 }
#else
 {
  c*=scene_dark_scale*scene_tint;
  glow+=vec3(.022,.028,.035)*ao;
#ifdef SITE_COAT
  if(organic){
   float haze=smoothstep(22.,55.,length(VERTEX))*.61;
   vec3 air=biome==4?vec3(.52,.63,.76):(biome==0?vec3(.68,.49,.32):(biome==1?vec3(.315,.44,.398):vec3(.29,.13,.102)));
   c*=1.-haze*.79;
   glow+=air*haze*.69;
  }
  if(biome==5 || biome==6)glow+=vec3(.023,.025,.034)*(.5+.5*up);
  if(biome==6)glow+=vec3(.154,.042,.009)*max(0.,.91-abs(world.z)*.32)*max(0.,1.-world.y*.62);
#endif
 }
#endif
 ALBEDO=clamp(c,vec3(.021),vec3(.95));
 AO=ao;
 AO_LIGHT_AFFECT=.24;
 ROUGHNESS=clamp(rough,.13,.96);
 METALLIC=metal;
 EMISSION=glow;
}
