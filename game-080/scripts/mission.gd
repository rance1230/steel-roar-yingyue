extends RefCounted
# Sortie state never enters the save file. Only finish(true) advances the career.
# Objective guidance, moving models and the radar use the same resolved anchors.
const R=preload("res://scripts/routes.gd")
const View=preload("res://scripts/mission_view.gd")
const GOLD=Color("ffcb53")
const CYAN=Color("50f7dc")
const PINK=Color("f2a0ff")
var view=View.new()
var index=-1
var phase=0
var count=0
var focus=0
var wait=0.
var load_ratio=0.
var cargo=0
var reserve=100.
var travel=0.
var timer=-1.
var lap=0
var scan_contact=false
var highlight=0.
var convoy_shield=[]
var device
var disabled=false
var gate_bonus=false
var heat=0.
var wind_force=0.
func scan_dir(i):
 return Vector3(cos(spent*1.44+PI*i),0,sin(spent*1.44+PI*i))

func spawn(g,kind,at):
 var u=g.deploy_unit(kind,at,0)
 g.live_by_sector[0]+=1
 u.fire_clock=1.35
 return u

func relay(g,at):
 device=spawn(g,"truck",at)
 device.hp=52.*g.career.dm.hp
 device.max_hp=device.hp
 disabled=false

func struck(g,e,power,cause,projectile):
 var heavy=power>=2.8 or cause in ["return","breach"] or g.breakout.vulnerable(g,e)
 if index==12 and guards.has(e):
  var i=guards.find(e)
  if drops[i]==null and heavy and cause!="collision":
   convoy_shield[i]=maxi(0,convoy_shield[i]-1)
 if index==14 and e==device and heavy and cause!="collision" and !disabled:
  disabled=true
  e.stagger=maxf(e.stagger,2.)
  g.announce("干扰解除   /   同步端开放")

var fail=""
var order=""
var detail=""
var points=[]
var taken=[]
var marks=[]
var guards=[]
var drops=[]
var paths=[]
var moving=[]
var mode=""
var boss_gate=false
var pressure=[]
var next_force=0.
var forces_sent=0
var faults=0
var special=0
var bonus=false
var sent=false
var longest=0.
var linked_time=0.
var danger_floor=100.
# The final bolt secures the result. Only an earned two-unit follow-up
# can keep control live, and never beyond its existing flank deadline.
const LINK_INPUT=.80
const LINK_FLASH=.36
var secured_at=-1.
var secured_ratio=0.
var linked=false
var last_gate=-1
var stamps=0
var current_mark=null
var pinned=-1
var guide_line=PackedVector2Array()
var best=INF
var spent=0.
func reset():
 view.clear()
 index=-1
 phase=0
 focus=0
 count=0
 cargo=0
 wait=0.
 travel=0.
 timer=-1.
 lap=0
 reserve=100.
 load_ratio=0.
 scan_contact=false
 highlight=0.
 convoy_shield.clear()
 device=null
 disabled=false
 gate_bonus=false
 heat=0.
 wind_force=0.
 fail=""
 order=""
 detail=""
 points.clear()
 taken.clear()
 marks.clear()
 guards.clear()
 drops.clear()
 paths.clear()
 moving.clear()
 mode=""
 boss_gate=false
 pressure.clear()
 next_force=0.
 forces_sent=0
 faults=0
 special=0
 bonus=false
 sent=false
 longest=0.
 linked_time=0.
 danger_floor=100.
 secured_at=-1.
 secured_ratio=0.
 linked=false
 last_gate=-1
 stamps=0
 current_mark=null
 # A marker ID belongs only to the current sortie, even on a retry
 # where the new layout has the same IDs and different target positions.
 pinned=-1
 guide_line.clear()
 best=INF
 spent=0.
