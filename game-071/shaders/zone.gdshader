shader_type spatial;
render_mode specular_schlick_ggx;
uniform int zone;
uniform vec3 tint:source_color;
uniform sampler2D terrain : filter_linear_mipmap, repeat_disable;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float field(vec2 v){
 vec2 v2=fract(v/96.);
 vec2 mirrored=.5-abs(v2-.5);
 return texture(terrain,mirrored*1.59+.103).a;
}
void fragment(){
 float t=TIME*.59;
 float scale=length(fwidth(p));
 vec3 c=tint;
 vec3 glow=vec3(0.);
 float rough=.31;
 float metal=.16;
 if(zone==6){
  // Slowly drifting basalt rafts split the incandescent channel. No white specular line.
  float a=field(p*1.7+vec2(t*.55,9.3));
  float b=field(p*4.2-vec2(t*.88,.21*t));
  float fracture=field(vec2(p.x*.93+t*.4,p.y*3.65+8.*a)+vec2(25.,19.));
  float center=1.-smoothstep(.53,1.11,abs(p.y+.23*(a-.5)));
  float hot=(.69*a+.31*b)*.79+.28*center+.12*(fracture-.49);
  float seam=(1.-smoothstep(.008,.073,abs(fracture-.51)))*center;
  float vein=max(smoothstep(.56,.74,hot),seam*.91);
  float core=smoothstep(.78,.95,hot+.09*b);
  c=mix(vec3(.086,.051,.055),vec3(.423,.095,.022),smoothstep(.41,.68,hot));
  glow=vec3(.24,.033,.003)*smoothstep(.39,.59,hot)+vec3(.91,.176,.009)*vein+vec3(.37,.48,.069)*core;
  rough=.84-.28*vein;
  metal=.026;
 }else if(zone==5){
  vec2 tile=abs(fract(p*2.)-.5);
  float seam=max(tile.x,tile.y);
  float aa=clamp(scale*.35,.002,.046);
  float wire=smoothstep(.485-aa,.485+aa,seam);
  float stud=smoothstep(.415,.485,min(tile.x,tile.y));
  float pulse=.5+.5*sin(t*4.6-p.y*1.39);
  c=tint*(.68+.28*field(p*3.));
  glow=tint*(.17+wire*(.53+.13*pulse)+.44*stud);
  glow+=vec3(.015,.060,.083)*smoothstep(.84,1.,abs(UV.y-.5)*2.);
  rough=.37;
  metal=.28;
 }else if(zone==4){
  float frost=field(p*2.34+vec2(1.,24.));
  float seam=field(vec2(p.x*2.+1.8*frost,p.y*2.3+4.));
  float crack=(1.-smoothstep(.002,.049,abs(seam-.549)))*smoothstep(.42,.73,frost);
  float lip=smoothstep(.69,1.06,abs(p.y)+.34*(seam-.6));
  c=mix(vec3(.193,.399,.516),vec3(.454,.637,.725),frost);
  c=mix(c,vec3(.69,.79,.85),clamp(crack*.61+lip*.81,0.,1.));
  rough=mix(.29,.63,lip*.78+frost*.21);
  metal=.071;
 }else if(zone==2){
  float a=field(vec2(p.x*1.08+t*.69,p.y*6.4-t*.28)+3.);
  float b=field(vec2(p.x*1.73-t*.49,p.y*7.56+t*.31)+23.);
  float ripple=a*.51+b*.49;
  float lip=smoothstep(.68,1.06,abs(p.y)+.31*(ripple-.48));
  c=mix(vec3(.065,.203,.258),vec3(.214,.458,.573),ripple);
  c+=vec3(.123,.17,.19)*max(smoothstep(.6,.8,ripple),lip*smoothstep(.36,.68,a));
  rough=.23+.17*lip;
  metal=.18;
 }else{
  float a=field(p*3.1+vec2(.2*t,.0));
  c*=.61+.83*a;
  c+=vec3(.023,.017,.064)*smoothstep(.48,.73,a);
  rough=.29+.22*a;
 }
 ALBEDO=c;
 EMISSION=glow;
 ROUGHNESS=rough;
 METALLIC=metal;
}
