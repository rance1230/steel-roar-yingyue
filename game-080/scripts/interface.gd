extends "res://scripts/fx.gd"
@onready var game:Variant=self
const Career=preload("res://scripts/career.gd")
const Tables=preload("res://scripts/tables.gd")
var breakout=preload("res://scripts/breakout.gd").new()
var sorties=preload("res://scripts/sorties.gd").new()
var objective=preload("res://scripts/mission.gd").new()
var practice=preload("res://scripts/practice.gd").new()
var ops=preload("res://scripts/tactics.gd").new()
var pad=preload("res://scripts/controller.gd").new()
var career=Career.new()
var campaign=false
const W1=preload("res://scripts/week1.gd")
# Session-only harbor options. No save migration, no campaign or demo changes.
var w2_enabled=true
var w2=null
var w1_enabled=true
func w2_toggle():
 if mode not in ["hangar","assist"]:return
 w2_enabled=!w2_enabled
 if w2_enabled and !w1_enabled:w1_toggle()
 hud.queue_redraw()

var w1_garage=true
var w1_live=false
func w1_toggle():
 if mode not in ["hangar","assist"]:return
 w1_enabled=!w1_enabled
 if !w1_enabled:w2_enabled=false
 w1_garage=w1_enabled
 hud.queue_redraw()

var camera:Camera3D
var hud:Control
var mix
var mode="hangar"
var return_mode="battle"
# Model, display name, armor, speed, shot damage, trigger period, loadout.
const FRAMES={
 "b":["type_b","影月 SD",135,4.10,9.,.16,"标准型    单机关枪"],
 "s":["type_s","影月 S",110,4.65,2.85,.08,"突击型    双轻型机关枪"],
 "h":["type_h","影月 H",160,3.55,8.5,.56,"重装型    中距离散弹枪"]
}
var chassis="b"
var second_target
var launcher:Dictionary:
 get:return Tables.HULLS[Career.TYPES[chassis]].missile
func missile_delay():
 return launcher.cd*(career.stats.cd if campaign else 1.)
var frame_spec:Array:
 get:return FRAMES[chassis]
var heavy:bool:
 get:return chassis=="h"
 set(v):chassis="h" if v else "s"
var team=preload("res://scripts/flight_team.gd").new()
var wing_index=0
var wing
var foes=[]
var wave=0
var kills=0
var chain=0
# Skill bonuses keep their original score. The visible counter records actual impacts.
var streak=0
var streak_left=0.
var target
var banner=""
var banner_time=0.
var charge=0.
var missiles=0.
var support=0.
var held={"shoot":false,"guard":false,"boost":false,"missile":false}
var move_input=Vector2.ZERO
var shot_buffer=0.
var joy_id=-1
var joy_origin=Vector2.ZERO
var spin_id=-1
var fingers={}
var taps={}
var repeat_key=""
var repeat_delay=0.
func repeat_upgrade(d):
 if repeat_key=="":return
 repeat_delay-=d
 if repeat_delay<=0.:
  repeat_delay+=.075
  career.adjust(repeat_key.substr(1),1 if repeat_key[0]=="+" else -1)

var ink=Color("0a1f31")
var navy=Color("0a2033f5")
var aqua=Color("69f3ea")
var amber=Color("ffbf47")
var pale=Color("b3ced9")
var red=Color("ff7551")
var white=Color("f3fbff")

func release_inputs():
 release_controls()
 shot_buffer=0.
 charge=0
 game.prime_missile=false
 game.shell_queued=false

# A live device switch ends holds, but must not revoke a shot already tapped.
func release_controls():
 pad.clear()
 ops.release()
 repeat_key=""
 fingers.clear()
 joy_id=-1
 spin_id=-1
 move_input=Vector2.ZERO
 for key in held:held[key]=false

func _notification(what):
 if game!=null and game.shutting_down:return
 if what==NOTIFICATION_APPLICATION_FOCUS_IN and is_instance_valid(player):pad.restore_game_focus()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
  release_inputs()
  if mode in ["demo","battle"]:operate("pause",true)

