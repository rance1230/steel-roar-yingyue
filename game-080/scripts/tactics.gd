extends RefCounted
# Camera-independent tactical display. All contacts use actual actor positions.
var g
var aim_id=-1
var right=Vector2.ZERO
var direction=Vector2.UP
var coast=0.
var locked
var free=false
var step=-1
var origin=Vector3.ZERO
var baseline=0
var elapsed=0.
var goal=false
var section=0
var previous="hangar"
var prefs={"aim":1,"automatic":0,"shake":2,"buttons":0,"tips":1,"language":0,"music":1,"fx":1,"bg":0,"se":0,"trained":0,"best":0,"slot":0}
var path="user://sd-options.cfg"
var saved=true
const OPTIONS={"aim":["自动","半自动","手动"],"automatic":["关闭","开启"],"shake":["关闭","减弱","标准"],"buttons":["自动","始终显示","隐藏"],"tips":["关闭","开启"],"language":["简体中文","English","日本語"]}
func attach(owner):
 g=owner
 var file=ConfigFile.new()
 if g.career.writable and file.load(path)==OK:
  for k in prefs:
   var v=file.get_value("options",k,prefs[k])
   if typeof(v)!=TYPE_INT:continue
   if k in OPTIONS and v>=0 and v<OPTIONS[k].size():prefs[k]=v
   if k in ["music","fx","trained","slot"] and v in [0,1]:prefs[k]=v
   if k in ["bg","se"] and v in [-9,-6,-3,0,3]:prefs[k]=v
   if k=="best" and v>=0:prefs[k]=v
 if prefs.slot:g.career.path="user://yingyue-02.json"
func apply_audio():
 g.mix.music_on=bool(prefs.music)
 g.mix.effects_on=bool(prefs.fx)
 g.mix.music_trim=float(prefs.bg)
 g.mix.effects_trim=float(prefs.se)
func save():
 if !g.career.writable:return
 prefs.music=int(g.mix.music_on)
 prefs.fx=int(g.mix.effects_on)
 prefs.bg=int(g.mix.music_trim)
 prefs.se=int(g.mix.effects_trim)
 var file=ConfigFile.new()
 for k in prefs:file.set_value("options",k,prefs[k])
 saved=file.save(path+".new")==OK and DirAccess.rename_absolute(path+".new",path)==OK
func reset():
 locked=null
 lab=false
 step=-1
 release()
 direction=Vector2.UP
func release():
 aim_id=-1
 right=Vector2.ZERO
 coast=0.
 free=false
func show_buttons():
 return step>=0 and !g.pad.active or prefs.buttons==1 or prefs.buttons==0 and !g.pad.active
func stick():
 return g.hud.size-Vector2(158,279) if g.w1_live else Vector2(g.hud.size.x-143,g.hud.size.y-278)
func update_aim(d):
 if step>=0 or g.mode!="battle" or prefs.aim==0:
  free=false
  return
 var v=g.pad.aim if g.pad.active else right
 if !g.pad.active and aim_id<0:
  v=Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP)))
 if v.length()>.21:
  direction=v.normalized()
  coast=.65
 else:coast=maxf(0.,coast-d)
 free=prefs.aim==2 or coast>0
func candidates(origin3,reach=14.):
 var list=[]
 for e in g.foes:
  if e.alive and e.position.distance_squared_to(origin3)<=reach*reach:list.append(e)
 list.sort_custom(func(a,b):return origin3.distance_squared_to(a.position)<origin3.distance_squared_to(b.position))
 return list
func cycle_lock():
 if prefs.aim==2:return
 var list=candidates(g.player.position)
 if list.is_empty():
  locked=null
  return
 if !locked and g.breakout.warning>0. and list.has(g.breakout.leader):locked=g.breakout.leader
 else:locked=list[(list.find(locked)+1)%list.size()]
 coast=0.
 g.mix.play_fx("lock",g.player.position,-15.)
