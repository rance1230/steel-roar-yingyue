uniform vec3 base : source_color;
const int biome=STAGE_BIOME;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
// Authored outside the game from the original static obstacle footprints.
// R contact AO, G compacted soil, B tyre marks and blast pits, A weathering.
uniform sampler2D terrain : repeat_disable, filter_linear_mipmap;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float hash(vec2 a){return fract(52.982*fract(dot(a,vec2(.06711,.00583))));}
float thin(float dist,float width,float aa){return 1.-smoothstep(width-aa,width+aa,dist);}
void fragment(){
 vec4 mask=texture(terrain,p*(1.0/96.0)+.5);
 float wear=mask.a;
 float compact=mask.g;
 float pits=mask.b;
 float footprint=length(fwidth(p));
 float grain=(hash(floor(p*91.))-.5)*(1.-smoothstep(.011,.058,footprint));
 bool paved=biome==2 || biome==3 || biome==5;
 vec2 a=vec2(.93969*p.x-.34202*p.y,.34202*p.x+.93969*p.y)/4.61;
 vec2 b=vec2(.79864*p.x+.60182*p.y,-.60182*p.x+.79864*p.y)/12.98;
 float blend=.27+.35*smoothstep(.15,.84,wear);
 vec3 field=mix(texture(gravel,a).rgb,texture(gravel,b).rgb,blend);
 float luma=dot(field,vec3(.299,.587,.114));
 float variation=(wear-.5)*.31+grain*.095;
 float rough=.84;
 float metal=.0;
 float norm=.7;
 vec3 c=base;
 if(paved){
  vec2 q=p*.48;
  float joint=max(abs(fract(q.x)-.5),abs(fract(q.y)-.5));
  float aa=clamp(.29*footprint,.0007,.026);
  float cut=smoothstep(.492-aa,.492+aa,joint);
  float grout=1.-smoothstep(.066,.174,footprint);
  float panel=hash(floor(q));
  c=base*(.64+.52*luma+variation*.64+.09*(panel-.5)-.29*cut*grout-.088*compact);
  float paint=thin(abs(abs(p.x)-3.2),.061,aa)*step(.38,fract(p.y*.41));
  float flank=thin(abs(abs(p.x)-11.39),.091,aa);
  float cross=thin(abs(abs(p.y)-6.94),.096,aa);
  float shoulder=1.-smoothstep(.22,1.6,abs(abs(p.x)-11.39));
  float patch=step(.37,fract(p.y*.72+p.x*.51))*shoulder*step(.78,shoulder);
  paint=max(paint,max(flank*.66,patch*.62)*step(.06,fract(p.y*.053)));
  paint=max(paint,cross*step(.51,fract(p.x*.72))*smoothstep(3.7,4.1,abs(p.x))*(1.-smoothstep(8.2,8.7,abs(p.x))));
  float rub=clamp(.27+.51*wear+.23*grain+.13*luma,.18,.82);
  c=mix(c,vec3(.78,.505,.165),paint*rub);
  float wet=biome==3?0.:smoothstep(.48,.78,wear+.06*luma);
  c*=1.-.17*wet;
  rough=biome==3?.71:.51-.24*wet;
  rough+=cut*.09+(.5-luma)*.12;
  metal=biome==5?.27:.055;
  norm=biome==5?.51:.69;
 }else if(biome==0){
  vec3 sand=mix(vec3(.51,.336,.191),vec3(.79,.616,.394),clamp(wear*.88,0.,1.));
  c=mix(sand,vec3(.53,.348,.206),.59*compact);
  c*=.79+.45*luma+.07*grain;
  rough=.89-.12*compact;
  norm=.75;
 }else if(biome==1){
  vec3 moss=mix(vec3(.146,.217,.156),vec3(.345,.415,.225),wear);
  float track=smoothstep(.33,.96,compact+.29*(luma-.46)+.091*grain);
  c=mix(moss,vec3(.34,.263,.203)*(.81+wear*.39),track);
  c*=clamp(.58+.97*luma+.098*grain,.55,1.22);
  c+=.085*(field-luma);
  rough=.92-.16*track;
  norm=.85;
 }else if(biome==4){
  float ice=smoothstep(.36,.86,compact+.32*(wear-.5));
  c=mix(vec3(.546,.656,.738),vec3(.338,.505,.636),ice);
  c*=.594+.318*luma+variation*.65;
  rough=.84-.36*ice;
  norm=.67;
 }else{
  vec3 slag=mix(vec3(.117,.113,.147),vec3(.245,.23,.236),wear);
  c=slag*(.63+.84*luma-.094*compact+.12*grain);
  c=mix(c,vec3(.088,.079,.083),.67*(1.-smoothstep(.79,1.95,abs(p.y))));
  rough=.77+.21*(.5-wear);
  metal=.13;
  norm=.95;
 }
 vec2 na=texture(relief,a).rg-.5;
 vec2 nb=texture(relief,b).rg-.5;
 vec2 t1=vec2(.93969*na.x+.34202*na.y,-.34202*na.x+.93969*na.y);
 vec2 t2=vec2(.79864*nb.x-.60182*nb.y,.60182*nb.x+.79864*nb.y);
 NORMAL_MAP=vec3(mix(t1,t2,blend)+.5,1.);
 NORMAL_MAP_DEPTH=norm*(1.-.22*compact);
 float ao=1.-.51*mask.r;
 ALBEDO=max(c*ao*(1.-pits*(paved?.48:.43)),vec3(.022));
 METALLIC=metal;
 ROUGHNESS=clamp(rough+.07*pits,.18,.96);
 AO=ao;
 AO_LIGHT_AFFECT=.22;
 if(biome==6){
  EMISSION=vec3(.24,.051,.002)*(1.-smoothstep(.62,2.35,abs(p.y)))*(.42+.69*wear);
 }else if(biome==5){
  EMISSION=c*.063;
 }
}