func snap(g,raw,clearance=1.36):
 var at=Vector2(raw[0],raw[1])
 for r in range(9):
  var best_d=INF
  var best_p=null
  for x in range(-r,r+1):
   for z in range(-r,r+1):
    if maxi(absi(x),absi(z))!=r:continue
    var q=at+Vector2(x,z)
    if !g.field.open(q,clearance):continue
    var id=Vector2i(q)
    if !g.field.grid.is_in_boundsv(id) or g.field.grid.is_point_solid(id):continue
    if g.field.grid.get_id_path(g.field.cell(g.player.position),id).is_empty():continue
    if q.distance_squared_to(at)<best_d:
     best_d=q.distance_squared_to(at)
     best_p=q
  if best_p!=null:return Vector3(best_p.x,0.,best_p.y)
 # Extra clearance can be traded for a legal player-sized cell in dense seeds.
 if clearance>1.:return snap(g,raw,.92)
 push_error("No reachable mission cell "+str(index)+" "+str(raw))
 return g.player.position

func route(g,ids,loop=false):
 var pts=PackedVector3Array()
 var lengths=PackedFloat32Array()
 var length=0.
 for j in range(1,ids.size()+(1 if loop else 0)):
  var a=points[ids[j-1]]
  var b=points[ids[j%ids.size()]]
  var track=g.field.grid.get_point_path(g.field.cell(a),g.field.cell(b))
  for p in track:
   var v=Vector3(p.x,0.,p.y)
   if !pts.is_empty():
    if pts[-1]==v:continue
    length+=pts[-1].distance_to(v)
   pts.append(v)
   lengths.append(length)
 assert(length>0.)
 paths.append({"pts":pts,"span":lengths,"len":length,"loop":loop})
 moving.append(pts[0])

func along(n,t,swing=false):
 var p=paths[n]
 var dist=fposmod(t,p.len) if p.loop else pingpong(t,p.len) if swing else clampf(t,0.,p.len)
 var i=clampi(p.span.bsearch(dist),1,p.pts.size()-1)
 return p.pts[i-1].lerp(p.pts[i],(dist-p.span[i-1])/(p.span[i]-p.span[i-1]))

func setup(g,id):
 reset()
 index=id
 for raw in R.POINTS[id]:
  points.append(snap(g,raw))
  taken.append(false)
 for j in 3:marks.append({"at":Vector3.ZERO,"r":2.6,"label":"","tint":GOLD,"id":0})
 g.boss_pending=false
 match index:
  4:route(g,[0,1,2,3])
  7:
   route(g,[0,1])
   route(g,[2,3])
  9:route(g,[2,3])
  10:timer=10.
  11,12:
   var n=3 if index==11 else 2
   for i in n:
    var chosen=null
    var dist=INF
    for e in g.foes:
     if e.elite or e.boss or guards.has(e) or (index==12 and !e.truck):continue
     var b=e.position.distance_squared_to(points[i])
     if b<dist:
      dist=b
      chosen=e
    assert(chosen)
    guards.append(chosen)
    drops.append(null)
    if index==12:
     convoy_shield.append(i+1)
     chosen.position=points[i]
     chosen.home=chosen.position
     route(g,[i,i+2])
     var wing=g.station(Vector2(chosen.position.x+3.2,chosen.position.z),4.)
     spawn(g,"red_tank",wing)
  13:route(g,[0,1,2,3,4,5],true)
 view.setup(g,index)
 step(g,0.)
 g.announce(R.TITLES[id]+"   /   "+order)

func on_parry(g):
 if index==10 and phase==0 and !linked:
  linked=true
  special+=1
  for e in g.foes:
   if e.alive and e.position.distance_squared_to(g.player.position)<=42.25:
    e.stagger=maxf(e.stagger,1.6)
    e.guard=false
    e.reaction.break_guard(g)
    e.ram=0.
  g.burst(g.player.position+Vector3.UP,CYAN,23,.5)
  g.announce("盾反引雷   /   EMP 震荡")

func hit_player(damage):
 if index==2 and cargo>0:reserve=maxf(0.,reserve-minf(24.,damage*.86))

func prize(g,hp=9):
 # Collecting an objective is a viable alternative to hunting every patrol.
 g.player.hp=minf(g.player.max_hp,g.player.hp+hp)
 g.mix.play_fx("lock",g.player.position,-11.,1.17)
 g.burst(g.player.position+Vector3.UP*.8,CYAN,10,.29)
 stamps+=1
 wait=0.
