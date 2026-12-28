extends RefCounted
# One instance per manual harbor run. No references to the scene survive a restart.
const WIND=.90
const LOCK=.25
const OPEN=1.50
const SPREAD=[-.30,-.15,0.,.15,.30]
const SINGLE=[0.]
var waiting=.93
var wind=0.
var locked=false
var origin=Vector3.ZERO
var aim=Vector3.FORWARD
var phase=false
var eclipse=false
var phase_pending=false
var fan=false
var next_fan=false
var open=0.
var serial=0
var broken=0
var counters=0
var breaks=0
var volleys=0
var phases=0
var beat=0.
var pulse_time=0.
var pulse_pos=Vector3.ZERO
var pulse_guard=false
var pellet_id=0
var pellet_done=-1
var accents=0
var first={}
var last_first={}
var hidden=[]
var high=false
var cut_from=Vector3.ZERO
var cut_shift=Vector3.ZERO
var pending_cleanup=false
var signals=0
var flash_phase=0.
var final_cleaned=false

func schedule(g):
 warning_strips=g.harbor_warning_strips
 if g.campaign:return
 var last={}
 for i in g.foes.size():
  var u=g.foes[i]
  if u.elite or u.boss:continue
  var k=g.sectors[i]
  first[u]=k
  if last.has(k) and u.fire_clock<last[k]+.5:u.fire_clock=last[k]+.5
  last[k]=u.fire_clock

func ready_first(g,u):
 if !first.has(u):return true
 var k=first[u]
 var wait=last_first.get(k,-100.)+.5-g.clock
 if wait>.00001:
  u.fire_clock=wait
  return false
 last_first[k]=g.clock
 first.erase(u)
 return true

func accent(g,at,shield):
 if !shield:
  if pellet_done==pellet_id:return
  pellet_done=pellet_id
 elif pulse_guard and beat>0.:return
 accents+=1
 pulse_pos=at
 pulse_guard=shield
 beat=.04
 pulse_time=.19
 if shield:g.player.flash=maxf(g.player.flash,.40)
 else:g.player.recoil=maxf(g.player.recoil,.84)

func tick(g,d):
 beat=maxf(0.,beat-d)
 pulse_time=maxf(0.,pulse_time-d)
 flash_phase=maxf(0.,flash_phase-d)
 if phase_pending and is_instance_valid(g.ace) and g.ace.alive:
  phase_pending=false
  phase=true
  if g.campaign:g.objective.prize(g,24)
  phases+=1
  next_fan=true
  flash_phase=.45
  g.announce(["赤潮重装   /   扇形散弹","RED TIDE   /   SPREAD","赤潮重装   /   扇状の散弾"][g.ops.prefs.language])
 if phase and !eclipse and g.campaign and g.objective.index==15 and is_instance_valid(g.ace) and g.ace.alive and g.ace.hp<=g.ace.max_hp*.23:
  eclipse=true
  phases+=1
  flash_phase=.45
  g.bombard=0.
  g.announce("日蚀过载   /   散弹后躲避轰炸")
 if open>0.:
  open=maxf(0.,open-d)
  if open<=.00001:
   open=0.
   waiting=.78

func interrupt(g,e,back,precise):
 if e!=g.ace or !e.alive or open>0. or serial==broken:return
 if !precise and !(wind>0. and back):return
 broken=serial
 breaks+=1
 if precise:counters+=1
 wind=0.
 locked=false
 open=OPEN
 e.velocity=Vector3.ZERO
 e.impulse=Vector3.ZERO
 e.shoot=0.
 e.recoil=0.
 e.flash=.9
 e.apply_flash(.9)
 g.danger.clear()
 g.bombard=maxf(g.bombard,2.)
 g.burst(e.position+Vector3.UP*1.46,Color("6efff0"),22,.55)
 g.mix.play_fx("heavy",e.position,-6.)
 g.announce(["精准反击","COUNTER","精密反撃"][g.ops.prefs.language] if precise else ["背击破防","REAR BREAK","背面攻撃"][g.ops.prefs.language])

