extends RefCounted
# A counter is earned against a real local formation. The attack goes through the
# ordinary projectile pools, cover tests, target selection and weapon animation.
const WIND=.68
const WINDOW=3.2
const FLANK=3.6
const ENABLE_CROSSFIRE=true
var exposed
var vulnerable_until=0.
func vulnerable(g,e):
 return ENABLE_CROSSFIRE and e==exposed and g.clock<vulnerable_until

func crossfire(g):
 exposed=mark
 vulnerable_until=g.clock+(5. if g.team.code=="b" else 3.5)
 g.energy=minf(100.,g.energy+18.)
 g.burst(mark.position+Vector3.UP,g.amber,15,.31)
 g.mix.play_fx("chain",mark.position,-8.,1.3)
 g.announce("CROSSFIRE!   /   破甲 ×1.45")
 match g.team.code:
  "b":
   g.team.salvo+=2
   g.team.gap=0.
  "h":
   for e in g.foes:
    if valid(e) and e.position.distance_squared_to(mark.position)<=16. and !g.blocked(mark.position,e.position):
     e.stagger=maxf(e.stagger,.68)
     e.fire_clock=maxf(e.fire_clock,.68)
     e.ram=0.
     g.impact(e,g.wing.position.direction_to(e.position),3.2)
     if g.w2 and e==g.ace and g.w2.wind>0.:
      g.w2.wind=0.
      g.w2.waiting=.92
      g.w2.locked=false
  "s":g.team.fuel=100.

var leader
var mark
var warning=0.
var available=0.
var pair_left=0.
var lockout=0.
var cooldown=0.
var hits=0.
var side=1.
var side_point=Vector3.ZERO
var paired=false
var salvo=0
var gap=0.
var triggered=0
var ordered=0
var duos=0
var disrupted=0
var counters=0
var rallied=0
var launches=0
var flanks=0
var flanked=false
var support_open=false
var via_shield=false

func reset():
 exposed=null
 vulnerable_until=0.
 leader=null
 mark=null
 warning=0.
 available=0.
 pair_left=0.
 lockout=0.
 cooldown=0.
 hits=0.
 side=1.
 side_point=Vector3.ZERO
 paired=false
 salvo=0
 gap=0.
 triggered=0
 ordered=0
 duos=0
 disrupted=0
 counters=0
 rallied=0
 launches=0
 flanks=0
 flanked=false
 support_open=false
 via_shield=false

func enabled(g):
 return g.mode=="battle" and !g.practice.active and g.ops.step<0 and !g.warming and !g.ops.lab

func valid(e):
 return is_instance_valid(e) and e.alive and e.hp>0.

func usable(g):
 return g.wing and g.wing.visible and g.wing.respawn<=0. and !g.duel

func active(g):
 return paired and pair_left>0. and valid(mark) and usable(g)

func ready(g):
 return enabled(g) and !g.cut_actor and available>0. and valid(mark)

func next(g,prefer=null):
 if valid(prefer) and prefer.position.distance_squared_to(g.player.position)<=18.*18.:return prefer
 var best=null
 var shortest=18.*18.
 for e in g.foes:
  if !valid(e):continue
  var dist=e.position.distance_squared_to(g.player.position)
  if dist>18.*18.:continue
  if paired and usable(g):dist=dist*.48+e.position.distance_squared_to(g.wing.position)*.4+(28. if g.blocked(g.wing.position,e.position) else 0.)
  if dist<shortest:
   best=e
   shortest=dist
 return best
func stop_warning():
 leader=null
 warning=0.
 hits=0.

func crack(g,source,parried):
 if g.campaign and g.objective.secured_at>=0.:return
 if !enabled(g) or available>0. or pair_left>0. or lockout>0.:return
 var selected=next(g,leader if valid(leader) else source)
 var captain=g.formation.captain
 if !selected and !g.formation.active:return
 if g.formation.active:
  disrupted+=1
  for enemy in g.formation.orders:
   if !valid(enemy):continue
   enemy.fire_clock=maxf(enemy.fire_clock,.52 if enemy==captain else .29)
   if enemy==captain:enemy.stagger=maxf(enemy.stagger,.34)
  g.formation.active=false
  g.formation.orders.clear()
  g.formation.goals.clear()
  g.formation.captain=null
  g.formation.think=0.
 stop_warning()
 lockout=3.75
 cooldown=5.4
 if !selected:return
 mark=selected
 available=WINDOW
 via_shield=parried
 if parried:counters+=1
 triggered+=1
 g.burst(g.player.position+Vector3.UP,g.aqua,7,.19)
 g.mix.play_fx("chain",g.player.position,-11.,1.13)
 g.announce("盾反破阵   /   追击就绪" if parried else "蓄力打断   /   追击就绪")