func set_goal(n,at,r,label,tint=GOLD):
 var m=marks[focus]
 m.id=n
 m.at=at
 m.r=r
 m.label=label
 m.tint=tint
 focus+=1
func spot(n,r,label,tint=GOLD):set_goal(n,points[n],r,label,tint)
func near(g,j,r):return g.player.position.distance_squared_to(points[j])<=r*r
func nearby(g,p,r):
 var total=0
 for e in g.foes:
  if e.alive and e.position.distance_squared_to(p)<r*r:total+=1
 return total
func fill(g,d,hold,period,leak=1.):
 wait=clampf(wait+(d if hold else -d*leak),0.,period)
 load_ratio=wait/period
 return wait>=period
func exit_at(g,d,j,label="撤离"):
 mode="extract"
 order=label
 spot(j,3.1,label,CYAN)
 if fill(g,d,near(g,j,3.1),.65,2.):return 1
 return 0
func reject(why):
 fail=why
 return -1
func break_seal(g):
 # Reward the exposed capture before the final three-phase encounter.
 if index in [6,15]:
  g.player.hp=minf(g.player.max_hp,g.player.hp+g.player.max_hp*.46)
  g.energy=100.
 phase=1
 boss_gate=true
 g.boss_warning()
 wait=0.
 load_ratio=0.
 timer=-1.
func commander(g,d):
 order="阻截首领"
 mode="commander"
 if g.next_wave>0.:
  set_goal(0,g.rally,2.8,"增援",PINK)
  g.next_wave=maxf(0.,g.next_wave-d)
  if g.next_wave<=0.:
   g.boss_arrives()
   g.acquire_targets()
 elif g.ace and g.ace.alive:
  set_goal(0,g.ace.position,1.95,"首领",PINK)
  load_ratio=1.-g.ace.hp/g.ace.max_hp
 elif g.ace and !g.ace.alive:
  if index==6:return 1
  phase=2
  timer=43.
  prize(g,14)
  g.announce("通道打开   /   限时撤离")
 return 0

func capture(g,d,n,r,period,label,quiet=false):
 var on=-1
 for j in n:
  if taken[j]:continue
  spot(j,r,label, CYAN if near(g,j,r) else GOLD)
  if near(g,j,r):on=j
 if on!=last_gate:
  scan_contact=false
  wait=0.
 last_gate=on
 var valid=on>=0
 if valid and quiet:
  var rel=g.player.position-points[on]
  var detected=rel.length_squared()<.16 or rel.normalized().dot(scan_dir(on))>cos(.43)
  if detected and !scan_contact:
   faults+=1
   g.mix.play_fx("alarm",g.player.position,-13.)
   g.announce("被扫描   /   绕至光束后方")
  scan_contact=detected
  valid=!detected
  detail="避开红色扇区   /   环内可交战"
  if detected:d*=.38
 if valid and !quiet and nearby(g,points[on],r*.95)>0:
  detail="受干扰   /   进度减慢"
  d*=.48
 if fill(g,d,valid,period,1.5):
  taken[on]=true
  count+=1
  prize(g,24 if index in [6,15] else 9)
  if index in [6,15]:
   # Shock from the valve/tower buys a short dash out of the circle.
   for foe in g.foes:
    if foe.alive and foe.position.distance_squared_to(points[on])<64.:
     foe.fire_clock=maxf(foe.fire_clock,1.42)
     foe.stagger=maxf(foe.stagger,.65)
   g.grace=maxf(g.grace,1.15)
   g.announce("脉冲释放   /   立即转移")
  if count==n:return true
 return false

func signal_towers(g,d):
 if phase==1:return exit_at(g,d,2)
 var quiet=index==5
 mode="silence" if quiet else "capture"
 order=("绕开扫描" if quiet else "占领雷达")+"  %d / 2"%count
 if capture(g,d,2,3.05,1.72 if quiet else 1.32,"干扰站" if quiet else "雷达",quiet):
  phase=1
  g.announce("北侧撤离点开放" if !quiet else "干扰解除   /   撤离")
 return 0