func _input(e):
 if e is InputEventJoypadButton or e is InputEventJoypadMotion:
  pad.route(e)
  return
 if e is InputEventKey and e.pressed and !e.echo:
  pad.touch_mode()
  if mode=="hangar" and ops.feed({KEY_UP:"up",KEY_DOWN:"down",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_W:"up",KEY_S:"down",KEY_A:"left",KEY_D:"right",KEY_J:"shoot",KEY_K:"combo",KEY_ENTER:"go"}.get(e.keycode,"")):return
  if mode=="atlas" and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
   sorties.move(game,{KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[e.keycode])
   return
  if e.keycode==KEY_TAB and mode in ["battle","map"]:
   operate("map",true)
   return
  if pad.setup:
   if e.keycode==KEY_ESCAPE:pad.select("close")
   return
 if e is InputEventKey and not e.echo:
  var key={KEY_V:"atlas",KEY_F:"pursue",KEY_C:"shell",KEY_I:"lock",KEY_F1:"guide",KEY_T:"training",KEY_Y:"practice",KEY_J:"shoot",KEY_K:"combo",KEY_SHIFT:"boost",KEY_SPACE:"guard",KEY_U:"support",KEY_L:"missile",KEY_M:"music",KEY_N:"fx",KEY_P:"pause",KEY_ESCAPE:"pause",KEY_TAB:"demo",KEY_R:"retry",KEY_ENTER:"start",KEY_3:"b",KEY_1:"s",KEY_2:"h",KEY_Q:"wing"}.get(e.keycode,"")
  if mode=="hangar" and e.keycode==KEY_SPACE:key="start"
  if key!="":operate(key,e.pressed)
 elif e is InputEventScreenTouch:touch(e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag:drag(e.index,e.position,e.relative)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:touch(100,e.position,e.pressed)
 elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:drag(100,e.position,e.relative)

# Debug APK only. Count input edges, not repeated samples from analog axes.
func trace_pad_edge(kind):
 if !OS.has_feature("android") or !OS.is_debug_build() or mode!="battle":return
 var at=Time.get_ticks_usec()
 RenderingServer.frame_post_draw.connect(func():print("SD_PAD_US ",kind," ",Time.get_ticks_usec()-at),CONNECT_ONE_SHOT)

func touch(id,pos,down):
 if down:pad.touch_mode()
 if pad.setup:
  if down:
   for key in taps:
    if taps[key].has_point(pos):
     pad.select(key)
     break
  return
 if mode=="briefing":
  if down:game.enter_battle()
  return
 if down and mode=="battle" and game.cut_actor and game.cut_time>=.38 and pos.y>62.:
  game.stop_cut()
  game.follow(1.)
  return
 if down and mode=="map" and campaign and objective.route_touch(game,pos):return
 if down and mode=="battle" and OS.has_feature("android"):
  var at=Time.get_ticks_usec()
  RenderingServer.frame_post_draw.connect(func():print("SD_INPUT_US ",Time.get_ticks_usec()-at),CONNECT_ONE_SHOT)
 if not down:
  if id==ops.aim_id:ops.release()
  if id==joy_id:
   joy_id=-1
   move_input=Vector2.ZERO
  if id==spin_id:spin_id=-1
  if fingers.has(id):
   var key=fingers[id]
   fingers.erase(id)
   if not fingers.values().has(key):operate(key,false)
  return
 for key in taps:
  if taps[key].has_point(pos):
   if w1_live and !W1.accepts(key,taps[key],pos):continue
   if key=="controls":
    pad.toggle(true)
    return
   fingers[id]=key
   operate(key,true)
   return
 if mode=="battle" and !game.cut_actor and ops.step<0 and ops.prefs.aim and ops.show_buttons() and ops.aim_id<0 and pos.distance_to(ops.stick())<64.:
  ops.aim_id=id
  drag(id,pos,Vector2.ZERO)
  return
 if mode=="hangar":spin_id=id
 elif mode=="battle" and pos.x<hud.size.x*.43 and pos.y>hud.size.y*.38 and joy_id<0:
  joy_id=id
  var rest=Vector2(105,hud.size.y-103)
  joy_origin=rest if pos.distance_to(rest)<68. else pos
  steer(pos)

func drag(id,pos,rel):
 if id==spin_id and mode=="hangar":game.heading+=rel.x*.012
 if id==joy_id:steer(pos)
 if id==ops.aim_id:ops.right=((pos-ops.stick())/37.).limit_length()

func steer(pos):
 var offset=pos-joy_origin
 move_input=offset.normalized()*clampf((offset.length()-6.)/46.,0.,1.)

func operate(key,down):
 if mode=="briefing":
  if down and key in ["start","guard"]:game.enter_battle()
  return
 if not down:
  if key==repeat_key:repeat_key=""
  if held.has(key):
   held[key]=false
   if mode=="battle":sync_actions()
  return
 if mode=="atlas":
  sorties.select(game,key)
  return
 if mode=="status" and key=="atlas":
  sorties.open(game)
  return
 if key=="start" and mode=="win" and sorties.simulated:
  game.hangar()
  sorties.open(game,true)
  return
 if key=="pursue":
  breakout.command(game)
  return
 if mode in ["hangar","assist"] and key=="w2":
  w2_toggle()
  return
 if mode in ["hangar","assist"] and key=="w1":
  w1_toggle()
  return
 if mode in ["hangar","assist"] and key=="w1garage":
  w1_garage=!w1_garage
  hud.queue_redraw()
  return
 if key=="practice" and mode=="hangar":
  game.begin(false,false,false,0)
  return
 if practice.active and mode in ["battle","paused"]:
  if key in ["practice","wing"]:
   game.begin(false,false,false,(practice.index+1)%4)
   return
  if key=="retry":
   game.begin(false,false,false,practice.index)
   return
  if key in ["demo","status","slots","training"]:return
 if sorties.simulated and key in ["slots","switch"]:return
 if ops.menus(key):return
 if key=="status" or (key=="start" and campaign and mode=="win"):
  if campaign:game.hangar()
  career.run.hull=chassis
  mode="status"
  release_inputs()
  return
 if mode=="status":
  if key in ["home","pause"]:game.hangar()
  elif key=="diff":
   career.run.diff=(career.run.diff+1)%5
   career.save()
  elif key=="escort":
   team.cycle_hull(game,true)
  elif key=="refund":career.refund()
  elif key=="deploy" or key=="start":game.new_campaign(true)
  elif key.begins_with("+") or key.begins_with("-"):
   repeat_key=key
   repeat_delay=.42
   career.adjust(key.substr(1),1 if key[0]=="+" else -1)
  return
 if mode=="hangar":hud.queue_redraw()
 if key=="music":mix.music_on=!mix.music_on
 elif key=="fx":
  mix.effects_on=!mix.effects_on
  if not mix.effects_on:mix.stop_fx()
 elif key=="music_gain":mix.music_trim=next_gain(mix.music_trim)
 elif key=="fx_gain":mix.effects_trim=next_gain(mix.effects_trim)
 elif key=="home":game.hangar()
 elif key=="pause":
  if mode=="paused":mode=return_mode
  elif mode in ["demo","battle"]:
   return_mode=mode
   mode="paused"
   release_inputs()
   mix.stop_fx()
 elif key=="start" and mode=="paused":mode=return_mode
 elif campaign and key in ["start","retry"] and mode in ["loss","paused","win"]:
  career.settle(false,game.clock)
  game.new_campaign(true)
 elif key in ["start","retry"] and mode in ["hangar","win","loss","demo","paused"]:game.begin()
 elif key=="demo" and mode in ["hangar","battle","demo"]:game.begin(mode!="demo")
 elif key in FRAMES and mode=="hangar":
  if chassis==key:return
  career.run.wing={"b":0,"s":1,"h":2}[key]
  chassis=key
  game.hangar()
  mix.play_fx("lock",player.position,-12.)
 elif key=="wing" and mode=="hangar":team.cycle_hull(game,false)
 elif key in ["mate_b","mate_h","mate_s"] and mode=="hangar":
  team.select(game,{"mate_b":4,"mate_h":5,"mate_s":6}[key])
 elif key=="wing" and mode in ["battle","demo"] and game.cut_actor==null:team.issue(game)
 elif mode=="battle":
  if game.cut_actor==null and game.shell_cd<=0 and ops.step<0 and (key=="shell" or key=="shoot" and (held.guard or game.breach_left>0.)):
   if player.combo>0:game.cancel_combo("shoot")
   game.shell_queued=true
   return
  if player.combo>0 and key in ["shoot","missile","boost","support"] and !held.get(key,false):
   if key=="shoot" or key=="boost" and !game.burn and game.energy>=12. or key=="missile" and missiles<=0 and target or key=="support" and support<=0 and target:
    game.cancel_combo(key)
  if key=="missile" and missiles<=0 and target and player.combo<=0:game.prime_missile=true
  if held.has(key):held[key]=true
  if key=="shoot" and player.combo<=0 and not held.guard:shot_buffer=maxf(shot_buffer,.085)
  if key=="combo" and game.cut_actor==null:
   if game.kick_follow_left>0.:game.start_flip()
   elif player.bashing:game.kick_buffer=true
   elif player.combo<=0. and player.flip_left<=0.:
    if game.rush>0. or (held.boost and !game.burn and (move_input.length()>.1 or player.velocity.length()>.5)):
     game.start_bash()
    else:player.start_combo()
   shot_buffer=0.
  if key=="support":game.call_support()
 if key in ["music","fx","music_gain","fx_gain"]:ops.save()
 if mode=="battle" or key=="pause":sync_actions()

var locale=preload("res://scripts/locale.gd").new()
func loc(value):
 return locale.localize(str(value),ops.prefs.language)
# Hangar captions never overlap one another. Emit them after the backing shapes,
# grouped by font size, only on a menu redraw. Combat keeps its original order.
var hangar_captions:Dictionary={}
var collect_captions=false
func txt(x,y,value,px=18,color=Color.WHITE,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
 if ops.prefs.language:
  value=loc(value)
  if w>0:
   var width=game_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
   if width>w-5:px=maxi(10,floori(px*(w-5)/width))
 if collect_captions:
  if !hangar_captions.has(px):hangar_captions[px]=[]
  hangar_captions[px].append([Vector2(x,y),value,align,w,color])
  return
 hud.draw_string(game_font,Vector2(x,y),value,align,w,px,color)
func box2(x,y,w,h,c):
 hud.draw_rect(Rect2(x,y,w,h),c)
func cut(x,y,w,h,c,r=9.):
 hud.draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h-r),Vector2(x+w-r,y+h),Vector2(x,y+h)]),c)
func button(key,x,y,w,h,title,on=false,px=17):
 taps[key]=Rect2(x,y,w,h)
 cut(x,y,w,h,amber if on else Color("102d43ed"))
 box2(x,y,3,h,white if on else Color("59869d"))
 txt(x,y+h*.5+px*.35,title,px,ink if on else white,w,HORIZONTAL_ALIGNMENT_CENTER)
func bar(x,y,w,h,ratio,c):
 box2(x,y,w,h,Color("345164"))
 box2(x,y,w*clampf(ratio,0,1),h,c)
func centered(y,text,px=18,col=Color.WHITE):
 txt(0,y,text,px,col,hud.size.x,HORIZONTAL_ALIGNMENT_CENTER)
const ACTION_KEYS=["combo","guard","boost","missile","support","shoot"]
const ACTION_LABELS=["格斗","盾反","推进","导弹","母舰","射击"]
const ACTION_HINTS=["四连","反弹","加速","蓄力","支援","按住"]
# Keep the button draw lists until the press state, countdown or size changes.
var action_panels:Array[Control]=[]
var pressed_mask=-1
# Retain the unpressed W1 vector commands across hangar transitions. The
# siblings cannot receive input. Active and timed states stay on the panel.
var ready_faces:Array[Node2D]=[]
var face_language=[-1,-1,-1,-1,-1,-1]
func prepare_face(panel,i:int):
 var face=Node2D.new()
 face.modulate.a=0.
 ready_faces.append(face)
 face.draw.connect(bake_face.bind(i))
 hud.add_child(face)
 panel.item_rect_changed.connect(align_face.bind(i))
 panel.visibility_changed.connect(silence_face.bind(i))