func hit(g,e,damage,back,power):
 if warning<=0. or e!=leader or damage<=0.:return
 hits+=damage
 if back or power>=2.8 or hits>=maxf(14.,e.max_hp*.26):crack(g,e,false)

func observe(g,d):
 if g.campaign and g.objective.secured_at>=0.:return
 if !enabled(g):return
 var squad=g.formation
 if warning>0.:
  if !valid(leader) or !squad.active or leader!=squad.captain or leader.position.distance_squared_to(g.player.position)>211.:
   stop_warning()
   cooldown=1.32
   return
  warning=maxf(0.,warning-d)
  if warning<=0.:
   # End the telegraph. The actor still needs a ready weapon and clear shot.
   rallied+=1
   cooldown=4.25
   stop_warning()
  return
 if cooldown>0. or lockout>0. or pair_left>0. or available>0.:return
 if !squad.active or squad.orders.size()<2 or !valid(squad.captain):return
 var e=squad.captain
 if e.hp<e.max_hp*.42:return
 if e.boss or e.fire_clock>1.05 or e.stagger>0. or e.position.distance_squared_to(g.player.position)>163.84:return
 if g.blocked(e.position,g.player.position):return
 leader=e
 warning=WIND
 hits=0.
 g.mix.play_fx("lock",e.position,-17.,.83)
 if rallied+triggered==0 and g.ops.prefs.tips:g.announce("击中领队打断夹击")

func command(g):
 if !enabled(g) or g.cut_actor or available<=0.:return
 mark=next(g,mark)
 if !valid(mark):return
 if g.player.combo>0.:g.cancel_combo("pursue")
 available=0.
 paired=usable(g)
 pair_left=FLANK
 ordered+=1
 flanked=false
 support_open=false
 gap=0.
 # One tracking round to open the pincer. A lone pilot earns a second.
 salvo=1 if paired else 2
 if paired:
  duos+=1
  var axis=(mark.position-g.player.position).normalized()
  side=1. if (g.wing.position-g.player.position).dot(Vector3(-axis.z,0.,axis.x))>=0. else -1.
  g.team.pursuit=0.
  g.team.sense=0.
  g.announce("双机追击   /   侧翼包抄")
 else:g.announce("单机追击   /   追加齐射")
 g.mix.play_fx("lock",g.player.position,-12.,1.24)
 volley(g,0.)

func volley(g,d):
 gap-=d
 if salvo<=0 or gap>0. or !valid(mark) or g.idle_rockets.is_empty():return
 # Use actual guided missiles, never modify the player's charge or cooldown.
 g.shoot(g.player,mark,true,true)
 g.player.launch=maxf(g.player.launch,.32)
 salvo-=1
 launches+=1
 gap=.14

func flank_point(g,focus=null):
 var unit=g.wing
 var at=focus.position if focus else mark.position
 var forward=(at-g.player.position).normalized()
 if forward.length_squared()<.25:forward=Vector3.FORWARD
 if !focus and support_open and g.team.code=="s":
  var rear=at-mark.global_basis.z.normalized()*3.6
  if g.field.open(Vector2(rear.x,rear.z),.76) and !g.blocked(rear,at):return rear
 var normal=Vector3(-forward.z,0.,forward.x)*side
 var best=unit.position
 var score=INF
 for dir in [1.,-1.]:
  for sample in [Vector2(3.65,-2.46),Vector2(2.35,-1.5),Vector2(2.22,0.),Vector2(4.24,1.4),Vector2(4.2,-3.65)]:
   var p=at+normal*(sample.x*dir)+forward*sample.y
   if !g.field.open(Vector2(p.x,p.z),.76) or g.blocked(p,at):continue
   var cost=p.distance_squared_to(unit.position)+(9. if dir<0. else 0.)+(85. if g.blocked(unit.position,p) else 0.)
   if cost<score:
    best=p
    score=cost
 if is_inf(score):
  best=g.player.position+normal*2.
 elif (best-at).dot(normal)<0.:side=-side
 side_point=best
 return best