func fix_lock():
 if locked and (!locked.alive or locked.position.distance_squared_to(g.player.position)>196.):locked=null
 if !locked or prefs.aim==2 or free:return
 if g.chassis=="s" and g.target!=locked:g.second_target=g.target
 g.target=locked

func radar(c,extent,large=false):
 var f=g.field
 var scale=minf(extent.x/f.bounds.x,extent.y/f.bounds.y)
 var shape=PackedVector2Array()
 for p in f.outline:shape.append(c+p*scale)
 g.hud.draw_colored_polygon(shape,Color("103348"))
 shape.append(shape[0])
 g.hud.draw_polyline(shape,Color("5999a9"),1.5,true)
 for r in f.slow:g.hud.draw_rect(Rect2(c+r.position*scale,r.size*scale),Color("285368"))
 for r in f.obstacles:g.hud.draw_rect(Rect2(c+r.position*scale,r.size*scale),Color("638192"))
 for axis in [Vector2.RIGHT,Vector2.DOWN]:
  var line=axis*f.bounds*scale
  g.hud.draw_line(c-line,c+line,Color("95fff729"),1.)
 if large and step<0 and !g.campaign:
  for k in g.sector_count:
   var center=Vector2.ZERO
   var n=0
   for j in g.sectors.size():
    if g.sectors[j]==k:
     var home=g.foes[j].home
     center+=Vector2(home.x,home.z)
     n+=1
   if n>0:
    var pos=c+center*scale/n
    g.txt(pos.x-21,pos.y-20,"%02d"%(k+1),13,g.aqua if !g.live_by_sector[k] else g.pale,42,HORIZONTAL_ALIGNMENT_CENTER)
 if g.campaign:
  for q in g.career.drops:
   var v=c+Vector2(q.at.x,q.at.z)*scale
   g.hud.draw_rect(Rect2(v-Vector2.ONE*2.,Vector2.ONE*4.),g.white)
 if g.next_wave>0:
  var v=c+Vector2(g.rally.x,g.rally.z)*scale
  g.hud.draw_arc(v,6.+sin(g.clock*10)*2,0,TAU,16,g.red,2.)
 for e in g.foes:
  if !e.alive:continue
  var pos=c+Vector2(e.position.x,e.position.z)*scale
  var r=(5. if e.boss else 3.9 if e.elite else 2.45)*(1.6 if large else 1.)
  g.hud.draw_circle(pos,r+1.,g.ink)
  if e.boss or e.elite:
   g.hud.draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*r,pos+Vector2.RIGHT*r,pos+Vector2.DOWN*r,pos+Vector2.LEFT*r]),g.red if e.boss else g.amber)
  else:g.hud.draw_circle(pos,r,g.red)
  if e==locked or e.boss:g.hud.draw_arc(pos,r+2.4,0,TAU,16,g.white,1.4)
 var tip=g.breakout.pin(g)
 if tip:
  var p=c+Vector2(tip.position.x,tip.position.z)*scale
  var tint=g.aqua if g.breakout.available>0. or g.breakout.pair_left>0. else g.amber
  g.hud.draw_arc(p,10. if large else 7.,-.98*PI,-.02*PI,14,tint,2.35,true)
  if large:g.txt(p.x-50,p.y-15,"追击" if tint==g.aqua else "领队",13,tint,100,HORIZONTAL_ALIGNMENT_CENTER)
 if g.campaign:g.objective.view.radar(g,g.objective,c,scale,large)
 var player=g.player
 var pos=c+Vector2(player.position.x,player.position.z)*scale
 var v=Vector2(sin(player.rotation.y),cos(player.rotation.y))*(10. if large else 6.)
 g.hud.draw_circle(pos,v.length()+1.,g.ink)
 g.hud.draw_colored_polygon(PackedVector2Array([pos+v*1.35,pos-v*.77+v.orthogonal()*.76,pos-v*.44,pos-v*.77-v.orthogonal()*.76]),g.aqua)