func align_face(i:int):
 if is_instance_valid(ready_faces[i]):ready_faces[i].position=action_panels[i].position

func silence_face(i:int):
 if !action_panels[i].visible and is_instance_valid(ready_faces[i]):ready_faces[i].modulate.a=0.

func bake_face(i:int):
 if !w1_live and !(game.warming and warm_scene>=4):return
 if i==0 and dash_hint!=0:
  face_language[i]=-1
  return
 W1.draw(self,ready_faces[i],Vector2.ZERO,i,false,0.)
 face_language[i]=ops.prefs.language

func paint_or_reuse(i:int):
 var face=ready_faces[i]
 if w1_live and !(pressed_mask&(1<<i)) and action_cooldown(i)<=0. and (i!=0 or dash_hint==0):
  if face_language[i]==ops.prefs.language:
   face.position=action_panels[i].position
   face.modulate.a=1.
   return
  face.queue_redraw()
 face.modulate.a=0.
 draw_action(i)

func prepare_actions():
 for i in 6:
  var panel=Control.new()
  panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
  hud.add_child(panel)
  panel.hide()
  panel.draw.connect(paint_or_reuse.bind(i))
  action_panels.append(panel)
  prepare_face(panel,i)
 hud.resized.connect(layout_actions)
 layout_actions()

func layout_actions():
 if w1_live:
  release_controls()
  taps.clear()
 for i in 6:
  action_panels[i].position=W1.center(hud.size,i) if w1_live else Vector2(hud.size.x-309+(i%3)*96,hud.size.y-182+int(i/3)*79)
 hud.queue_redraw()

func action_cooldown(i:int)->float:
 if i==3:return missiles
 if i==4:return support
 if i==1 and campaign and !player.guard:return game.shield_wait
 return 0.

var active_cooldowns=0
var dash_hint=0
func current_combo_hint():
 return 3 if game.kick_follow_left>0. else 2 if player.bashing else 1 if game.rush>0. or held.boost and !game.burn else 0

func sync_actions():
 if pad.active and mode=="battle":dash_hint=current_combo_hint()
 if !ops.show_buttons() or mode!="battle" or game.cut_actor!=null or game.warming:
  if pressed_mask!=-1:
   for panel in action_panels:panel.hide()
   pressed_mask=-1
  return
 var mask=(1 if player.combo>0 else 0)|(2 if held.guard else 0)|(4 if held.boost else 0)|(8 if held.missile or charge>0. else 0)|(32 if held.shoot else 0)
 var timers=(2 if campaign and !player.guard and game.shield_wait>0 else 0)|(8 if missiles>0 else 0)|(16 if support>0 else 0)
 var bash_hint=current_combo_hint()
 var hint_changed=bash_hint!=dash_hint
 dash_hint=bash_hint
 var changed=63 if pressed_mask<0 else (mask^pressed_mask)|timers|active_cooldowns
 if hint_changed:changed|=1
 if changed:
  for i in 6:
   if changed&(1<<i):
    if pressed_mask<0:action_panels[i].show()
    action_panels[i].queue_redraw()
 pressed_mask=mask
 active_cooldowns=timers

const BUTTON_POLY=[Vector2(0,0),Vector2(89,0),Vector2(89,63),Vector2(80,72),Vector2(0,72)]
func draw_action(i:int):
 var panel=action_panels[i]
 var cooldown=action_cooldown(i)
 var active=bool(pressed_mask&(1<<i))
 if w1_live:
  W1.draw(self,panel,Vector2.ZERO,i,active,cooldown)
  return
 panel.draw_colored_polygon(BUTTON_POLY,amber if active else Color("0f5467ed") if i==5 else Color("0a2138df"))
 panel.draw_rect(Rect2(0,0,89,4),amber if i==5 else aqua)
 if cooldown>0:
  var limit=(missile_delay()) if i==3 else maxf(career.hull.shield.cd*career.stats.cd,career.hull.shield.dur+.43) if i==1 else 15.*(career.stats.cd if campaign else 1.)
  panel.draw_rect(Rect2(0,66,81,3),Color("345164"))
  panel.draw_rect(Rect2(0,66,81*clampf(1.-cooldown/limit,0.,1.),3),amber)
 panel.draw_string(game_font,Vector2(0,30),loc(("%.1f"%cooldown) if cooldown>0 else "后空翻" if i==0 and dash_hint==3 else "追踢" if i==0 and dash_hint==2 else "盾撞" if i==0 and dash_hint==1 else ACTION_LABELS[i]),HORIZONTAL_ALIGNMENT_CENTER,89,18,ink if active else pale if cooldown>0 else white)
 panel.draw_string(game_font,Vector2(0,52),loc("蓄力 ×%d"%launcher.maxLocks if i==3 else "再按" if i==0 and dash_hint>=2 else "突进" if i==0 and dash_hint==1 else ACTION_HINTS[i]),HORIZONTAL_ALIGNMENT_CENTER,89,13,ink if active else pale)

var warning_ring=PackedVector3Array()
func draw_hud():
 pad.page_sync()
 collect_captions=mode=="hangar" and !pad.setup and !game.warming
 draw_content()
 if collect_captions:
  collect_captions=false
  for px in hangar_captions:
   for label in hangar_captions[px]:
    hud.draw_string(game_font,label[0],label[1],label[2],label[3],px,label[4])
  hangar_captions.clear()
 pad.draw_focus()

# Only during the opaque mission card. Bring the level back before the HUD,
# without delaying input or advancing any actor, clock, hit, shot or camera.
var hidden_layers:int=0
var card_layers:int=0
const PLATE_SQUAD=1<<16
func card_mask():
 if mode=="briefing" and panel_age>=BRIEF_TIME-.165:return PLATE_GROUND | PLATE_SITE | PLATE_SQUAD
 if mode=="briefing" and panel_age>=BRIEF_TIME-.31:return PLATE_GROUND | PLATE_SITE
 return PLATE_GROUND

func end_cover():
 if hidden_layers and is_instance_valid(camera) and camera.cull_mask==card_layers:
  camera.cull_mask=hidden_layers
 hidden_layers=0
 card_layers=0

func _exit_tree():
 end_cover()

