extends Node3D
## Harbor security follows the street grid until it has direct sight of a suspect.
const Actor = preload("res://world_art/AmbientActor.gd")
const ROUTE := [Vector3(-60,.14,-60),Vector3(60,.14,-60),Vector3(60,.14,60),Vector3(-60,.14,60)]
var vehicle := Actor.new()
var lamps: Array[MeshInstance3D] = []
var route_index := 1
var next_junction := Vector3.ZERO
var clock := 0.0
var ignored: Array[RID] = []

func _ready() -> void:
	add_child(vehicle)
	vehicle.sedan(5)
	for body in vehicle.find_children("*","CollisionObject3D",true,false):
		ignored.append(body.get_rid())
	for i in 2:
		var light := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.39,.14,.23)
		light.mesh = mesh
		vehicle.add_child(light)
		light.position = Vector3((i-.5)*.44,1.66,0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#ff4d39") if i == 0 else Color("#489cff")
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		light.material_override = mat
		lamps.append(light)
	reset_patrol()

func reset_patrol() -> void:
	position = ROUTE[0]
	route_index = 1
	next_junction = position

func can_see(target: Vector3) -> bool:
	if position.distance_to(target) > 40: return false
	var query := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.5,target+Vector3.UP*1.1,15,ignored)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider.is_in_group("player") or hit.collider.name == "TernGT"

func tick(dt: float, level: int, target: Vector3) -> void:
	clock += dt
	for i in lamps.size():
		lamps[i].material_override.emission_energy_multiplier = 3.8 if level > 0 and int(clock*6)%2 == i else .05
	var goal: Vector3 = ROUTE[route_index]
	if level == 0:
		if position.distance_to(goal) < 1.0: route_index = (route_index+1)%ROUTE.size()
		next_junction = position
	elif can_see(target):
		goal = Vector3(target.x,.14,target.z)
		next_junction = position
	else:
		if position.distance_to(next_junction) < 0.5:
			var junction := Vector3(snappedf(position.x,60),.14,snappedf(position.z,60))
			if junction.distance_to(position) > 1:
				next_junction = junction
			else:
				var diff := target - junction
				if absf(diff.x)>absf(diff.z):
					next_junction = junction + Vector3.RIGHT*signf(diff.x)*60
				else:
					next_junction = junction + Vector3.BACK*signf(diff.z)*60
		goal = next_junction
	var diff := goal-position
	if diff.length() < .6: return
	rotation.y = lerp_angle(rotation.y,atan2(-diff.x,-diff.z),1-exp(-5*dt))
	position = position.move_toward(goal,dt*(6.4 if level==0 else 8.5+level*1.3))
