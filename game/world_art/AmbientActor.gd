extends Node3D
## District traffic and pedestrians move along deterministic loops.
var hitbox: CollisionObject3D
var stun_time := 0.0
var vehicle := false
var route := PackedVector3Array()
var waypoint := 0
var pace := 1.4
var phase := 0.0
var alarm_time := 0.0
var alarm_origin := Vector3.ZERO
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var jersey: Material
static var materials := {}
static var meshes := {}

static func material(tint: String, metal: float = 0.0) -> StandardMaterial3D:
	var key := tint+str(metal)
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(tint)
		m.metallic = metal
		m.roughness = 0.32 if metal>0 else 0.84
		materials[key] = m
	return materials[key]

func part(parent: Node3D, kind: String, pos: Vector3, size: Vector3, tint: String, metal: float = 0.0) -> MeshInstance3D:
	if not meshes.has(kind):
		if kind == "ellipsoid":
			var s := SphereMesh.new()
			s.height = 1.0
			s.radius = 0.5
			s.radial_segments = 12
			s.rings = 6
			meshes[kind] = s
		elif kind == "round":
			var tube := CylinderMesh.new()
			tube.top_radius = 0.5
			tube.bottom_radius = 0.5
			tube.height = 1
			tube.radial_segments = 12
			meshes[kind] = tube
		else:
			meshes[kind] = BoxMesh.new()
	var n := MeshInstance3D.new()
	n.mesh = meshes[kind]
	n.material_override = material(tint,metal)
	parent.add_child(n)
	n.position = pos
	n.scale = size
	return n

func pedestrian(index: int) -> void:
	add_to_group("pedestrians")
	var skin: String = ["ab7857","915f45","d49b72","714d3e","bd8b67"][index%5]
	var shirt: String = ["bd694f","506e70","c7ad81","66738a","996955","637f6a"][index%6]
	var pants: String = ["344654","594d42","38454c","8a8067"][index%4]
	var hair: String = ["3d302b","292523","523d31"][index%3]
	part(self,"ellipsoid",Vector3(0,1.18,0),Vector3(.46,.67,.27),shirt)
	part(self,"ellipsoid",Vector3(0,.91,0),Vector3(.36,.28,.25),pants)
	part(self,"round",Vector3(0,1.54,0),Vector3(.115,.12,.13),skin)
	part(self,"ellipsoid",Vector3(0,1.69,0),Vector3(.21,.277,.21),skin)
	part(self,"ellipsoid",Vector3(0,1.77,.014),Vector3(.22,.15,.22),hair)
	part(self,"ellipsoid",Vector3(0,1.685,-.102),Vector3(.048,.061,.054),skin)
	for side in [-1,1]:
		var hip := Node3D.new()
		add_child(hip)
		hip.position = Vector3(side*.102,.9,0)
		legs.append(hip)
		part(hip,"ellipsoid",Vector3(0,-.21,.009),Vector3(.18,.49,.22),pants)
		part(hip,"ellipsoid",Vector3(0,-.61,.014),Vector3(.14,.47,.16),pants)
		part(hip,"ellipsoid",Vector3(0,-.825,-.035),Vector3(.15,.125,.25),"352f2d")
		var shoulder := Node3D.new()
		add_child(shoulder)
		shoulder.position = Vector3(side*.22,1.43,0)
		arms.append(shoulder)
		part(shoulder,"ellipsoid",Vector3(side*.012,-.11,0),Vector3(.143,.29,.16),shirt)
		part(shoulder,"ellipsoid",Vector3(side*.015,-.335,-.025),Vector3(.09,.27,.11),skin)
		part(shoulder,"ellipsoid",Vector3(side*.015,-.473,-.05),Vector3(.074,.115,.074),skin)
	var area := Area3D.new()
	area.collision_layer = 8
	area.collision_mask = 0
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.73
	body_shape.shape = capsule
	body_shape.position.y = .89
	area.add_child(body_shape)
	add_child(area)
	hitbox = area
	phase = index*1.72
	pace = 1.17 + (index%5)*.13