func draw_content():
 if !game.warming and !pad.setup and (mode=="briefing" or (mode=="win" and campaign)):
  if !hidden_layers and camera and camera.cull_mask:
   hidden_layers=camera.cull_mask
   card_layers=hidden_layers
  if hidden_layers and camera.cull_mask==card_layers:
   var next=hidden_layers & card_mask()
   if next!=card_layers:
    card_layers=next
    camera.cull_mask=next
 elif hidden_layers:end_cover()
 game.cut_bar.hide()
 taps.clear()
 var W=hud.size.x
 var H=hud.size.y
 var cx=W*.5
 var cy=H*.5
 if game.warming:
  # Submit the real combat icons and the first combat glyphs under the
  # opaque loading mask. Never enable a live panel or register a hit region.
  # A focus loss can pause the synthetic battle during Android loading.
  # Finish priming behind the opaque plate. Never resume or route any input here.
  var hidden_battle=!campaign and (mode=="battle" or (mode=="paused" and return_mode=="battle"))
  if warm_scene==4 and hidden_battle:
   for i in 7:W1.draw(self,hud,W1.center(hud.size,i),i,false,0.)
   for face in ready_faces:face.queue_redraw()
  if warm_scene==5 and hidden_battle:
   for name_key in ["b","s","h"]:
    txt(24,40,FRAMES[name_key][1]+"    /    0123456789  HP",19,white)
   txt(24,64,"港湾  /  清扫 0/4  击破 0",16,white)
   txt(24,84,"暂停",15,white)
   for caption in ["机兵","装甲车","战机"]:txt(24,104,"僚机 "+caption,15,white)
  # First victory uses its own font sizes and antialiased arcs. Submit them
  # under the opaque loading mask, with no interactive regions left behind.
  if warm_scene==6 and hidden_battle:
   debrief(W,H)
   taps.clear()
   for px in [18,20,32]:txt(20,60,"0123456789:",px,white)
   hud.draw_string_outline(game_font,Vector2(20,60),"0123456789",HORIZONTAL_ALIGNMENT_LEFT,-1,54,5,ink)
   hud.draw_string(game_font,Vector2(20,60),"0123456789",HORIZONTAL_ALIGNMENT_LEFT,-1,54,white)
   hud.draw_string_outline(game_font,Vector2(20,60),"Hits",HORIZONTAL_ALIGNMENT_LEFT,-1,25,4,ink)
   hud.draw_string(game_font,Vector2(20,60),"Hits",HORIZONTAL_ALIGNMENT_LEFT,-1,25,white)
  # Submit large glyphs once on the matching masked load screen. No run is started.
  if warm_scene>=0:
   txt(24,82,Tables.lvNames[warm_scene],61,white)
   txt(24,111,Tables.lvHints[warm_scene],20,white)
   txt(24,142,"MISSION    %02d    /    %s"%[warm_scene+1,CODE_NAMES[warm_scene]],20,aqua)
   txt(24,162,"STEEL ROAR     /     OPERATION   %02d"%[warm_scene+1],16,white)
  draw_launch(W,H)
  return
 if pad.setup:
  pad.draw_screen(cx,cy)
  return
 if mode in ["guide","assist","map","slots","lab"]:
  ops.draw(cx,cy)
  return
 if mode=="briefing":
  draw_briefing(W,H)
  return
 if mode=="win":
  debrief(W,H)
  return
 var buddy=team.name_for(game,team.selected(game,false)) if mode=="hangar" else ""
 if mode=="atlas":
  sorties.draw(game,W,H)
  return
 if mode=="status":
  status_page(cx,cy)
  return
 if mode=="hangar":
  var x=44.
  var y=cy-249.
  hud.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(486,0),Vector2(391,H),Vector2(0,H)]),Color("071c30f6"))
  hud.draw_line(Vector2(486,0),Vector2(391,H),aqua,2.)
  for j in 6:box2(x+j*9,y+3,5,14,amber if j<3 else Color("446076"))
  txt(x+70,y+16,"STEEL ROAR     /     SD   16",15,pale)
  txt(x,y+84,"钢铁咆哮",54,white,249 if w1_enabled else -1)
  txt(x+2,y+119,"港 湾 突 入    /    机 体 整 备",18,aqua)
  var slot=0
  for key in FRAMES:
   button(key,x+slot*110,y+149,102,47,FRAMES[key][1],chassis==key,18)
   slot+=1
  txt(x,y+237,frame_spec[6],22,white)
  if w1_garage:W1.stats(self,x,y)
  else:
   var stats=[["装甲",frame_spec[2],160],["机动",roundi(frame_spec[3]*20),100],["齐射威力" if chassis!="b" else "单发火力",frame_spec[4]*(9 if heavy else 2 if chassis=="s" else 1),94.5]]
   for i in 3:
    var stat=stats[i]
    txt(x,y+275+i*29,stat[0],15,pale)
    bar(x+82,y+266+i*29,189,6,float(stat[1])/stat[2],aqua)
    txt(x+282,y+275+i*29,str(stat[1]),16,white,40,HORIZONTAL_ALIGNMENT_RIGHT)
  txt(x,y+355,"导弹 ×%d    蓄力 %.2f 秒    冷却 %.1f 秒"%[launcher.maxLocks,launcher.chargeTime,launcher.cd],15,aqua)
  button("wing",x,y+365,141,40,["僚机  ","Ally  ","僚機  "][ops.prefs.language]+buddy+"  >",false,15)
  for i in 3:
   button(["mate_b","mate_h","mate_s"][i],x+148+60*i,y+365,54,40,["SD","H","S"][i],team.selected(game,false)==i+4,16)
  button("start",x,y+414,206,61,"港湾速战",false,20)
  button("demo",x+215,y+414,107,61,"演示",false,18)
  txt(x,y+506,{"h":"九弹扇射    /    中距离覆盖多机","s":"双枪分锁最近两机    /    单敌集火","b":"单枪连射    /    中等射速与威力"}[chassis],15,pale)
  var language=ops.prefs.language
  if w1_garage:
   var rx=W-218
   button("practice",rx,H-378,198,48,["自由练习","Practice","自由練習"][language],false,17)
   button("training",rx,H-320,198,48,"实战教学" if ops.prefs.trained else "新兵教学    >",!ops.prefs.trained,16)
   button("guide",rx,H-261,96,48,"作战手册",false,14)
   button("slots",rx+102,H-261,96,48,"战役记录",false,14)
   cut(rx-7,H-192,212,118,navy)
   txt(rx+4,H-160,"战役   /   %02d   "%(career.run.level+1)+Tables.lvNames[career.run.level],16,aqua,194)
   button("status",rx,H-145,198,56,"状态加点   /   战役出击",true,16)
   cut(rx-7,H-61,212,37,Color("0c233bd9"))
   txt(rx,H-36,"A 确认    /    LB  RB 切换机体" if pad.active else "拖动旋转    /    点击切换机体",13,white,198,HORIZONTAL_ALIGNMENT_CENTER)
  else:
   button("practice",W-282,H-378,239,48,["自由练习","Practice","自由練習"][language],false,18)
   button("training",W-282,H-320,239,48,"实战教学" if ops.prefs.trained else "新兵教学    >",!ops.prefs.trained,18)
   button("guide",W-282,H-261,113,48,"作战手册",false,16)
   button("slots",W-161,H-261,118,48,"战役记录",false,16)
   cut(W-297,H-192,269,118,navy)
   txt(W-279,H-160,"战役   /   %02d   "%(career.run.level+1)+Tables.lvNames[career.run.level],19,aqua)
   button("status",W-282,H-145,239,56,"状态加点   /   战役出击",true,18)
   cut(W-255,H-61,227,37,Color("0c233bd9"))
   txt(W-238,H-36,"A 确认    /    LB  RB 切换机体" if pad.active else "拖动旋转    /    点击切换机体",14,white)
 else:
  if game.cut_actor!=null and mode!="paused":
   box2(0,0,W,19,ink)
   box2(0,H-19,W,19,ink)
   cut(cx-127,0,254,53,navy)
   centered(36,"首领击破" if game.cut_actor.boss else "精英击破",24,amber)
   box2(cx-104,48,208,3,Color("345164"))
   game.cut_bar.position=Vector2(cx-104,48)
   game.cut_bar.show()
   txt(W-203,H-26,"轻触跳过   >>",15,white)
   button("pause",W-93,17,72,40,"暂停",false,15)
   return
  if campaign and game.strike_flash>0:
   var point=camera.unproject_position(game.bolt+Vector3.UP)
   var bolt=PackedVector2Array()
   for i in 13:bolt.append(point+Vector2(sin(i*13.52)*17,-i*38.))
   hud.draw_polyline(bolt,Color(.68,.94,1.,minf(1.,game.strike_flash*7)),3.)
  for q in game.danger:
   if warning_ring.is_empty():
    for j in 49:warning_ring.append(Vector3(cos(TAU*j/48.),.08,sin(TAU*j/48.)))
   var poly=PackedVector2Array()
   poly.resize(49)
   var center=camera.unproject_position(q.at)
   var dx=camera.unproject_position(q.at+Vector3.RIGHT*q.radius)-center
   var dz=camera.unproject_position(q.at+Vector3.BACK*q.radius)-center
   var origin=camera.unproject_position(q.at+Vector3.UP*.08*q.radius)
   for i in 49:
    poly[i]=origin+dx*warning_ring[i].x+dz*warning_ring[i].z
   hud.draw_colored_polygon(poly,Color(1.,.085,.02,.18+.13*absf(sin(12*q.life))))
   hud.draw_polyline(poly,red,3,true)
   var aim=center
   hud.draw_arc(aim,22,-PI*.5,TAU*q.life/1.4-PI*.5,36,amber,4,true)
  if game.hurt>0:
   for side in [0,W-7]:box2(side,0,7,H,Color(1.,.25,.08,game.hurt))
  if w2:w2.draw_world(game)
  draw_enemy_markers(W,H)
  if mode=="battle" and ops.step<0:breakout.draw(game,W,H)
  if team.available(game) and game.cut_actor==null:
   var mark=camera.unproject_position(wing.position+Vector3.UP*2.12)
   if mark.y>91. and mark.y<H-16. and mark.x>12. and mark.x<W-12.:
    var tint=team.HUD_COLOR[team.role]
    hud.draw_line(mark+Vector2(-8.,-4.),mark,tint,2.6,true)
    hud.draw_line(mark+Vector2(8.,-4.),mark,tint,2.6,true)
    if wing.guard:hud.draw_arc(mark+Vector2(0.,24.),24.,-.82*PI,-.18*PI,12,aqua,2.,true)
  cut(18,16,278,78,navy)
  txt(32,41,frame_spec[1]+"    /    %03d  HP"%ceili(player.hp),19,white)
  bar(32,53,246,9,player.hp/player.max_hp,red if player.hp<35 else aqua)
  bar(32,71,246,5,game.energy/100.,red if game.burn else amber)
  if game.cut_actor!=null and mode!="paused":
   cut(cx-133,16,266,51,Color("35121aed"),13.)
   box2(cx-108,64,216,3,amber)
   centered(51,"首领击破" if game.cut_actor.boss else "精英击破",26,amber)
  else:
   if !campaign:cut(cx-128,16,256,51,navy)
   if practice.active:
    centered(48,"0%d    /    "%(practice.index+1)+practice.NAMES[ops.prefs.language][practice.index],17,amber)
    if mode=="battle":practice.draw(game,W)
   elif ops.step>=0:centered(48,"训练  %d / 8     "%[ops.step+1]+ops.LESSONS[ops.step][0],17,amber)
   elif campaign:objective.view.overlay(game,objective,W,H)
   else:centered(48,"港湾"+"  /  清扫 %d/%d  击破 %d"%[game.live_by_sector.count(0),game.sector_count,kills],16,white)
   if game.critical_time>0:
    var cp=camera.unproject_position(game.critical_pos)
    var x=clampf(cp.x-76,10,W-160)
    var y=clampf(cp.y-88+game.critical_time*40,106,H-88)
    cut(x,y,155,29,Color("461e0bea"))
    txt(x+9,y+21,"背击  CRITICAL  ×1.5",14,amber)
   if campaign and mode=="battle":field_hud(W,H)
  if mode in ["demo","battle"]:
   button("pause",W-93,17,72,40,"暂停",false,15)
   if practice.active:button("practice",W-251,17,149,40,("BACK   /   " if pad.active else "")+["切换练习","Next drill","練習切替"][ops.prefs.language]+("" if pad.active else "   >"),false,14 if pad.active else 15)
   elif wing and ops.step<0 and game.cut_actor==null:
    var order=["僚机","Ally","僚機"][ops.prefs.language]
    button("wing",W-265,17,163,40,("BACK  " if pad.active and !breakout.ready(game) else order+"  /  ")+team.order_name(game)+"   >",false,14 if pad.active else 15)
    bar(W-261,54,154,3,wing.hp/wing.max_hp if wing.visible else .0,team.HUD_COLOR[team.role])
  if is_instance_valid(game.ace) and game.ace.alive:
   cut(cx-128,74,256,34,navy)
   centered(94,game.boss_name()+"    /    %03d"%ceili(game.ace.hp),14,red)
   bar(cx-119,99,238,5,game.ace.hp/game.ace.max_hp,red)
  if w2 and mode=="battle":w2.draw_info(game)
  if mode in ["battle","demo"]:ops.overlay(W,H)
  if mode=="battle" and ops.step<0:
   var label="%.1f"%game.shell_cd if game.shell_cd>0 else "零距炮" if game.breach_left>0. else "爆破弹"
   if ops.show_buttons() and w1_live:
    taps.shell=W1.region(hud.size,6)
    W1.draw(self,hud,W1.center(hud.size,6),6,game.breach_left>0. and game.shell_cd<=0.,game.shell_cd)
   elif ops.show_buttons():button("shell",W-408,H-103,88,72,label,game.breach_left>0. and game.shell_cd<=0.,16)
   else:txt(30,H-35,pad.NAMES[pad.binds[4]]+" + "+pad.NAMES[pad.binds[0]]+"   "+label,16,amber)
  if streak>1:draw_hits()
  var feet=camera.unproject_position(player.position)
  var radius=H/camera.size*1.11
  for side in [-1,1]:
   var a=feet+Vector2(side*radius,0)
   hud.draw_polyline(PackedVector2Array([a+Vector2(-side*7,-7),a,a+Vector2(-side*7,7)]),aqua,3.,true)
  var pp=camera.unproject_position(player.position+Vector3.UP)
  if player.guard or charge>0:
   hud.draw_arc(pp,51,0,TAU,50,aqua if player.guard else amber,3,true)
   if charge>0:
    var frac=clampf(charge/launcher.chargeTime,0.,1.)
    cut(pp.x-61,pp.y-80,122,28,ink)
    txt(pp.x-54,pp.y-61,"导弹 ×%d   %d%%"%[launcher.maxLocks,int(frac*100)],15,amber)
    bar(pp.x-53,pp.y-55,106,3,frac,amber)
  if banner_time>0 and !practice.active:
   cut(19,104,262,38,navy)
   txt(30,130,banner,16,amber,244)
  if mode=="demo":
   button("start",cx-88,H-75,176,51,"接管并重开",true)
   button("home",26,H-73,126,48,"返回整备")
  elif mode=="battle":
   var joy=joy_origin if joy_id>=0 else Vector2(105,H-103)
   if pad.active and !ops.show_buttons():
    var base=W*.5-333.
    cut(base,H-54,666,42,navy)
    for j in 6:
     var i=[5,0,3,4,1,2][j]
     var cd=action_cooldown(i)
     var title=("后空翻" if dash_hint==3 else "追踢" if dash_hint==2 else "盾撞") if i==0 and dash_hint>0 else ACTION_LABELS[i]
     var col=amber if held.get(ACTION_KEYS[i],false) or i==0 and dash_hint>=2 else aqua
     txt(base+110*j+4,H-27,pad.NAMES[pad.binds[j]]+"  "+(("%.1f"%cd) if cd>0 else title),16,pale if cd>0 else col,108,HORIZONTAL_ALIGNMENT_CENTER)
   elif ops.show_buttons():
    if w1_live:
     hud.draw_circle(joy,67,Color("051729a8"))
     hud.draw_arc(joy,53,0,TAU,60,Color("59869d"),1.5,true)
    hud.draw_circle(joy,60,Color("122d4377"))
    hud.draw_arc(joy,60,0,TAU,60,Color("dbfbffbb"),2,true)
    hud.draw_circle(joy+move_input*34,23,Color("cdf5ffaa"))
    if joy_id<0:txt(88,H-22,"移动",16,white)
   if ops.show_buttons():
    for i in 6:taps[ACTION_KEYS[i]]=W1.region(hud.size,i) if w1_live else Rect2(action_panels[i].position-Vector2(3,3),Vector2(95,78))
  elif game.cut_actor==null or mode=="paused":
   box2(0,0,W,H,Color("041321ad"))
   cut(cx-233,cy-172,466,344,navy,21)
   centered(cy-109,"暂停" if mode=="paused" else ("全境通关" if game.last_stage==Tables.LEVELS.size()-1 else "任务完成") if campaign and mode=="win" else "港湾守住了" if mode=="win" else objective.fail if campaign and objective.fail!="" else "机体损毁",34,aqua if mode!="loss" else red)
   centered(cy-67,"在场 %d    /    击破 %d    /    盾反 %d"%[game.remaining,kills,game.parries],18,white)
   if mode=="paused":
    centered(cy-23,Tables.lvHints[game.last_stage] if campaign else "导弹自动蓄满发射    盾反使剩余冷却减半",16,pale)
    centered(cy+8,Tables.Routes.TIPS[game.last_stage] if campaign else "冲刺按格斗盾撞，再按追踢，踢中再按后空翻",16,pale)
    button("music_gain",W-730,20,104,38,"音乐 %+d dB"%int(mix.music_trim),false,14)
    button("fx_gain",W-620,20,104,38,"音效 %+d dB"%int(mix.effects_trim),false,14)
   elif campaign and mode=="win":
    centered(cy-23,"奖励  +%d    /    积分  %d    /    可分配  %d 点"%[career.bonus,career.run.score,career.run.pts],17,amber)
    centered(cy+8,("下一周目   /   " if game.last_stage==Tables.LEVELS.size()-1 else "下一关   /   ")+Tables.lvNames[career.run.level] if career.saved else "存档写入失败",16,aqua)
   else:
    centered(cy-23,frame_spec[1]+"     /     %.1f 秒     /     命中 %d 次"%[game.clock,game.hits],17,pale)
    centered(cy+8,"剩余装甲  %d    /    %d"%[ceili(player.hp),int(player.max_hp)] if mode=="win" else Tables.Routes.TIPS[game.last_stage] if campaign else "利用掩体挡弹，推进避开重炮红圈",16,aqua if mode=="win" else amber)
   button("start",cx-185,cy+43,178,57,"继续" if mode=="paused" else "状态加点" if campaign and mode=="win" else "再次出击",true,20)
   button("home",cx+7,cy+43,178,57,"返回整备",false,20)
   if mode=="paused":
    button("retry",cx-184,cy+114,178,39,["重置练习","Reset","リセット"][ops.prefs.language] if practice.active else "重新出击",false,16)
    button("guide",cx+7,cy+114,178,39,"作战手册",false,16)
 if mode in ["hangar","paused"]:
  button("assist",W-502,20,132,39,"操作与辅助",false,15)
  button("controls",W-360,20,130,39,"手柄与屏幕",false,15)
 if mode in ["hangar","paused","loss","win"]:
  button("music",W-220,20,93,39,"音乐 "+("开" if mix.music_on else "关"),(w1_garage if mode=="hangar" else w1_live) and mix.music_on,15)
  button("fx",W-117,20,93,39,"音效 "+("开" if mix.effects_on else "关"),(w1_garage if mode=="hangar" else w1_live) and mix.effects_on,15)

