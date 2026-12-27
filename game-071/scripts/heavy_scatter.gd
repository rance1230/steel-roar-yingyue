extends RefCounted
# In the torso's +Z forward frame. Gun coordinates remain rigid through recoil.
const TIP=Vector3(0,.012,1.68)
const TRIGGER=Vector3(-.398,-.221,-.023)
const FOREGRIP=Vector3(.467,-.206,.212)
var right:MeshInstance3D
var left:MeshInstance3D
var right_home:Transform3D
var left_home:Transform3D
var right_center:Vector3
var left_center:Vector3
var seated=false
func assemble(p,r,l):
 right=r
 left=l
 right_home=r.transform
 left_home=l.transform
 right_center=r.get_aabb().get_center()
 left_center=l.get_aabb().get_center()
 var root=p.gun
 p.torso.add_child(root)
 root.name="HeavyScatter"
 p.jacket(root,Vector3(0,0,.414),Vector3(.684,.455,1.074),"182538")
 p.jacket(root,Vector3(0,.047,.36),Vector3(.734,.416,.846),"cddde8")
 p.jacket(root,Vector3(0,.057,.699),Vector3(.752,.435,.196),"324965")
 p.jacket(root,Vector3(0,.008,.905),Vector3(.718,.429,.117),"75899d")
 p.jacket(root,Vector3(0,.239,.37),Vector3(.26,.143,.57),"223650")
 p.part(root,Vector3(0,.248,.667),Vector3(.165,.041,.021),"49d7ff",true)
 p.jacket(root,Vector3(0,-.229,.43),Vector3(.357,.273,.476),"263950")
 p.jacket(root,Vector3(0,-.37,.43),Vector3(.375,.073,.51),"ad7540")
 for grip in [TRIGGER,FOREGRIP]:
  var reach=.285 if grip.x<0 else .474
  p.jacket(root,grip+Vector3(0,.087,-reach*.56),Vector3(.197,.206,reach),"2b3d52")
  p.jacket(root,grip+Vector3(0,.091,-reach*.68),Vector3(.231,.232,.087),"748da0")
  p.jacket(root,grip+Vector3.UP*.186,Vector3(.184,.127,.203),"405773")
  p.jacket(root,grip,Vector3(.116,.433,.115),"142439")
  p.jacket(root,grip-Vector3.UP*.197,Vector3(.192,.064,.19),"f0a334")
 for side in [-1.,1.]:
  var x=.184*side
  p.jacket(root,Vector3(.37*side,.024,.405),Vector3(.057,.202,.397),"294565")
  p.part(root,Vector3(.401*side,.025,.385),Vector3(.014,.041,.33),"49d7ff",true)
  for i in 5:
   var vent=p.part(root,Vector3(.252*side,.254,.115+i*.093),Vector3(.114,.017,.045),"233449")
   vent.rotation.y=.22*side
  for spec in [[1.038,.20,.158,"192938"],[1.122,.066,.169,"ffb537"],[1.276,.25,.117,"637689"],[1.384,.06,.146,"93a9b9"],[1.5,.204,.163,"162435"],[1.599,.09,.17,"7a93a5"],[1.651,.036,.138,"0c1520"],[1.672,.013,.09,"0a1019"]]:
   var obj=p.part(root,Vector3(x,.012,spec[0]),Vector3.ONE,spec[3])
   var shape=CylinderMesh.new()
   shape.radial_segments=12
   shape.top_radius=spec[2]
   shape.bottom_radius=spec[2]
   shape.height=spec[1]
   # Machined dual muzzle rings and bore caps, separate from the brass collar.
   if spec[0]>=1.5 and spec[0]!=1.599:
    obj.material_override.metallic=.68
    obj.material_override.roughness=.48
   obj.mesh=shape
   obj.rotation.x=PI/2
  p.part(root,Vector3(x,.012,1.68),Vector3(.071,.071,.009),"49d7ff",true)

func sync(p):
 var hold=p.combo<=0. and !p.guard
 p.gun.visible=hold
 if !hold:
  if seated:
   right.transform=right_home
   left.transform=left_home
   if p.shield:p.shield.rotation.z=0.
   seated=false
  return
 seated=true
 var r=p.recoil
 var tilt=.013 if p.shoot>0. else .132
 p.gun.transform=Transform3D(Basis(Vector3.RIGHT,tilt-r*.094),Vector3(-.054,1.133+.027*r,.658-r*.104))
 # Shoulder rotation supplies the reach, then the wrist slides to the handle.
 p.arm_r.rotation=Vector3(-.343+.14*r,.739,-.04)
 p.arm_l.rotation=Vector3(-.438+.11*r,-.755,.045)
 var basis=p.gun.basis
 right.transform=p.arm_r.transform.affine_inverse()*Transform3D(basis,p.gun.transform*TRIGGER-basis*right_center)
 left.transform=p.arm_l.transform.affine_inverse()*Transform3D(basis,p.gun.transform*FOREGRIP-basis*left_center)
 if p.shield:
  # Retain outboard armour instead of rotating the plate across the support hand.
  p.shield.transform=p.arm_l.transform.affine_inverse()*Transform3D(Basis(Vector3.RIGHT,-.08),Vector3(1.116,1.024,-.19))
