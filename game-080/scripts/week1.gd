extends RefCounted
# Bottom-right anchor, radius. The six cached panels and the HUD shell use the same data.
const KEYS=["combo","guard","boost","missile","support","shoot","shell"]
const LAYOUT=[Vector3(181,166,46),Vector3(210,62,47),Vector3(63,199,44),Vector3(314,139,36),Vector3(277,223,35),Vector3(88,83,58),Vector3(308,51,36)]
static func center(size,i):
 var k=LAYOUT[i]
 return size-Vector2(k.x,k.y)
static func region(size,i):
 var d=Vector2.ONE*(LAYOUT[i].z+3)
 return Rect2(center(size,i)-d,d*2)
static func accepts(key,rect,pos):
 return !(key in KEYS) or pos.distance_squared_to(rect.get_center())<=rect.size.x*rect.size.x*.25
static func line(n,c,points,tint,width=2.5):
 var poly=PackedVector2Array()
 for pt in points:poly.append(c+Vector2(pt[0],pt[1]))
 n.draw_polyline(poly,tint,width,true)
static func symbol(n,c,i,tint):
 match i:
  0:
   line(n,c,[[-8,3],[6,-11],[12,-12],[11,-6],[-3,8]],tint)
   line(n,c,[[-12,0],[0,12]],tint,3.)
   line(n,c,[[-12,12],[-6,6]],tint,4.)
  1:
   line(n,c,[[0,-12],[11,-8],[10,2],[7,7],[0,12],[-7,7],[-10,2],[-11,-8],[0,-12]],tint)
   line(n,c,[[0,-7],[0,7]],tint,3.)
  2:
   for y in [-5,4]:line(n,c,[[-12,y+6],[0,y-2],[12,y+6]],tint,3.5)
  3:
   line(n,c,[[-8,2],[2,-8],[10,-10],[8,-2],[-2,8],[-8,2]],tint,2.2)
   line(n,c,[[-10,10],[-5,5]],tint)
   line(n,c,[[-2,-3],[3,2]],tint,2.)
  4:
   line(n,c,[[-13,4],[-3,-2],[0,-10],[3,-2],[13,4],[3,3],[0,9],[-3,3],[-13,4]],tint,2.3)
  5:
   n.draw_arc(c,13,0,TAU,36,tint,3.,true)
   for a in 4:
    var v=Vector2.RIGHT.rotated(a*PI*.5)
    n.draw_line(c+v*9,c+v*19,tint,3.,true)
   n.draw_circle(c,4,tint)
  6:
   for a in 8:
    var v=Vector2.RIGHT.rotated(a*PI*.25)
    n.draw_line(c+v*5,c+v*(12 if a%2==0 else 9),tint,2.5,true)
   n.draw_circle(c,2,tint)
static func draw(g,n,c,i,active,cd):
 var r=LAYOUT[i].z
 var small=r<40
 var fire=i==5
 var accent=g.amber if fire or i==6 else g.aqua
 var lit=active or fire
 var ink=g.ink if lit else g.white
 n.draw_circle(c,r+2,Color("031523bc"),true,-1,true)
 n.draw_circle(c,r-1,(g.white if fire and active else g.amber) if lit else Color("102e42ea") if !small else Color("0a2339e8"),true,-1,true)
 n.draw_arc(c,r-1,0,TAU,56,g.white if active else accent if !small else Color("7dabbf"),2.5 if !small else 1.5,true)
 if cd>0:
  var limit=g.missile_delay() if i==3 else 15. if i==4 else 3.6
  var fraction=clampf(cd/limit,0.,1.)
  n.draw_arc(c,(r-3)*.5,-PI*.5,TAU*fraction-PI*.5,36,Color("617d9680"),r-3)
  n.draw_arc(c,r-2,-PI*.5,TAU*(1.-fraction)-PI*.5,42,accent,3.,true)
 elif !small:
  n.draw_arc(c,r-6,PI*.24,PI*.76,26,Color("60380d8e") if lit else Color("3caab8b8"),1.4,true)
 symbol(n,c-Vector2(0,13 if fire else 9 if small else 11),i,ink if lit or cd>0 else accent)
 var label=g.ACTION_LABELS[i] if i<6 else "零距炮" if g.breach_left>0 else "爆破弹"
 if i==0 and g.dash_hint>0:label=["格斗","盾撞","追踢","后空翻"][g.dash_hint]
 label=("%.1f"%cd) if cd>0 else g.loc(label)
 var px=18 if fire else 14 if small else 16
 var width=1.62*r
 px=clampi(floori(px*width/maxf(1.,g.game_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)),10,px)
 n.draw_string(g.game_font,c+Vector2(-width*.5,26 if fire else 19 if small else 21),label,HORIZONTAL_ALIGNMENT_CENTER,width,px,ink)
static func stats(g,x,y):
 var lang=g.ops.prefs.language
 var run=g.career.run
 var hp=g.career.hull_hp(g.Tables.HULLS[g.Career.TYPES[g.chassis]])
 var values=[["速战 HP","Sortie HP","速戦 HP"][lang],["战役 HP","Campaign HP","戦役 HP"][lang],["机动","Mobility","機動"][lang]]
 var numbers=[g.frame_spec[2],hp,roundi(g.frame_spec[3]*20)]
 for i in 3:
  var left=x+[0,111,230][i]
  g.txt(left,y+267,values[i],13,g.pale,100)
  g.txt(left,y+294,str(numbers[i]),22,g.aqua if i==0 else g.white)
 var distance="12.5" if g.heavy else "14"
 var range_label=(["散弹射程","Spread range","散弾射程"] if g.heavy else ["索敌距离","Lock range","捕捉距離"])[lang]
 g.txt(x,y+329,["射击间隔","Interval","発射間隔"][lang]+"  %.2f s     "%g.frame_spec[5]+range_label+"  "+distance,16,g.white,334)
static func blocked_hud(g,rect):
 var w=g.hud.size.x
 if g.campaign and (rect.intersects(Rect2(0,0,300,205)) or rect.intersects(Rect2(w*.5-195,0,390,146 if g.w2 else 109))):return true
 if g.practice.active and (rect.intersects(Rect2(0,0,300,204)) or rect.intersects(Rect2(w*.5-205,0,410,109))):return true
 var top=106 if is_instance_valid(g.ace) and g.ace.alive else 71
 return rect.intersects(Rect2(0,0,300,146 if g.banner_time>0 else 98)) or rect.intersects(Rect2(w*.5-134,0,268,top)) or rect.intersects(Rect2(w-268,0,268,59)) or rect.intersects(Rect2(w-232,0,232,235)) or g.streak>1 and rect.intersects(Rect2(12,204,184,78))