func rescue(g,d):
 highlight=maxf(0.,highlight-d)
 if count==2 and highlight>0.:detail="可选战功   /   紫金标记救出第三舱"
 if count>=2:
  if count==2:
   for j in 3:
    if taken[j]:continue
    if near(g,j,2.65):
     count=3
     cargo=3
     taken[j]=true
     prize(g,12)
     g.announce("全部接驳   /   返回营地")
    else:set_goal(j,points[j],2.65,"额外救援",PINK)
  return exit_at(g,d,3,"送回营地")
 order="救援接驳   %d / 2"%count
 mode="rescue"
 for j in 3:
  if taken[j]:continue
  spot(j,2.65,"救生舱")
  if near(g,j,2.65):
   taken[j]=true
   count+=1
   cargo+=1
   prize(g,13)
   if count>=2:
    highlight=4.
    g.announce("第三舱求救   /   可选战功")
    break
 return 0

func courier(g,d):
 if cargo==0:
  mode="download"
  order="读取数据核"
  spot(0,3.2,"数据核")
  if fill(g,d,near(g,0,3.2),1.23):
   cargo=1
   reserve=100.
   prize(g,13)
   g.announce("数据装载   /   避开火力")
  return 0
 if reserve<=0.:
  cargo=0
  wait=0.
  g.announce("数据损坏   /   重新读取")
  return 0
 detail="完整度 %d%%"%ceili(reserve)
 return exit_at(g,d,1,"上传数据核")

func defend(g,d):
 mode="defend"
 var home=near(g,0,5.2)
 var danger=nearby(g,points[0],5.2)
 order="守住发电机   %02d s"%ceili(18.-travel)
 spot(0,5.2,"发电机",CYAN if home else GOLD)
 if phase==0:
  order="启动发电机"
  if fill(g,d,home,1.):
   phase=1
   prize(g,12)
 else:
  travel+=d
  reserve=clampf(reserve+d*((5.9 if home else -8.2)-mini(4,danger)*3.4),0.,100.)
  danger_floor=minf(danger_floor,reserve)
  detail="稳定 %d%%  /  入侵 %d"%[ceili(reserve),danger]
  load_ratio=travel/18.
  if reserve<=0:return reject("发电机失守")
  if travel>=18.:return 1
 return 0

func escort(g,d):
 mode="escort"
 var gap=moving[0].distance_to(g.player.position)
 var risk=nearby(g,moving[0],5.8)
 if gap<=6.3:travel+=d*2.65
 if travel>0.:
  reserve=clampf(reserve+d*((6.5 if gap<3.7 else 0.)-mini(3,risk)*3.8),0.,100.)
 moving[0]=along(0,travel)
 order="跟车护送   %02d%%"%floori(minf(100.,travel/paths[0].len*100.))
 detail="靠近雪地车" if gap>6.3 else "维修中" if gap<3.7 else "车体 %d%%"%ceili(reserve)
 load_ratio=reserve*.01
 set_goal(0,moving[0],6.3,"护送",CYAN if gap<=6.3 else GOLD)
 if reserve<=0.:return reject("雪地车损毁")
 if travel>=paths[0].len and gap<=6.3:return 1
 return 0

func core(g,d):
 if phase==2:
  timer-=d
  if timer<=0.:return reject("日蚀之门关闭")
  return exit_at(g,d,2,"穿越日蚀之门")
 if phase==1:return commander(g,d)
 if index==6:
  if g.field.drag_at(g.player.position)<1.:
   detail="灼热地面   /   立即离开"
   heat+=d
   if heat>=.7:
    g.wound(2.5)
    heat=0.
  else:heat=0.
  mode="valve"
  order="关闭泄压阀   %d / 3"%count
  if timer>=0.:
   timer-=d
   if timer<=0.:return reject("熔心过载")
  if capture(g,d,3,3.2,.94,"阀门"):
   if timer>=26.:special=1
   break_seal(g)
  elif count==1 and timer<0.:timer=56.
 else:
  mode="seals"
  order="点亮双塔   %d / 2"%count
  if capture(g,d,2,3.1,1.7,"封印塔"):break_seal(g)
 return 0
