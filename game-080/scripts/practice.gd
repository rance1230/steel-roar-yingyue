extends RefCounted
# Runs inside the normal pilot, projectile and damage loops. No campaign or tutorial writes.
const NAMES=[["自由移动","近身连击","盾反训练","双机对抗"],["Movement","Close combat","Parry","Crossfire"],["自由移動","近接連撃","反射訓練","二機戦"]]
const HINTS=[
 ["推动摇杆转向  /  按住推进加速","格斗四连击  /  踢中再按后空翻","弹丸将至时按盾反  /  精准反弹","移动中射击  /  尝试背击或换锁"],
 ["Move to turn. Hold Boost to sprint.","Start a combo. Tap Blade after the kick to flip.","Press Guard just before impact.","Keep moving. Try switching targets."],
 ["移動で方向転換   加速は長押し","四連撃の蹴り後にもう一度押して宙返り","着弾直前に防御で反射","移動射撃とロック切替"]]
var index=-1
var active=false
var taken=0
var perfect=0
var returns=0
var best=0
var shots=0
var rescue=0.
func clear():
 active=false
 index=-1
 taken=0
 perfect=0
 returns=0
 best=0
 shots=0
 rescue=0.
func start(g,k):
 active=true
 index=k
 g.wave=1
 g.boss_pending=false
 g.sector_count=1
 var count=[0,1,1,2][k]
 g.live_by_sector=[count]
 for i in count:
  var p=Vector3(-1.,0.,.43 if k==1 else -4.)
  if k==3:p=Vector3(-4. if i==0 else 2.,0.,-3.)
  if !g.field.open(Vector2(p.x,p.z),1.0) or g.blocked(p,g.player.position):
   p=g.station(Vector2(p.x,p.z),2.1 if k==1 else 5.,true)
  var e=g.deploy_unit("red_tank",p,0)
  e.hp=650. if k==1 else 190. if k==2 else 155.
  e.max_hp=e.hp
  e.fire_clock=1.22+i*.62
  e.respawn=0.
 g.banner_time=0.
func record(g):
 best=maxi(best,g.streak)
func down(g,e):
 g.remaining-=1
 g.live_by_sector[0]-=1
 e.respawn=1.25
func tick(g,d):
 rescue=maxf(0.,rescue-d)
 for e in g.foes:
  if !e.alive:
   e.respawn-=d
   if e.respawn>0.:continue
   var at=e.home
   if at.distance_to(g.player.position)<2.15 or at.distance_to(g.player.position)>11. or g.blocked(at,g.player.position):
    at=g.station(Vector2(g.player.position.x,g.player.position.z-4.),2.5 if index==1 else 5.,true)
   e.position=at
   e.home=at
   e.rotation.y=atan2(g.player.position.x-at.x,g.player.position.z-at.z)
   e.heading=e.rotation.y
   e.hp=e.max_hp
   e.alive=true
   e.visible=true
   e.nav_clock=0.
   e.reaction.arm(e.reaction.patrol)
   e.impulse=Vector3.ZERO
   e.stagger=0.
   e.contact_lock=0.
   e.fire_clock=1.25
   e.velocity=Vector3.ZERO
   g.remaining+=1
   g.live_by_sector[0]+=1
  if index==3:continue
  var offset=e.home-e.position
  e.velocity=Vector3.ZERO
  if offset.length_squared()>.025 and e.stagger<=0. and e.impulse.length_squared()<.42:
   e.velocity=(g.waypoint_for(e,e.home,.92,d)-e.position).limit_length(1.)*2.45
  if index==2:
   var delta=g.player.position-e.position
   e.rotation.y=atan2(delta.x,delta.z)
   if delta.length_squared()<=196. and !g.blocked(e.position,g.player.position):
    e.fire_clock-=d
    if e.fire_clock<=0. and e.stagger<=0.:
     g.shoot(e,g.player,false,false)
     g.mix.play_fx("hostile",e.position,-11.)
     e.shoot=.2
     shots+=1
     e.fire_clock=1.92
  g.drive(e,d,.64)
  e.pose(d)
func recover(g):
 if g.player.hp>0.:return
 g.player.hp=g.player.max_hp
 g.grace=1.25
 rescue=1.25
func draw(g,w):
 var l=g.ops.prefs.language
 var line=HINTS[l][index]
 if g.banner_time>0.:line=g.banner
 if index==1 and g.kick_follow_left>0.:line=["踢击命中   /   再按格斗后空翻","Kick landed. Tap Blade again to flip.","蹴り命中   /   再度格闘で宙返り"][l]
 if rescue>0.:line=["装甲已恢复","Armor restored","装甲回復"][l]
 g.cut(w*.5-204,71,408,34,g.navy)
 g.txt(w*.5-198,94,line,15,g.white,396,HORIZONTAL_ALIGNMENT_CENTER)
 var stats=""
 match index:
  0:stats=["移动速度","Speed","速度"][l]+"   %.1f m/s"%g.player.velocity.length()
  1:stats=["格斗","Melee","格闘"][l]+"  %d    /    BEST  %d"%[g.strikes_landed,best]
  2:stats=["精准","Perfect","精密"][l]+"  %d   /   "%perfect+["反弹命中","Hit","反射命中"][l]+"  %d"%returns
  3:stats=["击破","Down","撃破"][l]+"  %d   /   "%g.kills+["受击","Taken","被弾"][l]+"  %d"%taken
 g.txt(26,130,stats,16,g.aqua,255)
 if index==2:
  var e=g.foes[0]
  if e.alive:
   g.bar(26,141,194,4,1.-clampf(e.fire_clock/1.92,0.,1.),g.amber)
   if e.fire_clock<.48:g.txt(227,148,"!",20,g.amber)
 g.button("retry",20,157,110,41,["重置","Reset","リセット"][l],false,15)