func chime(g,e):
 signals+=1
 e.flash=maxf(e.flash,.29)
 g.mix.warn(locked)

func angles():
 return SPREAD if fan else SINGLE

func attack(g,e,d,cover):
 if open>0.:
  e.velocity=Vector3.ZERO
  e.pose(d)
  e.apply_flash(.18+.24*pow(maxf(0.,sin(open*15.)),2))
  return
 if wind<=0.:
  waiting=maxf(0.,waiting-d)
  if waiting>0. or cover or e.stagger>0. or e.position.distance_to(g.player.position)>14.:
   e.pose(d)
   return
  serial+=1
  wind=WIND
  fan=phase and next_fan
  locked=false
  chime(g,e)
 e.shoot=.24
 e.pose(d)
 if !locked:
  var delta=g.player.position-e.position
  e.rotation.y=atan2(delta.x,delta.z)
  origin=e.muzzle.global_position
  var root=e.position+Vector3.UP
  if delta.length()<3.25 or g.field.surface(root,origin)!=null:origin=root
  aim=(g.player.position+Vector3.UP-origin).normalized()
 wind=maxf(0.,wind-d)
 if !locked and wind<=LOCK+.00001:
  locked=true
  chime(g,e)
 if wind>.00001:return
 wind=0.
 locked=false
 e.fire()
 volleys+=1
 if phase:next_fan=!fan
 for angle in angles():
  var old=g.shots.size()
  g.shoot(e,g.player,false,false)
  if old==g.shots.size():break
  var s=g.shots.back()
  s.node.position=origin
  s.dir=aim.rotated(Vector3.UP,angle)
  s.cannon_id=serial if !fan else 0
  s.damage=(10. if fan else 18.)*(g.career.cfg.dmg*(1.+.35*g.career.run.cycle) if g.campaign else 1.)
 g.mix.play_fx("hostile",e.position,-6.)
 waiting=(1.65 if fan else 1.06) if eclipse else 1.33 if phase else 1.61

func clip(g,dir):
 var end=origin+dir*18.
 var stop=g.field.surface(origin,end)
 if stop!=null:end=stop
 return g.camera.unproject_position(end)

func draw_world(g):
 var h=g.hud
 if pulse_time>0.:
  var p=g.camera.unproject_position(pulse_pos)
  var tint=Color("65fff1") if pulse_guard else Color("ffc558")
  var pct=1.-pulse_time/.19
  tint.a=1.-pct*.78
  for j in 4:
   h.draw_arc(p,15.+pct*34.,j*PI/2+.25,j*PI/2+1.32,12,tint,3.,true)
 if !is_instance_valid(g.ace) or !g.ace.alive:return
 var e=g.ace
 var p=g.camera.unproject_position(e.position+Vector3.UP*1.35)
 if open>0.:
  for j in 4:h.draw_arc(p,53.,PI*.5*j+.1,PI*.5*j+1.46,24,Color("51fff1"),3.,true)
 if flash_phase>0.:h.draw_arc(p,56.+(1.-flash_phase/.45)*30.,0,TAU,64,Color(1,.18,.09,flash_phase*2),4.,true)
 if wind<=0.:return
 var start=g.camera.unproject_position(origin)
 var ink=Color("ff4939" if locked else "ffb133")
 var last=null
 for a in angles():
  var finish=clip(g,aim.rotated(Vector3.UP,a))
  if last!=null and start.distance_to(last)>2. and start.distance_to(finish)>2.:
   if absf((last-start).cross(finish-start))>1.:
    h.draw_colored_polygon(PackedVector2Array([start,last,finish]),Color(1.,.18,.03,.14 if locked else .075))
  last=finish
  if start.distance_to(finish)<2.:continue
  h.draw_line(start,finish,Color("341614cc"),6. if locked else 4.,true)
  h.draw_line(start,finish,ink,3.5 if locked else 2.,true)
  var v=(finish-start).normalized()
  draw_chevrons(h,start,v,int(start.distance_to(finish)),ink)
 var glow=1.-clampf(((LOCK if locked else WIND)-wind)/.18,0.,1.)
 h.draw_circle(start,10.+glow*10.,Color(ink,.30),true,-1,true)
 h.draw_circle(start,5.+glow*5.,ink,true,-1,true)
 h.draw_circle(start,3.+glow*3.,Color.WHITE,true,-1,true)

