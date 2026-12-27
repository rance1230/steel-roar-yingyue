extends RefCounted

# All physical inputs go through the same game actions as the touch HUD.
const KEYS=["shoot","combo","missile","support","guard","boost"]
const LABEL=["射击","格斗","导弹","母舰","盾反","推进"]
const LT=100
const RT=101
const DEFAULT=[JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]
const NAMES={JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",JOY_BUTTON_LEFT_STICK:"L3",JOY_BUTTON_RIGHT_STICK:"R3",LT:"LT",RT:"RT"}
const DIRS={JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT,JOY_BUTTON_DPAD_UP:Vector2.UP,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN}
const ROTATIONS=[DisplayServer.SCREEN_SENSOR_LANDSCAPE,DisplayServer.SCREEN_LANDSCAPE,DisplayServer.SCREEN_REVERSE_LANDSCAPE]
const ROT_LABEL=["重力翻转","固定横屏","反向横屏"]
var path="user://sd-controls.cfg"
var g
var binds=DEFAULT.duplicate()
var rotation=0
var active=false
var device=-1
var gas_first={}
var focus=""
var page=""
var capture=-1
var setup=false
var saved=true
var buttons={}
var left=Vector2.ZERO
var aim=Vector2.ZERO
var nav=Vector2.ZERO
var wait=0.
var confirming=""

func attach(owner):
 g=owner
 var cfg=ConfigFile.new()
 if cfg.load(path)==OK:
  var r=cfg.get_value("pad","rotation")
  if typeof(r)==TYPE_INT and r>=0 and r<3:rotation=r
  var values=cfg.get_value("pad","actions",[])
  if values is Array and values.size()==KEYS.size():
   var valid=true
   for b in values:
    if typeof(b)!=TYPE_INT or !NAMES.has(b) or values.count(b)!=1:valid=false
   if valid:binds=values
 apply_rotation()
 Input.joy_connection_changed.connect(connection)
 restore_game_focus()
 for id in Input.get_connected_joypads():identify_triggers(id)

# The game has no editable fields. Android can focus GodotEditText instead
# during a window change, diverting button events while motion still arrives.
func restore_game_focus():
 if !Engine.has_singleton("AndroidRuntime"):return
 var runtime=Engine.get_singleton("AndroidRuntime")
 var activity=runtime.getActivity()
 if activity==null:return
 var godot=activity.getGodot()
 if godot==null:return
 var renderer=godot.getRenderView()
 if renderer==null:return
 var view=renderer.getView()
 if view==null:return
 # Android 11+ can dispatch joystick axes directly. Keep pointer and touch
 # event delivery unchanged. No sensor polling or per-frame JNI calls.
 var direct=OS.get_version().get_slice(".",0).to_int()>=11
 var restore=func():
  if !view.isAttachedToWindow():return
  if !view.hasFocus():view.requestFocus()
  if direct:view.requestUnbufferedDispatch(0x10) # SOURCE_CLASS_JOYSTICK
 activity.runOnUiThread(runtime.createRunnableFromGodotCallable(restore))

# Android's GAS and BRAKE axes are ordered right then left, unlike
# LTRIGGER/RTRIGGER. Only adapt the matching six-axis generic profile.
func identify_triggers(id):
 gas_first.erase(id)
 if !Engine.has_singleton("AndroidRuntime"):return
 var activity=Engine.get_singleton("AndroidRuntime").getActivity()
 if activity==null:return
 var manager=activity.getSystemService("input")
 if manager==null:return
 var name=Input.get_joy_name(id)
 var matches=0
 var reverse=false
 for device_id in manager.getInputDeviceIds():
  var dev=manager.getInputDevice(device_id)
  if dev==null or dev.getName()!=name or (dev.getSources() & 0x01000010)!=0x01000010:continue
  matches+=1
  reverse=dev.getMotionRange(22)!=null and dev.getMotionRange(23)!=null and dev.getMotionRange(17)==null and dev.getMotionRange(18)==null
  if reverse:
   for ax in [0,1,11,14]:
    if dev.getMotionRange(ax)==null:reverse=false
   for ax in [12,13,19,20,21]:
    if dev.getMotionRange(ax)!=null:reverse=false
 if matches==1 and reverse:gas_first[id]=true
 if OS.is_debug_build():print("SD_PAD_LAYOUT matches=",matches," gas_first=",gas_first.has(id))

func apply_rotation():
 if !OS.has_feature("android"):return
 # Godot 4.7 maps sensor landscape to USER_LANDSCAPE in this template.
 # Match the tank app even with Android auto-rotate disabled.
 if Engine.has_singleton("AndroidRuntime"):
  var activity=Engine.get_singleton("AndroidRuntime").getActivity()
  if activity!=null:
   activity.setRequestedOrientation([6,0,8][rotation])
   return
 DisplayServer.screen_set_orientation(ROTATIONS[rotation])

func save():
 var cfg=ConfigFile.new()
 cfg.set_value("pad","actions",binds)
 cfg.set_value("pad","rotation",rotation)
 saved=cfg.save(path)==OK

func connection(id,connected):
 if connected:
  restore_game_focus()
  identify_triggers(id)
 else:gas_first.erase(id)
 if !connected and Input.get_connected_joypads().is_empty():capture=-1
 if !connected and device==id:
  var pause=active and g.mode in ["battle","demo"] and !g.warming
  touch_mode()
  capture=-1
  if pause:g.operate("pause",true)
 if is_instance_valid(g.hud):g.hud.queue_redraw()

func clear():
 buttons.clear()
 left=Vector2.ZERO
 aim=Vector2.ZERO
 nav=Vector2.ZERO
 confirming=""
 wait=0.

func touch_mode():
 if !active:return
 g.release_controls()
 active=false
 device=-1
 g.hud.queue_redraw()
 g.sync_actions()

func page_sync():
 var where="setup" if setup else g.mode
 if page==where:return
 page=where
 focus={"setup":"rotation","hangar":"status","status":"deploy","atlas":"sortie_"+str(g.sorties.choice),"guide":"next","map":"back","assist":"aim","slots":"back","lab":"simulate"}.get(page,"start")
 nav=Vector2.ZERO
 confirming=""

func direction():
 var v=Vector2.ZERO
 for b in DIRS:
  if buttons.has(b):v+=DIRS[b]
 if v!=Vector2.ZERO:return v.normalized()
 var length=left.length()
 if length<=.18:return Vector2.ZERO
 return left.normalized()*minf(1.,(length-.18)/.82)

func tick(dt):
 if !active:return
 page_sync()
 if page=="hangar":g.heading+=aim.x*dt*2.8
 if nav==Vector2.ZERO or capture>=0:return
 wait-=dt
 if wait<=0:
  shift(nav)
  wait=.12

func route(e):
 if g.warming or g.shutting_down:return
 var b=-1
 var down=false
 var axis=-1
 var value=0.
 if e is InputEventJoypadMotion:
  axis=e.axis
  value=e.axis_value
  if axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
   b=LT if (axis==JOY_AXIS_TRIGGER_LEFT)!=gas_first.has(e.device) else RT
   down=value>=(.30 if buttons.has(b) else .55)
  elif axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:return
 elif e is InputEventJoypadButton:
  b=e.button_index
  down=e.pressed
  if !(NAMES.has(b) or DIRS.has(b) or b in [JOY_BUTTON_START,JOY_BUTTON_BACK]):return
 else:return
 if !active or device!=e.device:
  if !g.fingers.is_empty() or g.joy_id>=0 or g.spin_id>=0 or g.ops.aim_id>=0:return
  if (b>=0 and !down) or (b<0 and absf(value)<.22):return
  if active and !buttons.is_empty():return
  g.release_controls()
  active=true
  device=e.device
  g.hud.queue_redraw()
  g.sync_actions()
 page_sync()
 if b<0:
  if axis==JOY_AXIS_LEFT_X:left.x=value
  elif axis==JOY_AXIS_LEFT_Y:left.y=value
  else:
   if axis==JOY_AXIS_RIGHT_X:aim.x=value
   else:aim.y=value
   if absf(value)<.22:aim[0 if axis==JOY_AXIS_RIGHT_X else 1]=0.
   return
  steer()
  return
 if buttons.has(b)==down:return
 if down:buttons[b]=true
 else:buttons.erase(b)
 if capture>=0:
  if down:
   if NAMES.has(b):
    var old=binds.find(b)
    if old>=0:binds[old]=binds[capture]
    binds[capture]=b
    save()
   elif b not in [JOY_BUTTON_BACK,JOY_BUTTON_START]:return
   capture=-1
   g.hud.queue_redraw()
  return
 if down and page=="hangar":
  var token={JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_START:"go"}.get(b,lookup(b))
  if g.ops.feed(token):return
 if DIRS.has(b):
  steer()
  return
 if page=="battle":
  if b in [JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_STICK] and !binds.has(b):
   if down:g.operate("lock" if b==JOY_BUTTON_RIGHT_STICK else "map",true)
  elif b==JOY_BUTTON_START:
   if down:g.operate("pause",true)
  elif b==JOY_BUTTON_BACK:
   if down and g.breakout.ready(g):g.operate("pursue",true)
   elif down and g.ops.step>=0:g.operate("skip",true)
   elif down and (g.wing or g.practice.active):g.operate("wing",true)
  else:
   var action=lookup(b)
   if action!="":
    for other in buttons:
     if other!=b and lookup(other)==action:return
    if down:g.trace_pad_edge(action)
    g.operate(action,down)
  return
 if !down:
  if b==JOY_BUTTON_A and confirming!="":
   g.operate(confirming,false)
   confirming=""
  return
 if b==JOY_BUTTON_BACK and page in ["hangar","paused"]:
  toggle(true)
 elif b==JOY_BUTTON_B or b==JOY_BUTTON_BACK:
  if setup:toggle(false)
  elif page=="paused":g.operate("pause",true)
  elif page in ["atlas","guide","assist","map","slots","lab"]:g.operate("back",true)
  elif page in ["status","demo","win","loss"]:g.operate("home",true)
 elif b==JOY_BUTTON_START:
  if setup:toggle(false)
  elif page in ["battle","paused","demo"]:g.operate("pause",true)
  elif page=="hangar":g.operate("status",true)
  else:g.operate("start",true)
 elif page=="map" and b==JOY_BUTTON_X:g.operate("route",true)
 elif page=="status" and b==JOY_BUTTON_Y:g.operate("atlas",true)
 elif page=="hangar" and b in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
  var frames=g.FRAMES.keys()
  var i=frames.find(g.chassis)+(1 if b==JOY_BUTTON_RIGHT_SHOULDER else -1)
  g.operate(frames[posmod(i,frames.size())],true)
 elif b==JOY_BUTTON_A:
  if page=="briefing":g.enter_battle()
  elif page=="atlas":g.operate("rehearse",true)
  elif setup or focus=="controls":select(focus)
  elif page in ["hangar","status","demo","paused","loss","win","guide","assist","map","slots","lab"]:
   confirming=focus
   g.operate(focus,true)
 g.hud.queue_redraw()

func lookup(b):
 var i=binds.find(b)
 if i>=0:return KEYS[i]
 if b==RT and binds[0]==DEFAULT[0]:return "shoot"
 if b==LT and binds[4]==DEFAULT[4]:return "guard"
 return ""

func key_name(i):
 var name=NAMES[binds[i]]
 if i==0 and lookup(RT)=="shoot" and binds[i]!=RT:name+=" / RT"
 if i==4 and lookup(LT)=="guard" and binds[i]!=LT:name+=" / LT"
 return name

func steer():
 var v=direction()
 if page=="battle":
  if g.move_input==Vector2.ZERO and v!=Vector2.ZERO:g.trace_pad_edge("move")
  g.move_input=v
  return
 if page=="briefing":return
 if v.length()<.30:nav=Vector2.ZERO
 if v.length()<.54:return
 var d=Vector2(signf(v.x),0) if absf(v.x)>absf(v.y) else Vector2(0,signf(v.y))
 if d!=nav:
  nav=d
  shift(nav)
  wait=.36

# Rows match the HUD, including the two independent status columns.
func shift(d):
 if confirming!="" or capture>=0:return
 if page=="atlas":
  g.sorties.move(g,d)
  return
 var rows=[]
 match page:
  "hangar":
   var harbor_options=["w2","w1garage","w1"] if g.w1_enabled else ["w2","w1"]
   rows=[["assist","controls","music","fx"],harbor_options,["b","s","h"],["practice","training","guide","slots"],["wing","status"],["start","demo"]]
  "guide":rows=[["prev","next","back"]]
  "map":rows=[["back"]]
  "lab":rows=[["invulnerable"],["armor"],["attack"],["defense"],["speed"],["simulate","back"]]
  "slots":rows=[["switch","back"]]
  "assist":rows=[["aim","automatic"],["shake","buttons"],["tips","language"],["music_gain","fx_gain","diff"] if g.campaign else ["music_gain","fx_gain"],["defaults","back"]]
  "paused":rows=[["assist","controls","music","fx"],["music_gain","fx_gain"],["start","home"],["retry","guide"]]
  "loss":rows=[["music","fx"],["start","home"]]
  "win","demo":rows=[["start","home"]]
  "setup":rows=[["rotation"],["bind0","bind1"],["bind2","bind3"],["bind4","bind5"],["reset","close"]]
  "status":
   rows=[["diff","escort"],["home","deploy"],["refund"]]
   for k in g.Career.KEYS:rows.append(["-"+k,"+"+k])
  _:return
 for i in rows.size():
  var j=rows[i].find(focus)
  if j<0:continue
  if page=="status" and d.x>0 and i<2 and j==1:
   focus="+"+g.Career.KEYS[0 if i==0 else 8]
  elif page=="status" and d.x<0 and i>=2 and j==0:
   focus="escort" if i<8 else "deploy"
  elif d.x!=0:
   focus=rows[i][posmod(j+int(d.x),rows[i].size())]
  else:
   var next=rows[posmod(i+int(d.y),rows.size())]
   focus=next[mini(j,next.size()-1)]
  g.hud.queue_redraw()
  return

func toggle(on):
 setup=on
 capture=-1
 g.release_inputs()
 page_sync()
 g.hud.queue_redraw()

func select(key):
 if key=="controls":toggle(true)
 elif key=="close":
  if capture>=0:capture=-1
  else:toggle(false)
 elif key=="reset":
  binds=DEFAULT.duplicate()
  capture=-1
  save()
 elif key=="rotation":
  rotation=(rotation+1)%3
  apply_rotation()
  save()
 elif key.begins_with("bind"):capture=int(key.right(1))
 g.hud.queue_redraw()

func draw_screen(cx,cy):
 var x=cx-383.
 var y=cy-245.
 g.box2(0,0,g.hud.size.x,g.hud.size.y,Color("041321eb"))
 g.cut(x,y,766,490,g.navy,22.)
 g.box2(x,y,766,3,g.aqua)
 g.txt(x+30,y+47,"手柄与屏幕",26,g.white)
 g.txt(x+230,y+45,"未检测到手柄" if Input.get_connected_joypads().is_empty() and !active else "手柄已连接",16,g.aqua)
 g.button("rotation",x+475,y+14,260,49,"屏幕    /    "+ROT_LABEL[rotation]+"    >",false,17)
 g.txt(x+30,y+93,"左摇杆 / 十字键   移动与选择      右摇杆   方向锁定      START   暂停",17,g.pale)
 for i in 6:
  var bx=x+30+(i%2)*359
  var by=y+117+int(i/2)*65
  g.button("bind"+str(i),bx,by,346,53,LABEL[i]+"          "+("按下新键" if capture==i else key_name(i)),capture==i,19)
 g.txt(x+30,y+338,"按下想用的按键，重复键自动互换    /    START 取消" if capture>=0 else "选中动作后按 A 改键，重复键自动互换    /    B 返回",17,g.amber)
 g.txt(x+30,y+378,"设置保存失败" if !saved else "机库   LB / RB 切换机体    ·    右摇杆旋转    ·    SELECT 打开设置",16,g.pale)
 g.button("reset",x+30,y+410,346,55,"恢复默认键位",false,18)
 g.button("close",x+389,y+410,346,55,"取消改键" if capture>=0 else "返回",true,18)

func draw_focus():
 if !active or !g.taps.has(focus) or page in ["battle","briefing"]:return
 var r=g.taps[focus].grow(3.)
 g.hud.draw_rect(r,Color("021426"),false,5.)
 g.hud.draw_rect(r,g.aqua,false,2.5)
 g.box2(r.position.x-1,r.position.y+4,5,r.size.y-8,g.aqua)
