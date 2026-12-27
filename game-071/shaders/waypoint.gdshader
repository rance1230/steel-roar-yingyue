shader_type spatial;
render_mode blend_mix,unshaded,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
uniform vec4 tint : source_color = vec4(1.0,0.78,0.28,1.);
void fragment() {
 vec2 p=(UV-.5)*2.;
 float r=length(p);
 float aa=max(.005,fwidth(r));
 float edge=1.-smoothstep(.013,.013+aa,abs(r-.945));
 float rail=1.-smoothstep(.003,.003+aa,abs(r-.873));
 float spoke=step(.897,r)*step(r,.991)*(1.-smoothstep(.023,.024+aa,min(abs(p.x),abs(p.y))));
 float a=atan(p.y,p.x+.00001);
 float meter=smoothstep(.08,.21,cos(20.*a))*(1.-smoothstep(.014,.014+aa,abs(r-.803)));
 float ping=fract(TIME*.68);
 float pass=(1.-smoothstep(.0,.04,abs(r-ping)))*(1.-ping);
 float line=max(max(edge,max(rail,meter*.83)),spoke);
 ALBEDO=mix(tint.rgb*.65,tint.rgb*1.7,line);
 ALPHA=max(line*.92,(.099+.04*r+pass*.53)*(1.-smoothstep(.91,.96,r)));
}
