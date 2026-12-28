extends Node
# Local Android debug soak only. Opt-in ticket is single-use and expires in two minutes.
# No microphone or remote interface. Temporary career never writes player progress.
const TICKET="user://trial-030.txt"
var g
var trial
var index=0
var focus_test=false
var heavy_test=false
var cut_test=false
var snow_test=false
var finale_test=false
var capture_mix=false
var t0=0
var recorded=false
var rec
var previous
var base
var duration=0
var phase=""
var deadline=0
var frame=0
var battlestart=0
var live_start=0
var trail_frames=0
var trail_max=0
func _ready():
 g=get_parent()
 set_process(false)
 if !OS.is_debug_build() or !FileAccess.file_exists(TICKET):return
 var values=FileAccess.get_file_as_string(TICKET).strip_edges().split(" ")
 if values.size() not in [2,3]:return
 if values.size()==3:
  snow_test=values[2]=="snow"
  finale_test=snow_test or values[2]=="finale"
  cut_test=values[2]=="cut"
  heavy_test=values[2]=="heavy"
  focus_test=values[2]=="switch"
  capture_mix=values[2]=="mix"
 if absf(Time.get_unix_time_from_system()-float(values[0]))>120:return
 duration=clampi(int(values[1]),20,2100)
 var f=FileAccess.open(TICKET,FileAccess.WRITE)
 if !f:return
 f.store_string("used")
 f.close()
 if finale_test and OS.has_feature("android"):
  g.profile_cuts=true
  RenderingServer.frame_post_draw.connect(g.profile_draw)
 previous=g.career
 base=g.chassis
 phase="idle"
 deadline=Time.get_ticks_msec()+2200
 set_process(true)
func restore():
 set_process(false)
 if g.profile_cuts:
  g.profile_cuts=false
  RenderingServer.frame_post_draw.disconnect(g.profile_draw)
 g.hangar()
 g.chassis=base
 g.career=previous
 g.hangar()
 print("TRIAL_DONE ",index," ",Time.get_ticks_msec()-t0)
func capture():
 rec=AudioEffectRecord.new()
 var slot=AudioServer.get_bus_effect_count(0)
 AudioServer.add_bus_effect(0,rec)
 rec.set_recording_active(true)
 await get_tree().create_timer(14.).timeout
 rec.set_recording_active(false)
 AudioServer.remove_bus_effect(0,slot)
 # Save the clip between matches instead of serializing a WAV on a combat frame.
# Same mission sequence, with all nine quick-play slots stressing the double-H boss fight.
func standalone():
 return focus_test or (finale_test and (index<5 or index>=26))
func test_slot():
 if snow_test:
  # H5, all 21 campaign slots, then H7 to S1 transitions and previous outliers.
  if index<5:return 27
  if index<26:return index+4
  return [29,16,27,10,11,27,23,21,29,16,27,6,27,3,27,0,29,16,27,21][(index-26)%20]
 if finale_test:
  # H7 before and after all three normal progressions. Recheck S1, S5, S6 and dock.
  if index<5:return 29
  if index<26:return index+4
  return [29,16,29,20,29,21,29,6,29,3,29,0][(index-26)%12]
 if cut_test:
  # Five S stage-one runs, three complete campaigns, dock coverage, then repeat S.
  if index<5:return 16
  if index<26:return index+4
  if index<32:return [0,3,6,3,6,6][index-26]
  return [16,17,16,18,16,19,16,20,16,21,16,22][(index-32)%12]
 if focus_test:return [9,17,28,0,3,6][index%6]
 var n=index%30
 return 6 if heavy_test and n<9 else n
func _process(_d):
 var now=Time.get_ticks_msec()
 if g.mode=="paused":
  restore()
  return
 if phase=="play":
  if g.mode=="briefing":return
  if !live_start:
   live_start=now
   print("TRIAL_LIVE ",index," ",now-battlestart)
  if g.echoes.active==3:trail_frames+=1
  trail_max=maxi(trail_max,g.echoes.active)
  if g.mode in ["win","loss"] and !g.cut_actor:
   print("TRIAL_BOOST ",index," ",g.chassis," ",trail_max," ",trail_frames," ",g.shot_count," ",g.launched)
   print("TRIAL_END ",index," ",g.chassis," ",g.mode," ",g.kills," ",g.rear_hits," ",now-battlestart)
   index+=1
   phase="result"
   deadline=now+450
   return
  if now-battlestart>138000:
   print("TRIAL_TIMEOUT ",index)
   restore()
   return
  if g.campaign and !g.cut_actor:
   var p=g.player.position
   var angle=g.clock*1.25
   g.joy_id=99
   g.move_input=(Vector2(cos(angle),sin(angle))-Vector2(p.x,p.z)*.09).limit_length()
   if !g.target or g.blocked(p,g.target.position) or p.distance_to(g.target.position)>7.:g.seek_sector()
   g.held.shoot=true
   g.held.boost=!g.danger.is_empty() or (snow_test and fmod(g.clock,6.4)<.93 and g.energy>24.)
   g.held.missile=fmod(g.clock,3.57)<1.06
   if g.support<=0:g.call_support()
  return
 if now<deadline:return
 if phase=="result":
  if rec and !rec.is_recording_active():
   print("TRIAL_MIX ",rec.get_recording().save_to_wav("user://trial-030.wav"))
   rec=null
  if now-t0>=duration*1000:
   restore()
   return
  g.hangar()
  phase="idle"
  deadline=now+360
  return
 if phase=="idle":
  var n=test_slot()
  var type=int(n/3) if n<9 else int((n-9)/7)
  g.chassis=["b","s","h"][type]
  g.hangar()
  if standalone() or n<9 or (n-9)%7==0:
   trial=g.Career.new()
   trial.writable=false
   trial.run.wing=type
   g.career=trial
  phase="load"
  deadline=now+540
  return
 if phase=="load":
  var n=test_slot()
  if n<9:g.begin(true)
  else:
   trial.run.level=(n-9)%7
   if standalone():trial.run.pts=trial.run.level*7
   var order=["def","atk","hp","atk","def","hp","firepower","atk"]
   for i in trial.run.pts:trial.adjust(order[i%8],1)
   g.new_campaign(true)
  if !t0:t0=Time.get_ticks_msec()
  battlestart=Time.get_ticks_msec()
  live_start=0
  trail_frames=0
  trail_max=0
  print("TRIAL_START ",index," ",g.chassis," ",g.field.zone," ",battlestart-t0)
  phase="play"
  if capture_mix and index==0 and !recorded:
   recorded=true
   capture()
