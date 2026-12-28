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
 var receiver=MeshInstance3D.new()
 receiver.name="Receiver"
 receiver.mesh=preload("res://assets/finish/fleet/heavy_scatter.res")
 var batch=preload("res://scripts/batch.gd")
 if !batch.hard_paint:
  batch.hard_paint=ShaderMaterial.new()
  batch.hard_paint.shader=preload("res://shaders/weapon_finish.gdshader")
 receiver.material_override=batch.hard_paint
 root.add_child(receiver)
 p.part(root,Vector3(0,.25,.669),Vector3(.165,.039,.013),"49d7ff",true)
 for side in [-1.,1.]:
  p.part(root,Vector3(.184*side,.012,1.68),Vector3(.068,.068,.009),"49d7ff",true)
  p.part(root,Vector3(.419*side,.078,.39),Vector3(.01,.021,.215),"49d7ff",true)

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