const DAWN=preload("res://assets/identity/dawn.png")
func draw_launch(w,h):
 box2(0,0,w,h,Color("081626"))
 var ratio=w/h
 var src=DAWN.get_size()
 # Match the boot plate's full composition. Keep the outer wing and both
 # muzzles visible on narrow tablets and the front diadem on ultrawide phones.
 var scale_factor=minf(w/src.x,h/src.y)
 var extent=src*scale_factor
 var at=Vector2(w-extent.x,h-extent.y)*.5
 hud.draw_texture_rect(DAWN,Rect2(at,extent),false)
 var x=at.x+extent.x*.052
 var y=at.y+extent.y*.365
 var color=Color("ffcc84")
 var font_size=64 if ratio>2.05 else 56
 var title=["钢铁咆哮","STEEL ROAR","鋼鉄の咆哮"][ops.prefs.language]
 if ops.prefs.language==1:font_size=43
 if ops.prefs.language==2:font_size=50
 hud.draw_line(Vector2(x+2,y-font_size-19),Vector2(x+27,y-font_size-19),color,3.)
 hud.draw_string(game_font,Vector2(x+38,y-font_size-13),"Y I N G Y U E    /    S D",HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)
 hud.draw_string_outline(game_font,Vector2(x,y+2),title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,Color("0a1c2caa"))
 hud.draw_string(game_font,Vector2(x,y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("fff6df"))
 hud.draw_string(game_font,Vector2(x+4,y+36),"S T E E L    R O A R" if !ops.prefs.language else "S D    /    0.8.0",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("cbe9ee"))
 var yy=at.y+extent.y-42.
 var done=clampf(game.progress,0.,1.)
 box2(x,yy,230,3,Color("091925dd"))
 box2(x,yy,230*done,3,color)
 box2(x+230*done,yy-2,3,7,white)
 hud.draw_string_outline(game_font,Vector2(x,yy-12),["影月    /    整备中","Loading","準備中"][ops.prefs.language],HORIZONTAL_ALIGNMENT_LEFT,-1,16,3,ink)
 txt(x,yy-12,["影月    /    整备中","Loading","準備中"][ops.prefs.language],16,white)
 txt(x+164,yy-12,"%d%%"%int(done*100.),16,white,66,HORIZONTAL_ALIGNMENT_RIGHT)

var hit_mark=-10.
var hit_burst=-10.
var hit_peak=false
const RAYS=[Vector2(-.96,-.22),Vector2(-.73,-.73),Vector2(-.27,-.98),Vector2(.46,-.9),Vector2(.91,-.42),Vector2(1.,.04),Vector2(.84,.54),Vector2(.39,.94),Vector2(-.61,.84),Vector2(-1.,.36)]
func draw_hits():
 var alpha=smoothstep(0.,.32,streak_left)
 var t=maxf(0.,game.clock-hit_mark)
 var flare=clampf(1.-(game.clock-hit_burst)/.29,0.,1.)
 var kick=pow(maxf(0.,1.-t/.14),2.)
 var size=1.+.088*kick+flare*flare*(.094 if hit_peak else .034)
 var number=str(streak)
 var value_width=game_font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,54).x
 var sx=minf(1.,94./maxf(1.,value_width))
 var width=value_width*sx
 var hot=Color("ff623b") if streak>=60 else Color("ff9a31") if streak>=20 else Color("ffc647")
 var gold=Color(hot.lerp(Color("fff5ad"),.18+kick*.42),alpha)
 var rim=Color(Color("0a1928"),alpha)
 var bright=Color(Color("fff9e7"),alpha)
 var origin=Vector2(29.,261.-3.*kick+6.*(1.-alpha))
 var pivot=Vector2(width*.5,-19.)
 var shift=origin+pivot*(1.-size)
 var xf=Transform2D(Vector2(1.,-.065)*size,Vector2(-.205,1.)*size,shift)
 hud.draw_set_transform_matrix(xf)
 if flare>0.:
  var center=Vector2(width*.56,-17.)
  for j in (10 if hit_peak else 6):
   var dir=RAYS[j]
   var tip=center+dir*Vector2(minf(width*.6+22.,58.),30.)*(1.67-.51*flare)
   var reach=dir*(11.+(j%4)*4.)*flare
   var start=tip-reach
   var span=dir.orthogonal()*(1.+1.8*flare)
   if tip.x< -14. or tip.y< -49. or tip.y>24.:continue
   hud.draw_colored_polygon(PackedVector2Array([tip,start+span,start-span]),Color(hot if j%3 else bright,flare*alpha))
  if hit_peak:
   for j in 3:
    var y=-34.+j*12.
    var pos=Vector2(width+4.+(1.-flare)*23.,y)
    var end=pos+Vector2((42.-j*9.)*flare,-5.)
    hud.draw_colored_polygon(PackedVector2Array([pos,end,pos+Vector2(-13.,4.)]),Color(hot,.89*flare*alpha))
 var offset=Vector2(width+6.,-1.)
 hud.draw_string_outline(game_font,offset,"Hits",HORIZONTAL_ALIGNMENT_LEFT,-1,25,4,rim)
 hud.draw_string(game_font,offset,"Hits",HORIZONTAL_ALIGNMENT_LEFT,-1,25,bright)
 var extent=width+58.
 hud.draw_line(Vector2(0,9),Vector2(extent,9),rim,5.,true)
 var tip=extent*clampf(streak_left/(5. if campaign else 3.),0.,1.)
 hud.draw_line(Vector2(0,9),Vector2(tip,9),gold,3.,true)
 hud.draw_set_transform_matrix(Transform2D(xf.x*sx,xf.y,shift))
 hud.draw_string_outline(game_font,Vector2(0,1),number,HORIZONTAL_ALIGNMENT_LEFT,-1,54,5,rim)
 hud.draw_string(game_font,Vector2(1,2),number,HORIZONTAL_ALIGNMENT_LEFT,-1,54,Color(Color("ce4622"),alpha))
 hud.draw_string(game_font,Vector2(0,-1),number,HORIZONTAL_ALIGNMENT_LEFT,-1,54,gold)
 hud.draw_set_transform_matrix(Transform2D.IDENTITY)