func draw_info(g):
 if !is_instance_valid(g.ace) or !g.ace.alive or (open<=0 and wind<=0):return
 var l=g.ops.prefs.language
 var text=["失衡   ×1.5","BREAK   ×1.5","失衡   ×1.5"][l] if open>0 else (["散弹","SPREAD","散弾"][l] if fan else ["重炮","CANNON","重砲"][l])+("  /  "+["锁定","LOCK","固定"][l] if locked else "  /  "+["预警","AIM","予告"][l])
 var c=Color("69ffed") if open>0 else Color("ff6848") if locked else Color("ffca59")
 var x=g.hud.size.x*.5-131. if g.campaign else 19.
 var y=110. if g.campaign else 148. if g.banner_time>0. else 104.
 var f=open/OPEN if open>0 else 1.-wind/WIND
 g.cut(x,y,262,34,Color("051928f0"))
 g.txt(x+10,y+22,text,15,c,170)
 g.txt(x+173,y+22,"%.2f s"%(open if open>0 else wind),14,g.white,71,HORIZONTAL_ALIGNMENT_RIGHT)
 g.box2(x,y+31,253*f,3,c)

# Orthographic rays through the projected subject are parallel to the camera arm.
func sight(g,actor,arm,shift=Vector3.ZERO):
 var chest=actor.torso.global_position if actor.torso else actor.position+Vector3.UP*1.35
 var points=[actor.head.global_position,chest,actor.muzzle.global_position,actor.position+Vector3.UP*.94]
 for anchor in points:
  var pt=anchor+shift
  for box in g.field.hulls:
   if box.grow(.16).intersects_segment(pt,pt+arm.normalized()*24.)!=null:return false
 return true

func select_view(g,actor):
 # The collision circle is narrower than the shoulders. Slide the disabled
 # shell away from hard cover during the first recoil, never a live actor.
 cut_from=actor.position
 cut_shift=Vector3.ZERO
 var here=Vector2(cut_from.x,cut_from.z)
 var clearance=2.15
 for box in g.field.obstacles:
  var delta=here-here.clamp(box.position,box.end)
  var dist=delta.length()
  if dist>=clearance or dist<.001:continue
  var shift=delta.normalized()*(clearance-dist)
  if g.field.open(here+shift,.65):
   cut_shift=Vector3(shift.x,0,shift.y)
   break
 var pick=Vector3(0,8.,.78)
 high=true
 for angle in [0.,.58,-.58,1.14,-1.14,1.95,-1.95,PI]:
  var arm=Vector3(0,2.45,5.4).rotated(Vector3.UP,angle)
  var safe=true
  for time in [0.,.36,1.12,1.83,2.27]:
   var weight=smoothstep(0.,.36,time)*(1.-smoothstep(1.83,g.CUT_LENGTH,time))
   var a=Vector3(0,15,20).lerp(arm.rotated(Vector3.UP,.16*(time-.5)),weight)
   if !sight(g,actor,a,cut_shift*smoothstep(.0,.24,time)):
    safe=false
    break
  if safe:
   high=false
   return arm
 return pick

func cut_pose(actor,t):
 var drop=smoothstep(1.32,1.66,t)
 var at=cut_from+cut_shift*smoothstep(0.,.24,t)
 actor.position=at-Vector3.UP*(drop*.91)
 return at+Vector3.UP*1.17

