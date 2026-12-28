extends "res://scripts/mecha.gd"
func setup(kind:String,ally:bool):
 friendly=ally
 unit_type=kind
 truck=true
 mass=.69
 model=preload("res://assets/finish/fleet/truck.scn").instantiate()
 add_child(model)
 apply_vehicle_finish()
func pose(dt:float):
 shoot=maxf(0.,shoot-dt)
 model.rotation.x=shoot*.13
