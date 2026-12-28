extends RefCounted
# An unranked full-mission rehearsal borrows a deep copy of the loadout.
# No rewards, progression, alternate slot or best score writes can escape it.
const R=preload("res://scripts/routes.gd")
var choice=0
var original=null
var original_command=-1
var current=-1
var card:Texture2D
var simulated=false
func image(g,i):
 if i!=current:
  var asset="res://assets/briefing/%02d.png"%(i+1)
  card=load(asset)
  current=i
 return card

func open(g,preserve=false):
 if !preserve:choice=g.career.run.level
 g.release_inputs()
 g.mode="atlas"
 g.sync_actions()
 g.hud.queue_redraw()
func back(g):
 g.mode="status"
 g.release_inputs()
 g.sync_actions()
 g.hud.queue_redraw()
func launch(g):
 if original!=null or g.mode!="atlas":return
 original_command=g.team.command
 original=g.career
 var snapshot=g.Career.new()
 snapshot.writable=false
 snapshot.run=original.run.duplicate(true)
 snapshot.run.level=choice
 snapshot.run.hull=g.chassis
 g.career=snapshot
 simulated=true
 g.new_campaign(true)
func restore(g):
 if original!=null:
  g.team.command=original_command
  g.career=original
  original=null
 simulated=false
 current=-1
 card=null
func select(g,key):
 if key in ["back","home","pause","atlas"]:
  back(g)
  return
 if key in ["rehearse","start"]:
  launch(g)
  return
 if key.begins_with("sortie_"):
  choice=clampi(key.substr(7).to_int(),0,R.TITLES.size()-1)
  g.hud.queue_redraw()
func move(g,dir):
 var x=choice%4
 var y=int(choice/4)
 choice=posmod(y+int(dir.y),4)*4+posmod(x+int(dir.x),4)
 g.pad.focus="sortie_"+str(choice)
 g.hud.queue_redraw()
func draw(g,w,h):
 var x=(w-980.)*.5
 var y=(h-500.)*.5
 g.plate(choice,w,h)
 g.box2(0,0,w,h,Color("041425aa"))
 g.cut(x,y,980,500,Color("041727f4"),18.)
 g.box2(x+21,y+20,4,27,g.aqua)
 g.txt(x+35,y+42,"选关演习",25,g.white,212)
 g.txt(x+267,y+42,"SIM    /    %02d   OF   %02d"%[choice+1,R.TITLES.size()],16,g.aqua,244,HORIZONTAL_ALIGNMENT_RIGHT)
 for j in R.TITLES.size():
  var xx=x+21+j%4*126.
  var yy=y+63+int(j/4)*84.
  var selected=j==choice
  g.taps["sortie_"+str(j)]=Rect2(xx,yy,119,77)
  g.cut(xx,yy,119,77,g.amber if selected else Color("12344b"),9.)
  if j==g.career.run.level:g.box2(xx+8,yy+8,24,3,g.ink if selected else g.aqua)
  g.txt(xx+9.,yy+34,"%02d"%(j+1),20,g.ink if selected else g.aqua)
  var grade=g.career.grades.get(str(j),"")
  if grade!="":g.txt(xx+86,yy+32,grade,21,g.ink if selected else g.amber,23,HORIZONTAL_ALIGNMENT_CENTER)
  g.txt(xx+8.,yy+61,R.TITLES[j],16,g.ink if selected else g.white,104)
 var desk=x+542
 var tex=image(g,choice)
 g.hud.draw_texture_rect(tex,Rect2(desk,y+23,414,187),false)
 g.box2(desk,y+209,414,2,g.aqua)
 g.txt(desk,y+245,R.CODES[choice],21,g.aqua,404)
 g.txt(desk,y+282,R.HINTS[choice],18,g.white,414)
 g.txt(desk,y+315,R.TIPS[choice],16,g.pale,414)
 g.txt(desk,y+360,g.loc("战功")+"   /   "+g.loc(R.EXTRA[choice]),16,g.amber,414)
 g.box2(x+21,y+400,935,1,Color("376074"))
 g.button("back",x+21,y+421,153,55,"返回",false,18)
 g.txt(x+196,y+440,g.frame_spec[1]+"   /   "+g.loc(g.Tables.diffNames[g.career.run.diff])+"   /   "+g.team.name_for(g,g.team.selected(g,true)),16,g.white,476)
 g.txt(x+196,y+469,"演习沿用当前配装，不结算奖励，不改战役进度",15,g.pale,469)
 g.button("rehearse",desk+146,y+421,268,55,("A   /   " if g.pad.active else "")+g.loc("开始演习")+"   >",true,20)