func next_gain(v):
 return {0:3.,3:-9.,-9:-6.,-6:-3.,-3:0.}[int(v)]
func field_hud(w,h):
 var score_x=19 if wing else w-270
 var score_y=103 if wing else 17
 if !wing or banner_time<=0.:
  cut(score_x,score_y,166,35,navy)
  txt(score_x+10,score_y+23,"部件 %02d    积分 %05d"%[career.run.pts,career.run.score],15,amber)
 if wing:
  cut(19,151,186,32,navy)
  txt(30,173,team.name_for(game,team.slot)+"  "+("重返 %.1f 秒"%wing.respawn if wing.respawn>0 else "HP %d/%d"%[ceili(wing.hp),wing.max_hp]),14,aqua)
 if chain>=60 and banner_time<=0.:
  var surge_x=193 if wing else 19
  cut(surge_x,104,87,34,navy)
  txt(surge_x+11,127,"超频",16,amber)
  bar(surge_x+11,131,62,2,clampf(game.chain_time/5.,0.,1.),amber)
 if game.pickup_time>0.:txt(30,204,game.last_pick,16,amber)
 for drop in career.drops:
  var pos=camera.unproject_position(drop.at+Vector3.UP*(.51+.12*sin(drop.life*4.)))
  var col=aqua if drop.kind=="heal" else amber if drop.kind=="part" else white
  hud.draw_circle(pos,13,ink)
  hud.draw_arc(pos,13,0,TAU,16,col,2.)
  txt(pos.x-7,pos.y+5,"+" if drop.kind=="heal" else "点" if drop.kind=="part" else "装",14,col)