func grapple(g,d):
 mode="crane"
 if count>=2:return exit_at(g,d,4,"装船放行")
 order="同步吊钩   %d / 2"%count
 var close=-1
 for i in 2:
  if taken[i]:continue
  moving[i]=along(i,spent*(1.68+.25*i)+i*7.,true)
  set_goal(i,moving[i],3.35,"吊钩")
  if g.player.position.distance_to(moving[i])<=3.35:close=i
 if last_gate!=close:
  if wait>.15:faults+=1
  wait=0.
 last_gate=close
 if fill(g,d,close>=0,1.57):
  taken[close]=true
  count+=1
  cargo+=1
  prize(g,12)
  if count==2:
   for side in [-1.,1.]:
    var at=g.station(Vector2(points[4].x+side*5.,points[4].z+5.),6.)
    var raider=spawn(g,"truck",at)
    raider.fire_clock=.65
   g.danger.append({"at":g.player.position,"life":1.4,"radius":2.5})
   g.announce("劫掠车来袭   /   防空拦截")
 return 0

func race(g,d):
 mode="wind"
 wind_force=1.83*sin(spent*1.72)
 if d>0.:g.place(g.player,Vector3.RIGHT*wind_force*d,.79)
 if device and !gate_bonus and !device.alive:
  timer+=5.
  gate_bonus=true
  g.announce("风闸解除   /   +5 s")
 if device and device.alive:
  detail="击破风闸中继车   /   +5 秒"
  if timer>=0.:timer-=d
  if timer<=0.:return reject("风暴封锁")
  set_goal(4,device.position,2.2,"风闸",PINK)
  return 0
 if timer>=0:
  timer-=d
  if timer<=0:return reject("风暴封锁")
 if count==4:return exit_at(g,d,4,"冲过终点")
 order="推进穿门   %d / 4"%count
 spot(count,3.45,"风门")
 load_ratio=g.energy*.01
 if near(g,count,3.45):
  if g.player.boost>.32 and g.player.velocity.length()>1.:
   prize(g,8)
   g.energy=100.
   g.burn=false
   if count==0:timer=42.
   if count==1:
    var p=points[1].lerp(points[2],.5)
    relay(g,snap(g,[p.x,p.z]))
   count+=1
  else:detail="移动时按住推进"
 return 0

func ferry(g,d):
 mode="ferry"
 moving[0]=along(0,spent*1.96,true)
 if cargo>0:
  order="登船转运   %d / 2"%count
  set_goal(2,moving[0],3.6,"接驳船",CYAN)
  if fill(g,d,moving[0].distance_to(g.player.position)<=3.6,.54):
   count+=1
   cargo=0
   prize(g,18)
   if count==2:return 1
 else:
  order="接回小队   %d / 2"%count
  for j in 2:
   if !taken[j]:
    spot(j,2.9,"待救小队")
    if near(g,j,2.9):
     taken[j]=true
     cargo=1
     prize(g,9)
     break
 return 0

func closing_link(g,d):
 var b=g.breakout
 order="蓄电完成   3 / 3"
 focus=0
 timer=-1.
 g.grace=maxf(g.grace,.12)
 if phase==1:
  if b.paired and b.pair_left>0.:
   phase=2
  else:
   wait-=d
   if wait<=0. or !b.usable(g) or !b.ready(g):return 1
   detail="追击可引落终雷"
   load_ratio=wait/LINK_INPUT
   return 0
 if phase==2:
  # Only breakout.tick can certify the real angle and sightline.
  if b.flanked:
   phase=3
   wait=LINK_FLASH
   if is_instance_valid(b.exposed):g.bolt=b.exposed.position
   g.strike_flash=.26
   g.burst(g.bolt+Vector3.UP,CYAN,14,.38)
   g.mix.play_fx("blast",g.bolt,-12.,.91)
  elif !b.paired or b.pair_left<=0. or !b.usable(g):
   return 1
  else:
   detail="双机包抄   /   胜利已锁定"
   load_ratio=b.pair_left/b.FLANK
   return 0
 detail="交叉火力   /   终雷命中"
 load_ratio=1.
 wait-=d
 return int(wait<=0.)