func overlay(w,h):
 var x=w-227
 g.cut(x,66,205,165,Color("051928ec"))
 g.txt(x+12,89,"敌机 %02d"%g.remaining,17,g.white)
 g.txt(x+90,88,"首领在场" if g.ace and g.ace.alive else "首领接近" if g.next_wave>0 else "训练" if step>=0 or g.practice.active else "目标导航" if g.campaign else "首领待命",14,g.amber,101,HORIZONTAL_ALIGNMENT_RIGHT)
 radar(Vector2(x+102,158),Vector2(91,64))
 g.taps["map"]=Rect2(x,66,205,165)
 if g.mode!="battle":return
 if lab:g.txt(25,206,"DEBUG   /   SIM",15,g.amber)
 if free:
  var p=g.camera.unproject_position(g.player.position+Vector3.UP)
  var end=g.camera.unproject_position(g.player.position+Vector3(direction.x*5.,1.,direction.y*5.))
  g.hud.draw_dashed_line(p,end,g.aqua,1.7,7.)
  g.hud.draw_arc(end,10,0,TAU,20,g.aqua,2.)
 if show_buttons() and step<0:
  if prefs.aim!=2:g.button("lock",w-382 if g.w1_live else w-306,h-315 if g.w1_live else h-295,88,42,"换锁" if locked else "锁定",locked!=null,15)
  if prefs.aim!=0:
   var s=stick()
   g.hud.draw_circle(s,49.,Color("0519287a"))
   g.hud.draw_arc(s,49.,0,TAU,40,Color("c8fafa99"),2.)
   g.hud.draw_circle(s+right*29,17.,Color("ccffffa8"))
 if step>=0:
  var label=LESSONS[step]
  var hint=g.loc(label[1])
  if g.pad.active and label[2]>=0:hint=g.pad.key_name(label[2])+"   "+hint
  g.cut(w*.5-239,h-113,478,52,g.navy)
  g.txt(w*.5-228,h-81,hint,17,g.white,456,HORIZONTAL_ALIGNMENT_CENTER)
  g.button("skip",20,165,130,41,"跳过这一步",false,15)
func map_page(cx,cy):
 g.box2(0,0,g.hud.size.x,g.hud.size.y,Color("04111def"))
 g.cut(cx-501,cy-249,1002,498,g.navy)
 if g.campaign:
  radar(Vector2(cx-125,cy-15),Vector2(337,188),true)
  var m=g.objective
  g.cut(cx-460,cy+187,670,39,Color("102e44"),8.)
  g.txt(cx-444,cy+213,g.loc("战功")+"   /   "+g.loc(g.Tables.Routes.EXTRA[m.index]),16,g.amber,503)
  g.txt(cx+51,cy+213,m.challenge(g),15,g.aqua,142,HORIZONTAL_ALIGNMENT_RIGHT)
 else:radar(Vector2(cx-125,cy),Vector2(350,216),true)
 var x=cx+255
 g.txt(x,cy-170,"战术地图",29,g.white)
 g.txt(x,cy-115,"敌机   %02d"%g.remaining,24,g.red)
 g.txt(x,cy-76,g.objective.order if g.campaign else "清扫区   %02d / %02d"%[g.live_by_sector.count(0),g.sector_count],17,g.pale,214)
 if g.campaign and g.objective.selectable():
  var title="改换导航" if g.objective.pinned>=0 else "选择目标"
  g.button("route",x,cy-64,200,42,("X   /   " if g.pad.active else "" if OS.has_feature("android") else "V   /   ")+g.loc(title),false,16)
 for i in 4:
  var y=cy+5+i*26
  g.hud.draw_circle(Vector2(x+6,y-6),4,[g.aqua,g.red,g.amber,g.white][i])
  g.txt(x+23,y,["本机","敌机 / 环标首领","精英","补给"][i],16,g.white)
 if g.campaign:g.txt(x,cy+116,"点圆环指定目标" if g.objective.selectable() else "金环  /  任务目标",15,g.amber,204)
 g.button("back",x,cy+139,200,58,"返回战场",true)