func hull(sections: Array, tint: String, metal: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(sections.size()-1):
		var side1: Array = sections[j]
		var side2: Array = sections[j+1]
		for i in range(4):
			for ref in [[side1,i],[side1,(i+1)%4],[side2,i],[side2,i],[side1,(i+1)%4],[side2,(i+1)%4]]:
				tool.add_vertex(ref[0][ref[1]])
	for cap in [0,sections.size()-1]:
		var face: Array = sections[cap]
		for k in [0,2,1,0,3,2]:
			tool.add_vertex(face[k])
	tool.generate_normals()
	var inst := MeshInstance3D.new()
	inst.mesh = tool.commit()
	var paint := material(tint,metal)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	inst.material_override = paint
	add_child(inst)

func ring(z: float, w: float, base: float, top: float, inset: float) -> Array:
	return [Vector3(-w,base,z),Vector3(-w+inset,top,z),Vector3(w-inset,top,z),Vector3(w,base,z)]

func sedan(index: int) -> void:
	vehicle = true
	add_to_group("traffic")
	var tint: String = ["b7a18b","4c7480","a05949","636a68","b6b9b0","344755"][index%6]
	hull([ring(-2.17,.83,.38,.74,.05),ring(-1.84,.94,.34,.91,.05),ring(-.65,.96,.34,.99,.06),ring(.78,.96,.34,1.01,.06),ring(1.9,.91,.38,.91,.06),ring(2.12,.84,.45,.83,.04)],tint,.52)
	hull([ring(-.81,.84,.94,.98,.03),ring(-.26,.82,.96,1.49,.115),ring(.65,.82,.96,1.5,.105),ring(1.34,.82,.94,1.0,.04)],"3c5661",.5)
	part(self,"box",Vector3(0,1.495,.2),Vector3(1.45,.062,.99),tint,.45)
	for side in [-1,1]:
		part(self,"box",Vector3(side*.82,1.21,.23),Vector3(.035,.51,.065),"313a3c")
		part(self,"box",Vector3(side*.94,.8,.64),Vector3(.04,.045,.18),"bac4c4",.6)
		part(self,"box",Vector3(side*.94,1.02,-.56),Vector3(.24,.13,.18),tint,.4)
		for z in [-1.32,1.34]:
			var tyre:=part(self,"round",Vector3(side*.9,.36,z),Vector3(.66,.19,.66),"24282a")
			tyre.rotation.z = PI/2
			var hub:=part(self,"round",Vector3(side*1.005,.36,z),Vector3(.4,.025,.4),"9caaa9",.65)
			hub.rotation.z = PI/2
		part(self,"box",Vector3(side*.65,.72,-2.17),Vector3(.35,.13,.04),"fff3c7")
		part(self,"box",Vector3(side*.66,.75,2.12),Vector3(.34,.13,.04),"b13d38")
	part(self,"box",Vector3(0,.58,-2.18),Vector3(.78,.115,.04),"2f3538")
	part(self,"box",Vector3(0,.66,2.14),Vector3(.34,.105,.03),"cab980")
	var body := AnimatableBody3D.new()
	hitbox = body
	body.sync_to_physics = false
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.88,1.38,4.27)
	col.shape = sh
	col.position.y = .72
	body.add_child(col)
	add_child(body)
	pace = 7.0 + index%4*.77

func receive_pulse() -> void:
	stun_time = 2.4

func flee_from(origin: Vector3) -> void:
	alarm_origin = origin
	alarm_time = 4.0

func advance(delta: float, signal_clock: float, observer: Vector3, cars: Array[Node3D]) -> void:
	if stun_time > 0:
		stun_time -= delta
		rotation.z = move_toward(rotation.z,.45 if stun_time > .5 else 0.0,delta*2)
		return
	rotation.z = 0.0
	if route.is_empty():
		return
	var dst := route[waypoint]
	var dir := dst - position
	if dir.length_squared() < .25:
		waypoint = (waypoint+1)%route.size()
		dst = route[waypoint]
		dir = dst-position
	dir = dir.normalized()
	var speed := pace
	if vehicle:
		var axis_x := absf(dir.x)>.8
		var axis_z := absf(dir.z)>.8
		var axis_pos := position.x if axis_x else position.z
		var direction := signf(dir.x if axis_x else dir.z)
		var offset := (roundf(axis_pos/60.0)*60.0-axis_pos)*direction
		var red := (fmod(signal_clock,20.0)<10.0) if axis_x else (fmod(signal_clock,20.0)>=10.0)
		if (axis_x or axis_z) and red and offset>6.0 and offset<8.2:
			speed=0
		var gap := observer-position
		if gap.length_squared()<32 and dir.dot(gap.normalized())>.83:
			speed=0
		for car in cars:
			if car == self or not car.visible:
				continue
			var lead := car.position-position
			if lead.length_squared()<36 and dir.dot(lead.normalized())>.93:
				speed=0
				break
	else:
		alarm_time = maxf(0,alarm_time-delta)
		if alarm_time>0:
			speed*=2.65
			if dir.dot(position-alarm_origin)<0:
				waypoint=(waypoint+1)%route.size()
				dir=(route[waypoint]-position).normalized()
		phase += delta * speed * 5
		if position.distance_squared_to(observer)<5000:
			for i in range(2):
				legs[i].rotation.x=sin(phase+i*PI)*.51
				arms[i].rotation.x=-sin(phase+i*PI)*.46
	if speed>0:
		rotation.y=lerp_angle(rotation.y,atan2(-dir.x,-dir.z),minf(1,delta*(4.5 if vehicle else 8.0)))
		position=position.move_toward(route[waypoint],speed*delta)