func lightning(g,d):
 mode="lightning"
 if secured_at>=0.:return closing_link(g,d)
 order="引雷蓄电   %d / 3"%count
 timer-=d
 var j=lap%4
 var ok=near(g,j,4.85)
 spot(j,4.85,"引雷圈",CYAN if ok else GOLD)
 load_ratio=1.-timer/10.
 detail="留在圈内等落雷" if ok else "进圈或盾反引雷"
 if timer<=0. or linked:
  g.bolt=g.player.position if linked else points[j]
  g.strike_flash=.21
  g.burst(g.bolt+Vector3.UP,CYAN,11,.3)
  g.mix.play_fx("blast",g.bolt,-14.,.77)
  if ok or linked:
   count+=1
   prize(g,14)
   if count>=3:
    linked=false
    var b=g.breakout
    # Ordinary solo wins and an already-completed pincer have no hold.
    if !b.usable(g):return 1
    if b.paired and b.pair_left>0. and !b.flanked:
     phase=2
    elif b.ready(g):
     phase=1
     wait=minf(LINK_INPUT,b.available)
     b.available=wait
    else:return 1
    secured_at=g.clock
    secured_ratio=g.player.hp/maxf(1.,g.player.max_hp)
    b.stop_warning()
    return closing_link(g,0.)
  else:g.announce("错过落雷   /   转移到下一圈")
  linked=false
  lap+=1
  timer=10.
 return 0

func salvage(g,d):
 var convoy=index==12
 var n=guards.size()
 if count>=n:
  timer=-1.
  return exit_at(g,d,n*2 if convoy else n,"携密钥撤离" if convoy else "重启灯塔")
 mode="intercept" if convoy else "shards"
 order=("截获密钥" if convoy else "回收镜片")+"   %d / %d"%[count,n]
 var left=INF
 for j in n:
  if taken[j]:continue
  var e=guards[j]
  if e.alive and drops[j]==null:
   if convoy:
    detail="重击破盾或将装甲削至一半"
    if convoy_shield[j]<=0 or e.hp<=e.max_hp*.5:
     drops[j]=e.position
     special+=1
     e.home=e.position
     e.stagger=maxf(e.stagger,1.1)
     g.announce("运载车迫停   /   回收密钥")
    else:
     var rate=1.18 if j==0 else 1.02
     var elapsed=maxf(0.,spent-.8)
     left=minf(left,paths[j].len/rate-elapsed+maxf(0.,.8-spent))
     moving[j]=along(j,elapsed*rate)
     if elapsed*rate>=paths[j].len:return reject("密钥运载车逃离")
   if drops[j]==null:
    set_goal(j,e.position,3.9 if convoy else 2.15,"运载车" if convoy else "镜卫",GOLD)
    continue
  if drops[j]==null:
   drops[j]=snap(g,[roundi(e.position.x),roundi(e.position.z)],.92)
  var at=drops[j]
  set_goal(j,at,2.85,"密钥" if convoy else "镜片",PINK)
  if g.player.position.distance_to(at)<=2.85:
   taken[j]=true
   count+=1
   cargo+=1
   prize(g,13)
 timer=left if left<INF else -1.
 load_ratio=float(count)/n
 return 0

func carrying(e):
 var i=guards.find(e)
 return i>=0 and drops[i]==null

func convoy_move(g,e,d):
 if device==e:
  e.velocity=Vector3.ZERO
  e.impulse=Vector3.ZERO
  e.pose(d)
  return true
 if index!=12:return false
 var i=guards.find(e)
 if i<0 or drops[i]!=null:return false
 # Stay on the baked open-cell route. A courier gives up its turn to drive.
 var v=moving[i]-e.position
 var motion=v.limit_length(2.4*d)
 if motion.length_squared()>.000001:
  e.rotation.y=lerp_angle(e.rotation.y,atan2(v.x,v.z),minf(1.,d*8.))
 e.velocity=motion/maxf(.0001,d)
 g.place(e,motion,.66)
 e.home=e.position
 e.pose(d)
 return true