const LESSONS=[
 ["移动","左摇杆移动 3 米，观察雷达上的青色箭头",-1],
 ["推进","移动时按住推进，尝试快速变向",5],
 ["射击","按射击，命中红色靶机",0],
 ["导弹","按导弹，等蓄力完成后命中",2],
 ["盾反","迎弹按盾反，让弹丸反射回去",4],
 ["格斗","靠近靶机按格斗，命中任意一段",1],
 ["支援","按母舰，用支援导弹命中靶机",3],
 ["实战","击破靶机完成训练，试试绕背攻击",-1]]
func train():
 step=0
 var e=g.deploy_unit("red_tank",Vector3(-1,0,-4),0)
 e.hp=100000.
 e.max_hp=e.hp
 e.fire_clock=2.
 g.wave=1
 g.boss_pending=false
 g.sector_count=1
 g.live_by_sector=[1]
 origin=g.player.position
 elapsed=0.
 goal=false
 baseline=0
func advance(skipped=false):
 if step<0:return
 if step==7:
  if skipped:g.hangar()
  return
 g.release_inputs()
 for s in g.shots:g.recycle_shot(s.node)
 g.shots.clear()
 g.queue.clear()
 step+=1
 elapsed=0.
 goal=false
 g.missiles=0.
 g.support=0.
 g.energy=100.
 g.burn=false
 g.guard_time=0.
 baseline=g.parries if step==4 else g.strikes_landed
 var e=g.foes[0]
 g.player.bashing=false
 g.player.combo=0.
 g.player.combo_next=0
 g.player.flip_left=0.
 g.kick_follow_left=0.
 g.hitstop=0.
 if step>=2:
  g.player.position=Vector3(-1,0,3)
  g.player.velocity=Vector3.ZERO
  g.player.rotation.y=PI
  g.player.impulse=Vector3.ZERO
  e.position=Vector3(-1,0,-3.7 if step!=5 else -.65)
  e.impulse=Vector3.ZERO
  e.fire_clock=1.
 if step==7:
  e.hp=95.
  e.max_hp=e.hp
 g.mix.play_fx("lock",g.player.position,-13.)
func lesson_tick(d):
 elapsed+=d
 var e=g.foes[0]
 match step:
  0:goal=g.player.position.distance_to(origin)>=3.
  1:goal=g.player.boost>.75
  4:
   e.fire_clock-=d
   if e.fire_clock<=0:
    g.shoot(e,g.player,false,false)
    e.fire_clock=1.75
   goal=g.parries>baseline
  5:goal=g.strikes_landed>baseline
 if goal and elapsed>.32:advance()
func scored(shot):
 if step==2 and !shot.rocket or step==3 and shot.rocket and !shot.air or step==6 and shot.air:goal=true


