extends Node3D

const CONTACT := Vector3(8,0,20)
const BUOY := Vector3(7,3,-144)
var life := -1
var drone := Node3D.new()
var clock := 0.0
var body := Area3D.new()
var signboard := Label3D.new()

func _ready() -> void:
	var actor = preload("res://world_art/AmbientActor.gd").new()
	add_child(actor)
	actor.pedestrian(4)
	actor.position = CONTACT
	actor.rotation.y = PI
	actor.add_child(signboard)
	signboard.position.y = 2.35
	signboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	signboard.text = "INEZ  /  PORT RADIO"
	signboard.font_size = 36
	add_child(drone)
	drone.add_child(body)
	body.add_to_group("radio_target")
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.15
	col.shape = sphere
	body.add_child(col)
	_part(Vector3.ZERO,Vector3(1.5,.6,.85),Color("#dc813c"))
	for x in [-1,1]:
		for z in [-1,1]:
			_part(Vector3(x*.82,.12,z*.52),Vector3(.9,.075,.26),Color("#213940"))
	var beacon := Label3D.new()
	drone.add_child(beacon)
	beacon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	beacon.position.y = 1.45
	beacon.text = "FAULTY RELAY"
	beacon.font_size = 32
	restore(-1)

func _part(pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	drone.add_child(node)
	node.position = pos

func restore(value: int) -> void:
	life = clampi(value,-1,3)
	drone.visible = life > 0
	body.collision_layer = 8 if life > 0 else 0
	tick(0)

func tick(dt: float) -> void:
	clock += dt
	drone.position = BUOY + Vector3(sin(clock*.63)*1.9,cos(clock)*.24,0)
	drone.rotation.y = clock*.45

func objective() -> String:
	return "Return to Inez at Port Radio for $120" if life == 0 else "Disable the faulty relay at the north pier · %d hits left" % life