func platform(g,d):
 mode="lift"
 moving[0]=along(0,spent*2.54)
 var inside=g.player.position.distance_to(moving[0])<=4.3
 if inside:
  travel+=d
  linked_time+=d
  longest=maxf(longest,linked_time)
  if travel>=6. and phase==0:
   prize(g,14)
   phase=1
 else:
  linked_time=0.
  travel=maxf(0.,travel-d*.35)
 load_ratio=travel/14.
 order="同步升空   %d%%"%floori(minf(1.,load_ratio)*100.)
 detail="平台正在上升" if inside else "追上升降台"
 set_goal(0,moving[0],4.3,"升降台",CYAN if inside else GOLD)
 return 1 if travel>=14. else 0

func echo_gate(g,d):
 mode="echo"
 var a=count*2
 var b=a+1
 order="残影双踏板   %d / 2"%count
 if phase==0:
  spot(a,2.98,"录入残影")
  spot(b,2.98,"同步端",PINK)
  if fill(g,d,near(g,a,2.98),1.1,2.):
   phase=1
   wait=0.
   timer=13.5
   view.imprint(g,points[a])
   if count==1 and !device:
    var loc=points[b].lerp(points[a],.16)
    relay(g,snap(g,[loc.x,loc.z]))
   g.energy=100.
   g.burn=false
   g.announce("残影就位   /   前往同步端")
 else:
  timer-=d
  var jam=count==1 and device and device.alive and !disabled
  if jam:set_goal(b,device.position,2.1,"扰动核心",PINK)
  else:spot(b,2.98,"同步端",CYAN)
  spot(a,2.98,"残影",PINK)
  detail="重击打断或击毁扰动核心" if jam else "倒计时内压住对侧"
  if timer<=0.:
   phase=0
   timer=-1.
   wait=0.
   view.erase_echo()
   faults+=1
   g.announce("残影消散   /   重新录入")
  elif !jam and fill(g,d,near(g,b,2.98),.89,2.):
   prize(g,20)
   view.erase_echo()
   count+=1
   timer=-1.
   phase=0
   if count==2:return 1
 return 0

# Pinning guides the pilot. It never steers, teleports or changes weapon lock.
func selectable():
 return focus>=2 and index!=14
func resolve_mark(g):
 current_mark=null
 best=INF
 for k in focus:
  var m=marks[k]
  if index==14 and (m.id%2)!=phase:continue
  if m.id==pinned:
   current_mark=m
   return
  if index==1 and count>=2 and m.id!=3:continue
  var distance=g.player.position.distance_squared_to(m.at)
  if distance<best:
   best=distance
   current_mark=m
 pinned=-1
func map_path(g):
 guide_line.clear()
 if !current_mark:return
 var start=g.field.cell(g.player.position)
 var end=g.field.cell(current_mark.at)
 guide_line=g.field.grid.get_point_path(start,end)
func route_choice(g,slot=-1):
 if g.mode!="map" or !selectable() or slot>=focus:return
 if slot<0:
  var active=-1
  for i in focus:
   if marks[i].id==pinned:active=i
  slot=active+1
  if slot>=focus:slot=-1
 pinned=-1 if slot<0 or pinned==marks[slot].id else marks[slot].id
 resolve_mark(g)
 map_path(g)
 g.mix.play_fx("lock",g.player.position,-16.,1.12)
 g.hud.queue_redraw()
func route_touch(g,pos):
 if g.mode!="map" or !selectable():return false
 var c=g.hud.size*.5+Vector2(-125.,-15.)
 var scale=minf(337./g.field.bounds.x,188./g.field.bounds.y)
 var chosen=-1
 var near_dist=INF
 for j in focus:
  var a=marks[j]
  var q=c+Vector2(a.at.x,a.at.z)*scale
  var gap=q.distance_to(pos)
  if gap<near_dist and (gap<=maxf(27.,scale*a.r+4.) or Rect2(q.x-48,q.y-32,96,22).has_point(pos)):
   chosen=j
   near_dist=gap
 if chosen<0:return false
 route_choice(g,chosen)
 return true