const GUIDE=[
 ["移动与雷达","左摇杆或 WASD 移动，推进时消耗能量。","雷达红点是驻军，黄菱形是精英，白点是补给。","轻触雷达或按 Tab / L3 放大战术地图。"],
 ["瞄准与射击","按住射击连发。I 或 R3 换锁。盾反加射击或 C 发射爆破弹。","半自动松杆 0.65 秒后自动跟踪，手动会保持方向。","手动时用右杆或方向键瞄准，导弹独立寻敌。"],
 ["机体选择","影月 SD 单机枪，推进时快速奔跑。","S 型双枪分别锁定最近两机，推进时展开机翼。","H 型履带推进，九枚散弹适合近中距离。"],
 ["导弹齐射","锁定附近敌人后按一次，蓄满自动发射。","SD / S / H 分别齐射 6 / 4 / 10 枚。","弹群分配给多个敌人，失去目标时会重新搜索。"],
 ["母舰支援","母舰优先打击锁定目标，随后覆盖附近驻军。","无目标时保留冷却，已呼叫的支援会在附近等待。","利用高抛弹道打击掩体后的敌人。"],
 ["推进与冲撞","加速撞击敌机，随即按射击可追加零距炮。","推进中按格斗发动盾撞，再按追加追踢。","踢中后再次按格斗后空翻，可衔接枪弹。"],
 ["能量盾","敌弹将至时按盾反，精准格挡会反射弹丸。","成功盾反让技能剩余冷却时间减半。","挥剑也能消除敌弹，红圈重炮需要离开范围。"],
 ["近身格斗","拔刀袈裟斩、横斩、突刺、踢击自动衔接。","每段都可以用射击、导弹或推进取消。","踢中后再按格斗后空翻，落地前也能射击。"],
 ["地形与天气","沙漠扬尘，雨巷与夜幕要塞有雷暴。","水面、油污、冰面、能量地板和熔岩减速。","掩体挡住直射弹，沿侧面绕行可制造背击。"],
 ["战利品","修理包恢复 16 点装甲，部件用于状态加点。","装备自动安装，提升装甲、移动、火力或防御。","冲撞、反射击破和连击会提高优质掉落率。"],
 ["整备与周目","机体五项与僚机四项共用部件，可长按连续调整。","关卡失败回到出击前。十六关通关后保留装备和积分。","新周目返还强化点数，可重新编队。"],
 ["僚机","整备可选影月 SD、H、S 等。精英接战时僚机撤离。","点僚机指令或按 Q / BACK，循环前锋、防守、均衡。","前锋引火，防守拦弹反击，均衡应变。离线维修 8 秒。"],
 ["背击与连击","从敌人背后命中造成 1.5 倍伤害。","Hits 记录你的命中次数，战役中 5 秒未命中则中断。","导弹、盾反另加连击点，达到 60 点超频提速。"],
 ["任务与撤离","点雷达查看路线，点目标环指定导航。V / 手柄 X 轮换目标。","第 7、16 关还要击破首领，其他关卡可以避开增援，优先完成任务。","战役中完成额外战功并取胜，多得 1 点用于强化。"],
 ["破阵与追击","金色双箭头标示领队。蓄力时集中火力打断它，或用盾反弹开敌弹。","在 3.2 秒内点追击，或按 F / BACK。僚机会绕到侧面集火。","单机出击时追加两枚导弹。追击不占用常规导弹冷却。"],
 ["选关演习","在状态加点页点选关演习，或按 V / 手柄 Y，任选 16 关。","点选关卡或用方向键选择，按 A / 回车出击，按 B / Esc 返回。","沿用当前配装与难度。演习不改变战役进度、装备和积分。"],
 ["材质来源","NVIDIA SimReady Assets    /    CC BY 4.0    /    已对材质贴图调色及混合","huggingface.co/datasets/nvidia/simready-assets","creativecommons.org/licenses/by/4.0/     •     详见 assets/credits.txt"]]
const LABELS=["瞄准方式","自动射击","画面震动","触屏按键","作战提示","语言"]
func open(key):
 previous=g.mode
 g.mode=key
 g.release_inputs()
 g.sync_actions()
 g.hud.queue_redraw()
func back():
 g.mode=previous
 g.release_inputs()
 g.sync_actions()
 g.hud.queue_redraw()