func status_page(cx,cy):
 career.configure()
 var r=career.run
 var s=career.stats
 var x=cx-486
 var y=cy-257
 box2(0,0,hud.size.x,hud.size.y,Color("051522eb"))
 cut(x,y,414,514,navy)
 cut(x+426,y,546,514,navy)
 txt(x+23,y+37,"战役航线    /    第 %d 周目"%(r.cycle+1),20,aqua,236)
 button("atlas",x+268,y+6,131,43,("Y  " if pad.active else "")+loc("选关演习")+" >",false,15)
 txt(x+23,y+82,"%02d    "%(r.level+1)+Tables.lvNames[r.level],32,white)
 txt(x+23,y+114,Tables.lvHints[r.level],16,pale,371)
 for i in Tables.LEVELS.size():
  var a=x+23+i*23
  box2(a,y+134,19,5,amber if i==r.level else aqua if i<r.level else Color("345164"))
  txt(a,y+159,"%02d"%(i+1),13,amber if i==r.level else pale,20,HORIZONTAL_ALIGNMENT_CENTER)
 txt(x+23,y+195,loc("战功")+" +1    /    "+loc(Tables.Routes.EXTRA[r.level]),15,amber,367)
 button("diff",x+23,y+219,176,46,"难度   "+Tables.diffNames[r.diff]+"  >",false,16)
 button("escort",x+211,y+219,178,46,"僚机   "+team.name_for(game,team.selected(game,true))+"  >",false,16)
 txt(x+23,y+304,frame_spec[1]+"    /    装甲 %d    攻击 ×%.2f"%[s.hp,s.atk],18,white)
 txt(x+23,y+336,"速度 %.1f    防御 %d%%    冷却 -%d%%"%[s.speed,roundi(s.armor*100),roundi((1.-s.cd)*100)],16,pale)
 var i=0
 for k in Tables.eqNames:
  txt(x+23+(i%2)*186,y+366+int(i/2)*26,Tables.eqNames[k]+"  ×%d"%r.eq[k],15,aqua)
  i+=1
 txt(x+23,y+417,"装甲加点随难度调整   /   每四关获装甲板",14,pale,370)
 button("home",x+23,y+433,121,58,"返回整备",false,17)
 button("deploy",x+156,y+433,232,58,"战役出击    >",true,21)
 var a=x+449
 txt(a,y+37,"状态加点    /    剩余 %d"%r.pts if career.saved else "无法写入存档",21,amber)
 button("refund",a+356,y+9,143,38,"全部退回",false,16)
 var desc=["+%d"%career.hp_gain(),"+5%","+8%","递减≤70%","加速 4%","+10%","+8%","+8%","+4"]
 for j in 9:
  var k=Career.KEYS[j]
  var v=r.up[k]
  var limit=career.cap(k)
  var b=y+58+j*49
  txt(a,b+26,Career.NAMES[j],17,white)
  txt(a+85,b+25,desc[j],14,pale)
  bar(a+162,b+17,102,6,v/float(maxi(1,limit)),aqua if j<5 else amber)
  txt(a+276,b+26,"%02d / %02d"%[v,limit],15,aqua)
  button("-"+k,a+357,b,61,42,"-",false,23)
  button("+"+k,a+430,b,69,42,"+",career.can_add(k),23)

const CODE_NAMES=Tables.Routes.CODES
const BRIEF_TIME=2.40
var panel_age=0.
var points_earned=0
var stage_score=0
var warm_scene=-1

func plate(index,w,h):
 var tex=sorties.image(game,index)
 var fitted=tex.get_size()
 var scale_factor=maxf(w/fitted.x,h/fitted.y)
 var size=fitted*scale_factor
 hud.draw_texture_rect(tex,Rect2((Vector2(w,h)-size)*.5,size),false)

func fade_panel(a:Vector2,b:Vector2,tint:Color,other:Color):
 hud.draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([tint,other,other,tint]))

func draw_briefing(w,h):
 var level=game.last_stage
 var x=57.
 var y=h-206.
 plate(level,w,h)
 fade_panel(Vector2.ZERO,Vector2(w*.69,h),Color("020e1cde"),Color("020e1c00"))
 cut(x,37,278,37,Color("071c30ef"))
 box2(x,37,5,37,amber)
 txt(x+18,62,("SIMULATION    /    %02d" if sorties.simulated else "STEEL ROAR     /     OPERATION   %02d")%[level+1],16,white)
 for i in Tables.LEVELS.size():box2(x+i*23,y-39,19,4,amber if i==level else aqua if i<level else Color("7c97a9"))
 txt(x,y-3,"MISSION    %02d    /    %s"%[level+1,CODE_NAMES[level]],20,aqua)
 txt(x-3,y+71,Tables.lvNames[level],61,white)
 txt(x+1,y+111,Tables.lvHints[level],20,white,w-337)
 txt(x+1,y+151,frame_spec[1]+"    /    "+loc(Tables.Routes.TIPS[level]),17,amber,w-327)
 txt(x+1,y+181,loc("战功")+" +1    /    "+loc(Tables.Routes.EXTRA[level]),15,aqua,w-327)
 cut(w-238,h-87,186,42,Color("061628df"))
 txt(w-222,h-59,"按 A 跳过    >>" if pad.active else "轻触屏幕跳过    >>",17,white)
 if ops.prefs.tips:
  cut(w-422,34,375,163,Color("061628e9"))
  for i in 6:
   var control=pad.key_name(i) if pad.active else ["J","K","L","U","Space","Shift"][i]
   if !pad.active and (OS.has_feature("android") or ops.show_buttons()):
    txt(w-405+(i%3)*114,80+int(i/3)*45,ACTION_LABELS[i],16,white,100,HORIZONTAL_ALIGNMENT_CENTER)
   else:txt(w-405+(i%2)*173,68+int(i/2)*34,pad.LABEL[i]+"  "+control,16,white,164)
  txt(w-405,177,"盾反 + 射击    /    爆破弹"+("     C" if !pad.active and !OS.has_feature("android") and !ops.show_buttons() else ""),15,amber,334)
 bar(0,h-5,w,5,panel_age/BRIEF_TIME,aqua)