func start_cut(g,actor):
 if actor.boss:
  phase_pending=false
  wind=0.
  open=0.
  locked=false
 pulse_time=0.
 beat=0.
 pending_cleanup=true
 # Keep all live projectiles in their normal lifecycle until the simulation
 # reaches a safe boundary. Elite cuts only suspend their rendering.
 for s in g.shots:
  if s.node.visible:s.node.hide()
 for u in [g.player,g.wing]+g.foes:
  if is_instance_valid(u) and u!=actor and u.visible and u.position.distance_to(actor.position)<7.:
   var sep=u.position-actor.position
   if sep.dot(g.cut_offset)>0. and sep.slide(g.cut_offset.normalized()).length()<3.4:
    hidden.append(u)
    u.hide()
 if actor.boss:
  g.danger.clear()
  g.queue.clear()
  g.banner_time=0.

func clean(g):
 if !pending_cleanup:return
 pending_cleanup=false
 if !g.cut_actor or !g.cut_actor.boss:return
 for s in g.shots:g.recycle_shot(s.node)
 g.shots.clear()
 final_cleaned=true

func restore(g):
 clean(g)
 for u in hidden:
  if is_instance_valid(u) and u.alive:u.show()
 hidden.clear()
 if g.cut_actor and !g.cut_actor.boss:
  for s in g.shots:s.node.show()

# One immutable set per game scene. Binary-sized strips avoid
# one canvas command for every chevron. The original camera-space path stays intact.
var warning_strips:Array[ArrayMesh]=[]
static func build_warning_strips() -> Array[ArrayMesh]:
 var strips:Array[ArrayMesh]=[]
 const BORDER=1.25
 var leg=Vector2(7.,4.).normalized()
 var spine=[-leg*(sqrt(65.)+BORDER),Vector2(-7,-4),Vector2.ZERO,Vector2(-7,4),Vector2(-7,4).normalized()*(sqrt(65.)+BORDER)]
 var edge=leg.orthogonal()
 var tail=Vector2(edge.x,-edge.y)
 var axes=[edge,edge,Vector2(1./edge.x,0.),tail,tail]
 var vertices=PackedVector2Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 # Width 2 in the 4.7 canvas uses a one-unit core plus the AA fringe.
 var widths=[.5+BORDER,.5,-.5,-.5-BORDER]
 for piece in 16:
  var offset=Vector2(piece*45.,0.)
  var first=vertices.size()
  for row in 5:
   for col in 4:
    vertices.append(offset+spine[row]+axes[row]*widths[col])
    var inner=row>0 and row<4 and col>0 and col<3
    colors.append(Color.WHITE if inner else Color(1.,1.,1.,0.))
  for row in 4:
   for col in 3:
    var a=first+row*4+col
    if (row==0 and col==0) or (row==3 and col==2):
     indices.append_array(PackedInt32Array([a,a+1,a+5,a,a+5,a+4]))
    else:
     indices.append_array(PackedInt32Array([a,a+1,a+4,a+1,a+5,a+4]))
  if piece in [0,1,3,7,15]:
   var arrays=[]
   arrays.resize(Mesh.ARRAY_MAX)
   arrays[Mesh.ARRAY_VERTEX]=vertices
   arrays[Mesh.ARRAY_COLOR]=colors
   arrays[Mesh.ARRAY_INDEX]=indices
   var strip=ArrayMesh.new()
   strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   strips.append(strip)
 return strips

func draw_chevrons(h:CanvasItem,start:Vector2,v:Vector2,distance:int,ink:Color):
 var count=floori((distance+14)/45.)
 if count<=0:return
 var frame=Transform2D(v,-v.orthogonal(),start+v*30.)
 for bit in range(warning_strips.size()-1,-1,-1):
  var length=1<<bit
  while count>=length:
   h.draw_mesh(warning_strips[bit],null,frame,ink)
   frame.origin+=v*(length*45.)
   count-=length