func step(g,d):
 if index<0:return 0
 spent+=d
 focus=0
 detail=""
 load_ratio=0.
 var outcome=0
 match index:
  0,5:outcome=signal_towers(g,d)
  1:outcome=rescue(g,d)
  2:outcome=courier(g,d)
  3:outcome=defend(g,d)
  4:outcome=escort(g,d)
  6,15:outcome=core(g,d)
  7:outcome=grapple(g,d)
  8:outcome=race(g,d)
  9:outcome=ferry(g,d)
  10:outcome=lightning(g,d)
  11,12:outcome=salvage(g,d)
  13:outcome=platform(g,d)
  14:outcome=echo_gate(g,d)
 resolve_mark(g)
 if outcome==0 and !g.cut_actor and secured_at<0.:
  reinforcements(g,d)
  if index in [3,4,13]:attack_column(g)
 view.sync(g,self)
 return outcome

# A commander may cut off an exit. The player can outrun the deployment.
# The two chapter gatekeepers instead use the explicit commander phase above.
func reinforcements(g,d):
 if index in [6,15]:return
 if sent:
  if g.next_wave>0.:
   g.next_wave=maxf(0.,g.next_wave-d)
   if g.next_wave<=0.:
    g.boss_arrives()
    g.acquire_targets()
    g.announce("首领拦截   /   可绕行")
  return
 var trigger=false
 match index:
  0,1,2,5,7,11,12:trigger=mode=="extract"
  3:trigger=travel>11.
  4:trigger=travel>=paths[0].len*.72
  8:trigger=count>=3
  9:trigger=count==1 and cargo>0
  10:trigger=count>=2
  13:trigger=travel>=9.
  14:trigger=count==1 and phase==1
 if !trigger:return
 sent=true
 var p=g.player.position
 var ahead=current_mark.at if current_mark else p
 if index==4:ahead=points[-1]
 var toward=p+p.direction_to(ahead)*8.55
 g.rally=g.station(Vector2(toward.x,toward.z),7.,true)
 g.next_wave=2.15
 g.announce("首领将至   /   任务优先")
 g.mix.play_fx("alarm",g.player.position,-14.)

func center():
 return points[0] if index==3 else moving[0]
func attack_column(g):
 # Rotate patrols that are already on the field. No enemy duplication or teleport.
 if index==3 and phase==0 or index==4 and travel<=0.:return
 if next_force>spent or forces_sent>=6:return
 next_force=spent+(3.4 if index==3 else 4.1)
 var home=center()
 for lane in 2:
  var best_e=null
  var cost=INF
  for e in g.foes:
   if !e.alive or e.boss or e.elite or pressure.has(e):continue
   var dist=e.position.distance_squared_to(home)
   if dist<26.:continue
   var rank=dist+(.0 if (e.position.x-home.x)*(lane*2-1)>0. else 194.)
   if rank<cost:
    cost=rank
    best_e=e
  if best_e:
   forces_sent+=1
   pressure.append(best_e)
func achieved(g):
 match index:
  0,11:return is_instance_valid(g.ace) and !g.ace.alive
  1:return count>=3
  2:return reserve>=75. and cargo>0
  3:return danger_floor>=75.
  4:return reserve>=80.
  5,7,14:return faults==0 and count>=2
  6,10,12:return special>0
  8:return timer>=20. and count>=4
  9:return spent<=40. and count>=2
  13:return longest>=9.
  15:return g.breakout.ordered>0
 return false
func challenge(g):
 # Tentative conditions that can still be lost are not shown as secured.
 match index:
  2:return "%d%% / 75%%"%ceili(reserve) if cargo else ""
  3:return "%d%% / 75%%"%floori(danger_floor)
  4:return "%d%% / 80%%"%floori(reserve)
  5,7,14:
   if faults>0:return "已错过"
  6:
   if phase==0:return "%.1f s"%maxf(0.,timer-26.) if timer>=0. else ""
   if special==0:return "已错过"
  8:return "%.1f s"%maxf(0.,timer-20.) if timer>=0. else ""
  9:return "%.1f s"%maxf(0.,40.-spent)
  13:return "%.1f / 9 s"%longest
 return "已满足" if achieved(g) else ""
func award(g):
 if index<0 or g.career.checkpoint.is_empty():return
 bonus=achieved(g)
 if bonus:g.career.run.pts+=1