func debrief(w,h):
 # Stable 576-unit canvas, centred within the expanded viewport.
 var x=w*.5-555.
 var y=h*.5-232.
 if campaign:plate(game.last_stage,w,h)
 box2(0,0,w,h,Color("020e1cd6"))
 fade_panel(Vector2.ZERO,Vector2(w,h),Color("05283a99"),Color("001121db"))
 for j in range(0,int(h),40):box2(0,j,w,1,Color("539ca415"))
 for j in range(0,int(w),40):box2(j,0,1,h,Color("539ca415"))
 var pulse=smoothstep(0.,.48,panel_age)
 var center=Vector2(x+206,y+208)
 for radius in [123.,155.,169.]:
  hud.draw_arc(center,radius,0,TAU,100,Color("4ea0b36a"),1.5,true)
 for i in 4:
  var a=i*PI*.5+.055+.32*pulse
  hud.draw_arc(center,160,a,a+1.16,28,aqua if i%2==0 else Color("4991b0"),3,true)
 for i in 64:
  var unit=Vector2.from_angle(i*TAU/64.)
  hud.draw_line(center+unit*174,center+unit*(185 if i%4==0 else 178),aqua if i%4==0 else Color("6197ab"),1.8,true)
 for side in [-1.,1.]:
  for i in 3:
   var origin=center+Vector2(side*(40.-i*3.),-25.+i*24.)
   var span=92.-i*17.
   hud.draw_colored_polygon(PackedVector2Array([origin,origin+Vector2(side*span,-38.),origin+Vector2(side*(span-16),-13.),origin+Vector2(0,18)]),amber if i==0 else Color("ffe29d"))
 if campaign:
  txt(center.x-52,center.y+21,game.sortie_grade,94,amber,104,HORIZONTAL_ALIGNMENT_CENTER)
 else:
  var emblem=PackedVector2Array()
  for i in 10:
   emblem.append(center+Vector2(0,-6)+Vector2.from_angle(-PI*.5+i*PI*.2)*(48. if i%2==0 else 21.))
  hud.draw_colored_polygon(emblem,amber)
 txt(center.x-87,center.y-86,"O P    /    %02d"%(game.last_stage+1) if campaign else "S D    /    0.8.0",15,aqua,174,HORIZONTAL_ALIGNMENT_CENTER)
 txt(center.x-117,center.y+92,"VICTORY",31,white,234,HORIZONTAL_ALIGNMENT_CENTER)
 txt(x+6,y+438,frame_spec[1]+"     /     "+frame_spec[6],18,white,400,HORIZONTAL_ALIGNMENT_CENTER)
 x+=448
 cut(x,y+3,654,461,Color("071c30ef"),26)
 box2(x,y+3,192,4,aqua)
 box2(x+197,y+3,45,4,amber)
 x+=29
 txt(x,y+43,"AFTER ACTION REPORT    /    %s"%("MISSION  %02d"%[game.last_stage+1] if campaign else "HARBOR"),16,aqua)
 txt(x,y+107,"演习完成" if sorties.simulated else "全境通关" if campaign and game.last_stage==Tables.LEVELS.size()-1 else "训练完成" if ops.step>=0 else "作战胜利",49,white)
 txt(x+301,y+101,Tables.lvNames[game.last_stage] if campaign else "新兵教学" if ops.step>=0 else "港湾速战",24,amber,293,HORIZONTAL_ALIGNMENT_RIGHT)
 box2(x,y+130,594,1,Color("42708a"))
 var stats=[["击破",kills],["背击",game.rear_hits],["盾反",game.parries],["用时","%02d:%02d"%[int(game.result_time())/60,int(game.result_time())%60]]]
 for i in 4:
  var left=x+i*151
  txt(left,y+165,stats[i][0],17,pale)
  txt(left,y+208,str(stats[i][1]),32,white)
  if i>0:box2(left-21,y+154,1,55,Color("315066"))
 box2(x,y+233,594,1,Color("42708a"))
 if sorties.simulated:
  txt(x,y+273,"演习结束   /   战役进度保持不变",21,white,595)
  txt(x,y+309,("战功达成" if objective.bonus else "战功未达成")+"   /   "+loc(Tables.Routes.EXTRA[game.last_stage]),16,pale,590)
  txt(x,y+352,loc("破阵")+"  %d     /    "%breakout.triggered+loc("追击")+"  %d"%breakout.ordered,18,aqua,589)
 elif campaign:
  txt(x,y+273,"本关积分   +%d"%stage_score,22,white)
  txt(x+299,y+273,"获得点数   +%d"%points_earned,22,amber)
  txt(x,y+309,"战功达成   /   额外 +1 点" if objective.bonus else "任务完成   /   战功未达成",16,aqua if objective.bonus else pale,286)
  txt(x+299,y+309,"可分配   %d 点"%career.run.pts,16,pale)
  if (game.last_stage+1)%4==0:
   txt(x+299,y+352,"章节奖励   /   装甲板 +1",16,amber,295,HORIZONTAL_ALIGNMENT_RIGHT)
  elif objective.secured_at>=0. and objective.phase==3:
   txt(x+299,y+352,"交叉火力   /   终雷命中",16,amber,295,HORIZONTAL_ALIGNMENT_RIGHT)
  txt(x,y+352,("下一周目    /    " if game.last_stage==Tables.LEVELS.size()-1 else "下一关    /    ")+Tables.lvNames[career.run.level] if career.saved else "存档写入失败",18,aqua if career.saved else red)
 else:
  txt(x,y+273,"剩余装甲    %d / %d"%[ceili(player.hp),int(player.max_hp)],20,white)
  bar(x,y+294,593,6,player.hp/player.max_hp,aqua)
  txt(x,y+348,"命中 %d 次    /    清扫 %02d 区    /    格斗命中 %d 段"%[game.hits,game.sector_count,game.strikes_landed],18,pale)
 button("start",x,y+377,330,58,"返回选关演习" if sorties.simulated else "状态加点    /    继续战役" if campaign else "再次出击",true,20)
 button("home",x+343,y+377,251,58,"返回整备",false,19)

func draw_enemy_markers(W,H):
 for e in foes:
  if not e.alive or !e.visible or camera.is_position_behind(e.position):continue
  var pos=camera.unproject_position(e.position+Vector3.UP*(.68 if e.unit_type=="red_tank" else 1.26))
  var r=clampf(H/camera.size*.98,21.,55.)
  var x=clampf(pos.x,20,W-20)
  var y=clampf(pos.y,19,H-20)
  if absf(x-pos.x)>1. or absf(y-pos.y)>1.:
   if e==target or e.boss:hud.draw_circle(Vector2(x,y),6,red)
   continue
  var length=80 if e.max_hp>300 else 44
  if e!=game.ace:
   var strip=Rect2(x-length*.5,y-r-10,length,5)
   if W1.blocked_hud(game,strip):
    strip.position.y=y+r+6 if e==target or e==second_target else -100.
   if strip.position.y>=0 and strip.end.y<H and !W1.blocked_hud(game,strip):
    bar(strip.position.x,strip.position.y,length,5,e.hp/e.max_hp,red)
  if e==target or e==second_target or charge>0 and e.position.distance_squared_to(player.position)<=196.:
   for i in 4:hud.draw_arc(pos,r,PI*.5*i+.38,PI*.5*i+1.19,10,amber if charge>0 else aqua if e==second_target else white,2,true)
  if e.guard:
   var face=e.reaction.protected_side
   var center=e.position+Vector3.UP
   var a=(camera.unproject_position(center+face)-camera.unproject_position(center)).angle()
   hud.draw_arc(pos,r+5,a-.95,a+.95,16,amber,3.,true)
  if e.reaction.blade_clock>.302:hud.draw_arc(pos,r+7,-PI*.82,-PI*.18,13,red,3.,true)
  if campaign and (e.elite or (e.boss and !w2)) and e.charge_cd<.54:
   txt(x-33,y-r-19,"冲撞预警",15,red)
  var victim=wing if e.reaction.aim_wing and wing and wing.visible else player
  if !(w2 and e.boss) and e.fire_clock<.46 and e.reaction.blade_clock<=0. and not game.blocked(e.position,victim.position):
   hud.draw_line(pos,camera.unproject_position(victim.position+Vector3.UP),Color(1.,.22,.07,.56),1.6)