func menus(key):
 if g.mode=="lab":
  if key in ["back","home","pause"]:back()
  elif key in LAB:
   tuning[key]=(tuning[key]+1)%LAB[key].size()
   g.hud.queue_redraw()
  elif key in ["simulate","start"]:
   g.begin()
   lab=true
   g.player.max_hp+=[0,50,100,200][tuning.armor]
   g.player.hp=g.player.max_hp
  return true
 if g.mode=="map" and g.campaign and key in ["route","atlas"]:
  g.objective.route_choice(g)
  return true
 if g.mode in ["guide","assist","map","slots"]:
  if key in ["home","back","pause","map","start"]:back()
  elif key in ["prev","next"]:section=posmod(section+(1 if key=="next" else -1),GUIDE.size())
  elif key in OPTIONS:
   prefs[key]=(prefs[key]+1)%OPTIONS[key].size()
   save()
  elif key=="defaults":
   prefs.merge({"aim":1,"automatic":0,"shake":2,"buttons":0,"tips":1,"language":0},true)
   g.mix.music_on=true
   g.mix.effects_on=true
   g.mix.music_trim=0.
   g.mix.effects_trim=0.
   save()
  elif key=="switch":
   prefs.slot=1-prefs.slot
   var c=g.Career.new()
   c.writable=g.career.writable
   c.path="user://yingyue-02.json" if prefs.slot else "user://yingyue-01.json"
   c.read_save()
   g.career=c
   g.chassis=c.run.hull
   save()
   back()
   g.hangar()
  elif key=="diff" and g.campaign:
   g.career.run.diff=(g.career.run.diff+1)%5
   g.career.checkpoint.diff=g.career.run.diff
   g.career.configure()
  elif key in ["music_gain","fx_gain"]:
   if key=="music_gain":g.mix.music_trim=g.next_gain(g.mix.music_trim)
   else:g.mix.effects_trim=g.next_gain(g.mix.effects_trim)
   save()
  g.hud.queue_redraw()
  return true
 if key in ["guide","assist","slots"] and g.mode in ["hangar","paused"]:
  open(key)
  return true
 if key=="map" and g.mode=="battle" and !g.cut_actor:
  open("map")
  if g.campaign:g.objective.map_path(g)
  return true
 if key=="lock" and g.mode=="battle":
  cycle_lock()
  return true
 if key=="skip" and step>=0:
  advance(true)
  return true
 if key=="training" and g.mode=="hangar" or step>=0 and (key=="retry" or key=="start" and g.mode=="win"):
  g.begin(false,false,true)
  return true
 return false