func tick(g,d):
 if !enabled(g):return
 cooldown=maxf(0.,cooldown-d)
 lockout=maxf(0.,lockout-d)
 if available<=0. and pair_left<=0.:return
 mark=next(g,mark)
 if !valid(mark):
  available=0.
  pair_left=0.
 if available>0.:
  available=maxf(0.,available-d)
  if available>0.:return
 if pair_left>0.:
  pair_left=maxf(0.,pair_left-d)
  if paired and !usable(g):
   if !support_open:salvo+=1
   paired=false
  volley(g,d)
  if active(g):
   var base=g.player.position-mark.position
   var wing=g.wing.position-mark.position
   if base.length_squared()>1. and wing.length_squared()>1. and base.normalized().dot(wing.normalized())<.72 and !g.blocked(mark.position,g.wing.position):
    if !flanked:flanks+=1
    flanked=true
    if !support_open:
     g.wing.fire_clock=0.
     g.team.sense=0.
     support_open=true
     if ENABLE_CROSSFIRE:crossfire(g)
  if pair_left>0.:return
 if paired:
  g.team.pursuit=0.
  g.team.sense=0.
  g.team.evaluate=0.
 paired=false
 salvo=0
 mark=null

func pin(g):
 if warning>0. and valid(leader):return leader
 if (available>0. or pair_left>0.) and valid(mark):return mark
 if g.formation.active and valid(g.formation.captain) and enabled(g):return g.formation.captain
 return null
func draw(g,w,h):
 if !enabled(g) or g.cut_actor:return
 if valid(exposed) and vulnerable(g,exposed) and !g.camera.is_position_behind(exposed.position):
  var aim=g.camera.unproject_position(exposed.position+Vector3.UP)
  g.hud.draw_arc(aim,36.+3.*sin(g.clock*11.),0.,TAU,32,Color("ffad47dc"),2.3,true)
 var e=pin(g)
 var warm=warning>0.
 var linked=pair_left>0. or available>0.
 var col=g.amber if linked else Color("ff9050")
 if e and !g.camera.is_position_behind(e.position):
  var p=g.camera.unproject_position(e.position+Vector3.UP*(2.55 if e.elite else 1.95))
  if p.x>26. and p.x<w-26. and p.y>97. and p.y<h-68.:
   for i in 2:
    var c=p-Vector2.UP*(i*6.)
    var pts=PackedVector2Array([c+Vector2(-9,-4),c,c+Vector2(9,-4)])
    g.hud.draw_polyline(pts,g.ink,5.,true)
    g.hud.draw_polyline(pts,col,2.35,true)
   if warm or linked:
    var name="破阵" if warm else "追击"
    g.cut(p.x-32,p.y-28,64,19,Color("091827ea"),5.)
    g.txt(p.x-30,p.y-14,name,13,col,60,HORIZONTAL_ALIGNMENT_CENTER)
    if warm:
     g.bar(p.x-27,p.y-10,54,3,1.-warning/WIND,col)
     if g.campaign:g.hud.draw_arc(p+Vector2(0,13),17.,.3,PI-.3,16,Color("ffbb61"),2.4,true)
 if available>0. and valid(mark):
  var title="双机追击" if usable(g) else "单机追击"
  var x=w-532. if g.w1_live else w-460.
  var y=h-186.
  g.hud.draw_arc(Vector2(x+64,y+26),66.+4.*sin(g.clock*10.),0.,TAU,32,Color(1.,.66,.16,.36),2.)
  g.button("pursue",x,y,128,52,("BACK   " if g.pad.active else "" if OS.has_feature("android") or g.ops.show_buttons() else "F   ")+g.loc(title),true,16)
  var duration=g.objective.LINK_INPUT if g.campaign and g.objective.secured_at>=0. else WINDOW
  g.bar(x+4,y+47,118,4,available/duration,g.aqua)
 elif active(g):
  var a=g.camera.unproject_position(g.wing.position+Vector3.UP*1.36)
  var b=g.camera.unproject_position(mark.position+Vector3.UP*.85)
  if !g.camera.is_position_behind(g.wing.position) and !g.camera.is_position_behind(mark.position):
   var c=g.camera.unproject_position(g.player.position+Vector3.UP*.3)
   var points=[a,b,c,a]
   for i in 3:
    if vulnerable(g,mark):g.hud.draw_line(points[i],points[i+1],Color("ffae41aa"),2.1,true)
    elif !support_open:g.hud.draw_dashed_line(points[i],points[i+1],Color("70f7d8a6"),1.38,7.)