func draw(cx,cy):
 if g.mode=="lab":
  lab_page(cx,cy)
  return
 if g.mode=="map":
  map_page(cx,cy)
  return
 var x=cx-425.
 var y=cy-235.
 g.box2(0,0,g.hud.size.x,g.hud.size.y,Color("031323ec"))
 g.cut(x,y,850,470,g.navy,21)
 g.box2(x,y,850,3,g.aqua)
 if g.mode=="guide":
  var lesson=[GUIDE,g.locale.EN,g.locale.JA][prefs.language][section]
  g.txt(x+35,y+55,"作战手册    /    %02d   -   %02d"%[section+1,GUIDE.size()],20,g.aqua)
  g.txt(x+35,y+123,lesson[0],34,g.white)
  for i in 3:g.txt(x+35,y+181+i*42,lesson[i+1],19,g.white,779)
  g.txt(x+35,y+318,"移动  WASD     射击  J     格斗  K     导弹  L     母舰  U     盾反  空格     推进  Shift",16,g.pale,778)
  g.txt(x+35,y+352,"手柄    "+"    ".join(g.pad.LABEL.map(func(label):return label+" "+g.pad.key_name(g.pad.LABEL.find(label)))),15,g.amber,778)
  g.button("prev",x+35,y+390,222,52,"上一页")
  g.button("next",x+276,y+390,244,52,"下一页",true)
 elif g.mode=="slots":
  g.txt(x+35,y+63,"战役记录    /    存档 %d"%(prefs.slot+1),26,g.aqua)
  var r=g.career.run
  g.txt(x+35,y+132,"第 %d 周目     /     第 %d 关     /     累计 %d 击破"%[r.cycle+1,r.level+1,r.kills],22,g.white)
  g.txt(x+35,y+189,"积分 %d     /     最高分 %d     /     累计作战 %d 秒"%[r.score,maxi(prefs.best,r.score),r.time],20,g.amber)
  g.txt(x+35,y+263,"两份战役记录独立保存。切换后可以随时回来继续。",19,g.pale)
  var other="user://yingyue-01.json" if prefs.slot else "user://yingyue-02.json"
  var title="继续另一战役" if FileAccess.file_exists(other) or FileAccess.file_exists(other+".bak") else "开始新战役"
  g.button("switch",x+35,y+390,480,52,title+"    /    存档 %d"%(2-prefs.slot),true)
 else:
  g.txt(x+35,y+54,"操作与辅助",27,g.white)
  g.txt(x+500,y+50,"已自动保存" if saved else "保存失败",16,g.pale)
  var keys=OPTIONS.keys()
  for i in keys.size():
   var k=keys[i]
   g.button(k,x+35+i%2*396,y+81+int(i/2)*63,380,51,LABELS[i]+"       "+OPTIONS[k][prefs[k]]+"   >",false,17)
  g.button("music_gain",x+35,y+274,181,47,"音乐 %+d dB"%int(g.mix.music_trim),false,16)
  g.button("fx_gain",x+228,y+274,187,47,"音效 %+d dB"%int(g.mix.effects_trim),false,16)
  if g.campaign:g.button("diff",x+431,y+274,380,47,"难度   "+g.Tables.diffNames[g.career.run.diff]+"  >",false,16)
  var labels=[["赤潮战术","机库详情","强化界面"],["Red Tide","Stats","HUD"],["赤潮戦術","詳細","強化表示"]][prefs.language]
  for i in 3:
   if i==1 and !g.w1_enabled:continue
   var on=[g.w2_enabled,g.w1_garage,g.w1_enabled][i]
   g.button(["w2","w1garage","w1"][i],x+35+i*263,y+333,248,42,labels[i]+("   ON" if on else "   OFF"),on,15)
  g.button("defaults",x+35,y+390,380,52,"恢复辅助与声音默认值")
 g.button("back",x+540,y+390,270,52,"返回",g.mode!="guide")


# The tank project's title sequence opens a separate skirmish sandbox.
# No campaign stats, rewards or settings are written by the modifiers.
const CODE=["up","up","down","down","left","right","left","right","shoot","combo","go"]
const LAB={"invulnerable":["OFF","ON"],"armor":["+0","+50","+100","+200"],"attack":["x1","x2","x3","x4"],"defense":["0%","20%","40%","60%"],"speed":["x1","x1.25","x1.50","x1.75"]}
var tuning={"invulnerable":0,"armor":0,"attack":0,"defense":0,"speed":0}
var lab=false
var sequence=0
var last_token=0
func feed(token):
 if g.mode!="hangar" or g.pad.setup or g.warming or token=="":return false
 var now=Time.get_ticks_msec()
 if now-last_token>2000:sequence=0
 last_token=now
 sequence=sequence+1 if CODE[sequence]==token else 1 if token=="up" else 0
 if sequence==CODE.size():
  sequence=0
  open("lab")
  return true
 return sequence>=9
func lab_page(cx,cy):
 g.box2(0,0,g.hud.size.x,g.hud.size.y,Color("051522eb"))
 g.cut(cx-320,cy-237,640,474,g.navy)
 g.centered(cy-186,"DEBUG    /    HARBOR SIMULATOR",24,g.aqua)
 for i in LAB.size():
  var key=LAB.keys()[i]
  g.button(key,cx-274,cy-155+i*58,548,48,key.to_upper()+"    "+LAB[key][tuning[key]])
 g.button("simulate",cx-274,cy+150,310,55,"TEST RUN",true)
 g.button("back",cx+48,cy+150,226,55,"返回")

